/**
 * The mode neo-pi publishes, drawn at the start of the frame's bottom border:
 *
 *   ╰─ NORMAL · SESSION ─ ↓3 · STATUSES … ──────────────────── … TURN ─╯
 *
 * neo-pi keeps its own copy of this text off pi's status line while the frame draws it, through
 * `claimIndicator`, and fills the line again while no frame is mounted. The claim follows the
 * frame, so the mode is shown exactly once in either place.
 *
 * neo-pi is a package input-enhanced imports: without it this extension does not load. Until
 * neo-pi publishes a mode, the segment draws nothing.
 */

import type { Theme, ThemeColor } from "@earendil-works/pi-coding-agent";
import { neo } from "neo-pi";
import type { ModeState } from "neo-pi";
import { isFrameMounted, onFrameMount, registerSegment, repaintFrame } from "./api.ts";

const SEGMENT_ID = "neo-pi";
/** Before the frame's own segments (scroll indicator, statuses at order 0), and the last to drop. */
const ORDER = -10;

/**
 * Draw neo-pi's mode as a segment of this frame. Call it once per load: the segment stays for the
 * life of the frame, and only the claim follows the frame's mount state.
 */
export function installModeSegment(): void {
	let state: ModeState | undefined;
	let release: (() => void) | undefined;

	const follow = (mounted: boolean) => {
		if (mounted) {
			release ??= neo.keys.claimIndicator();
			repaintFrame();
			return;
		}
		release?.();
		release = undefined;
	};

	registerSegment({
		id: SEGMENT_ID,
		slot: "bottom-left",
		order: ORDER,
		render: (theme: Theme) => {
			if (!state) return undefined;
			let color: ThemeColor = "accent";
			try {
				if (state.modeColor) {
					theme.getFgAnsi(state.modeColor as ThemeColor);
					color = state.modeColor as ThemeColor;
				}
			} catch {
				/* unknown theme role */
			}
			const parts = [
				theme.bold(theme.fg(color, state.modeLabel.toUpperCase())),
				theme.fg("muted", state.contextLabel.toUpperCase()),
			];
			if (state.pending) parts.push(theme.fg("warning", state.pending));
			return parts.join(theme.fg("dim", " · "));
		},
	});
	onFrameMount(follow);
	neo.keys.subscribe((next) => {
		state = next;
		repaintFrame();
	});
	// The frame may already be mounted when this runs.
	follow(isFrameMounted());
}
