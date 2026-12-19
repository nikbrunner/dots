import { test } from "vite-plus/test";
import {
	ATELIER_PANEL_CHANNEL,
	createAtelierPanelPublisher,
} from "../lib/atelier-panel.ts";

function fakeBus() {
	const handlers = new Set<(data: unknown) => void>();
	const emitted: unknown[] = [];
	return {
		events: {
			emit(channel: string, data: unknown) {
				if (channel !== ATELIER_PANEL_CHANNEL) throw new Error(`Unexpected channel: ${channel}`);
				emitted.push(data);
			},
			on(channel: string, handler: (data: unknown) => void) {
				if (channel !== ATELIER_PANEL_CHANNEL) throw new Error(`Unexpected channel: ${channel}`);
				handlers.add(handler);
				return () => {
					handlers.delete(handler);
				};
			},
		},
		emitted,
		dispatch(data: unknown) {
			for (const handler of handlers) handler(data);
		},
		handlerCount: () => handlers.size,
	};
}

test("registers with rising revisions and answers discover", () => {
	const bus = fakeBus();
	const publisher = createAtelierPanelPublisher({ events: bus.events }, {
		id: "test:panel",
		source: "test",
		panel: () => ({ id: "test:panel", title: "Test", rows: [] }),
	});

	publisher.publish();
	bus.dispatch({ version: 1, type: "discover", requestId: "req-1" });
	publisher.publish();

	const events = bus.emitted as { type: string; revision: number; requestId?: string; panel?: { title: string } }[];
	if (events.length !== 3) throw new Error(`Expected three events, got ${events.length}`);
	if (events[0].type !== "register" || events[0].revision !== 1 || events[0].panel?.title !== "Test") {
		throw new Error(`Unexpected first event: ${JSON.stringify(events[0])}`);
	}
	if (events[1].type !== "register" || events[1].revision !== 2 || events[1].requestId !== "req-1") {
		throw new Error(`Unexpected discovery answer: ${JSON.stringify(events[1])}`);
	}
	if (events[2].revision !== 3) throw new Error(`Unexpected third revision: ${JSON.stringify(events[2])}`);
});

test("unregisters and stops answering discovery on close", () => {
	const bus = fakeBus();
	const publisher = createAtelierPanelPublisher({ events: bus.events }, {
		id: "test:panel",
		source: "test",
		panel: () => ({ id: "test:panel", title: "Test", rows: [] }),
	});

	publisher.publish();
	publisher.close();
	const afterClose = bus.emitted.length;
	bus.dispatch({ version: 1, type: "discover", requestId: "req-2" });

	if (bus.handlerCount() !== 0) throw new Error("Expected the discover listener to be removed");
	if (bus.emitted.length !== afterClose) throw new Error("Expected no answer after close");
	const unregister = bus.emitted[afterClose - 1] as { type: string; id: string; source: string; revision: number };
	if (unregister.type !== "unregister" || unregister.id !== "test:panel" || unregister.source !== "test") {
		throw new Error(`Unexpected unregister event: ${JSON.stringify(unregister)}`);
	}
	if (unregister.revision !== 2) throw new Error(`Unexpected unregister revision: ${unregister.revision}`);
});
