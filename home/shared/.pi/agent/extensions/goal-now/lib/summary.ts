export interface SummaryConfig {
	enabled: boolean;
	model: string;
	minIntervalMs: number;
	maxTokens: number;
}

export interface SummaryConfigInput {
	enabled?: boolean;
	model?: string;
	minIntervalMs?: number;
	maxTokens?: number;
}

interface FocusPromptInput {
	request: string;
	recentConversation: string[];
}

interface SummaryPromptInput {
	request: string;
	focus: string;
	lastResponse?: string;
	recentActivity: string[];
}

interface SummaryDelayInput {
	lastSummaryAt: number;
	now: number;
	minIntervalMs: number;
}

export function getSummaryConfig(input: SummaryConfigInput | undefined): SummaryConfig {
	return {
		enabled: input?.enabled ?? false,
		model: input?.model ?? "",
		minIntervalMs: input?.minIntervalMs ?? 60_000,
		maxTokens: input?.maxTokens ?? 40,
	};
}

function isRecord(value: unknown): value is Record<string, unknown> {
	return typeof value === "object" && value !== null;
}

export function extractUserText(message: unknown): string | undefined {
	if (!isRecord(message) || message.role !== "user") return undefined;

	if (typeof message.content === "string") {
		const text = message.content.trim();
		return text || undefined;
	}

	if (!Array.isArray(message.content)) return undefined;
	const text = message.content
		.filter(
			(item): item is Record<string, unknown> =>
				isRecord(item) && item.type === "text" && typeof item.text === "string",
		)
		.map((item) => item.text as string)
		.join("\n")
		.trim();

	return text || undefined;
}

export function extractToolActivity(message: unknown): string | undefined {
	if (!isRecord(message) || message.role !== "toolResult" || typeof message.toolName !== "string") return undefined;
	return message.isError === true ? `tool: ${message.toolName} (error)` : `tool: ${message.toolName}`;
}

export function buildFocusPrompt({ request, recentConversation }: FocusPromptInput): string {
	const conversation = recentConversation.length > 0 ? recentConversation.join("\n") : "(none)";
	return [
		"Name the user's coding goal in 2 to 6 words.",
		"Not a request, status, or explanation.",
		`Latest request: ${request}`,
		`Recent conversation:\n${conversation}`,
	].join("\n\n");
}

export function shouldRefreshSummary(eventType: string): boolean {
	return eventType === "turn_end" || eventType === "agent_settled";
}

export function getSummaryDelay({ lastSummaryAt, now, minIntervalMs }: SummaryDelayInput): number {
	if (lastSummaryAt === 0) return 0;
	return Math.max(0, minIntervalMs - (now - lastSummaryAt));
}

export function buildSummaryPrompt({ request, focus, lastResponse, recentActivity }: SummaryPromptInput): string {
	const activity = recentActivity.length > 0 ? recentActivity.join("\n") : "(none)";
	return [
		"One line of 8 words or fewer: where the work stands or what comes next.",
		"Do not restate the goal. No label, no quotes.",
		`Goal: ${focus}`,
		`Latest request: ${request}`,
		`Last response: ${lastResponse ?? "(none)"}`,
		`Recent activity:\n${activity}`,
	].join("\n\n");
}
