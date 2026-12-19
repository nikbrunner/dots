export const PANEL_CHANNEL = "pi-atelier:sidebar-panels";
export const PANEL_ID = "skills:called";
export const PANEL_SOURCE = "skills";
export const PANEL_PROTOCOL_VERSION = 1;
const PANEL_MAX_TITLE_CHARS = 48;
const PANEL_MAX_ROWS = 24;
const PANEL_MAX_ROW_CHARS = 160;

export interface SkillCall {
	name: string;
	kind: "read" | "command" | "injected";
}

export interface SkillFile {
	name: string;
	path: string;
}

export interface SkillBody {
	name: string;
	body: string;
}

const MIN_INJECTED_BODY_CHARS = 32;

const SKILL_BLOCK = /<skill\s+name="([^"]+)"/g;

function isRecord(value: unknown): value is Record<string, unknown> {
	return typeof value === "object" && value !== null;
}

export function pathFromArgs(args: unknown): string | undefined {
	if (!isRecord(args)) return undefined;
	const path = args.path ?? args.file_path;
	return typeof path === "string" ? path : undefined;
}

/** Name a skill from a path to its `SKILL.md`, using the parent directory. */
export function skillNameFromPath(path: string): string | undefined {
	const normalized = path.replace(/\\/g, "/").replace(/\/+$/, "");
	if (!normalized.endsWith("/SKILL.md")) return undefined;
	const parent = normalized.slice(0, -"/SKILL.md".length);
	const name = parent.slice(parent.lastIndexOf("/") + 1);
	return name || undefined;
}

export function skillsFromText(text: string): string[] {
	const names: string[] = [];
	for (const match of text.matchAll(SKILL_BLOCK)) {
		if (match[1]) names.push(match[1]);
	}
	return names;
}

/** Skill commands exposed by Pi, with the path to each skill's `SKILL.md`. */
export function skillsFromCommands(commands: readonly unknown[]): SkillFile[] {
	const files: SkillFile[] = [];
	for (const command of commands) {
		if (!isRecord(command) || command.source !== "skill" || typeof command.name !== "string") continue;
		if (!command.name.startsWith("skill:")) continue;
		const sourceInfo = command.sourceInfo;
		if (!isRecord(sourceInfo) || typeof sourceInfo.path !== "string") continue;
		files.push({ name: command.name.slice("skill:".length), path: sourceInfo.path });
	}
	return files;
}

export function bodyFromMarkdown(markdown: string): string {
	const normalized = markdown.replace(/\r\n/g, "\n").replace(/\n+$/, "");
	if (normalized.startsWith("---\n")) {
		const end = normalized.indexOf("\n---", 4);
		if (end >= 0) {
			const after = normalized.indexOf("\n", end + 4);
			return (after >= 0 ? normalized.slice(after + 1) : "").trim();
		}
	}
	return normalized.trim();
}

/** Names of skills whose exact body appears in the given prompt text. */
export function matchInjectedSkills(promptText: string, skills: readonly SkillBody[]): string[] {
	const text = promptText.replace(/\r\n/g, "\n");
	return skills
		.filter((skill) => skill.body.length >= MIN_INJECTED_BODY_CHARS && text.includes(skill.body))
		.map((skill) => skill.name);
}

/** Text of a request's system messages, including prompt sections. */
export function systemTextFromMessages(messages: readonly unknown[]): string {
	const parts: string[] = [];
	for (const message of messages) {
		if (!isRecord(message) || message.role !== "system") continue;
		parts.push(textFromContent(message.content));
		const sections = message.sections;
		if (isRecord(sections)) {
			for (const value of Object.values(sections)) {
				if (typeof value === "string") parts.push(value);
			}
		}
	}
	return parts.join("\n");
}

export function textFromContent(content: unknown): string {
	if (typeof content === "string") return content;
	if (!Array.isArray(content)) return "";
	return content
		.filter((block): block is { type: string; text: string } => isRecord(block) && block.type === "text" && typeof block.text === "string")
		.map((block) => block.text)
		.join("\n");
}

function toolArgs(raw: unknown): Record<string, unknown> | undefined {
	if (isRecord(raw)) return raw;
	if (typeof raw !== "string") return undefined;
	try {
		const parsed: unknown = JSON.parse(raw);
		return isRecord(parsed) ? parsed : undefined;
	} catch {
		return undefined;
	}
}

/** Rebuild the skill calls recorded in a session branch, in order. */
export function collectSkillsFromBranch(branch: readonly unknown[]): SkillCall[] {
	const calls: SkillCall[] = [];
	for (const entry of branch) {
		if (!isRecord(entry) || entry.type !== "message" || !isRecord(entry.message)) continue;
		const message = entry.message;
		if (message.role === "user") {
			for (const name of skillsFromText(textFromContent(message.content))) {
				calls.push({ name, kind: "command" });
			}
			continue;
		}
		if (message.role !== "assistant" || !Array.isArray(message.content)) continue;
		for (const block of message.content) {
			if (!isRecord(block) || block.type !== "toolCall" || block.name !== "read") continue;
			const path = pathFromArgs(toolArgs(block.arguments));
			const name = path ? skillNameFromPath(path) : undefined;
			if (name) calls.push({ name, kind: "read" });
		}
	}
	return calls;
}

const fit = (text: string, max: number): string => text.slice(0, max);

export interface SkillsPanel {
	id: string;
	title: string;
	rows: { text: string; role: string }[];
}

export function buildSkillsPanel(calls: readonly SkillCall[]): SkillsPanel {
	const total = calls.length;
	const title = fit(`Skills · ${total}`, PANEL_MAX_TITLE_CHARS);
	const start = Math.max(0, total - PANEL_MAX_ROWS);
	const rows = calls.slice(start).map((call, offset) => ({
		text: fit(`${start + offset + 1}. ${call.name}`, PANEL_MAX_ROW_CHARS),
		role: start + offset === total - 1 ? "accent" : "primary",
	}));
	return { id: PANEL_ID, title, rows };
}
