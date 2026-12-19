import { test } from "vite-plus/test";
import {
	buildFocusPrompt,
	buildSummaryPrompt,
	extractUserText,
	getSummaryConfig,
	getSummaryDelay,
	shouldRefreshSummary,
} from "../goal-now/lib/summary.ts";

test("reads summary settings and falls back to defaults", () => {
	const config = getSummaryConfig({
		enabled: true,
		model: "openai-codex/gpt-5.6-luna",
		minIntervalMs: 10000,
		maxTokens: 40,
	});
	if (!config.enabled || config.model !== "openai-codex/gpt-5.6-luna" || config.minIntervalMs !== 10000) {
		throw new Error(`Unexpected summary config: ${JSON.stringify(config)}`);
	}
	const defaults = getSummaryConfig(undefined);
	if (defaults.enabled || defaults.model !== "" || defaults.maxTokens !== 40) {
		throw new Error(`Unexpected default summary config: ${JSON.stringify(defaults)}`);
	}
});

test("extracts the latest user goal from string and text-block messages", () => {
	if (extractUserText({ role: "user", content: "  Fix the overlay  " }) !== "Fix the overlay") {
		throw new Error("Did not extract a string user message");
	}

	const message = {
		role: "user",
		content: [
			{ type: "text", text: "Add the stable goal line" },
			{ type: "image", data: "ignored", mimeType: "image/png" },
		],
	};
	if (extractUserText(message) !== "Add the stable goal line") {
		throw new Error("Did not extract text blocks from a user message");
	}
});

test("asks for a short inferred goal instead of verbatim text", () => {
	const prompt = buildFocusPrompt({
		request: "Please clean up the topbar and make the reminder useful across sessions.",
		recentConversation: ["User: We are improving the Pi topbar.", "Assistant: The current bar shows the last response."],
	});

	if (!prompt.includes("2 to 6 words")) {
		throw new Error("Prompt does not limit the goal length");
	}
	if (prompt.includes("verbatim")) {
		throw new Error("Prompt allows verbatim goal text");
	}
	if (!prompt.includes("clean up the topbar")) {
		throw new Error("Prompt does not include the latest request");
	}
});

test("throttles summary generation after the first update", () => {
	if (getSummaryDelay({ lastSummaryAt: 0, now: 10_000, minIntervalMs: 60_000 }) !== 0) {
		throw new Error("The first summary should run immediately");
	}
	if (getSummaryDelay({ lastSummaryAt: 40_000, now: 50_000, minIntervalMs: 60_000 }) !== 50_000) {
		throw new Error("The next summary should wait for the remaining interval");
	}
	if (getSummaryDelay({ lastSummaryAt: 40_000, now: 110_000, minIntervalMs: 60_000 }) !== 0) {
		throw new Error("An elapsed interval should run immediately");
	}
});

test("refreshes on turns but not individual tool calls", () => {
	if (!shouldRefreshSummary("turn_end") || !shouldRefreshSummary("agent_settled")) {
		throw new Error("Expected turn boundaries to refresh summaries");
	}
	if (shouldRefreshSummary("tool_execution_end")) {
		throw new Error("Tool calls should not refresh summaries directly");
	}
});

test("asks for a short progress line without restating the goal", () => {
	const prompt = buildSummaryPrompt({
		request: "Please rework the topbar summary.",
		focus: "Rework the topbar summary",
		lastResponse: "The implementation is ready for testing.",
		recentActivity: ["tool: read config.json", "tool: deno test"],
	});

	if (!prompt.includes("8 words or fewer")) {
		throw new Error("Prompt does not limit the summary length");
	}
	if (!prompt.includes("Do not restate the goal")) {
		throw new Error("Prompt does not protect the stable goal");
	}
	if (!prompt.includes("Rework the topbar summary")) {
		throw new Error("Prompt does not include the goal");
	}
	if (!prompt.includes("The implementation is ready for testing.")) {
		throw new Error("Prompt does not include the last response");
	}
});
