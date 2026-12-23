import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import type { ExtensionAPI, ExtensionContext, Theme } from "@earendil-works/pi-coding-agent";
import type { Context } from "@earendil-works/pi-ai";
import { Box, type Component, Text, truncateToWidth, visibleWidth, wrapTextWithAnsi } from "@earendil-works/pi-tui";
import { darkenRgb, paintBackground, type RgbColor } from "./lib/colors";
import { extractAssistantText } from "./lib/messages";
import { buildTopbar, padTopbarLabel, type TopbarState } from "./lib/panel";
import {
	buildFocusPrompt,
	buildSummaryPrompt,
	extractToolActivity,
	extractUserText,
	getSummaryConfig,
	getSummaryDelay,
	shouldRefreshSummary,
	type SummaryConfig,
} from "./lib/summary";

interface TopbarConfig {
	summary: SummaryConfig;
	topbarMinWidth: number;
}

const DEFAULT_TOPBAR_MIN_WIDTH = 100;
const TOPBAR_INDENT = " ".repeat(7);
const PADDING = { top: 0, right: 2, bottom: 1, left: 1 };

class TopbarView implements Component {
	constructor(
		private readonly theme: Theme,
		private readonly state: () => TopbarState,
		private readonly background: () => RgbColor | undefined,
	) {}

	render(width: number): string[] {
		const rows = buildTopbar(this.state());
		if (rows.length === 0) return [];
		const contentWidth = Math.max(1, width - PADDING.left - PADDING.right);
		const lines: string[] = [];
		for (const row of rows) {
			if (!row.label) {
				lines.push(this.theme.fg(row.role, this.theme.bold(row.text)));
				continue;
			}
			const label = this.theme.bold(padTopbarLabel(row.label));
			const valueLines = wrapTextWithAnsi(
				this.theme.fg(row.role, row.text),
				Math.max(1, contentWidth - TOPBAR_INDENT.length),
			);
			lines.push(`${label} ${valueLines[0] ?? ""}`);
			for (const line of valueLines.slice(1)) lines.push(`${TOPBAR_INDENT}${line}`);
		}
		const padded = [
			...Array.from({ length: PADDING.top }, () => ""),
			...lines.map((line) => {
				const truncated = truncateToWidth(line, contentWidth, "");
				const filled = truncated + " ".repeat(Math.max(0, contentWidth - visibleWidth(truncated)));
				return `${' '.repeat(PADDING.left)}${filled}${' '.repeat(PADDING.right)}`;
			}),
			...Array.from({ length: PADDING.bottom }, () => ""),
		];
		const background = this.background();
		const box = new Box(0, 0, (text) => (background ? paintBackground(text, background) : text));
		box.addChild(new Text(padded.join("\n"), 0, 0));
		return [...box.render(width)];
	}

	invalidate(): void {}
}

const extensionDir = dirname(fileURLToPath(import.meta.url));
let lastResponse: string | undefined;
let pendingResponse: string | undefined;
let goal: string | undefined;
let goalSource: string | undefined;
let currentState: string | undefined;
let focusController: AbortController | undefined;
let summaryController: AbortController | undefined;
let summaryTimer: ReturnType<typeof setTimeout> | undefined;
let summaryDirty = false;
let lastSummaryAt = 0;
let goalGeneration = 0;
let summaryGeneration = 0;
let requestRender: (() => void) | undefined;
let finishOverlay: (() => void) | undefined;

function restoreFocus(ctx: ExtensionContext): string | undefined {
	const branch = ctx.sessionManager.getBranch();
	for (let index = branch.length - 1; index >= 0; index -= 1) {
		const entry = branch[index];
		if (entry.type !== "message") continue;
		const text = extractUserText(entry.message);
		if (text) return text;
	}
	return undefined;
}

function getRecentConversation(ctx: ExtensionContext): string[] {
	return ctx.sessionManager
		.getBranch()
		.slice(-12)
		.flatMap((entry) => {
			if (entry.type !== "message") return [];
			const userText = extractUserText(entry.message);
			if (userText) return [`User: ${userText}`];
			const assistantText = extractAssistantText(entry.message);
			if (assistantText) return [`Assistant: ${assistantText}`];
			const toolActivity = extractToolActivity(entry.message);
			return toolActivity ? [toolActivity] : [];
		});
}

