# UX checks: can I reach my goal?

Go through a task once without judging. Judge on the second pass. Breaking a rule is a hint: it
becomes a finding when you can say what it costs this user in this app.

## Quick

- [ ] **Step by step.** At every step of each task, ask:
  1. Would I know that this step is needed?
  2. Can I see the control for it?
  3. Does its label tell me that it does what I want?
  4. Do I see afterwards that it worked?

  A "no" is a finding when it stops or misleads someone. Questions 1 to 3 are about a first use. If
  you know the docs or the code, answer them for someone who doesn't, and say so in the finding.

- [ ] **First view.** What opens first makes sense. A filter, mode or scope that hides content says
      so.
- [ ] **Status.** Every action shows a reaction within 0.2 s; 0.1 s feels instant. After 1 s the app
      shows that it works. After 10 s it shows progress and a way to cancel.
- [ ] **Waiting for what?** When the app waits or is locked, it says for what, and what the user can
      do about it.
- [ ] **Way out.** Every dialog, mode and panel has a visible exit. Destructive actions can be
      undone, or ask first.
- [ ] **Errors.** They say what went wrong and what to do next, beside the problem, and keep the
      input.
- [ ] **Protected work.** Nothing the user entered is lost by an error, a reload, going back or
      closing.

Where the scope has a form:

- [ ] **Labels.** Each field has a label that stays visible while typing. Format hints come before
      the mistake.
- [ ] **Validation.** No error appears while the user is still typing. After a failed submit, focus
      goes to the first error, or to a summary of them.
- [ ] **Forgiving fields.** They accept what people really type: spaces around a value, a phone
      number in groups, a decimal comma.
- [ ] **Submitting.** Paste and Enter work, and fields for personal data carry `autocomplete`. The
      button names its result, such as "Create project".

## Thorough

Each finding names its instance: the two places that differ, the mistake the app let through, or the
value the user had to carry along.

- [ ] **Language.** Words the user would use. One thing has one name on every screen.
- [ ] **Consistency.** The same action looks and works the same everywhere. What works differently
      looks different. The app follows what its users know from similar apps.
- [ ] **Prevention.** Known values are offered, so nobody has to type them. Defaults fit the common
      case and are easy to overwrite. The app stops a mistake before it costs something.
- [ ] **Nothing to remember.** What a step needs is on the screen of that step. Shortcuts are shown
      where they work, and the key shown does what its button does.
- [ ] **Help in place.** Nothing a step needs is hidden in a tooltip or on another page.
- [ ] **Findable.** Every function has a visible way to it. Hover-only and hidden controls have a
      hint.
- [ ] **One focus.** Each screen has one main action, and it is the one that stands out. Name what
      competes with it.
- [ ] **No noise.** Every element helps the action or the data. Name the ones that don't.
- [ ] **State.** The app shows where I am and what is selected, and comes back there after a reload.
- [ ] **Open ends.** Unfinished work, such as a draft, stays visible and has a way back to it. A
      task with many steps shows how much is left.
- [ ] **Reach.** Controls used one after the other sit close together. Nothing destructive sits
      right beside a frequent control.
- [ ] **The hundredth time.** In an app for daily use, count the actions per task, and what repeats
      that could be skipped, done in bulk or done by key. Look for animations that get in the way by
      then. Long lists of data have a compact layout.
- [ ] **Empty, first and last.** The empty state says what belongs there and how to start. The end
      of a flow says that it is the end, and what comes next.

## Sources

The checks draw on these works. A finding describes what happens to the user, in plain words.

- Jakob Nielsen,
  [10 Usability Heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/)
- Bruce Tognazzini,
  [First Principles of Interaction Design](https://asktog.com/atc/principles-of-interaction-design/)
- Jon Yablonski, [Laws of UX](https://lawsofux.com/)
- Nielsen Norman Group,
  [Cognitive Walkthroughs](https://www.nngroup.com/articles/cognitive-walkthroughs/), for the four
  questions
