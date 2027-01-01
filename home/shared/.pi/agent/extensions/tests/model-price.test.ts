import { afterEach, expect, test, vi } from "vite-plus/test";
import modelPrice from "../model-price.ts";

type Handler = (event: object, ctx: object) => unknown;

function loadExtension() {
	const handlers: Record<string, Handler> = {};
	const pi = {
		on: (name: string, handler: Handler) => {
			handlers[name] = handler;
		},
		events: { emit: vi.fn() },
	};
	// SAFETY: Model price only uses pi.on and pi.events.emit.
	modelPrice(pi as unknown as Parameters<typeof modelPrice>[0]);
	return handlers;
}

afterEach(() => {
	vi.useRealTimers();
});

test("reload publishes the new price without reading the old session again", async () => {
	vi.useFakeTimers();
	const ui = { setStatus: vi.fn() };
	let isStale = false;
	const oldContext = {
		ui,
		get model() {
			if (isStale) throw new Error("This extension ctx is stale after session replacement or reload.");
			return { cost: { input: 1, output: 5 } };
		},
	};
	const handlers = loadExtension();
	await handlers.session_start({ type: "session_start", reason: "startup" }, oldContext);
	expect(ui.setStatus).toHaveBeenLastCalledWith("nik/model-price", "$1 / $5 per 1M");

	await handlers.session_shutdown?.({ type: "session_shutdown", reason: "reload" }, oldContext);
	isStale = true;

	const newContext = { ui, model: { cost: { input: 2, output: 10 } } };
	await loadExtension().session_start({ type: "session_start", reason: "reload" }, newContext);
	expect(ui.setStatus).toHaveBeenLastCalledWith("nik/model-price", "$2 / $10 per 1M");
	vi.runAllTimers();
});
