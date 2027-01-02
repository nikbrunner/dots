---
name: repo-agent-tooling
description:
  Add, change or remove an agent capability in dots, an MCP server, hook, plugin, extension or
  skill, wired for Claude Code, Codex and Pi. Use when a task touches agent tooling in this repo, or
  ask when one harness has no equivalent.
---

# Agent tooling

Wire Claude Code, Codex and Pi in the same change. When one harness has no equivalent, or its shape
is unclear, ask Nik before guessing.

This skill covers MCP servers, hooks, plugins or extensions and skills. Plain config files under
`home/shared/` belong to `repo-manage-dots`.

Paths starting with a dot below are relative to `home/shared/` unless marked as repo paths.
`dots link` links them into `~`. Codex caches installed plugins, so check changes in a fresh
session.

## Where each kind lives

| Kind                | Claude Code                                  | Codex                                  | Pi                                         |
| ------------------- | -------------------------------------------- | -------------------------------------- | ------------------------------------------ |
| MCP server          | `.claude/mcp.json`                           | `.codex/mcp.config.toml`               | `.pi/agent/mcp.json`                       |
| Hook                | `.claude/settings.json` and `.claude/hooks/` | `.codex/hooks/hooks.json` and adapters | `.pi/agent/extensions/`                    |
| Plugin or extension | `.claude/mods/`                              | `.agents/plugins/marketplace.json`     | `.pi/agent/settings.json` or `extensions/` |
| Skill               | `.agents/skills/<name>/SKILL.md`             | Same directory                         | Same directory                             |

## Adding a capability

1. Check all three harnesses first. Look for an equivalent in the files above. Say what you found
   before changing anything.
2. Add the shared piece where it belongs: hook logic in `home/shared/.agents/hooks/`, the skill
   folder, or the plugin folder. Put MCP servers in each harness's server list.
3. Wire all three harnesses. When one harness cannot express the capability, or needs a different
   shape you are not sure about, stop and ask whether to skip it, choose another tool, or wire only
   that harness. Do not install a partial substitute silently.
4. Check it:
   - Hook or extension code: `npm run verify:full` from the dots repo root.
   - New files or settings: run `dots link` so new links exist, then run the command or reload the
     harness.
   - Refresh changed Codex plugins. Check hook trust in `/hooks` before testing in a fresh session.
   - Keep JSON and TOML valid. Use `jq` on the JSON files.
5. Report which harnesses got the change and which were skipped.

## Hooks

Follow the contract and exit codes in `docs/agents/AGENTS.md`. Put each TypeScript rule in
`home/shared/.agents/hooks/` with a pure `check()` and a test beside it. Claude Code and Codex call
`~/.agents/hooks/run`. Keep adapters in each harness's hooks directory. Pi extensions import
`check()` directly.

## Skills, plugins and MCP

- Keep each skill in one folder under `home/shared/.agents/skills/`. All three read
  `~/.agents/skills`.
- List Claude plugins with a `.claude-plugin/plugin.json` in the repo's
  `.claude-plugin/marketplace.json`. The Codex marketplace lists `hooks@nbr-codex`. Look for the Pi
  equivalent as a package or extension.
- For a shared MCP server, edit all three server lists. Put options specific to one harness in its
  own list. After editing the Codex list, update the matching tables in both local `config.toml`
  files. ChatGPT desktop reads the personal copy. Follow the
  [Codex setup](../../../docs/agents.md#codex-cli-and-chatgpt). Check the server in fresh `cc`,
  `cx personal`, `cx work` and Pi sessions.
- Keep Codex credentials, project trust and machine paths in local settings. Leave OpenCode out of
  dots.
