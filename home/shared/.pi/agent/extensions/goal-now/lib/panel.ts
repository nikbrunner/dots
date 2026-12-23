export interface TopbarState {
	sessionName?: string;
	goal?: string;
	now?: string;
}

export interface TopbarRow {
	label: string;
	text: string;
	role: "warning" | "accent" | "success";
}

const LABEL_WIDTH = 6;
const MAX_FIELD_CHARS = 160;

const clean = (value?: string): string => (value ?? "").replace(/\s+/g, " ").trim().slice(0, MAX_FIELD_CHARS);

export function padTopbarLabel(label: string): string {
	return label.padEnd(LABEL_WIDTH);
}

export function buildTopbar({ sessionName, goal, now }: TopbarState): TopbarRow[] {
	const rows: TopbarRow[] = [];
	const name = clean(sessionName);
	if (name) rows.push({ label: "", text: name, role: "warning" });
	const focus = clean(goal);
	if (focus) rows.push({ label: "Focus:", text: focus, role: "accent" });
	const state = clean(now);
	if (state) rows.push({ label: "Now:", text: state, role: "success" });
	return rows;
}
