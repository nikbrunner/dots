import { test } from "vite-plus/test";
import { buildTopbar, padTopbarLabel } from "../goal-now/lib/panel.ts";

test("builds session, goal and now rows in topbar order", () => {
	const rows = buildTopbar({ sessionName: "Pi dashboard alternatives", goal: "Swap ZenTUI", now: "Testing Atelier" });

	if (rows.length !== 3) throw new Error(`Expected three rows, got ${JSON.stringify(rows)}`);
	if (rows[0].text !== "Pi dashboard alternatives" || rows[0].role !== "warning") {
		throw new Error(`Unexpected session row: ${JSON.stringify(rows[0])}`);
	}
	if (rows[1].label !== "Focus:" || rows[1].text !== "Swap ZenTUI" || rows[1].role !== "accent") {
		throw new Error(`Unexpected goal row: ${JSON.stringify(rows[1])}`);
	}
	if (rows[2].label !== "Now:" || rows[2].text !== "Testing Atelier" || rows[2].role !== "success") {
		throw new Error(`Unexpected now row: ${JSON.stringify(rows[2])}`);
	}
});

test("skips empty fields and trims whitespace", () => {
	const rows = buildTopbar({ goal: "  Swap\n  ZenTUI  " });
	if (rows.length !== 1) throw new Error(`Expected one row, got ${JSON.stringify(rows)}`);
	if (rows[0].text !== "Swap ZenTUI") throw new Error(`Unexpected cleaned goal: ${rows[0].text}`);
});

test("pads labels to the shared column width", () => {
	if (padTopbarLabel("Now:") !== "Now:  ") throw new Error("Now label is not padded");
	if (padTopbarLabel("Focus:") !== "Focus:") throw new Error("Focus label is padded");
});
