# AGENTS.md

Claude Code, Codex and Pi share the instructions in `home/shared/.agents/AGENTS.md`. This file adds
the conventions for dots.

## Repository Overview

A symlink-based dotfiles repository for macOS and Arch Linux. It is also the single home for my
agent setup: global instructions, skills, hook CLIs, Claude Code mods, Codex hooks and Pi
extensions. Configuration files live in this repository and are linked to their expected home
directory locations by Stow.

## Directory Structure

```
dots/
├── home/
│   ├── shared/           # Everything that mirrors ~: dotfiles and agent config
│   ├── macos/            # macOS-specific configs
│   └── linux/            # Configs for the Arch desktop
├── .agents/              # Project skills for this repo
├── .claude-plugin/       # nbr plugin marketplace manifest
├── docs/
│   ├── agents.md         # Agent setup README
│   ├── agents/AGENTS.md  # Agent tooling guide
│   └── assets/           # Images for the docs
├── scripts/              # Runtime management scripts and install-skills.sh
├── install/              # Machine bootstrap & dependency management
├── package.json          # Node checks for the moved TypeScript
├── package-lock.json
├── vite.config.ts
├── tsconfig.json
└── skills-lock.json      # Third-party skills manifest
```

## Commands

- **`dots`**: Dotfiles management. Run `dots` with no args for usage. See
  `home/shared/.local/bin/dots`.
- **`bob_ask`**: Rex action Bob uses to ask Nik in the command palette (`rex do bob_ask --args -`),
  prints the answer as JSON. See `home/shared/.config/rex/bob_ask.lua`.
- **`bob-ask`**: native question dialog, prints the answer as JSON. See
  `home/shared/.local/bin/bob-ask`.
- **`ai-logins`**: lists the AI logins on this machine with their plan and billing. `--json` is for
  agents, `--login` offers to log in. See `home/shared/.local/bin/ai-logins`.
