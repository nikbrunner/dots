fpath=("$HOME/.zsh/completions" $fpath)

things() { THINGS_AUTH_TOKEN=pass://Nik/.env/THINGS_AUTH_TOKEN pass-cli run -- things "$@"; }

# Git completion (fpath must be set before compinit in os.zsh) ===========
zstyle ':completion:*:*:git:*' script ~/.config/.zsh/git-completion.bash
fpath=(~/.config/.zsh $fpath)

# OS-Specific Configuration (must be early for Homebrew PATH) ===========
# Sources Homebrew paths, NVM, plugins, myip, and OS-specific functions
[[ -f ~/.config/zsh/os.zsh ]] && source ~/.config/zsh/os.zsh

# Cross-Platform Path Exports ===========================================
# Tool runtimes (python, deno, node, go, rust) managed by mise. Keep
# only user-script dirs and version-manager-specific dirs here.
export PATH=$HOME/.local/bin:/usr/local/bin:$PATH
export PATH=$HOME/.cargo/bin:$PATH
export PATH="$HOME/.bun/bin:$PATH"
export XDG_CONFIG_HOME="$HOME/.config" # Because of https://github.com/jesseduffield/lazygit/blob/master/docs/Config.md#user-config
export BASIC_MEMORY_PI_TRUST_WORKSPACE=1 # lets Pi read and save the memory on its own, in every repo
export RIPGREP_CONFIG_PATH=$HOME/.ripgreprc

# Globals ================================================================
export DOTS_DIR="$HOME/repos/nikbrunner/dots"
export MANPAGER='nvim +Man!'
export BAT_THEME="ansi"

# Aliases ================================================================
alias ls="eza --all --oneline --long --icons --sort=type"
alias lt="eza --all --tree --icons --sort=type"
alias lg="lazygit"
alias lj="lazyjira"
alias ld="lazydocker"
alias tn="tmux new"
alias ta="tmux attach"
alias tk="tmux kill-server"
alias zj="zellij"
alias ght="glab-tui"
alias gdl="gallery-dl"
alias memory="basic-memory"
alias npmu="npm-upgrade"
alias pp="pass-cli"
alias scratch="\$EDITOR \$HOME/scratchpad.md"
alias ydl='yt-dlp --audio-format mp3 --embed-thumbnail --embed-metadata --extract-audio'
alias review="nvim iter://review"
alias nvb="command bob"
alias books='cd "$HOME/Library/CloudStorage/ProtonDrive-nik.brunner@proton.me-folder/Books"'
unalias groot 2>/dev/null
groot() {
    local dir
    dir=$(git rev-parse --git-common-dir 2>/dev/null) || {
        echo "I am not Groot (not in a git repo)"
        return 1
    }
    # parent of the common .git dir is the main worktree root (works in worktrees and plain repos)
    cd "$(cd "$dir" && pwd)/.."
}
alias noise="exec ffplay -hide_banner -loglevel error -nodisp -f lavfi 'anoisesrc=color=brown:amplitude=0.354,lowpass=f=550:poles=1,bass=g=12:f=60,afade=t=in:d=3'"

alias brewi='outdated=$(brew outdated); [[ -n "$outdated" ]] && fzf --multi <<< $outdated | xargs brew upgrade'

# syspolicyd wedges under heavy process spawning and re-validates every exec of
# an adhoc-signed binary (nvim, lazygit), costing seconds per launch.
# Streams the system policy log, to check for that when launches get slow.
alias syspolicylog='log stream --predicate "senderImagePath CONTAINS \"AppleSystemPolicy\"" --style compact --info'

alias :q=exit
alias :vs='rex split -b "$REX_BLOCK" --split=right -c "$PWD"'
alias :sp='rex split -b "$REX_BLOCK" --split=below -c "$PWD"'

unalias cc cx 2>/dev/null
cc() { _run_agent_cli claude "$@"; }
cx() { _run_agent_cli codex "$@"; }

_run_agent_cli() {
    local cli=$1
    shift
    local account
    case "${1-}" in
    work | personal)
        account=$1
        shift
        ;;
    *)
        [[ $PWD == "$HOME/repos/imfusion" || $PWD == "$HOME/repos/imfusion/"* ]] && account=work || account=personal
        ;;
    esac
    local -x DOTS_AGENT_ACCOUNT=$account
    if [[ $cli == codex ]]; then
        local -x CODEX_HOME="$HOME/.codex"
        [[ $account == work ]] && CODEX_HOME="$HOME/.codex-work"
        command codex "$@"
    else
        if [[ $account == work ]]; then
            local -x CLAUDE_CONFIG_DIR="$HOME/.claude-work" CLAUDE_CODE_NO_FLICKER=1 DASH_BADGE=WORK
        else
            local CLAUDE_CONFIG_DIR DASH_BADGE
        fi
        command claude --mcp-config="$HOME/.claude/mcp.json" "$@"
    fi
}

