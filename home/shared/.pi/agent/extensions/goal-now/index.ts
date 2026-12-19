import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import type { Context } from "@earendil-works/pi-ai";
import { createAtelierPanelPublisher } from "../lib/atelier-panel";
import { extractAssistantText } from "./lib/messages";
import { buildPanel, PANEL_ID, PANEL_SOURCE } from "./lib/panel";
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
	};
	return { summary: getSummaryConfig(raw.summary) };
}

export default function (pi: ExtensionAPI): void {
	const config = readConfig();
	const publisher = createAtelierPanelPublisher(pi, {
		id: PANEL_ID,
		source: PANEL_SOURCE,
		panel: () => buildPanel({ sessionName: pi.getSessionName(), goal, now: currentState }),
	});
	const publish = (): void => publisher.publish();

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
		clearSummaryWork();
		goalSource = restoreFocus(ctx);
		goal = goalSource ? "…" : undefined;
		lastResponse = restoreLastResponse(ctx);
		currentState = goalSource ? "Ready" : undefined;
		pendingResponse = undefined;
		lastSummaryAt = 0;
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
		publisher.close();
		goal = undefined;
		goalSource = undefined;
		currentState = undefined;
		pendingResponse = undefined;
	});
}
