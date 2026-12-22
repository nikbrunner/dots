---
name: nbr-report-to-bob
description:
  Send Bob, Nik's digital assistant, a report on the work in this session. Use when Nik names Bob or
  asks for a report to him.
argument-hint: "[what to stress]"
compatibility: Requires Claude Code; Rex when Bob runs on another Claude account.
---

# Report to Bob

Bob is a Claude session named `Bob`. This skill sends Bob one report about the work in this session,
and Bob decides what happens with it.

## 1. Find Bob

Run `ListAgents` first and take the session named `Bob`. `ListAgents` only shows sessions under the
same Claude config dir, and Bob runs on one config for all of Nik's work, so a session on the other
account does not see it there.

Not listed and `REX_BLOCK` is set: find it in Rex, as `nbr-intercom` describes under "Find the
peer": the Rex pane labelled `Bob`, whose status line shows `[Bob]`.

No session named `Bob`: look for candidates in both lists. A candidate runs in one of Nik's notes
repos, or its name or topic points to the daily notes or the day's open or close. Show Nik the
candidates with name and repo, and send only to the one he picks. Without a candidate, tell Nik and
give him the report as text to paste.

## 2. Write the report

Gather it from this conversation and the repo, then fill the shape below. The report covers Nik's
own work:

- **Circle** is `work` when an installed circle skill for `nbr-bob` claims this repo, else
  `private`.
- **Done** is what Nik did or pushed today, one outcome per line.
- **Waiting** names who holds the next move and on what.
- **Next** lists only Nik's own tasks. Questions for a PR's author or another team, and their open
  findings, stay out: they are theirs to answer.
- Status changes others made (a ticket moved by a colleague, a review someone else left) go under
  **Heads-up**, so Bob tells Nik instead of filing them as his work.
- Every PR and ticket carries its title and full URL.

```text
Report from <this session's name> (<repo path>, <branch>).

Circle: <private | work>
What: <repo> <PR or ticket title>
  <PR URL>
  <ticket URL>
Done today:
  - <outcome>
Waiting: <who> for <what> | nothing
Next for Nik:
  - <task> | none
Heads-up: <changes others made> | none
```

Done when every line of the shape is filled or says none, and nothing in it is someone else's task.

## 3. Send and settle

Send the report straight to Bob with `SendMessage`. Use `rex send` and `rex send-key Enter` only for
a Bob found in a Rex pane, and wait for its reply with `rex capture` as `nbr-intercom` describes;
`rex send` cuts long reports off. Bob confirms the report or asks questions. Answer its questions
from this session's context, asking Nik only what neither session can know. Done when Bob confirms;
pass that one line on to Nik.
