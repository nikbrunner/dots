export const PANEL_CHANNEL = "pi-atelier:sidebar-panels";
export const PANEL_ID = "goal:now";
export const PANEL_SOURCE = "goal";
export const PANEL_PROTOCOL_VERSION = 1;
const PANEL_MAX_TITLE_CHARS = 48;
const PANEL_MAX_ROW_CHARS = 160;
const VALUE_WIDTH = 37;
const MAX_LINES_PER_FIELD = 2;

export interface TopbarState {
	sessionName?: string;
	goal?: string;
	now?: string;
}

export interface SidebarPanel {
	id: string;
	title: string;
	rows: { text: string; role: string }[];
}

const fit = (text: string, max: number): string => text.trim().slice(0, max);
const clip = (text: string, max: number): string => text.slice(0, max);

function wrapWords(text: string, width: number): string[] {
	const lines: string[] = [];
	let current = "";
	for (const word of text.split(/\s+/).filter(Boolean)) {
		if (!current) current = word;
		else if (current.length + 1 + word.length <= width) current += ` ${word}`;
		else {
			lines.push(current);
			current = word;
		}
	}
	if (current) lines.push(current);
	return lines;
}

function fieldRows(value: string, role: string): { text: string; role: string }[] {
	const lines = wrapWords(fit(value, PANEL_MAX_ROW_CHARS) || "–", VALUE_WIDTH);
	if (lines.length > MAX_LINES_PER_FIELD) {
		lines.length = MAX_LINES_PER_FIELD;
		const last = lines[MAX_LINES_PER_FIELD - 1].slice(0, VALUE_WIDTH - 1);
		lines[MAX_LINES_PER_FIELD - 1] = `${last}…`;
	}
	return lines.map((line) => ({ text: clip(line, PANEL_MAX_ROW_CHARS), role }));
}

export function buildPanel({ sessionName, goal, now }: TopbarState): SidebarPanel {
	const title = fit(sessionName ?? "", PANEL_MAX_TITLE_CHARS) || "Goal";
	return {
		id: PANEL_ID,
		title,
		rows: [...fieldRows(goal ?? "", "accent"), ...fieldRows(now ?? "", "success")],
	};
}
