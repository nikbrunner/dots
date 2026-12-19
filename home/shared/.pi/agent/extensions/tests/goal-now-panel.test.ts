import { test } from "vite-plus/test";
import { buildPanel, PANEL_ID } from "../goal-now/lib/panel.ts";

test("frames goal and now as unlabelled coloured rows", () => {
	const panel = buildPanel({ sessionName: "Pi dashboard alternatives", goal: "Swap ZenTUI", now: "Testing Atelier" });

	if (panel.id !== PANEL_ID) throw new Error(`Unexpected panel id: ${panel.id}`);
	if (panel.title !== "Pi dashboard alternatives") throw new Error(`Unexpected title: ${panel.title}`);
	if (panel.rows[0].text !== "Swap ZenTUI" || panel.rows[0].role !== "accent") {
		throw new Error(`Unexpected goal row: ${JSON.stringify(panel.rows[0])}`);
	}
	if (panel.rows[1].text !== "Testing Atelier" || panel.rows[1].role !== "success") {
		throw new Error(`Unexpected now row: ${JSON.stringify(panel.rows[1])}`);
	}
});

test("falls back to short placeholders and a default title", () => {
	const panel = buildPanel({});

	if (panel.title !== "Goal") throw new Error(`Unexpected default title: ${panel.title}`);
	if (panel.rows[0].text !== "–" || panel.rows[1].text !== "–") {
		throw new Error(`Unexpected placeholder rows: ${JSON.stringify(panel.rows)}`);
	}
});

test("wraps a long value onto a second row", () => {
	const panel = buildPanel({
		goal: "Inspect Atelier skills module",
		now: "Atelier has no skills module, two lines left to wire",
	});

	if (panel.rows.length !== 3) throw new Error(`Expected three rows, got ${JSON.stringify(panel.rows)}`);
	if (panel.rows[1].text !== "Atelier has no skills module, two") {
		throw new Error(`Unexpected first now row: ${panel.rows[1].text}`);
	}
	if (panel.rows[2].text !== "lines left to wire") {
		throw new Error(`Unexpected continuation row: ${panel.rows[2].text}`);
	}
});

test("caps the title and wraps at two lines per field", () => {
	const panel = buildPanel({
		sessionName: "x".repeat(80),
		goal: "g".repeat(200),
		now: "word ".repeat(40),
	});

	if (panel.title.length > 48) throw new Error(`Title exceeds limit: ${panel.title.length}`);
	if (panel.rows.length > 4) throw new Error(`Expected at most four rows, got ${panel.rows.length}`);
	const lastRow = panel.rows[panel.rows.length - 1];
	if (!lastRow?.text.endsWith("…")) throw new Error(`Expected an ellipsis on the last line: ${lastRow?.text}`);
});
