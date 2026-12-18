import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { PROMPT_REACTION_INSTRUCTION } from "./lib/prompt-reaction";

export default function promptReactionExtension(pi: ExtensionAPI): void {
	pi.on("before_agent_start", (event) => {
		event.systemPromptOptions.sections["prompt-reaction"] = PROMPT_REACTION_INSTRUCTION;
	});
}
