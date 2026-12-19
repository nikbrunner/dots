import { test } from "vite-plus/test";
import {
	bodyFromMarkdown,
	buildSkillsPanel,
	collectSkillsFromBranch,
	matchInjectedSkills,
	PANEL_ID,
	skillNameFromPath,
	skillsFromCommands,
	skillsFromText,
	systemTextFromMessages,
	type SkillCall,
} from "../skills-panel/lib/skills.ts";

test("names a skill from its SKILL.md path", () => {
	if (skillNameFromPath("/repo/.agents/skills/repo-agent-tooling/SKILL.md") !== "repo-agent-tooling") {
		throw new Error("Did not name the skill from its path");
	}
	if (skillNameFromPath("C:\\skills\\bkt\\SKILL.md") !== "bkt") {
		throw new Error("Did not handle Windows separators");
	}
	if (skillNameFromPath("/repo/AGENTS.md") !== undefined) {
		throw new Error("Non-skill paths should be ignored");
	}
	if (skillNameFromPath("SKILL.md") !== undefined) {
		throw new Error("A bare SKILL.md has no skill name");
	}
});

test("finds expanded skill blocks in prompt text", () => {
	const text = 'pre <skill name="bkt" location="/x/SKILL.md">\nbody\n</skill> and <skill name="nbr-voice">v</skill>';
	if (JSON.stringify(skillsFromText(text)) !== JSON.stringify(["bkt", "nbr-voice"])) {
		throw new Error(`Unexpected skills: ${JSON.stringify(skillsFromText(text))}`);
	}
});

test("rebuilds skill calls from the session branch in order", () => {
	const branch = [
		{ type: "message", message: { role: "user", content: "plain prompt" } },
		{ type: "message", message: { role: "user", content: '<skill name="bkt">x</skill>' } },
		{
			type: "message",
			message: {
				role: "assistant",
				content: [
					{ type: "text", text: "reading" },
					{ type: "toolCall", name: "read", arguments: { path: "/skills/repo-agent-tooling/SKILL.md" } },
					{ type: "toolCall", name: "read", arguments: '{"path":"/skills/tdd/SKILL.md"}' },
					{ type: "toolCall", name: "bash", arguments: { command: "cat /skills/other/SKILL.md" } },
				],
			},
		},
	] as unknown[];

	const calls = collectSkillsFromBranch(branch);
	const expected = [
		{ name: "bkt", kind: "command" },
		{ name: "repo-agent-tooling", kind: "read" },
		{ name: "tdd", kind: "read" },
	];
	if (JSON.stringify(calls) !== JSON.stringify(expected)) {
		throw new Error(`Unexpected calls: ${JSON.stringify(calls)}`);
	}
});

test("builds a numbered panel that keeps the latest calls", () => {
	const calls: SkillCall[] = [
		{ name: "first", kind: "read" },
		{ name: "second", kind: "command" },
	];
	const panel = buildSkillsPanel(calls);
	if (panel.id !== PANEL_ID) throw new Error(`Unexpected panel id: ${panel.id}`);
	if (panel.title !== "Skills · 2") throw new Error(`Unexpected title: ${panel.title}`);
	if (panel.rows[0].text !== "1. first" || panel.rows[1].text !== "2. second") {
		throw new Error(`Unexpected rows: ${JSON.stringify(panel.rows)}`);
	}
	if (panel.rows[1].role !== "accent" || panel.rows[0].role !== "primary") {
		throw new Error("Expected only the newest row to be accented");
	}

	const many: SkillCall[] = Array.from({ length: 30 }, (_, index) => ({ name: `skill-${index + 1}`, kind: "read" }));
	const limited = buildSkillsPanel(many);
	if (limited.title !== "Skills · 30") throw new Error(`Unexpected long title: ${limited.title}`);
	if (limited.rows.length !== 24) throw new Error(`Expected 24 rows, got ${limited.rows.length}`);
	if (limited.rows[0].text !== "7. skill-7" || limited.rows[23].text !== "30. skill-30") {
		throw new Error(`Unexpected window: ${limited.rows[0].text} .. ${limited.rows[23].text}`);
	}
});

test("lists skill commands with their SKILL.md paths", () => {
	const commands = [
		{ name: "review", source: "extension", sourceInfo: { path: "/ext/review.ts" } },
		{ name: "skill:bkt", source: "skill", sourceInfo: { path: "/skills/bkt/SKILL.md" } },
		{ name: "skill:nbr-voice", source: "skill", sourceInfo: { path: "/skills/nbr-voice/SKILL.md" } },
	];
	const files = skillsFromCommands(commands);
	const expected = [
		{ name: "bkt", path: "/skills/bkt/SKILL.md" },
		{ name: "nbr-voice", path: "/skills/nbr-voice/SKILL.md" },
	];
	if (JSON.stringify(files) !== JSON.stringify(expected)) {
		throw new Error(`Unexpected skill files: ${JSON.stringify(files)}`);
	}
});

test("strips frontmatter and matches injected skill bodies", () => {
	const body = bodyFromMarkdown("---\nname: nbr-voice\n---\n\n# Voice\n\nClear and warm replies every time.");
	if (!body.startsWith("# Voice")) throw new Error(`Unexpected body: ${body}`);

	const skills = [
		{ name: "nbr-voice", body },
		{ name: "tiny", body: "short" },
	];
	const matches = matchInjectedSkills("talk, then\n# Voice\n\nClear and warm replies every time.\n", skills);
	if (JSON.stringify(matches) !== JSON.stringify(["nbr-voice"])) {
		throw new Error(`Unexpected matches: ${JSON.stringify(matches)}`);
	}
});

test("collects system message content and sections", () => {
	const text = systemTextFromMessages([
		{ role: "user", content: "skip me" },
		{ role: "system", content: "base", sections: { voice: "section text", gone: null } },
	]);
	if (!text.includes("base") || !text.includes("section text") || text.includes("skip me")) {
		throw new Error(`Unexpected system text: ${text}`);
	}
});
