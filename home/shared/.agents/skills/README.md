# Skills

Global agent skills, read by Pi through `~/.agents/skills`. Stow links this folder at
`~/.agents/skills`, `~/.claude/skills` and `~/.claude-work/skills`. Neither agent loads this file:
Claude Code reads `*/SKILL.md`, and Pi ignores root `.md` files here.

Skills Nik wrote carry the `nbr-` prefix, and each `name` matches its directory. They live in this
folder itself (`home/shared/.agents/skills/`), so a new one is in place as soon as its folder exists.
The third-party skills they build on are links. [`skills-lock.json`](../../../../skills-lock.json)
records each source, and [`scripts/install-skills.sh`](../../../../scripts/install-skills.sh) links
them in here; `dots pull` runs it too. `plannotator-*` come from the Plannotator installer, and my
work skills link in from my work agents repo; `tldraw-offline` and `terminal-browser` belong to their
apps.

## Map

The map of how the skills call each other lives in the
[agent README](../../../../docs/agents.md#how-they-work-together).

## Adding a skill

Use the installed `skill-creator` and `writing-for-agents` skills. A personal skill gets the `nbr-`
prefix; a new convention is a topic in `nbr-repo-conventions` with a block in its
`AUDIT_CHECKLIST.md`, not a new skill. Update that map when a skill or an arrow changes.
