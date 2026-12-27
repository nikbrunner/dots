#!/usr/bin/env bash

_catch_up_clean() {
    local entry path work_link
    git status --porcelain --untracked-files=all --ignored -z -- "$@" >"$lock/dirty"
    while IFS= read -r -d '' entry; do
        path=${entry:3}
        # Work links are ignored, but an incoming skill of the same name would replace one.
        if [[ $entry == '!! home/shared/.agents/skills/imfg-'* && -L $path ]] &&
            work_link=$(readlink "$path") && [[ $work_link == /* && $work_link != "$DOTS_DIR"/* ]] &&
            git show "$target:skills-lock.json" | jq -e --arg name "${path##*/}" '.skills | has($name) | not' >/dev/null; then
            continue
        fi
        log_fail "Local changes to catch-up input: $entry"
        return 1
    done <"$lock/dirty"
}

_catch_up_check_stow() {
    local os=$1 path dest
    if [[ $os == arch ]]; then os=linux; fi
    # Without --exclude-standard, Git also lists ignored runtime files in folded directories.
    git ls-files --others -z -- home/shared "home/$os" >"$lock/dirty"
    while IFS= read -r -d '' path; do
        dest=$HOME/${path#home/*/}
        if [[ $path -ef $dest || ${path%/*} -ef ${dest%/*} ]]; then continue; fi
        if [[ $path == home/shared/*/.DS_Store && -d ${dest%/*} ]] &&
            grep -Fxq '\.DS_Store' home/shared/.stow-local-ignore; then continue; fi
        log_fail "Stow could publish an untracked file: $path"
        return 1
    done <"$lock/dirty"
}

# Check the same inputs before advancing main and again with the new checkout.
_catch_up_setup() {
    local changes=$1 phase=$2 status path os
    local mise=false bootstrap=false brew=false npm=false skills=false link=false pi=false
    local mise_dir=home/shared/.config/mise pi_dir=home/shared/.pi/agent/extensions
    local inputs=()

    # A later revert can erase a failed setup step from the net diff.
    if [[ -f $pending ]]; then read -r mise bootstrap brew npm skills link pi <"$pending"; fi
    os=$(get_os)
    while IFS= read -r -d '' status && IFS= read -r -d '' path; do
        case "$status:$path" in
        [AD]:home/*) link=true ;;
        esac
        case "$path" in
        "$mise_dir/config.toml")
            mise=true
            [[ $os == macos ]] && bootstrap=true
            ;;
        "$mise_dir/mise.lock") mise=true ;;
        install/mac/Brewfile) [[ $os == macos ]] && brew=true ;;
        package-lock.json) npm=true ;;
        "$pi_dir/package.json") pi=true ;;
        skills-lock.json | scripts/install-skills.sh) skills=true ;;
        esac
    done <"$changes"

    if [[ $mise == true ]]; then inputs+=("$mise_dir"); fi
    if [[ $brew == true ]]; then inputs+=(install/mac/Brewfile); fi
    if [[ $npm == true ]]; then inputs+=(package.json package-lock.json npm-shrinkwrap.json .npmrc); fi
    if [[ $pi == true ]]; then inputs+=("$pi_dir"/{package.json,package-lock.json,npm-shrinkwrap.json,.npmrc}); fi
    if [[ $skills == true ]]; then inputs+=(skills-lock.json scripts/install-skills.sh .agents/skills home/shared/.agents/skills .npmrc); fi
    if [[ $link == true ]]; then inputs+=(.stowrc 'home/*/.stow-local-ignore'); fi
    if [[ ${#inputs[@]} -gt 0 ]]; then _catch_up_clean "${inputs[@]}"; fi
    if [[ $phase == check ]]; then
        if [[ $link == true ]]; then _catch_up_check_stow "$os"; fi
        return 0
    fi

    printf '%s\n' "$mise $bootstrap $brew $npm $skills $link $pi" >"$lock/pending"
    mv "$lock/pending" "$pending"
    if [[ $mise == true ]]; then _packages_run_mise; fi
    if [[ $bootstrap == true && -f $mise_dir/config.toml ]]; then _packages_run_mise_bootstrap; fi
    if [[ $brew == true ]]; then HOMEBREW_NO_AUTO_UPDATE=1 _packages_run_brew; fi
    if [[ $npm == true ]]; then npm ci; fi
    if [[ $pi == true && -f $pi_dir/package.json ]]; then
        npm install --prefix "$pi_dir" --ignore-scripts --no-save --no-package-lock --no-fund --no-audit
    fi
    if [[ $skills == true ]]; then "$DOTS_DIR/scripts/install-skills.sh"; fi
    if [[ $link == true ]]; then
        _catch_up_check_stow "$os"
        DOTS_DIR="$DOTS_DIR" "$BASH" home/shared/.local/bin/dots link
    fi
}

cmd_catch_up() (
    set -e
    local state pending applied head target operation path
    if [[ ! $(git rev-parse --show-toplevel) -ef . ]]; then
        log_fail "Catch-up must run at the root of the dots repository"
        return 1
    fi
    # Bash 3 drops function locals before the EXIT trap on an errexit.
    lock=$(git rev-parse --git-path dots-catch-up.lock)
    if ! mkdir "$lock"; then
        log_fail "Cannot acquire catch-up lock: $lock"
        return 1
    fi
    trap 'rm -f "$lock/dirty" "$lock/changes" "$lock/applied" "$lock/pending"; rmdir "$lock"' EXIT
    trap 'exit 1' HUP INT TERM

    export GIT_PAGER=cat GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/usr/bin/false
    export GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=10'
    git fetch --no-tags --no-prune --no-recurse-submodules --refmap= origin refs/heads/main:refs/remotes/origin/main
    if [[ $(git symbolic-ref -q HEAD) != refs/heads/main || $(git rev-parse --symbolic-full-name '@{u}') != refs/remotes/origin/main ]]; then
        log_fail "Catch-up requires main tracking origin/main"
        return 1
    fi
    for operation in MERGE_HEAD MERGE_AUTOSTASH CHERRY_PICK_HEAD REVERT_HEAD REBASE_HEAD rebase-merge rebase-apply sequencer BISECT_START; do
        path=$(git rev-parse --git-path "$operation")
        if [[ -e $path ]]; then
            log_fail "Git operation in progress: $operation"
            return 1
        fi
    done
    if ! git diff --cached --quiet --ita-visible-in-index --ignore-submodules=none; then
        log_fail "Commit or unstage staged changes before catch-up"
        return 1
    fi

    _catch_up_clean home/shared/.local/bin/dots scripts/log.sh scripts/dots/{lib,packages,detect-os,catch-up}.sh
    head=$(git rev-parse --verify HEAD)
    target=$(git rev-parse --verify refs/remotes/origin/main)
    if ! git merge-base --is-ancestor "$head" "$target"; then
        log_fail "Local main is ahead of or has diverged from origin/main"
        return 1
    fi
    # Git itself allows a fast-forward to undo a local deletion.
    git diff --no-renames --name-only -z "$head" >"$lock/dirty"
    while IFS= read -r -d '' path; do
        if ! git --literal-pathspecs diff --quiet "$head" "$target" -- "$path"; then
            log_fail "Incoming change overlaps a local edit: $path"
            return 1
        fi
    done <"$lock/dirty"

    state=$(git rev-parse --git-path dots-catch-up.applied)
    pending=$(git rev-parse --git-path dots-catch-up.pending)
    if [[ ! -e $state ]]; then
        # Keep the original baseline even if setup fails after the fast-forward.
        printf '%s\n' "$head" >"$lock/applied"
        mv "$lock/applied" "$state"
    fi
    read -r applied <"$state"
    if [[ ! $applied =~ ^[0-9a-f]+$ ]] || ! git merge-base --is-ancestor "$applied" "$head"; then
        log_fail "Invalid catch-up baseline: $state"
        return 1
    fi
    git diff --no-renames --name-status -z "$applied" "$target" >"$lock/changes"
    _catch_up_setup "$lock/changes" check
    if [[ $head != "$target" ]]; then
        git -c submodule.recurse=false merge --ff-only --no-squash --no-autostash --no-overwrite-ignore "$target"
        # shellcheck disable=SC1091
        source "$DOTS_DIR/scripts/dots/packages.sh"
        # shellcheck source=/dev/null
        source "$DOTS_DIR/scripts/dots/catch-up.sh"
    fi
    _catch_up_setup "$lock/changes" apply
    printf '%s\n' "$target" >"$lock/applied"
    mv "$lock/applied" "$state"
    rm -f "$pending"
    log_okay "Dots caught up"
)
