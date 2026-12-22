# QA file template

The default for `docs/agents/qa.md` in a project. It holds what a tester can't find out in a minute.
Every section is optional: leave out what the README already says, and link to it.

```markdown
# QA

## App

<One or two sentences: what it is, who uses it, how often.>

## Start

- Start with test data: `<command>`, answers on `<address>`
- It is ready when: <what is on the screen, or a line in the log>
- Reset the data: `<command>`
- Stop the server and bring it back on the same data: `<commands>`
- Sign in: <the test account's name, and where its password lives; never the password itself>

## Tasks

<Three to five, most important first, as goals without steps.>

1. <A reviewer approves every screenshot of a change.>

## Risky

- <A part that broke before, or that is hard to get right, and why>

## Known and intended

- <What looks like a bug and isn't, or is known and open, with its ticket>

## Checklists

- Design guide: <path or link>
- <The project's own UX or UI checklists>

## Conditions

- Window sizes: <the ones its users have>
- Browsers or terminals: <the ones that must work>
- Colour schemes: <light, dark>

## Hands off

- <What a tester must never click, send or change>
```