- **`shiplog`**: AI-powered git operations (commit, branch). Run `shiplog --help` for usage. See
  [nikbrunner/shiplog](https://github.com/nikbrunner/shiplog).
- **`helm`**: External tool for multi-repo management (pull, push, status, rebuild). Invoked by
  `dots pull` and `dots push`.
- **`npm run verify:full`**: Checks formatting, lint, types and tests for the hooks and extensions.
  Run it after changing any TypeScript.

When sorting a dirty working tree into commits, run `dots chores` last, after the real changes are
committed. It stages its files whole and commits them as one routine commit, so run earlier it would
sweep real edits in those files along. What counts as routine is the `dots_stage_*` list in
`cmd_chores`.

Full machine setup: follow `install/mac/README.md` or `install/linux/README.md`.

## Symlink Configuration

`dots link` creates the runtime directories that carry state (`~/.claude`, `~/.claude-work`,
`~/.codex`, `~/.codex-work`, `~/.pi/agent`, `~/.config`, `~/.local/bin`), then links every file
where it sits in the repo: `home/shared/` reaches every machine, `home/macos/` the Mac,
`home/linux/` the Arch desktop. Stow does the work and writes relative links, folding a whole
directory into one link where a single package owns it.

`dots clean` removes `*.backup.*` files from the directories the packages write into.

### Managing Configurations

**Add**: Place file in `home/shared/`, `home/macos/` or `home/linux/` → `dots link`

**Remove**: Delete file → `dots link` (cleans the broken link)

**Move/Rename**: Move file in repo → `dots link`

## Architecture

### Script Sourcing Chain

The `dots` CLI sources shared libraries:

1. `scripts/log.sh`: logging functions (`log_section`, `log_success`, `log_warning`, `log_error`,
   `log_info`), plus `has_gum`, `confirm`, `choose` helpers. Uses `gum` for enhanced output when
   available.
2. `scripts/dots/lib.sh`: config loading (`load_config`), git URL parsing, repo state detection, and
   automated chore staging functions. Each stages its files; `cmd_chores` rolls them into one
   commit.
3. `scripts/dots/packages.sh`: mise tools, mise bootstrap packages, Homebrew, and Arch package
   installation and confirmation-gated purge.

`lib.sh` requires `DOTS_DIR` to be set before sourcing and reads helm config from
`~/.config/helm/config.yml` for `REPOS_BASE_PATH`.

### Agent Tooling

The agent setup lives under `home/shared/` at the paths it links to in `~`:

- `home/shared/.agents/AGENTS.md`: global instructions, linked as `~/.claude/CLAUDE.md`,
  `~/.codex/AGENTS.md` and `~/.pi/agent/AGENTS.md`
- `home/shared/.agents/skills/`: personal skills and the third-party skill links
- `home/shared/.agents/hooks/`: shared hook rule CLIs, `run`, `lib/` and tests
- `home/shared/.claude/`: Claude Code `settings.json`, `mcp.json`, `keybindings.json`, `hooks/`
  glue, `statusline/`, `mods/` (`dash`, `play`) and `agents/`, the subagent definitions
- `home/shared/.claude-work/`: links for the work Claude config dir
- `home/shared/.codex/`: instructions, Basic Memory profile, MCP servers and hooks for Codex CLI and
  ChatGPT desktop. Keep credentials, project trust and machine settings outside Git.
- `home/shared/.codex-work/`: links to the shared `AGENTS.md`, `basic-memory.json` and
  `mcp.config.toml`
- `home/shared/.agents/plugins/marketplace.json`: Codex marketplace for `hooks@nbr-codex`. See
  [setup](docs/agents.md#codex-cli-and-chatgpt).
- `home/shared/.pi/agent/`: Pi settings, MCP, keybindings and `extensions/`
- `.claude-plugin/marketplace.json`: `nbr` marketplace manifest for `home/shared/.claude/mods/*`
- `scripts/install-skills.sh`: restores third-party skills from `skills-lock.json` into repo-root
  `.agents/skills/` and links them into `home/shared/.agents/skills/`; `dots pull` runs it
- `.agents/skills/`: installed third-party skills, and the project skills for this repo:
  `repo-manage-dots` adds or removes config files in the home tree; `repo-agent-tooling` wires MCP
  servers, hooks, plugins, extensions and skills for Claude Code, Codex and Pi
- `docs/agents.md`, `docs/agents/AGENTS.md`: agent setup README and tooling guide

### Black Atom Theme Integration

Black Atom Livery owns theme provisioning. The tracked
`home/shared/.config/black-atom/livery/config.json` records the active theme and enabled app
integrations; `dots pull` reapplies it after repository refreshes when setup data and an active
theme are present.

## Key Files

- `home/shared/.agents/AGENTS.md`: Canonical global agent instructions
- `home/shared/.agents/skills/`: Agent skills, including third-party links restored by
  `scripts/install-skills.sh`
- `home/shared/.agents/hooks/`: Shared hook rule CLIs, `run`, `lib/` and tests
- `home/shared/.claude/`: Claude Code settings, hooks glue, statusline and mods
- `home/shared/.codex/hooks/`: Codex plugin, hook registrations, adapters and tests
- `home/shared/.pi/agent/`: Pi settings, MCP, keybindings and extensions
- `home/shared/.local/bin/dots`: Main CLI implementation (dispatcher + `cmd_pull`, `cmd_push`,
  `cmd_chores`, `cmd_link`)
- `scripts/dots/lib.sh`: Shared library (config loading, repo helpers, chore staging functions)
- `scripts/dots/packages.sh`: Package installation, inventory, and confirmation-gated purge
- `scripts/dots/detect-os.sh`: OS detection (`macos`, `arch`, `linux`)
- `scripts/install-skills.sh`: Restores third-party skills from `skills-lock.json` and links them
  into `home/shared/.agents/skills/`
- `scripts/log.sh`: Shared logging/UI functions
- `.claude-plugin/marketplace.json`: `nbr` Claude Code plugin marketplace manifest
- `docs/agents.md`, `docs/agents/AGENTS.md`: Agent setup README and tooling guide
- `package.json`, `vite.config.ts`, `tsconfig.json`: Node checks and tests for the hook, glue and
  extension TypeScript (`npm run verify:full`)
- `install/mac/Brewfile`, `install/linux/pkglist.txt`: OS-specific native packages
- `home/shared/.config/mise/config.toml`: Cross-platform CLI tools + runtimes (via mise), plus Mac
  apps without a Homebrew cask under `[bootstrap.packages]`

## Environment Variables

- `DOTS_DIR`: Override dots directory (default: `~/repos/nikbrunner/dots`)
- `BLACK_ATOM_DIR`: Override Black Atom repos directory (default: `~/repos/black-atom-industries`)
- `ANTHROPIC_API_KEY`: Required for shiplog's `--smart` commands with the `anthropic` provider

## Shell Conventions

- All scripts use `set -e` (exit on error)
- `yq` is required for YAML parsing (helm config)
- `gum` is optional but enhances UI (confirmations, spinners, styled output)
- Scripts are linted with `shellcheck`

## Agent skills

### Issue tracker

Track issues and specs in GitHub Issues for `nikbrunner/dots`. Before tracker operations, read
`docs/agents/issue-tracker.md`.
