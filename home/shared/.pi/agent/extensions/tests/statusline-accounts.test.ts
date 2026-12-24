import { expect, test } from "vite-plus/test";
import { parseAccountStatus, providerLabel, usesDefaultLogin } from "../lib/statusline-accounts.ts";

function selection(account: string | null, sessionId = "current") {
	return {
		type: "custom" as const,
		customType: "pi-accounts-selection",
		id: "entry",
		parentId: null,
		timestamp: "2026-12-24T12:00:00Z",
		data: { version: 1, sessionId, providers: { "openai-codex": account } },
	};
}

test("follows a switch to the built-in Codex login and back in the current session", () => {
	const entries = [selection("ImFusion"), selection(null), selection("Work", "other")];
	expect(usesDefaultLogin(entries, "current", "openai-codex")).toBe(true);
	expect(usesDefaultLogin([...entries, selection("Personal")], "current", "openai-codex")).toBe(false);
});

test("a missing or invalid selection does not imply the default login", () => {
	expect(usesDefaultLogin([], "current", "openai-codex")).toBe(false);
	expect(usesDefaultLogin([selection(null, "other")], "current", "openai-codex")).toBe(false);
	const invalid = { ...selection(null), data: { sessionId: "current", version: 1, providers: { openai: null } } };
	expect(usesDefaultLogin([selection(null), invalid], "current", "openai-codex")).toBe(false);
});

test("keeps the account name and case reported by pi-accounts", () => {
	expect(parseAccountStatus("account:ImFusion")).toEqual({ label: "ImFusion", authError: false });
	expect(parseAccountStatus("account:PI_ACCOUNT")).toEqual({ label: "PI_ACCOUNT", authError: false });
});

test("distinguishes a failed login from an active account", () => {
	expect(parseAccountStatus("account:Work auth error")).toEqual({ label: "Work", authError: true });
});

test("an empty or unrecognized status carries no account name", () => {
	expect(parseAccountStatus("")).toBeUndefined();
	expect(parseAccountStatus("account:Work\nextra")).toBeUndefined();
});

test("names known providers and keeps unknown provider ids", () => {
	expect(providerLabel("openrouter")).toBe("OpenRouter");
	expect(providerLabel("openai-codex")).toBe("OpenAI Codex");
	expect(providerLabel("custom-provider")).toBe("custom-provider");
});
