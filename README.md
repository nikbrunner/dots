# dots

A dotfiles repository linked into `$HOME` with GNU Stow, one folder per machine.

## 📚 Table of Contents

- [Overview](#overview)
- [Installation](#installation)
  - [Prerequisites](#prerequisites)
  - [Complete Machine Setup](#complete-machine-setup)
- [Usage](#usage)
  - [Core Commands](#core-commands)
  - [Sync two Macs](#sync-two-macs)
  - [Managing Configurations](#managing-configurations)
- [How It Works](#how-it-works)
  - [One Folder Per Machine](#one-folder-per-machine)
- [Black Atom Theme Integration](#black-atom-theme-integration)

## Overview

Config files and the agent setup live in this repository, and `dots link` hands them to Stow:

- `home/shared/` mirrors `~` and reaches every machine; it holds the dotfiles and the agent setup:
  global instructions, skills, hook CLIs, Claude Code glue and mods, and Pi extensions
- `home/macos/` and `home/linux/` mirror `~` and reach one machine each
- `.claude-plugin/marketplace.json` defines the `nbr` Claude Code plugin marketplace
- `scripts/install-skills.sh` restores third-party skills from `skills-lock.json` into
  `.agents/skills/` and links them into `home/shared/.agents/skills/`
- `install/` holds the bootstrap guides, the package lists, and the files that belong in `/etc`
- Stow links a whole directory as one link where a single folder owns it, and links file by file
  where several do

The agent setup has its own guide in [docs/agents.md](docs/agents.md), with the tooling conventions
in [docs/agents/AGENTS.md](docs/agents/AGENTS.md). The Node tooling at the repo root
(`package.json`, `vite.config.ts`, `tsconfig.json`) runs its checks and tests with
`npm run verify:full`.

## Installation

### Prerequisites

SSH access to GitHub via [ProtonPass](https://protonpass.github.io/pass-cli/) is required before
cloning.

### Complete Machine Setup

Follow the guide for the machine: [install/mac/README.md](install/mac/README.md) or
[install/linux/README.md](install/linux/README.md).

Both clone the repository to `~/repos/nikbrunner/dots`, install Stow, run `dots link`, and restore
the third-party skills with `scripts/install-skills.sh` or `dots pull`.

## Usage

### Core Commands

- **`dots`**: Dotfiles management (pull, push, sync, link, chores, purge). Run `dots` with no args
  for usage.
- **`dots link`**: Links the dotfiles into `$HOME` with Stow.
- **`dots pull`**: Installs missing mise and platform-native packages without upgrading existing
  packages. Add `--upgrade` to upgrade declared packages.
- **`dots push`**: Runs chores and pushes commits without changing the other Mac.
- **`dots chores`**: Refreshes the mise lock metadata and stages `config.toml` with `mise.lock`
  alongside routine changes. It does not bump fuzzy version selectors.
- **`dots clean`**: Removes `*.backup.*` files from `$HOME`.
- **`dots purge`**: Reviews undeclared Homebrew, mise, and Arch entries. Nothing is selected by
  default; removal requires explicit selection and confirmation. Use `--dry-run` to inspect
  candidates without changes.
- **`mole uninstall`**: Separate macOS application cleanup. It does not replace `dots purge` for
  package-manager entries.
- **`shiplog`**: AI-powered git operations (commit, branch). Run `shiplog --help` for usage.
- **`helm`**: External tool for multi-repo management. Invoked by `dots pull` and `dots push`.

### Sync two Macs

Run `/dots-sync` in Claude Code or Pi on either Mac. The agent compares both Macs even when Git
shows the same commit. It asks for explicit approval of one list of changes by Mac. Declining leaves
both Macs unchanged.

On each Mac, use the dots checkout at `~/repos/nikbrunner/dots` and a Rex session named `home`. Keep
these settings in local Git config:

- During [Mac setup](install/mac/README.md#3-clone-dots), set `dots.role` to `laptop` on one Mac and
  `desktop` on the other.
- Find the other Mac's label with `rex hosts`. Run `git config --local dots.peer '<label>'`.
- To leave a package alone, run `git config --local --add dots.unmanaged 'brew:<name>'`. Use
  `cask:<name>` for a cask or `mise:<name>` for a mise tool.
- For each expected system service, run `git config --local --add dots.service '<launchd-label>'`.

Without an agent, use the [`dots sync` CLI](home/shared/.local/bin/dots). It leaves other
repositories alone. Use `dots pull` for a manual update across repositories.

Each Mac returns a JSON report. Keep the reports private. They can include local settings and
installed packages.

| Mac       | Inspect without changes  | Apply approved operations                        |
| --------- | ------------------------ | ------------------------------------------------ |
| This Mac  | `dots sync inspect`      | `dots sync apply <approval> <operation>...`      |
| Other Mac | `dots sync peer inspect` | `dots sync peer apply <approval> <operation>...` |

For each `apply`, pass that Mac's latest `approval` value. It identifies the reviewed state. You
decide which entries from `operations` to approve. Pass each approved name as a separate argument.

1. Inspect both Macs. If `status` is `failed`, review `blockers` before you continue. An offline Mac
   stays `pending` until you retry.
2. Review local edits and the Git diff. Run `publish` or `fast-forward` alone, with explicit
   approval. Inspect both Macs again after each Git change.
3. Get fresh approval for setup and package changes, including each removal. If the report goes
   stale, inspect both Macs before you retry.
4. Resolve remaining `pending` items on the affected Mac. Run `livery reapply` yourself for theme
   changes because it can write to notes repositories.
5. When `operations` lists `verify`, approve it separately to record the commit and version targets
   locally. Inspect both Macs again. Both must report `verified` at the same commit.

### Managing Configurations

#### Adding a Configuration

1. Place the file at its mirrored path in `home/shared/`, `home/macos/` or `home/linux/`
2. Run `dots link`

#### Removing a Configuration

1. Delete the file from the repository
2. Run `dots link` (the link goes with it)

#### Renaming/Moving a Configuration

1. Move the file in the repository
2. Run `dots link`

#### Preview Changes

```bash
dots link --dry-run
```

## How It Works

`dots link` asks `scripts/dots/detect-os.sh` for the OS, picks the machine folder, and runs one Stow
call:

```bash
stow --restow --target "$HOME" --dir "$DOTS_DIR/home" shared macos
```

- **Folding**: a directory that one folder owns becomes a single link, so `~/.config/nvim` points at
  `home/shared/.config/nvim`. A directory that several folders contribute to stays a real directory,
  with links inside.
- **Conflicts stop the run**: Stow names what stands in the way and changes nothing.
- **Relative links**: each link points into the repository with a relative path, so the checkout can
  move.
- **Restow**: `--restow` removes the package's links and writes them again.

### One Folder Per Machine

| Folder         | Links into | Machine          |
| -------------- | ---------- | ---------------- |
| `home/shared/` | `~`        | every machine    |
| `home/macos/`  | `~`        | the Mac          |
| `home/linux/`  | `~`        | the Arch desktop |

`detect-os.sh` prints `macos` for macOS, `arch` for Arch, and `linux` for other distributions.
`dots link` maps `arch` and `linux` both to the `linux` folder.

## Black Atom Theme Integration

[Black Atom Livery](https://github.com/black-atom-industries/black-atom) owns theme provisioning.
The tracked configuration at `home/shared/.config/black-atom/livery/config.json` records the active
theme and enabled app integrations.

`dots pull` runs `livery reapply` after linking files and refreshing repositories when the
configuration contains setup data and an active theme. Run `livery apply` to choose a different
theme interactively.
