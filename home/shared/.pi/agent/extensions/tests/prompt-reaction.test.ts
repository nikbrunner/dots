import { test } from "vite-plus/test";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import enforce from "../enforce.ts";
import promptReaction from "../prompt-reaction.ts";

type Handler = (event: object, ctx: object) => unknown;

const start = async (extension: (pi: ExtensionAPI) => void) => {
	const handlers: Record<string, Handler> = {};
	extension({ on: (name: string, h: Handler) => (handlers[name] = h) } as unknown as ExtensionAPI);
	const sections: Record<string, string> = {};
	const returned = await handlers.before_agent_start({ systemPrompt: "Base", systemPromptOptions: { sections } }, {});
	if (returned !== undefined) {
		throw new Error("Expected a prompt section, since a returned systemPrompt drops every other section");
	}
	return sections;
};

test("adds the date and the skills reminder as a prompt section", async () => {
	const result = (await start(enforce))["skills-reminder"];
	if (!/^Current date\/time: .+\n\n.+/.test(result)) {
		throw new Error("Expected the date followed by the reminder");
	}
});

test("adds the opening reaction rules as a prompt section", async () => {
	const result = (await start(promptReaction))["prompt-reaction"];

	if (!result.includes("Before any tool call")) {
		throw new Error("Expected reactions to precede tool calls");
	}
	if (!result.includes("Continue the task immediately")) {
		throw new Error("Expected work to continue without a confirmation gate");
	}
	if (!result.includes("material mistake, risk, or unclear assumption")) {
		throw new Error("Expected the reaction to allow warranted pushback");
	}
});
