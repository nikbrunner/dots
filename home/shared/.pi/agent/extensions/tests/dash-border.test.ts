import { expect, test } from "vite-plus/test";
import { statusRow } from "../dash/border.ts";

const usage = {
	label: "usage",
	left: ["CTX 12%", "WK 29%"],
	right: ["MCP", "LSP"],
	details: ["OUT 1.20K"],
	separator: " · ",
};

test("keeps limits next to CTX and fits statuses before last-turn details", () => {
	expect(statusRow({ ...usage, width: 38 })).toBe(" usage   CTX 12% · WK 29%   MCP · LSP ");
	expect(statusRow({ ...usage, width: 50 })).toBe(" usage   CTX 12% · WK 29% · OUT 1.20K   MCP · LSP ");
});

test("fits a styled model name and a wide folder in terminal columns", () => {
	const model = { ...usage, label: "model", left: ["\x1b[32mAstra\x1b[39m", "HIGH"], right: ["作業"], details: [] };
	expect(statusRow({ ...model, width: 27 })).not.toContain("作業");
	expect(statusRow({ ...model, width: 28 })).toContain("HIGH  作業 ");
});
