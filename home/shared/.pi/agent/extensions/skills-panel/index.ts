import { readFileSync } from "node:fs";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { createAtelierPanelPublisher } from "../lib/atelier-panel";
import {
	bodyFromMarkdown,
	buildSkillsPanel,
	collectSkillsFromBranch,
	matchInjectedSkills,
	PANEL_ID,
	PANEL_SOURCE,
	pathFromArgs,
	skillNameFromPath,
	skillsFromCommands,
	skillsFromText,
	systemTextFromMessages,
	textFromContent,
	type SkillBody,
	type SkillCall,
} from "./lib/skills";

export default function (pi: ExtensionAPI): void {
	let calls: SkillCall[] = [];
	let knownSkills: SkillBody[] = [];
	const injectedSeen = new Set<string>();
	const publisher = createAtelierPanelPublisher(pi, {
		id: PANEL_ID,
		source: PANEL_SOURCE,
		panel: () => buildSkillsPanel(calls),
	});
	const emitRegister = (): void => publisher.publish();

	const loadKnownSkills = (): void => {
		knownSkills = [];
		for (const file of skillsFromCommands(pi.getCommands())) {
			try {
				const body = bodyFromMarkdown(readFileSync(file.path, "utf8"));
				if (body) knownSkills.push({ name: file.name, body });
			} catch {
				// unreadable skill files stay out of injection matching
			}
		}
	};

	const addSkills = (next: readonly SkillCall[]): void => {
		if (next.length === 0) return;
		calls.push(...next);
		emitRegister();
	};

	pi.on("session_start", (_event, ctx) => {
		if (ctx.mode !== "tui") return;
		injectedSeen.clear();
		loadKnownSkills();
		calls = collectSkillsFromBranch(ctx.sessionManager.getBranch());
		emitRegister();
	});

	pi.on("resources_discover", () => {
		loadKnownSkills();
	});

	pi.on("context_with_system", (event) => {
		const text = systemTextFromMessages(event.messages);
		const injected = matchInjectedSkills(text, knownSkills)
			.filter((name) => !injectedSeen.has(name))
			.map((name) => ({ name, kind: "injected" as const }));
		if (injected.length === 0) return;
		for (const call of injected) injectedSeen.add(call.name);
		addSkills(injected);
	});

	pi.on("message_end", (event) => {
		const message = event.message;
		if (message.role !== "user") return;
		const text = textFromContent(message.content);
		addSkills(skillsFromText(text).map((name) => ({ name, kind: "command" as const })));
	});

	pi.on("tool_execution_start", (event) => {
		if (event.toolName !== "read") return;
		const path = pathFromArgs(event.args);
		const name = path ? skillNameFromPath(path) : undefined;
		if (name) addSkills([{ name, kind: "read" }]);
	});

	pi.on("session_shutdown", () => {
		publisher.close();
		calls = [];
		knownSkills = [];
		injectedSeen.clear();
	});
}
