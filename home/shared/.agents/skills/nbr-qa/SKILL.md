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

| Question  | Options                                                                                      |
| --------- | -------------------------------------------------------------------------------------------- |
| Tester    | Both (default), white box (a developer with code and history), black box (a first-time user) |
| Checks    | UX, UI, function; any combination                                                            |
| Intensity | Quick, thorough                                                                              |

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
both testers with all three checks, quick, in headless Chromium, and don't act on the report. Nobody
is there to keep a visible tab in front. Name the choices and their reasons in the report.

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
   project allows it. State from old hot reloads produces bugs that no user has. When it has a
   server, work out how a tester stops it and brings it back on the same data, with a small script
   when the project has no command. Many bugs show only while the server is away or returns.
4. For a thorough run of an app that keeps data, also put the version from before the change beside
   the copy (`git archive <base> | tar -x -C <folder>`). The testers open its data with the new
   version.
5. Create `~/Pictures/agents/<project>-qa-<date>/` for the evidence, with a number at the end when
   that folder exists from an earlier run.
6. Put the checklists there, one copy per tester: each chosen file of `checks/` as
   `checklist-<role>-<area>.md`, `surfaces/terminal.md` for a terminal app, and each checklist of
   the project. For a quick run, delete the "Thorough" section from the copies.

Done when the app answers from the copy, you have run the commands that reset its data and that stop
and restart its server, and every tester has its checklists.

## 4. Send the testers

Start one fresh subagent per tester. Set the model yourself, to Opus or one as strong, because the
default for subagents can be a cheaper one, and judging a transition takes a strong one. Use high
effort, or the model's default where that is higher.

Each brief names these files with absolute paths, and the tester reads them first:

- its role: [`testers/white-box.md`](testers/white-box.md) or
  [`testers/black-box.md`](testers/black-box.md)
- [`checks/evidence.md`](checks/evidence.md), always
- its own checklists in the evidence folder, copied from [`checks/ux.md`](checks/ux.md),
  [`checks/ui.md`](checks/ui.md) and [`checks/function.md`](checks/function.md), and those of the
  project, which win where they disagree. The black box tester opens them after its first pass.
- its surface: [`surfaces/browser.md`](surfaces/browser.md) or
  [`surfaces/terminal.md`](surfaces/terminal.md)

Each brief also carries the address or start command, the commands to reset the data and to stop and
restart the server, whether the app keeps data, the browser, the intensity, the scope, the evidence
folder, and how to send you a blocker in the middle of the run. Then it splits:

- White box: the path of the copy, the path of the repository for its Git history, the docs to read,
  the project skills that cover its scope, the range of commits to look at, the risky parts and the
  known issues.
- Black box: what a real user knows before opening the app. That is who they are, why they are here,
  and the tasks as goals with the detail they need ("sign off every change that looks intended",
  where the button says "Approve"). Use everyday words for what the screen labels, since a label in
  the task turns the test into a word search. Paths, diffs, key names, skills and known issues stay
  out, and the project's checklists go along only where they give nothing about the app away.

In Claude Code, start the black box tester as the agent type `qa-black-box`. It starts without the
project's `CLAUDE.md` or `AGENTS.md` and has no skills; the branch name and the latest commits still
reach it. In Codex, use `spawn_agent` with `fork_turns="none"` when available so the tester starts
without this conversation. Project instructions and skill descriptions may still reach it. Have the
tester note what it knew. Report anything that affected a finding or a first impression.

In the visible Chrome, run the testers one after the other, because only one tab can be in front.
Headless runs and terminals go in parallel. Reset the data between two testers.

Tell the user where the findings files are, since they fill up while the testers work. Pass on a
blocker as soon as it arrives.

## 5. Write the report

1. Check that the checklists are complete: `rg -- '- \[ \]' <evidence>/checklist-*` finds nothing,
   and each ticked box has a result below it. Send the tester back for what is missing.
2. Open the evidence of every finding. Return a finding to its tester when the evidence does not
   show it. Read a few of the passes too: one that names nothing it saw is "not tested".
3. Merge duplicates, across testers and across screens. Drop the known issues. Where two testers
   disagree on bug or design question, decide by the rules in
   [`checks/evidence.md`](checks/evidence.md).
4. Grade now, with all findings side by side. Grades given during the hunt are unreliable.
5. For each bug, find the test that would have caught it, as the template describes. Do this for the
   black box findings too, since that tester never saw the code.
6. Fill [`templates/report.md`](templates/report.md), save it as `report.md` in the evidence folder,
   and reply with the grades, the blockers and majors, and the path.

Stop the servers, browsers and terminals this run started.

## 6. Act, or stop

**No:** the user picks what to fix.

**Yes:** fix the bugs with a clear cause and a clear fix. Design questions, bugs from before the
current change, and fixes with more than one good answer stay in the report for the user.

1. Load the project's own development skills, as for any change there.
2. Write the missing test first, see it fail because of the bug, then fix the bug. Leave the edits
   uncommitted.
3. After a change to a shared style, such as a colour or a token, take screenshots of every screen
   in each colour scheme, before and after, and compare them whole. It also reaches what you did not
   mean to change.
4. Update the copy and send the testers back for a re-check. They check the fixed bugs and try to
   break what the fixes touch, and nothing else. The brief lists every finding so far as one of:
   - fixed: what should happen now
   - open: known, so it needs no second report
   - decided or documented: intended, so it is no bug

   The black box tester gets the list too, in the words of the screen, without causes or files. Its
   first impression is already written down.

5. Fix what is new and send the testers back for those fixes alone. Stop at the first re-check
   without a new bug, or at the maximum: one re-check for a quick run, three for a thorough one.
   Check the fixes after the last re-check with the testers' scripts. Bugs still open then go into
   the report.
6. Add the result of each re-check to the report, and say which fixes no tester has seen.

In both cases, offer to save what section 1 worked out as `docs/agents/qa.md` when the project has
no such file. Follow the template.

## Sources of truth

- UX: the sources at the end of [`checks/ux.md`](checks/ux.md)
- [Task scenarios](https://www.nngroup.com/articles/task-scenarios-usability-testing/) and
  [better tasks](https://www.nngroup.com/articles/better-usability-tasks/), for the black box brief
- [What a subagent loads at startup](https://code.claude.com/docs/en/sub-agents)
- [Severity ratings](https://www.nngroup.com/articles/how-to-rate-the-severity-of-usability-problems/)
- [WCAG 2.2 quick reference](https://www.w3.org/WAI/WCAG22/quickref/) and the
  [ARIA keyboard guide](https://www.w3.org/WAI/ARIA/apg/practices/keyboard-interface/)
- [Web Interface Guidelines](https://vercel.com/design/guidelines)
- [Test Heuristics Cheat Sheet](https://www.ministryoftesting.com/insights/test-heuristics-cheat-sheet)
  and [FEW HICCUPPS](https://developsense.com/blog/2012/07/few-hiccupps)
