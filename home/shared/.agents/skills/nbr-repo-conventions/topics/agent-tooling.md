# Agent tooling

How a repository tells coding agents what they need: one instruction file, project skills, and
enforcement. Tool details live in [`agent-tooling/claude-code.md`](agent-tooling/claude-code.md) and
[`agent-tooling/pi.md`](agent-tooling/pi.md). For Codex, see the guides to
[instructions](https://learn.chatgpt.com/docs/agent-configuration/agents-md) and
[skills](https://learn.chatgpt.com/docs/build-skills).

## Layout

```
<repo>/
├── AGENTS.md                # canonical instructions, read by Claude Code, Codex and Pi
├── .agents/skills/<name>/   # canonical project skills, SKILL.md per directory
└── .claude/skills           # relative symlink → ../.agents/skills
```

- `AGENTS.md` and `.agents/skills/` are agent-neutral and canonical. Agent-specific config lives
  only in that agent's own directory: `.claude/settings.json`, `.codex/config.toml`,
  `.pi/settings.json`, `.pi/extensions/`.
- `.claude/skills` is a relative symlink, so it survives clones and worktrees. Codex and Pi discover
  `.agents/skills/` directly.
- `AGENTS.md` is the only instruction file. All three read it natively, so a repo needs no
  `CLAUDE.md`. Once a `CLAUDE.md` is anywhere in the chain from the working directory up, Claude
  Code ignores `AGENTS.md` in every folder that has no `CLAUDE.md`, including parent folders such as
  an org-level file.
- Each skill's `name` matches its directory. Project skills carry the `repo-` prefix
  (`repo-commit`); personal global skills carry `nbr-`.

## AGENTS.md

Lean: about 50 lines, holding only what an agent would get wrong without it. The decision test for
every line: _would the agent make a costly mistake without this, or would it just need to read a
file first?_ When reading a file is enough, the line goes.

Discoverable from the repo, so it stays out:

- dev commands (`package.json`, `Makefile`, `deno.json`, `mise.toml`)
- runtime versions (`.nvmrc`, `.tool-versions`, `engines`)
- path aliases, lint and format config, test setup
- generated files a framework explains (route trees)
- architecture already written up in `docs/`

What stays: the project's identity and constraints, unwritten conventions, the reason behind a
non-obvious choice, gotchas, and pointers to skills and docs with the condition for reading them.

## Where an instruction belongs

| Kind                                                            | Home                                           |
| --------------------------------------------------------------- | ---------------------------------------------- |
| Always-on context: identity, constraints, core principles       | `AGENTS.md`                                    |
| A workflow or domain knowledge needed only for some tasks       | A skill in `.agents/skills/`                   |
| A deterministic rule ("never X", "always Y") a script can check | A Claude Code or Codex hook, or a Pi extension |
| Anything discoverable, duplicated, or stale                     | Nowhere                                        |

When only the human should start a skill, set `disable-model-invocation: true` in the front matter.
Codex also needs `allow_implicit_invocation: false` under `policy` in the skill's
`agents/openai.yaml`. For skills the agent should choose on its own, name the triggers in the
description.

## Agent hooks

- Read the host's current hook docs before adding or adapting a hook:
  [Claude Code](https://code.claude.com/docs/en/hooks) or
  [Codex](https://learn.chatgpt.com/docs/hooks).
- Read existing registrations first. When the project already covers an event, adapt that
  registration instead of stacking a second hook on it.

## Feedback loops

An agent works best against fast, deterministic checks: a typecheck script, a lint, Git hooks with
fast checks on pre-commit and the CI-parity pass on pre-push (the [`git`](git.md) topic).

## Health

A setup drifts like code. Signs to look for: `AGENTS.md` lines the decision test removes, skills
naming removed files or APIs, two skills or a skill and `AGENTS.md` saying the same thing,
enforcement for tools the repo no longer uses, and project areas with recurring agent mistakes and
no skill.
