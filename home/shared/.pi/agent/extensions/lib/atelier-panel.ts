import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export const ATELIER_PANEL_CHANNEL = "pi-atelier:sidebar-panels";
export const ATELIER_PANEL_PROTOCOL_VERSION = 1;

export interface AtelierPanelRow {
	text: string;
	role: string;
}

export interface AtelierPanel {
	id: string;
	title: string;
	rows: AtelierPanelRow[];
}

interface PublisherOptions {
	id: string;
	source: string;
	panel: () => AtelierPanel;
}

export interface PanelPublisher {
	publish(): void;
	close(): void;
}

/** Publish one panel on Atelier's sidebar event channel, answering discovery and withdrawing on close. */
export function createAtelierPanelPublisher(
	pi: Pick<ExtensionAPI, "events">,
	options: PublisherOptions,
): PanelPublisher {
	let revision = 0;

	const emitRegister = (requestId?: string): void => {
		revision += 1;
		pi.events.emit(ATELIER_PANEL_CHANNEL, {
			version: ATELIER_PANEL_PROTOCOL_VERSION,
			type: "register",
			source: options.source,
			revision,
			panel: options.panel(),
			...(requestId ? { requestId } : {}),
		});
	};

	const unsubscribe = pi.events.on(ATELIER_PANEL_CHANNEL, (data) => {
		if (
			typeof data === "object" &&
			data !== null &&
			(data as { version?: unknown }).version === ATELIER_PANEL_PROTOCOL_VERSION &&
			(data as { type?: unknown }).type === "discover" &&
			typeof (data as { requestId?: unknown }).requestId === "string"
		) {
			emitRegister((data as { requestId: string }).requestId);
		}
	});

	return {
		publish: () => emitRegister(),
		close: () => {
			unsubscribe();
			revision += 1;
			pi.events.emit(ATELIER_PANEL_CHANNEL, {
				version: ATELIER_PANEL_PROTOCOL_VERSION,
				type: "unregister",
				source: options.source,
				revision,
				id: options.id,
			});
		},
	};
}
