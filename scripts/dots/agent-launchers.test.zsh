#!/bin/zsh -f
set -e

repo=${0:A:h:h:h}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/repos/imfusion/project"
cat >"$tmp/bin/claude" <<'STUB'
#!/bin/sh
printf '%s' "$DOTS_AGENT_ACCOUNT|${CODEX_HOME##*/}|${CLAUDE_CONFIG_DIR##*/}|"
for arg do printf '<%s>' "$arg"; done
STUB
chmod +x "$tmp/bin/claude"
ln -s claude "$tmp/bin/codex"
ln -s /bin/echo "$tmp/bin/chrome-devtools-mcp"
ln -s /usr/bin/true "$tmp/bin/fzf"
ln -s /usr/bin/true "$tmp/bin/zoxide"

env -i HOME="$tmp" PATH="$tmp/bin:/usr/bin:/bin" zsh -f -s -- "$repo" <<'TEST'
repo=$1
source "$repo/home/shared/.zshrc"
set -eu
expect() {
    local expected=$1
    shift
    local actual
    actual=$("$@")
    [[ $actual == "$expected" ]] || { print -ru2 -- "$*: expected '$expected', got '$actual'"; return 1; }
}

cd "$HOME/repos/imfusion/project"
expect 'work|.codex-work||' cx
expect 'personal|.codex||<exec><work><two words><>' cx personal exec work 'two words' ''
expect "work||.claude-work|<--mcp-config=$HOME/.claude/mcp.json>" cc
cd "$HOME"
expect 'work|.codex-work||<login><status>' cx work login status
expect 'personal|.codex||<--profile><custom><--><login>' cx --profile custom -- login
expect "personal|||<--mcp-config=$HOME/.claude/mcp.json><-p><two words><>" cc personal -p 'two words' ''

chrome=$repo/home/shared/.local/bin/chrome-dev
work='--browserUrl http://127.0.0.1:9223 --no-usage-statistics'
private='--browserUrl http://127.0.0.1:9222 --no-usage-statistics'
expect "$work" env DOTS_AGENT_ACCOUNT=work "$chrome" mcp
export CLAUDE_CONFIG_DIR="$HOME/.claude-work"
expect "$work" "$chrome" mcp
expect "$private" env DOTS_AGENT_ACCOUNT=personal "$chrome" mcp
expect "$private" env DOTS_AGENT_ACCOUNT=work "$chrome" mcp private
TEST