bob() {
    case "$1" in
    launch)
        # Commands Rex starts run in the login environment, where cc is missing,
        # so each pane gets an interactive shell and its command typed in.
        local found created session bob notes private work cmd
        case "${2:-work}" in
        work) cmd="cc work" ;;
        personal) cmd="cc personal" ;;
        *)
            echo "bob: unknown account '$2', use work or personal" >&2
            return 1
            ;;
        esac
        if found=$(bob-pane); then
            # The pane outlives Claude; its title reads Bob only while Claude runs in it under -n Bob.
            read -r session bob _ <<<"$found"
            [[ $(rex block call -s "$session" -b "$bob" title | jq -r '.title // empty | ascii_downcase') == bob ]] &&
                { echo "bob: Bob already runs; quit it first" >&2; return 1; }
        else
            created=$(rex new home -c ~/repos/imfusion/brunner/notes --window Bob --json) || return 1
            session=$(jq -er '.session_id' <<<"$created") || return 1
            bob=$(jq -er '.initial_windows[0].block_ids[0]' <<<"$created") || return 1
            rex block rename -s "$session" "$bob" Bob
            notes=$(rex window new -s "$session" Notes -c ~/repos/nikbrunner/notes --json) || return 1
            private=$(jq -er '.block_ids[0]' <<<"$notes") || return 1
            rex block rename -s "$session" "$private" "Private note"
            work=$(rex split -s "$session" -b "$private" --split=right -c ~/repos/imfusion/brunner/notes \
                --label "Work note" --focus=false --json | jq -er '.block_ids[0]') || return 1
            rex send -s "$session" -b "$private" nvim && rex send-key -s "$session" -b "$private" Enter
            rex send -s "$session" -b "$work" nvim && rex send-key -s "$session" -b "$work" Enter
        fi
        rex send -s "$session" -b "$bob" "$cmd -n Bob \"/nbr-bob Good Morning\"" &&
            rex send-key -s "$session" -b "$bob" Enter
        ;;
    message)
        shift
        bob-send "$@"
        ;;
    *)
        echo "usage: bob launch [work|personal] | bob message [text]" >&2
        return 1
        ;;
    esac
}

claude-plugins-update() {
    command claude plugin marketplace update &&
        command claude plugin list --json | jq -r '.[] | select(.scope=="user" and (.id | endswith("@skills-dir") | not)) | .id' |
        while read -r id; do command claude plugin update "$id" --scope user; done
}

claude-repair() {
    local root
    root="$(mise where npm:@anthropic-ai/claude-code)/node_modules" || return 1

    # https://github.com/jdx/aube/pull/613
    NODE_PATH="$root/.mise/node_modules" \
        command node "$root"/.mise/@anthropic-ai+claude-code@*/node_modules/@anthropic-ai/claude-code/install.cjs
}

# Yazi ==================================================================
function y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}

# fzf ====================================================================
export FZF_DEFAULT_COMMAND='rg --files --hidden --follow --no-ignore-vcs'
export FZF_DEFAULT_OPTS="--bind='ctrl-e:execute(echo {+} | xargs -o nvim)' --reverse --no-separator --no-info --no-scrollbar --border=bold --border-label-pos=3 --padding=1,5 --color=gutter:-1,border:yellow,prompt:cyan,pointer:yellow,marker:cyan,spinner:green,header:blue,label:yellow,query:magenta --highlight-line --prompt='  ' --ansi"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
eval "$(fzf --zsh)"

# Git Branch Switcher ====================================================
# Use branch-picker script from ~/bin
# Ctrl-R inside fzf toggles between local and remote branches
alias gbr='branch-picker'

alias ,,="fzf -m --preview='bat --color=always {}' --bind 'enter:become(nvim {+}),ctrl-y:execute-silent(echo {} | pbcopy)+abort'"

# Custom Script Functions ================================================
# Source 'run' script to enable print -z functionality
[ -f "$HOME/.local/bin/run" ] && source "$HOME/.local/bin/run"

eval "$(zoxide init zsh)"

# Plugin Configuration (after plugins loaded by os.zsh) ==================
bindkey '^y' autosuggest-accept
ZSH_AUTOSUGGEST_STRATEGY=(history completion)

# Edit command line in $EDITOR
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^e' edit-command-line

# Push current line to buffer, run another command, then restore
bindkey '^g' push-line-or-edit

# Atuin
[[ -f "$HOME/.atuin/bin/env" ]] && . "$HOME/.atuin/bin/env"
command -v atuin &>/dev/null && eval "$(atuin init zsh)"

# Cap
export PATH="$HOME/.cap/bin:$PATH"

# mise — runtime and tool version manager (MUST run last, after all
# PATH modifications, so mise's tool paths win precedence over user dirs).
command -v mise &>/dev/null && eval "$(mise activate zsh)"

command -v starship &>/dev/null && eval "$(starship init zsh)"
