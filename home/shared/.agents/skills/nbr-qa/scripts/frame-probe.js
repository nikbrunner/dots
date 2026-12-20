// Records the box, look, scroll position, aria state and content of elements on every frame, and
// the input in between, so a flicker or jump between two screenshots shows up in numbers. Paste the
// function into the browser tool, or pass it to Playwright's page.evaluate. It installs
// window.qaProbe:
//   qaProbe.start({ stage: "#stage", header: "header *" })   names to CSS selectors
//   ...act on the page...
//   qaProbe.stop()                                           the input, and only what changed
// eslint-disable-next-line no-unused-vars -- the browser tool calls it
function installProbe() {
  const STYLE = ["opacity", "visibility", "display", "backgroundColor"];
  const INPUT = ["keydown", "pointerdown", "click", "change", "focusin", "resize"];
  let run = null;

  // Survives a reload: new Function(`return (${sessionStorage.qaProbe})`)()()
  sessionStorage.qaProbe = installProbe.toString();

  const read = (el, watched) => {
    const { x, y, width, height } = el.getBoundingClientRect();
    const style = getComputedStyle(el);
    const look = Object.fromEntries(STYLE.map((key) => [key, style[key]]));
    const round = (value) => Math.round(value * 10) / 10;
    // A parent leaves the content to the children that are watched themselves.
    const nested = [...el.children].some((child) => watched.has(child));
    const content = nested ? "" : (el.currentSrc || el.textContent || "").trim().slice(0, 60);
    const aria = [...el.attributes].filter((attribute) => attribute.name.startsWith("aria-"));
    return {
      x: round(x),
      y: round(y),
      w: round(width),
      h: round(height),
      ...look,
      scroll: `${round(el.scrollLeft)},${round(el.scrollTop)}`,
      aria: aria.map(({ name, value }) => `${name}=${value}`).join(" "),
      content,
    };
  };

  // An element keeps its label while it lives. A new label beside a missing one is a remount.
  const label = (name, el) => {
    if (!run.labels.has(el)) {
      run.count[name] = (run.count[name] ?? 0) + 1;
      const id = el.id ? `#${el.id}` : el.tagName.toLowerCase();
      run.labels.set(el, `${name} ${run.count[name]} ${id}`);
    }
    return run.labels.get(el);
  };

  const record = (ms) => {
    const watched = new Map();
    for (const [name, selector] of Object.entries(run.targets))
      for (const el of document.querySelectorAll(selector)) watched.set(el, label(name, el));
    const now = new Map([...watched].map(([el, key]) => [key, read(el, watched)]));
    for (const key of new Set([...now.keys(), ...Object.keys(run.log)])) {
      const state = now.get(key) ?? null;
      const log = (run.log[key] ??= []);
      if (log.length === 0 || JSON.stringify(log.at(-1).state) !== JSON.stringify(state))
        log.push({ ms, state });
    }
  };

  const onInput = (event) => {
    const target = event.target.id || event.target.tagName || "window";
    const ms = Math.round(performance.now() - run.t0);
    run.input.push([ms, event.type, event.key ?? "", target].filter((part) => part !== ""));
  };

  // A hidden tab gets no frames, so a run that was hidden at any point proves nothing.
  const onVisibility = () => {
    run.hidden ||= document.hidden;
  };

  window.qaProbe = {
    start(targets) {
      if (run) this.stop();
      const t0 = performance.now();
      run = { targets, t0, last: t0, frames: 0, longestGap: 0, hidden: document.hidden };
      Object.assign(run, { log: {}, input: [], count: {}, labels: new WeakMap() });
      for (const type of INPUT) addEventListener(type, onInput, true);
      document.addEventListener("visibilitychange", onVisibility);
      record(0);
      const tick = (now) => {
        run.frames++;
        run.longestGap = Math.max(run.longestGap, now - run.last);
        run.last = now;
        record(Math.round(now - t0));
        run.id = requestAnimationFrame(tick);
      };
      run.id = requestAnimationFrame(tick);
    },
    stop() {
      cancelAnimationFrame(run.id);
      for (const type of INPUT) removeEventListener(type, onInput, true);
      document.removeEventListener("visibilitychange", onVisibility);
      const { targets, frames, longestGap, hidden, input, log, count } = run;
      const changes = {};
      for (const [key, entries] of Object.entries(log)) {
        if (entries.length < 2 && entries[0].ms === 0) continue;
        changes[key] = entries.map(({ ms, state }, i) => {
          if (!state) return { ms, missing: true };
          const before = entries[i - 1]?.state;
          if (!before) return { ms, ...state };
          const diff = Object.entries(state).filter(([name, value]) => before[name] !== value);
          return { ms, ...Object.fromEntries(diff) };
        });
      }
      run = null;
      return {
        valid: !hidden && frames > 1,
        frames,
        longestGapMs: Math.round(longestGap),
        notFound: Object.keys(targets).filter((name) => !count[name]),
        unchanged: Object.keys(log).length - Object.keys(changes).length,
        input,
        changes,
      };
    },
  };
}
