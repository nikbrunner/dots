import type { SessionEntry } from "@earendil-works/pi-coding-agent";

// pi-accounts clears its footer status for the built-in login and records the choice as null.
export function usesDefaultLogin(entries: readonly SessionEntry[], sessionId: string, provider: string): boolean {
	for (let i = entries.length - 1; i >= 0; i--) {
		const entry = entries[i];
		if (entry.type !== "custom" || entry.customType !== "pi-accounts-selection") continue;
		const data = entry.data;
		if (!data || typeof data !== "object" || !("sessionId" in data) || data.sessionId !== sessionId) continue;
		if (!("version" in data) || data.version !== 1 || !("providers" in data)) return false;
		const { providers } = data;
		return (
			providers !== null &&
			typeof providers === "object" &&
			provider in providers &&
			(providers as Record<string, unknown>)[provider] === null
		);
	}
	return false;
}

export function parseAccountStatus(status: string): { label: string; authError: boolean } | undefined {
	const match = /^account:([A-Za-z0-9._-]+)( auth error)?$/.exec(status);
	return match ? { label: match[1], authError: Boolean(match[2]) } : undefined;
}

const PROVIDER_LABELS: Record<string, string> = {
	openai: "OpenAI",
	"openai-codex": "OpenAI Codex",
	anthropic: "Anthropic",
	openrouter: "OpenRouter",
	"github-copilot": "GitHub Copilot",
	"kimi-coding": "Kimi For Coding",
	xai: "xAI",
};

export function providerLabel(provider: string): string {
	return PROVIDER_LABELS[provider] ?? provider;
}
