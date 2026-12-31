# mcp

Claude Code and Codex load their shared MCP servers from [`.mcp.json`](.mcp.json). The private and
work Claude logins enable `mcp@nbr` through their shared `settings.json`. From the dots repo, run
`codex plugin marketplace add .` and then `codex plugin add mcp@nbr` for each Codex login.

Add or change a server there, never with `claude mcp add -s user`: a user-scope server lives in one
login's `.claude.json` only.

Claude Code permission rules in `settings.json` use `mcp__plugin_mcp_<server>__<tool>`.

Secrets stay out of `.mcp.json`. A server that needs one resolves it from Proton Pass when it
starts, as `exa` does.
