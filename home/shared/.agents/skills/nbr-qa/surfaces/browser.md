# Testing in a browser

Work only on the address from your brief. The user has other tabs and other sessions open.

## Visible Chrome

The real browser on the real screen. Start it with the project's or user's command for the dev
browser (`chrome-dev` where it exists).

- **Chrome DevTools tools** for looking and measuring: page snapshot, screenshot, console, network,
  scripts, single key presses, window size, colour scheme, slow network. Open your tab with an
  `isolatedContext`, which gives you empty storage and cookies. A new context is a fresh start. The
  screenshot tool may refuse to write into the evidence folder. Then take the screenshot inline and
  copy the source file that the result names. Take a new snapshot when a click finds nothing: the
  old element ids expire when the page changes.
- **Claude in Chrome** for fast hands: `key` with `repeat`, also for a held key, and several actions
  in one `browser_batch`. It sees only normal tabs, so open the address in one when you need it.
- **Scripts** for speed that the tools can't reach. A dispatched event is not a real key press, so
  confirm such a finding with a real one.

Keep your tab in front. Chrome stops drawing hidden tabs, and animations freeze with them. Close
your tabs at the end.

Avoid actions that open a native dialog (`alert`, `confirm`, `prompt`) unless the dialog is what you
test, since it blocks most tools until it is answered.

## Headless

Use Playwright from the project, or install it in the scratchpad. Run the engines your brief names,
at most four browsers at once. Write one short script per question, under a minute each. Scripts
that share the data of one server run one after the other.

- Record a video of the flow (`recordVideo`), so a finding about motion has its evidence.
- Emulate reduced motion and the colour scheme through the context options.
- With `tsx`, add `await page.addInitScript("globalThis.__name = (f) => f")`. Without it, functions
  passed to the page fail silently.
- `press("Y")` sends a capital letter without Shift. Use `press("Shift+Y")`.
- A timeout of `getByRole` doesn't prove that a control is missing, since the element can be hidden
  from the accessibility tree. Look at the screenshot and the DOM first.
- Headless WebKit is Safari's engine, not Safari. Say so in a finding that appears only there.

## See motion

You see still images. Between two of them, a flicker is invisible to you, so log the frames:

1. Run the function in [`../scripts/frame-probe.js`](../scripts/frame-probe.js) in the page. After a
   reload, bring it back with ``new Function(`return (${sessionStorage.qaProbe})`)()()``, or paste
   it again where the page forbids that.
2. `qaProbe.start({ stage: "#stage", header: "header *" })`, with a selector for each region. A
   selector can match many elements. On a small page, watch everything: `{ all: "body *" }`.
3. Act, with real input.
4. Wait until the motion is over. `qaProbe.stop()` returns the input and every change, with their
   times in ms.

Read the log like this:

- `valid: false` means that the tab was hidden. Bring it to the front and repeat.
- A value that leaves and returns within a few frames is a flicker.
- New `content` while the box stays still is a swap. Moving boxes are a slide.
- A box that changes on an action that should not move it is a layout shift.
- `missing` beside a new label for the same element is a remount. It can blank or restart what it
  shows.
- Input without any change after it is an action without effect.
- A large `longestGapMs` means dropped frames.

The probe reads elements. It can't see into a canvas, a video or a WebGL scene. For those, take
screenshots during the transition, or record the screen.
