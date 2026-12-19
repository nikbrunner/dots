---
name: repo-agent-tooling
description:
  Add, change or remove an agent capability in dots, an MCP server, hook, plugin, extension or
  skill, wired for Claude Code and Pi together. Use when a task touches agent tooling in this repo,
  or ask when one harness has no equivalent.
---

# Agent tooling

Agent capabilities in this repo are wired for Claude Code and Pi in the same change. When one
harness has no equivalent, or its shape is unclear, ask Nik before guessing.

This skill covers MCP servers, hooks, plugins or extensions and skills. Plain config files under
`home/shared/` belong to `repo-manage-dots`.

Everything lives under `home/shared/` at the path it takes in `~`. `dots link` keeps the two in
sync, so a repo edit is live through the link.

## Where each kind lives

| Kind                | Claude Code                                                                                                                                         | Pi                                                                                                                         |
| ------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| MCP server          | `home/shared/.claude/mods/mcp/.mcp.json`, the `mcp@nbr` plugin                                                                                      | `home/shared/.pi/agent/mcp.json`                                                                                           |
| Hook                | rule CLI in `home/shared/.agents/hooks/<rule>.ts` with its test; entry in `home/shared/.claude/settings.json`; glue in `home/shared/.claude/hooks/` | import the same `check()` from an extension in `home/shared/.pi/agent/extensions/`                                         |
| Plugin or extension | `home/shared/.claude/mods/<name>/` with `.claude-plugin/plugin.json`, listed in `.claude-plugin/marketplace.json`                                   | package entry in `home/shared/.pi/agent/settings.json` (`packages`) or an extension in `home/shared/.pi/agent/extensions/` |
| Skill               | `home/shared/.agents/skills/<name>/SKILL.md`                                                                                                        | the same directory; Pi reads it natively                                                                                   |

## Adding a capability

1. Check both harnesses first: read the files above and find whether the capability exists in one of
   them or has an equivalent. Say what you found before changing anything.
2. Add the shared piece once where it belongs: hook logic in `home/shared/.agents/hooks/`, the MCP
   server entry, the skill folder, or the plugin folder.
3. Wire Claude Code and Pi. When one harness cannot express the capability, or needs a different
   shape you are not sure about, stop and ask whether to skip it, choose another tool, or wire only
   that harness. Do not install a partial substitute silently.
4. Check it:
   - Hook or extension code: `npm run verify:full` from the dots repo root.
   - New files or settings: run `dots link` so new links exist, then run the command or reload the
     harness.
   - JSON and TOML stay valid; `jq` on the JSON files.
5. Report which harnesses got the change and which were skipped.

## Hooks

The contract, file layout and exit codes are in `docs/agents/AGENTS.md`. Follow them: one TypeScript
CLI per rule in `home/shared/.agents/hooks/`, a pure `check()` with a test beside it, and thin glue
for each harness: Claude's registration in `settings.json` plus a file in
`home/shared/.claude/hooks/`, Pi's extension in `home/shared/.pi/agent/extensions/` importing
`check()` directly.

Settings entries call `~/.agents/hooks/run <rule>` and glue paths use `~/.claude/hooks/...`. Those
home paths belong to the links from `home/shared/.agents/hooks/` and `home/shared/.claude/hooks/`.

## Skills, plugins and MCP

- A skill is one folder with `SKILL.md` under `home/shared/.agents/skills/`; both harnesses read it
  through `~/.agents/skills`.
- A Claude plugin goes under `home/shared/.claude/mods/` with an entry in
  `.claude-plugin/marketplace.json`. Look for the Pi equivalent as a package or extension and wire
  both.
- MCP servers are listed for both: Claude in the `mcp` plugin's `.mcp.json`, Pi in
  `home/shared/.pi/agent/mcp.json`. Keep the server name and definition aligned, adapting only the
  fields each harness needs.

Only Claude Code and Pi are supported harnesses. Do not add Codex or OpenCode config.
