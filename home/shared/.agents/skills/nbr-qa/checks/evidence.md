# What counts as a finding

AI testers fail in known ways: they work around a broken control and never mention it, they report
problems that aren't there, and they call something fine that they never saw. These rules exist for
that.

## While you test

- **An action without effect is a finding** when the app offers it in that state: a visible control,
  or a key that the footer, the help or the docs name there. Write it down first. Then look for
  another way. A movement key at the end of a list may do nothing.
- **Settle whose fault it was.** Repeat the action by a second route, click and key, and read the
  page state. Did your click land on the control? Was it enabled?
- **Wait until the app has settled.** A loading screen is not a bug. A wait that a person would find
  long is one, with its measured time.
- **Measure what you claim.** Position, size, spacing, overlap, clipping, contrast and duration need
  a number. Models judge these from screenshots little better than by chance. Use screenshots to
  find out where to measure.
- **Claim only what you saw.** A state you never reached is "not tested". A screenshot that could
  have been different on the next screen proves nothing about the next screen.
- **Write each finding down at once**, with its evidence, into `findings-<role>.md` in the evidence
  folder. A long session loses what it only remembers. Send a bug that blocks a main task to the
  session that started you right away, where you can send messages.
- **Keep the script** that showed a finding, and name it in the finding, so a fix can be checked
  with it.

## Before you report

1. Check a measured state once more. Repeat anything that depends on timing twice from a fresh
   start. Report what doesn't come back as "seen once", with its evidence. Races look like that.
2. Say what the app disagrees with: its docs, its own other screens, its earlier version, similar
   apps, its purpose, a standard, or what its user wants. Without an answer, it is taste. Report
   taste as a design question, with what it costs the user.
3. Compare the screens with each other once: names, positions, patterns. Single-screen testing
   misses what drifts between them.
4. Merge findings with the same cause into one, and list the places. When two checklists ask for the
   same thing, test it once and report it once.

## A finding

- A title in plain words: what a person notices.
- Type: bug or design question. Area: UX, UI or function.
- Steps from a fresh start, with window size, browser or terminal, and colour scheme.
- What happens, and what should happen.
- How often it happens, how much it hurts, and whether it keeps annoying once you know it.
- Evidence: the absolute path of a screenshot, a recording, a frame log, or the numbers. A finding
  about motion needs a recording, a frame log, or a screenshot from the middle of it. Save frame
  logs in the evidence folder.

Leave the severity open. It is decided when all findings are in.

## Results

Your checklists are the files `checklist-<role>-<area>.md` in the evidence folder. Tick a box only
when its result stands below it, and fill it in as you go:

```markdown
- [x] **Way out.** Every dialog, mode and panel has a visible exit. …
  - fail: finding 4, Esc leaves annotate mode on. The other three dialogs close.
```

The result is one of these:

- **pass**, with what you did and saw. "Looks fine" is no result.
- **fail**, with the number of the finding.
- **not tested**, with the reason. It is worth more than a guess.
- **doesn't apply**, with the reason.

You are done when no box is empty. Leave out praise and general advice: a suggestion that would fit
any app belongs to none.
