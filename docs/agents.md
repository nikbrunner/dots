# Agent setup

My agent setup: skills for Claude Code, Codex, Pi and anything else that reads `SKILL.md`, Claude
Code mods, and the config of the agents I run. The skills encode how I plan, commit, open PRs and
set up repos, so they are opinionated by design. Take what fits.

> [!TIP]
> Want to use parts of this with your own agent? Paste it
> [these instructions](#instructions-for-agents).

## Contents

- [Instructions for agents](#instructions-for-agents)
- [What is here](#what-is-here)
- [Install the skills](#install-the-skills)
- [My machines](#my-machines)
  - [Third-party skills](#third-party-skills)
- [Codex CLI and ChatGPT](#codex-cli-and-chatgpt)
- [Skills](#skills)
  - [How they work together](#how-they-work-together)
  - [Engineering](#engineering)
  - [Personal](#personal)
- [Mods](#mods)
  - [dash](#dash)
  - [play](#play)
  - [Installing mods](#installing-mods)
  - [Third-party mods](#third-party-mods)
- [Claude Code settings](#claude-code-settings)
  - [Status line](#status-line)
- [License](#license)

## Instructions for agents

To have your coding agent set up parts of this repo for you, paste this into it:

```text
Read https://github.com/nikbrunner/dots, starting with docs/agents.md, and help me adopt parts of it into my own setup. It is Nik's personal setup, so I take pieces of it, and my own config stays mine.

1. Ask which pieces I want, and read what I already have: my settings.json, skills and plugins.
2. Show the changes you plan, including anything of mine that would change, and wait for my yes.
3. Make the changes, then check that each piece works.

For each piece:

- Skills: use the commands under "Install the skills", and first install what each skill's compatibility field requires.
- Mods: use the commands under "Installing mods".
- Settings: merge the keys I choose into my settings.json and keep my existing values unless I say otherwise. Read home/shared/.claude/settings.json only for reference, since its paths and pass:// secret references work only on Nik's machines.
- Status line: follow "Status line". It needs a clone, so ask me where to put it, and replace ~/repos/nikbrunner/dots with that path.
- Instructions: treat home/shared/.agents/AGENTS.md as a source of ideas. It describes Nik, so adapt what I like into my own file.

Everything else installs without a clone. Clone dots only for the status line, or if I want to edit the skills or mods.

dots link and scripts/install-skills.sh are for Nik's machines, and they replace global config with links into this repo. Use them only if I explicitly want the whole setup, after showing me what dots link --dry-run would change.
```

## What is here

| Folder                                                                | Holds                                                                  |
| --------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| [`home/shared/.agents/hooks`](../home/shared/.agents/hooks)           | The logic of every hook, one rule per TypeScript CLI                   |
| [`home/shared/.claude/mods`](../home/shared/.claude/mods)             | The `dash` and `play` plugins in the `nbr` marketplace for Claude Code |
| [`home/shared/.claude/statusline`](../home/shared/.claude/statusline) | A Claude Code status line for subagents and the hooks that feed it     |
| [`home/shared/.codex`](../home/shared/.codex)                         | Codex instructions, MCP servers, hooks and Basic Memory settings       |
| [`home/shared`](../home/shared)                                       | Agent config that mirrors `~` for Claude Code, Codex and Pi            |

The Node tooling at the repo root (`package.json`, `vite.config.ts`, `tsconfig.json`) runs the
checks and tests for the hooks, Claude Code and Codex glue and Pi extensions with
`npm run verify:full`. The [agent tooling guide](agents/AGENTS.md) covers how hook logic and glue
are laid out.

## Install the skills

> [!NOTE]
> Every skill I publish here starts with `nbr-`. That prefix is a namespace: my skills sit together
> in the `/` menu, you can find them by typing `/nbr`, and names like `/commit` stay free for yours.
> I wish more third-party skills did this.

The skills sit in [`home/shared/.agents/skills`](../home/shared/.agents/skills), next to the
third-party skills linked there. [The skills README](../home/shared/.agents/skills/README.md)
describes the folder, and [Skills](#skills) lists what each one needs installed first.

All of mine:

```sh
npx skills add nikbrunner/dots --full-depth --skill 'nbr-*'
```

One skill:

```sh
npx skills add nikbrunner/dots --full-depth --skill nbr-git-commit
```

`npx skills add nikbrunner/dots --full-depth --list` shows every skill in the repo with its
description, the third-party ones included.

## My machines

My machines run from a clone of this repo. Before the first link, move any standalone
`~/.codex/AGENTS.md` and `~/.codex/basic-memory.json` aside as backups. `dots link` links the config
into `~`, and `scripts/install-skills.sh` restores the third-party skills:

```sh
git clone https://github.com/nikbrunner/dots ~/repos/nikbrunner/dots
~/repos/nikbrunner/dots/home/shared/.local/bin/dots link
~/repos/nikbrunner/dots/scripts/install-skills.sh
```

`dots pull` runs both steps along with package installation and repository refreshes.

- `dots link` runs one Stow call over `home/shared/` and the machine folder. `~/.agents` links to
  `home/shared/.agents`, and the files in `home/shared/.claude` and `home/shared/.pi/agent` link
  into `~/.claude` and `~/.pi/agent`. A new `nbr-` skill needs no run: it lives in
  `home/shared/.agents/skills`, and `~/.agents` already reaches it.
- `scripts/install-skills.sh` installs the third-party skills from `skills-lock.json` into the
  tracked `.agents/skills/` at the repo root and links each one into `home/shared/.agents/skills/`.
  It removes links whose skill no longer exists and never replaces a real file or directory.

Run `scripts/install-skills.sh` again after updating `skills-lock.json`, and `dots link` after
changing a file or link in the home tree.

On the Mac, start Claude Code with `cc` and Codex CLI with `cx`. The
[shell functions](../home/shared/.zshrc) select the work login in the work repos directory and the
personal login elsewhere. Pass `work` or `personal` first to choose a login, as in `cx work` or
`cc personal`.

`cc` passes `--mcp-config ~/.claude/mcp.json` for both logins. `cx` sets `CODEX_HOME` to `~/.codex`
for personal or `~/.codex-work` for work. It passes the remaining arguments to Codex unchanged. Stow
links `AGENTS.md`, `basic-memory.json` and `mcp.config.toml` into both homes. Sign in to the work
account with `cx work login`.

### Third-party skills

The third-party skills I use, including the ones these skills depend on, are recorded in
`skills-lock.json` at the repo root. `scripts/install-skills.sh` restores them into
`.agents/skills/` and links them next to mine. Manage them from the repo root, then commit the lock
together with the skill files and links:

```sh
npx skills add <source> --skill <name> -a pi      # -a pi installs into .agents/skills
npx skills update -p
npx skills remove <name>
```

## Codex CLI and ChatGPT

Stow links `~/.codex/AGENTS.md` to the same instructions Claude Code and Pi use. Codex reads
`~/.agents/skills` directly. Keep credentials, project trust and machine paths in local settings.
Codex CLI reads `config.toml` in the selected home. ChatGPT desktop shares the personal config.

1. Move any standalone `~/.codex/AGENTS.md` and `~/.codex/basic-memory.json` aside before linking.
   Compare the backups with the files in [the Codex folder](../home/shared/.codex).
2. Back up any existing `~/.codex/config.toml` and `~/.codex-work/config.toml` outside the repo. Run
   `dots link` to create both homes and link the tracked files. Copy the `[mcp_servers.*]` tables
   from [mcp.config.toml](../home/shared/.codex/mcp.config.toml) into both files. When the tracked
   list changes, update its tables by hand in both copies. Remove entries for servers it drops. Keep
   other servers and account settings. Disable any Basic Memory or dots plugin that also supplies
   MCP servers. Keep the Rex hooks in `~/.codex/hooks.json`.
3. Run these commands from the dots checkout after setting up the local Basic Memory project
   `memory` and signing in to Codex.

   ```sh
   for account in personal work; do
     cx "$account" plugin marketplace add "$HOME"
     cx "$account" plugin marketplace add https://github.com/DietrichGebert/ponytail.git
     cx "$account" plugin add hooks@nbr-codex
     cx "$account" plugin add ponytail@ponytail
   done
   ```

4. Install the
   [Basic Memory skills](https://github.com/basicmachines-co/basic-memory/tree/v1.1.0/plugins/codex/skills)
   once in Bash or Zsh. `hooks@nbr-codex` calls the installed `basic-memory` CLI for startup context
   and checkpoints.

   ```sh
   python3 ~/.codex/skills/.system/skill-installer/scripts/install-skill-from-github.py \
     --repo basicmachines-co/basic-memory --ref v1.1.0 \
     --path plugins/codex/skills/bm-{checkpoint,orient,writing,decide,remember,status}
   mkdir -p ~/.codex-work/skills
   ln -s ~/.codex/skills/bm-{checkpoint,orient,writing,decide,remember,status} ~/.codex-work/skills/
   ```

5. Open `/hooks` in `cx personal`, then in `cx work`. Review the
   [commands](../home/shared/.codex/hooks/hooks.json) and trust the ones you want to run in each
   home. Codex skips untrusted hooks. Desktop shows them in **Settings > Hooks**. Check that Basic
   Memory has one `SessionStart` hook and one `PreCompact` hook. Check that each Rex hook appears
   once where installed.
6. In fresh `cx personal` and `cx work` sessions, check that `/mcp` lists one `basic-memory` server.
   Use `/mcp login <name>` for servers that need a login. Ask Codex to find a known Things task and
   read a known note in the `memory` project.

After changing the hook manifest, run `cx personal plugin add hooks@nbr-codex` and
`cx work plugin add hooks@nbr-codex`. Review the changed hooks in both homes. The checks run from
the linked TypeScript files. Once trusted, the shell hook blocks force pushes and Git commands that
skip hooks. Run those by hand when intended.

For long tasks, enter `/goal` and the task in Codex CLI. In ChatGPT desktop, enable
[Persistent mode](https://learn.chatgpt.com/docs/long-running-work) under **Settings > General**.
Choose a supported model and select **∞**. Pi's `/goal --verify` accepts a check command. In Codex,
give the check and the stopping condition in the prompt. While the CLI is working, press **Enter**
to steer it or **Tab** to queue the next request.

On mobile, a cloud chat uses the tools connected to that account.
[Skills bundled in account plugins](https://learn.chatgpt.com/docs/build-skills) can run there. The
Mac's standalone skills, local hooks and shell commands stay on the Mac. Things Cloud's
`CreateOrUpdateItems` tool describes its write access. It can add to-dos and update known IDs.
Search and list access need
[local Things on the Mac](https://culturedcode.com/things/support/articles/8842121/).
[Remote connections](https://learn.chatgpt.com/docs/remote-connections) let the phone use the Mac's
setup while the Mac is awake and connected.

## Skills

Each skill names its own requirements in the `compatibility` field of its `SKILL.md`.

### How they work together

Arrows are references written in the skill files. Solid boxes are skills in this repo. The dashed
box is my work skills, which live in a private repo and build on these.

```mermaid
flowchart LR
  subgraph user["This repo"]
    bob["nbr-bob<br/>the day, reports, load, handing out"]
    report["nbr-report-to-bob<br/>any session reports in"]
    dispatch["nbr-dispatch<br/>an agent in a session, and its teardown"]
    review["nbr-review-pr<br/>GitHub PRs"]
    commit["nbr-git-commit<br/>one commit"]
    buckets["nbr-git-commit-buckets<br/>a dirty tree"]
    rebuild["nbr-git-commit-rebuild<br/>a run of commits"]
    conventions["nbr-repo-conventions<br/>topics"]
    rsetup["nbr-repo-setup"]
    raudit["nbr-repo-audit"]
    activity["nbr-activity<br/>one day's activity"]
    nlog["nbr-log<br/>private daily note"]
    things["nbr-changelog-things"]
    voice["nbr-voice<br/>replies and drafts"]
    plan["nbr-plan"]
    pr["nbr-create-pr"]
    qa["nbr-qa<br/>testers in a running app"]
    second["nbr-second-opinion<br/>a model from another provider"]
  end
  work["work skills<br/>private repo"]
  report --> bob
  bob -- reviews, tasks, teardown --> dispatch
  bob -- names in the brief --> review
  bob --> nlog
  bob --> activity
  work -. extends .-> review
  work -. adds a circle .-> bob
  review -- reads --> conventions
  review -- offers --> qa
  review -- offers --> second
  plan -- offers --> second
  rebuild --> buckets --> commit
  rsetup -- reads --> conventions
  raudit -- runs against --> conventions
  nlog --> activity
  things --> activity
  bob --> voice
  plan --> voice
  pr --> voice
  classDef private stroke-dasharray: 5 5
  class work private
```

#### Voice

`nbr-voice` holds how agents talk to me and how prose in my name reads, with a rewrite pass that
`nbr-plan`, `nbr-create-pr` and Bob run on their drafts. Its rules sit in
[`references/rules.ts`](../home/shared/.agents/skills/nbr-voice/references/rules.ts), and
`~/.agents/hooks/run voice [--scope reply|document|procedure]` checks prose against them, reading
stdin or file paths. In Claude Code four hooks keep it in force. `voice-context` puts the skill and
its conversation guide in context at session start and after compaction. `voice-reminder` adds a
short checklist to every prompt. `voice` sends a reply back when it has a hard finding, and
`voice-docs` does the same for the Markdown an agent writes. A fifth, `clear-and-warm` at the end of
a turn, asks Sonnet twice, side by side, whether the final reply is clear and warm, and sends it
back once when both runs say it isn't. It logs every verdict with the session's model to the
git-ignored `home/shared/.agents/logs/clear-and-warm.jsonl`. Pi runs the same checks through its
extensions. Codex runs the voice rules on replies and added Markdown. The Sonnet review stays in
Claude Code and Pi.

#### A day with Bob

`nbr-bob` runs Bob, my digital assistant, which has access to my notes. It opens and closes the day
in every circle's daily note, the private one in my Obsidian vault and one per work circle that a
work skill adds. Other sessions send it their state with `nbr-report-to-bob`, and it files each
report in the right note. It hands PR reviews and tasks out to sessions through `nbr-dispatch`,
watches how much runs at once, and at day close offers to tear down sessions whose work merged,
which it does only on my yes.

Every hour a cron job sends Bob `Bob check-in`, and Bob works through its
[`checkin.md`](../home/shared/.agents/skills/nbr-bob/checkin.md): meetings, sessions, PRs, tickets
and mail, the weekly. It tells me only what changed or needs me.

#### A PR review

Bob asks me whether a PR goes to review. On yes, it writes a brief that names the circle's review
skill and hands it to `nbr-dispatch`. There [lager](https://github.com/nikbrunner/lager) creates a
worktree on the PR's branch and a Rex session with the Agents, Edit and Shells tabs, and dispatch
runs an install with no scripts and starts a Claude agent on the brief. There `nbr-review-pr` judges
the PR's shape, reads every changed file against `nbr-repo-conventions`, and leaves its report in
the pane, with fixes and a comment draft on offer. When the PR changes what a user sees, it first
offers to have `nbr-qa` try the PR out alongside. The agent stays for follow-ups, and when I'm done
it offers to close its own session by `nbr-dispatch`. A work skill wraps `nbr-review-pr` for another
host, replacing the steps that differ.

#### A dispatch

`nbr-dispatch` confirms the target repo with me, writes the brief with the worker's boundary rules,
and launches it in a worktree and session lager creates. When I ask for a teardown, it asks the
session's agents whether they are done and has lager remove the worktree and close the session. The
worker sends its handoff to the dispatching session when it finishes. A worker Bob dispatched also
reports to Bob with `nbr-report-to-bob`, since Bob's brief asks for it, so the day's note gets the
outcome.

#### The day's record

`nbr-activity` collects one day's commits and GitHub activity. `nbr-log` writes the private daily
note from it, and `nbr-changelog-things` logs it as Things items.

#### Commits

`nbr-git-commit` makes one commit: review, gate, commit, with a docs check for stale docs.
`nbr-git-commit-buckets` sorts a dirty tree into several commits through it, and
`nbr-git-commit-rebuild` turns a run of commits back into a dirty tree for buckets.

#### Repo conventions

`nbr-repo-conventions` holds the topics. `nbr-repo-setup` sets a repo up from them and
`nbr-repo-audit` checks a repo against them without changing it.

### Engineering

How I plan, commit, open PRs, set up repos and run coding agents.

| Skill                    | What it does                                                                       |
| ------------------------ | ---------------------------------------------------------------------------------- |
| `nbr-plan`               | Grill an idea, then write a plan I can read without the code, one slice per commit |
| `nbr-afk-implementation` | Finish approved implementation work autonomously while you are away                |
| `nbr-git-commit`         | Commit with selective staging, a review pass and an approval gate                  |
| `nbr-git-commit-buckets` | Sort a dirty working tree into atomic commits                                      |
| `nbr-git-commit-rebuild` | Rewrite a run of commits into clean atomic ones                                    |
| `nbr-create-pr`          | Draft and publish a pull request                                                   |
| `nbr-how-to-test`        | Write a black-box acceptance testing checklist                                     |
| `nbr-qa`                 | Send testers through a web or terminal app and get a graded report                 |
| `nbr-repo-conventions`   | Conventions for personal projects, by topic                                        |
| `nbr-repo-setup`         | Set up repo tooling from those conventions                                         |
| `nbr-repo-audit`         | Audit a repo against those conventions without changing it                         |
| `nbr-glossary`           | Extract a DDD-style glossary from the conversation                                 |
| `nbr-adr`                | Record decisions as small ADRs, or migrate a repo's docs into them                 |
| `nbr-research`           | Investigate a question against primary sources and save a cited note               |
| `nbr-second-opinion`     | Have a strong model from another provider challenge a plan, a decision or a diff   |
| `nbr-ootl`               | Bring me back into the loop: the initial brief and what happened since             |
| `nbr-self-reflection`    | Turn a correction into a durable improvement                                       |
| `nbr-slow-mode`          | Slow down for learning and human decisions                                         |
| `nbr-record-clip`        | Record motion as a dark and light looping WebP, or a video with `cap`              |
| `nbr-dispatch`           | Start a coding agent in a Rex session, and close the session without losing work   |
| `nbr-review-pr`          | Review a GitHub PR or a branch against the repo conventions                        |
| `nbr-intercom`           | Talk directly to an agent session running in another repo                          |
| `nbr-nvim-dev`           | Neovim and Lua development workflow                                                |
| `nbr-bkt`                | Bitbucket in my setup: token auth, Data Center limits                              |

Install these first:

| Dependency                                                          | Install                                                              | Used by                                                                                                     |
| ------------------------------------------------------------------- | -------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| `nbr-voice`                                                         | `npx skills add nikbrunner/dots --full-depth --skill nbr-voice`      | `nbr-plan`, `nbr-create-pr`                                                                                 |
| [`documentation-writer`](https://github.com/github/awesome-copilot) | `npx skills add github/awesome-copilot --skill documentation-writer` | `nbr-git-commit`, and through it `-buckets` and `-rebuild`                                                  |
| [Plannotator](https://github.com/backnotprop/plannotator)           | see its README, it ships `plannotator-annotate`                      | `nbr-plan`; optional review in `nbr-git-commit`, `nbr-create-pr`, `nbr-review-pr`, `nbr-afk-implementation` |
| `gh` or [`bkt`](https://github.com/avivsinai/bitbucket-cli)         | your package manager                                                 | `nbr-create-pr`                                                                                             |

`nbr-record-clip` needs ImageMagick, plus VHS, ffmpeg, Playwright or [Cap](https://cap.so) depending
on what it records. `nbr-dispatch` needs [Rex](https://www.superlogical.com/rex) and
[lager](https://github.com/nikbrunner/lager) with a `[session]` section. `nbr-review-pr` needs `gh`,
`nbr-intercom` needs Rex or Claude Code, `nbr-qa` needs the Chrome DevTools MCP, Playwright or tmux,
`nbr-nvim-dev` needs Neovim and ripgrep, `nbr-bkt` needs `bkt` and `pass-cli`, and
`nbr-second-opinion` needs [`ai-logins`](../home/shared/.local/bin/ai-logins) plus a login in Pi or
Claude Code.

### Personal

How agents write for me, Bob and the daily notes, tasks in Things 3, and speech from ElevenLabs.

| Skill                  | What it does                                                   | Requires                                                                                                        |
| ---------------------- | -------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| `nbr-voice`            | How agents talk to me and write in my name                     | Node, which `~/.agents/hooks/run` starts its checks with                                                        |
| `nbr-bob`              | Run Bob, my digital assistant, through the day across circles  | Rex, lager, `gh`, `nbr-activity`, `nbr-log`, `nbr-dispatch`                                                     |
| `nbr-report-to-bob`    | Send this session's state to Bob                               | Rex or Claude Code under Bob's account                                                                          |
| `nbr-activity`         | Collect one day's commits and GitHub activity                  | macOS, git, jq, `gh`                                                                                            |
| `nbr-log`              | Write the day's development work into the private note         | `nbr-activity`, an Obsidian vault                                                                               |
| `things-rex`           | Work with my Things to-dos, on the list things.rex shows       | Things 3.26+, the `things` MCP server; comes from [things.rex](https://github.com/nikbrunner/things.rex)        |
| `nbr-changelog-things` | Log a day's development work as completed Things items         | Things 3, the `things` CLI, `nbr-activity`                                                                      |
| `nbr-tts`              | Turn text into speech with ElevenLabs                          | ElevenLabs account, the `elevenlabs` CLI, jq, ffmpeg, `npx skills add elevenlabs/skills --skill text-to-speech` |
| `nbr-apple-music`      | Curate, clean up and organize Apple Music, and import mixes    | macOS, Music.app, the `apple-music` MCP, yt-dlp, ffmpeg                                                         |
| `nbr-images`           | Generate and edit images with FLUX                             | The `FLUX` MCP, `cwebp`, the `claudia` MCP for Claudia                                                          |
| `nbr-tv`               | Manage my LG TV: launcher, themes, wallpapers, apps, root      | The TV on the LAN, the `tv` MCP server in pi                                                                    |
| `nbr-secrets`          | Wire a secret from Proton Pass into the one tool that needs it | `pass-cli`                                                                                                      |

## Mods

[`mods`](../home/shared/.claude/mods) holds my Claude Code mods and plugins, one plugin per folder.

### dash

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/readme/dash-dark.webp">
  <img src="assets/readme/dash-light.webp" alt="The dash above the prompt, with a row for play, while three subagents run">
</picture>

A session dashboard above the prompt: workspace, git, agent, tasks, limits, cost and what the
conversation is working on. `/dash` hides and shows it.
[Its README](../home/shared/.claude/mods/dash/README.md) has the settings and the cost.

The dash shows a red badge next to the account when `DASH_BADGE` is set, with its value as the text.
I set `DASH_BADGE=WORK` in the shell function that starts Claude Code with my work account.

### play

`/play` reads the last reply aloud through ElevenLabs. It needs an ElevenLabs API key, `mpv` and
`nc`; [its README](../home/shared/.claude/mods/play/README.md) has the setup.

### Installing mods

The repo is a plugin marketplace named `nbr`, defined in
[`.claude-plugin/marketplace.json`](../.claude-plugin/marketplace.json). Add it once, then install
the mods you want:

```sh
claude plugin marketplace add nikbrunner/dots
claude plugin install dash@nbr
claude plugin install play@nbr   # optional: needs an ElevenLabs key, mpv and nc
```

To update, refresh the marketplace and then each mod:

```sh
claude plugin marketplace update nbr
claude plugin update dash@nbr
```

Restart Claude Code after installing or updating. Mods need a recent Claude Code, and I run them on
2.1.316. `/plugin` lists what loaded.

To edit a mod and use it live, load it from a clone instead, as a colon-separated list in the `env`
block of `~/.claude/settings.json`:

```json
"CLAUDE_CODE_PLUGIN_DIRS": "~/.claude/mods/dash:~/.claude/mods/play",
"CLAUDE_CODE_PLUGIN_DIR_WATCH": "1"
```

### Third-party mods

I also run [`cache-tax`](https://github.com/karanb192/cache-tax), which keeps the prompt cache warm
during breaks and shows the estimated cost before a cold send:

```sh
claude plugin marketplace add karanb192/claude-code-mods
claude plugin install cache-tax@claude-code-mods
```

## Claude Code settings

My full settings are in [`home/shared/.claude/settings.json`](../home/shared/.claude/settings.json).
The main ones:

```json
{
  "model": "sonnet",
  "editorMode": "vim",
  "tui": "fullscreen",
  "voice": { "enabled": true, "mode": "hold" },
  "promptCacheTtl": "1h",
  "includeCoAuthoredBy": false,
  "env": {
    "CLAUDE_CODE_SUBAGENT_MODEL": "haiku",
    "ENABLE_TOOL_SEARCH": "true",
    "CLAUDE_CODE_ENABLE_TODO_TOOLS": "1"
  }
}
```

- `model`: Sonnet.
- `editorMode`: Vim keys in the prompt.
- `tui`: the fullscreen interface.
- `voice`: dictation while a key is held.
- `promptCacheTtl`: keeps the prompt cache for an hour instead of five minutes, so a session picked
  up after a short break still reads from the cache.
- `includeCoAuthoredBy`: no Claude co-author line in commits.
- `CLAUDE_CODE_SUBAGENT_MODEL`: subagents run on Haiku.
- `ENABLE_TOOL_SEARCH`: MCP tools load when a task needs them instead of filling the context up
  front.
- `CLAUDE_CODE_ENABLE_TODO_TOOLS`: turns the task list tools back on for newer models, so the
  [dash](#dash) can show how far a session has got.

### Status line

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/readme/dash-dark.webp">
  <img src="assets/readme/dash-light.webp" alt="Claude Code footer with Vim mode, and a progress bar for each running subagent">
</picture>

I've turned my status line off almost completely, because what it showed now lives in the dash. All
that's left is Claude Code's own footer, with the Vim mode and the permission mode, and a tracker
for running subagents.

Turning it off takes no setting of its own. `settings.json` has no `statusLine` block, and without
one Claude Code shows only its footer. To do the same, delete the block.

The subagent tracker is in [`home/shared/.claude/statusline`](../home/shared/.claude/statusline):
each running subagent gets a progress bar built from the `PROGRESS: n/m · step` lines it writes. Two
hooks make subagents write them: `subagent-start.sh` asks for the lines when a subagent starts, and
`post-tool-batch.sh` reminds it after 20 tool calls without one. They need `bash` and `jq`.

Clone the repo, then point the settings at the scripts in the clone:

```sh
git clone https://github.com/nikbrunner/dots ~/repos/nikbrunner/dots
```

```json
{
  "subagentStatusLine": {
    "type": "command",
    "command": "~/repos/nikbrunner/dots/home/shared/.claude/statusline/claude-subagent-statusline"
  },
  "hooks": {
    "SubagentStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/repos/nikbrunner/dots/home/shared/.claude/statusline/subagent-start.sh",
            "timeout": 5
          }
        ]
      }
    ],
    "PostToolBatch": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/repos/nikbrunner/dots/home/shared/.claude/statusline/post-tool-batch.sh",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
```

With a `hooks` block already in the file, add the two events to it.

## License

MIT. See [`LICENSE`](../LICENSE). The installed skills in `.agents/skills/` keep their authors'
licenses, listed in [`THIRD_PARTY_LICENSES`](../THIRD_PARTY_LICENSES).