function restoreLastResponse(ctx: ExtensionContext): string | undefined {
	const branch = ctx.sessionManager.getBranch();
	for (let index = branch.length - 1; index >= 0; index -= 1) {
		const entry = branch[index];
		if (entry.type !== "message") continue;
		const assistantText = extractAssistantText(entry.message);
		if (assistantText) return assistantText;
	}
	return undefined;
}

function readConfig(): TopbarConfig {
	const raw = JSON.parse(readFileSync(join(extensionDir, "config.json"), "utf8")) as {
		summary?: Parameters<typeof getSummaryConfig>[0];
		topbarMinWidth?: number;
	};
	return {
		summary: getSummaryConfig(raw.summary),
		topbarMinWidth: typeof raw.topbarMinWidth === "number" ? raw.topbarMinWidth : DEFAULT_TOPBAR_MIN_WIDTH,
	};
}

export default function (pi: ExtensionAPI): void {
	const config = readConfig();
	const publish = (): void => requestRender?.();

	const clearSummaryWork = (): void => {
		if (summaryTimer) clearTimeout(summaryTimer);
		summaryTimer = undefined;
		focusController?.abort();
		focusController = undefined;
		summaryController?.abort();
		summaryController = undefined;
		summaryDirty = false;
		goalGeneration += 1;
		summaryGeneration += 1;
	};

	const getSummaryModel = (ctx: ExtensionContext) => {
		const separator = config.summary.model.indexOf("/");
		if (separator <= 0 || separator === config.summary.model.length - 1) return undefined;
		return ctx.modelRegistry.find(
			config.summary.model.slice(0, separator),
			config.summary.model.slice(separator + 1),
		);
	};

	const getSummarySnapshot = (ctx: ExtensionContext) => ({
		request: goalSource ?? goal ?? "Request",
		focus: goal ?? "Request",
		lastResponse,
		recentActivity: getRecentConversation(ctx),
	});

	const updateGoal = async (
		ctx: ExtensionContext,
		{ request, fallback }: { request: string; fallback?: string },
	): Promise<void> => {
		const model = getSummaryModel(ctx);
		if (!model) return;

		focusController?.abort();
		const controller = new AbortController();
		const generation = ++goalGeneration;
		focusController = controller;
		try {
			const response = await ctx.modelRegistry.complete(
				model,
				{
					systemPrompt: "Name the user's coding goal in a few words.",
					messages: [
						{
							role: "user",
							content: buildFocusPrompt({
								request,
								recentConversation: getRecentConversation(ctx),
							}),
							timestamp: Date.now(),
						},
					],
				} satisfies Context,
				{ maxTokens: config.summary.maxTokens, signal: controller.signal },
			);
			const next = extractAssistantText(response)?.replace(/\s+/g, " ");
			if (next && generation === goalGeneration && goalSource === request) {
				goal = next;
				publish();
			}
		} catch {
			if (generation === goalGeneration) {
				goal = fallback ?? "…";
				publish();
			}
		} finally {
			if (focusController === controller) focusController = undefined;
			if (summaryDirty) scheduleSummary(ctx);
		}
	};

	const updateSummary = async (ctx: ExtensionContext): Promise<void> => {
		if (!summaryDirty || !config.summary.enabled || !goal || summaryController) return;
		const model = getSummaryModel(ctx);
		if (!model) return;

		summaryDirty = false;
		const goalAtStart = goal;
		const generation = ++summaryGeneration;
		const controller = new AbortController();
		summaryController = controller;
		try {
			const response = await ctx.modelRegistry.complete(
				model,
				{
					systemPrompt: "Summarize coding progress in a few words.",
					messages: [
						{
							role: "user",
							content: buildSummaryPrompt(getSummarySnapshot(ctx)),
							timestamp: Date.now(),
						},
					],
				} satisfies Context,
				{ maxTokens: config.summary.maxTokens, signal: controller.signal },
			);
			const summary = extractAssistantText(response)?.replace(/\s+/g, " ");
			if (summary && generation === summaryGeneration && goal === goalAtStart) {
				currentState = summary;
				lastSummaryAt = Date.now();
				publish();
			}
		} catch {
			if (generation === summaryGeneration) {
				currentState = "Ready";
				publish();
			}
		} finally {
			if (summaryController === controller) summaryController = undefined;
			if (summaryDirty) scheduleSummary(ctx);
		}
	};

	const scheduleSummary = (ctx: ExtensionContext): void => {
		if (!config.summary.enabled || !goal || summaryTimer || summaryController) return;
		const delay = getSummaryDelay({
			lastSummaryAt,
			now: Date.now(),
			minIntervalMs: config.summary.minIntervalMs,
		});
		summaryTimer = setTimeout(() => {
			summaryTimer = undefined;
			void updateSummary(ctx);
		}, delay);
	};

	const markSummaryDirty = (ctx: ExtensionContext): void => {
		summaryDirty = true;
		scheduleSummary(ctx);
	};

	pi.on("session_start", (_event, ctx) => {
		if (ctx.mode !== "tui") return;
		finishOverlay?.();
		finishOverlay = undefined;
		clearSummaryWork();
		goalSource = restoreFocus(ctx);
		goal = goalSource ? "…" : undefined;
		lastResponse = restoreLastResponse(ctx);
		currentState = goalSource ? "Ready" : undefined;
		pendingResponse = undefined;
		lastSummaryAt = 0;

		void ctx.ui.custom<void>(
			(tui, theme, _keybindings, done) => {
				requestRender = () => tui.requestRender();
				finishOverlay = () => done(undefined);
				let background: RgbColor | undefined;
				void tui
					.queryTerminalColors({ timeoutMs: 100 })
					.then(({ background: terminalBackground }) => {
						if (!terminalBackground) return;
						background = darkenRgb(terminalBackground, 0.1);
						requestRender?.();
					})
					.catch(() => {});
				return new TopbarView(
					theme,
					() => ({ sessionName: pi.getSessionName(), goal, now: currentState }),
					() => background,
				);
			},
			{
				overlay: true,
				overlayOptions: () => ({
					anchor: "top-center",
					width: "100%",
					maxHeight: 6,
					nonCapturing: true,
					visible: (termWidth) => termWidth >= config.topbarMinWidth,
				}),
			},
		).finally(() => {
			requestRender = undefined;
			finishOverlay = undefined;
		});
		publish();
		if (goalSource) {
			summaryDirty = true;
			void updateGoal(ctx, { request: goalSource, fallback: undefined });
		}
	});

	pi.on("message_end", (event, ctx) => {
		const userText = extractUserText(event.message);
		if (userText) {
			const previousGoal = goal === "…" ? undefined : goal;
			goalSource = userText;
			goal = previousGoal ?? "…";
			currentState = "Working…";
			focusController?.abort();
			goalGeneration += 1;
			summaryController?.abort();
			summaryGeneration += 1;
			if (summaryTimer) clearTimeout(summaryTimer);
			summaryTimer = undefined;
			summaryDirty = false;
			publish();
			void updateGoal(ctx, { request: userText, fallback: previousGoal });
			return;
		}

		const text = extractAssistantText(event.message);
		if (text) pendingResponse = text;
		if (ctx.isIdle()) markSummaryDirty(ctx);
	});

	pi.on("turn_end", (_event, ctx) => {
		if (shouldRefreshSummary("turn_end")) markSummaryDirty(ctx);
	});

	pi.on("agent_settled", (_event, ctx) => {
		if (!ctx.isIdle()) return;
		lastResponse = pendingResponse ?? restoreLastResponse(ctx);
		pendingResponse = undefined;
		currentState = "Ready";
		markSummaryDirty(ctx);
		publish();
	});

	pi.on("session_info_changed", () => {
		publish();
	});

	pi.on("session_shutdown", () => {
		clearSummaryWork();
		finishOverlay?.();
		finishOverlay = undefined;
		requestRender = undefined;
		goal = undefined;
		goalSource = undefined;
		currentState = undefined;
		pendingResponse = undefined;
	});
}
