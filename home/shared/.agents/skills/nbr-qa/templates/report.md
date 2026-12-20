# Report template

## Severity of a finding

Weigh how often it happens, how much it hurts, and whether it keeps annoying once the user knows it.

| Severity | Meaning                                                                     |
| -------- | --------------------------------------------------------------------------- |
| Blocker  | The user can't finish a main task, or loses more than a few minutes of work |
| Major    | The user gets stuck, misled or annoyed often, or loses a little work        |
| Minor    | The user notices, and gets on with it                                       |
| Cosmetic | Only a careful eye notices                                                  |

Design questions get no severity and don't count for the grade. They are decisions for the user.

## Grade of an area

UX, UI and function each get the grade of their worst bug. The rule is fixed, so two runs with the
same scope compare. Never average them into one score: it would hide a D behind an A.

| Grade | Worst bug in the area |
| ----- | --------------------- |
| A     | None, or cosmetic     |
| B     | Minor                 |
| C     | Major                 |
| D     | Blocker               |

Mark a grade as partial when a main part of the area was not tested. An area nobody checked gets a
dash.

## The test that would have caught it

For each bug, name one of these:

- **Missing test:** the level (unit, component or end-to-end), the file it belongs in, and what it
  asserts. Take the lowest level that fails because of the bug.
- **Blind test:** a test that covers the case and still passed, and why it missed the bug.
- **No test:** with the reason, such as a matter of taste.

Let one test cover several bugs of the same kind, and list the bugs it covers.

## The report

```markdown
# QA report: <app>, <date>

| Area     | Grade | Blocker | Major | Minor | Cosmetic |
| -------- | ----- | ------- | ----- | ----- | -------- |
| UX       |       |         |       |       |          |
| UI       |       |         |       |       |          |
| Function |       |         |       |       |          |

<Two or three sentences: what hurts most, and what to do first.>

Run: <testers, checks, intensity, browser or terminal, version or commit>

## Bugs

### 1. <What a person notices> · <severity> · <area>

- Steps: <from a fresh start, with window size, browser and colour scheme>
- Happens: <...>
- Should happen: <...>
- Evidence: <absolute path, or the numbers>
- Cause: <file:line, confirmed or a guess>
- Would have caught it: <test>

## Design questions

- <What, what it costs the user, and one suggestion>

## Missing tests

| Test | Level | File | Covers |
| ---- | ----- | ---- | ------ |

## Coverage

- Fine: <what was checked, and what was seen>
- Not tested: <what, and why>
```
