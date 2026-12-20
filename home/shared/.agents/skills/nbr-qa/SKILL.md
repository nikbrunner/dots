---
name: nbr-qa
description:
  "Test a running web or terminal app the way a picky human tester does: a fresh subagent uses it in
  a real browser or terminal, checks UX, UI and function, and hands back a graded report with the
  tests that are missing. Use when the user asks for a QA, UX or UI test, or wants an app tried out
  for bugs. Offer a quick run after finishing a change the user can see."
argument-hint: "[app, page or change to test]"
compatibility:
  Needs an agent that can start subagents. Web apps need the Chrome DevTools MCP or Claude in
  Chrome, or Playwright for headless runs. Terminal apps need tmux.
---

# QA

A human testing scenario with the endurance of an LLM. The tester uses the app like a person, gets
suspicious, and follows the suspicion through every state, long after a person would have stopped.

The session that loads this skill prepares the run, sends the testers and writes the report. It
never tests itself: it knows how the app is meant to work, so it would test kindly.

## 1. Learn the app

Read `docs/agents/qa.md` in the target project when it exists. It follows
[`templates/qa.md`](templates/qa.md). Work out every line it leaves open, or all of them when there
is no file, from the README, the docs, the design guide, `package.json` and the diff. Start without
asking for what you can find.

Done when you can name who uses the app and for what, the three to five tasks that matter most, the
command that starts it with test data, and the checklists and design guide of the project.

## 2. Ask how to run

Skip every question the request already answers. Ask the rest through the question tool, in two
dialogs.

First dialog:

| Question  | Options                                                                            |
| --------- | ---------------------------------------------------------------------------------- |
| Tester    | White box (knows docs and code), black box (sees the app for the first time), both |
| Checks    | UX, UI, function; any combination                                                  |
| Intensity | Quick, thorough                                                                    |

Second dialog:

| Question          | Options                                                                        |
| ----------------- | ------------------------------------------------------------------------------ |
| Browser           | Visible Chrome (default), headless with a pick of Chromium, WebKit and Firefox |
| Act on the report | No (default), yes                                                              |

Tester and checks are independent: every tester gets every chosen check. A terminal app skips the
browser question. For the visible Chrome, say that its tab has to stay in front while a tester runs.
Say what a run costs per tester. Measured runs: quick on a tiny page took 4 to 7 minutes and 120,000
to 155,000 tokens, thorough on a large page an hour and 480,000 tokens.

When the user is away, skip both dialogs. Take what the task or the brief settles. For the rest, run
one white box tester with all three checks, quick, in headless Chromium, and don't act on the
report. Nobody is there to keep a visible tab in front. Name the choices and their reasons in the
report.

| Intensity | Scope                                                   | Conditions                                         | Ends when                                                   |
| --------- | ------------------------------------------------------- | -------------------------------------------------- | ----------------------------------------------------------- |
| Quick     | What changed and what touches it; no diff: the top task | One window size, one colour scheme, "Quick" checks | Each quick check has a result for that scope                |
| Thorough  | The whole app                                           | Every condition, "Quick" and "Thorough" checks     | Each check has a result for each screen and its main states |

## 3. Prepare the target

The user may be working in the same app, so the testers get their own.

1. Copy the project into the scratchpad. On macOS, `cp -Rc` copies instantly. Delete `.git` from the
   copy, so nothing in it reaches the repository.
2. Check what the copy connects to. Ask the user first when it would write to a real account,
   database or service, since a tester clicks everything.
3. Start the app from the copy on a free port, with test data and without hot reload where the
   project allows it. State from old hot reloads produces bugs that no user has.
4. For a thorough run of an app that keeps data, also put the version from before the change beside
   the copy (`git archive <base> | tar -x -C <folder>`). The testers open its data with the new
   version.
5. Create `~/Pictures/agents/<project>-qa-<date>/` for the evidence.

Done when the app answers from the copy and you know the command that resets its data.

## 4. Send the testers

Start one fresh subagent per tester. Set the model yourself, to Opus or one as strong, because the
default for subagents can be a cheaper one, and judging a transition takes a strong one. Use high
effort, or the model's default where that is higher.

Each brief names these files with absolute paths, and the tester reads them first:

- its role: [`testers/white-box.md`](testers/white-box.md) or
  [`testers/black-box.md`](testers/black-box.md)
- [`checks/evidence.md`](checks/evidence.md), always
- the chosen ones of [`checks/ux.md`](checks/ux.md), [`checks/ui.md`](checks/ui.md) and
  [`checks/function.md`](checks/function.md), and the project's own checklists, which win where they
  disagree
- its surface: [`surfaces/browser.md`](surfaces/browser.md) or
  [`surfaces/terminal.md`](surfaces/terminal.md)

Each brief also carries the address or start command, the reset command, whether the app keeps data,
the browser, the intensity, the scope, the evidence folder, and how to send you a blocker in the
middle of the run. Then it splits:

- White box: the path of the copy, the docs to read, the diff, the risky parts and the known issues.
- Black box: one sentence on who uses the app and for what, and the tasks as goals ("approve all
  screenshots"), never as steps. A path, a diff or a key name would end its first impression. The
  project's checklists go along only where they give nothing about the app away.

In the visible Chrome, run the testers one after the other, because only one tab can be in front.
Headless runs and terminals go in parallel. Reset the data between two testers.

Tell the user where the findings files are, since they fill up while the testers work. Pass on a
blocker as soon as it arrives.

## 5. Write the report

1. Open the evidence of every finding. Return a finding to its tester when the evidence does not
   show it.
2. Merge duplicates, across testers and across screens. Drop the known issues. Where two testers
   disagree on bug or design question, decide by the rules in
   [`checks/evidence.md`](checks/evidence.md).
3. Grade now, with all findings side by side. Grades given during the hunt are unreliable.
4. For each bug, find the test that would have caught it, as the template describes. Do this for the
   black box findings too, since that tester never saw the code.
5. Fill [`templates/report.md`](templates/report.md), save it as `report.md` in the evidence folder,
   and reply with the grades, the blockers and majors, and the path.

Stop the servers, browsers and terminals this run started.

## 6. Act, or stop

**No:** the user picks what to fix.

**Yes:** fix the bugs with a clear cause and a clear fix. Write the missing test first, see it fail
because of the bug, then fix the bug. Leave the edits uncommitted. Design questions, bugs from
before the current change, and fixes with more than one good answer stay in the report for the user.
Then update the copy and have the tester that found the bugs check those once more. Add the result
to the report.

In both cases, offer to save what step 1 worked out as `docs/agents/qa.md` when the project has no
such file. Follow the template.

## Sources of truth

- [Nielsen's ten heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/) and
  [severity ratings](https://www.nngroup.com/articles/how-to-rate-the-severity-of-usability-problems/)
- [First Principles of Interaction Design](https://asktog.com/atc/principles-of-interaction-design/)
- [WCAG 2.2 quick reference](https://www.w3.org/WAI/WCAG22/quickref/) and the
  [ARIA keyboard guide](https://www.w3.org/WAI/ARIA/apg/practices/keyboard-interface/)
- [Web Interface Guidelines](https://vercel.com/design/guidelines)
- [Test Heuristics Cheat Sheet](https://www.ministryoftesting.com/insights/test-heuristics-cheat-sheet)
  and [FEW HICCUPPS](https://developsense.com/blog/2012/07/few-hiccupps)
