# agents

My agent setup: skills in `home/shared/.agents/skills/`, hooks in `home/shared/.agents/hooks/`, mods
in `home/shared/.claude/mods/` and harness config in `home/shared/`. The
[agent README](../agents.md) says what each part is.

Project skills for this repo live in `.agents/skills/` and carry the `repo-` prefix:
`repo-manage-dots` adds or removes config files in the home tree, and `repo-agent-tooling` wires MCP
servers, hooks, plugins, extensions and skills for Claude Code, Codex and Pi.

## This repo is public

Nothing from my employer goes in: no company name, repo, ticket key, colleague or work path.
Work-specific values live in my work repo, which installs private files that the public files read,
such as `~/.config/agents/ticket-projects`. An endpoint host is the exception, because a config file
takes a base URL as a literal and no command resolves it: `delta.imfusion.com` is an address that
needs VPN access and a credential from Proton Pass. Examples in skills and tests use neutral values
(`shop-web`, `PROJ-42`). Git history stays public, so a slip is published for good.

## Hook logic stays harness-neutral

Every hook or extension that checks or enforces something keeps its logic in a CLI. Claude Code,
Codex and Pi wire the same checks. A rule never lives only inside one harness's hook format.

Logic that serves one skill lives in that skill's folder, so installing the skill brings it along.
Logic that several skills or hooks share lives in `home/shared/.agents/hooks/`. A hook may call a
skill's script, and a skill never imports from the shared hooks.

`home/shared/.agents/hooks/` is flat, with one rule per file:

- Each CLI is TypeScript that Node runs without a build step. Its tests sit beside it in a
  `*.test.ts` file, run by Vitest through `vp test` (`npm run verify:tests` from the repo root, or
  `npm run verify:full` for format, lint, typecheck and tests). Run it after every change. Tests
  import `test` from `vite-plus/test`.
- Each check exports a pure `check()`, or an equivalent, that returns its finding. Its `main` only
  reads the input and writes the answer, through `run()` in `home/shared/.agents/hooks/lib/cli.ts`.
- `home/shared/.agents/hooks/lib/` holds what several CLIs share: the contract below, shell parsing,
  and the masking of the voice checks.

### The contract

A settings entry calls
`~/.agents/hooks/run <name> [--field <dot.path>] [--skip-if <dot.path>] [flags]`, which runs
`home/shared/.agents/hooks/run`. The runner starts the CLI with the lts Node of mise, whatever Node
the current repo pins.

- `--field tool_input.command` makes the CLI read its input from that field of the JSON payload on
  stdin. A string arrives as it is, any other value as JSON. Without `--field`, the CLI reads stdin
  or its arguments.
- `--skip-if stop_hook_active` exits 0 without output when that field of the payload is truthy. A
  Stop hook passes it, so a reply goes back once at most.

The exit code and the output carry the answer:

| Exit | Output           | Meaning                        |
| ---- | ---------------- | ------------------------------ |
| 0    | none             | go on                          |
| 0    | text on stdout   | context to inject              |
| 2    | reason on stderr | block, and the agent reads why |

An error writes its message to stderr and exits 0 with nothing on stdout. A broken check lets the
work through. Stderr on exit 0 never reaches the agent, so advisory findings go there for a run by
hand. A CLI that injects context never exits 2, since exit 2 on a prompt event blocks the prompt. A
CLI whose `check()` returns an ask blocks when it runs alone; glue that can ask asks instead.

### Glue

Glue turns an event of its harness into input for a CLI. It turns the answer of the CLI into the
answer its harness expects. Glue exists where a field and an exit code fall short: Claude's ask
JSON, or a read of the transcript. Claude Code glue sits flat in `home/shared/.claude/hooks/`. Pi
extensions in `home/shared/.pi/agent/extensions/` import `check()` directly.

Codex reads [hooks.json](../../home/shared/.codex/hooks/hooks.json) from the
[`hooks@nbr-codex` plugin](../agents.md#codex-cli-and-chatgpt). Commands use the Stow links so the
TypeScript runs from the checkout. Refresh the plugin after changing the manifest. Keep Rex's own
registrations in the machine's `~/.codex/hooks.json`.

The Codex shell adapter blocks checks that return `ask`. Codex
[continues the command on an unsupported ask](https://learn.chatgpt.com/docs/hooks#pretooluse). The
Markdown adapter checks added text in each file after a successful patch.
