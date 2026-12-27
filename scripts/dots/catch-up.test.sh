#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
origin=$tmp/origin
fixture=$tmp/dots
mise_dir=home/shared/.config/mise
livery_config=home/shared/.config/black-atom/livery/config.json
mkdir -p "$tmp/bin" "$tmp/home" "$origin/$mise_dir" "$origin/home/shared/.local/bin" "$origin/scripts/dots"
mkdir -p "$origin/${livery_config%/*}"
for tool in bash git; do
    ln -s "$(command -v "$tool")" "$tmp/bin/$tool"
done

sandbox() {
    env -i HOME="$tmp/home" DOTS_DIR="$fixture" PATH="$tmp/bin:/usr/bin:/bin" \
        GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=file "$@"
}

git() {
    sandbox git -c user.name=Test -c user.email=test@example.org "$@"
}

cat >"$tmp/bin/stow" <<'STUB'
#!/bin/bash
tool=${0##*/}
case "$tool $*" in
    "stow --restow --target $HOME --dir $DOTS_DIR/home shared "* | \
    "mise install --cd $DOTS_DIR/home/shared/.config/mise --locked") echo "$tool" ;;
    "mise bootstrap packages apply --cd $DOTS_DIR/home/shared/.config/mise --yes") echo bootstrap ;;
    'npm ci') echo npm ;;
    'npm install --prefix home/shared/.pi/agent/extensions --ignore-scripts --no-save --no-package-lock --no-fund --no-audit') echo pi ;;
    'rex -S '*' run -s home --wait '*'/bin/zsh -fc '*'launchctl kickstart "gui/$(id -u)/dev.nbr.dots-catch-up"') echo "rex $2" ;;
    *) echo "unexpected: $tool $*" ;;
esac >>"$HOME/calls"
[[ ! -f "$HOME/fail-$tool" ]]
STUB
chmod +x "$tmp/bin/stow"
for tool in mise helm brew paru pacman sudo npm livery rex; do
    ln -s stow "$tmp/bin/$tool"
done
ln -s /usr/bin/true "$tmp/bin/jq"
cp "$tmp/bin/stow" "$origin/scripts/install-skills.sh"
cp home/shared/.local/bin/dots "$origin/home/shared/.local/bin/"
cp scripts/log.sh "$origin/scripts/"
cp scripts/dots/{lib,packages,detect-os,catch-up}.sh "$origin/scripts/dots/"
echo ignored >"$origin/.gitignore"
echo '{}' >"$origin/$livery_config"
echo '{}' >"$origin/package-lock.json"
pi_manifest=home/shared/.pi/agent/extensions/package.json
mkdir -p "$origin/${pi_manifest%/*}"
echo '{}' >"$origin/$pi_manifest"
touch "$origin/notes" "$origin/README" "$origin/$mise_dir/"{config.toml,mise.lock}
git init -q -b main "$origin"

publish() {
    git -C "$origin" add -f -- "$@"
    git -C "$origin" commit -qm "update $*"
}

publish .
git clone -q "$origin" "$fixture"
cd "$fixture"

check_dots() {
    local result=ok
    : >"$tmp/home/calls"
    sandbox bash "$fixture/home/shared/.local/bin/dots" "$1" </dev/null >"$tmp/output" 2>&1 || result=fail
    if [[ $result != "$2" || $(<"$tmp/home/calls") != "${3:-}" ]]; then
        echo "line ${BASH_LINENO[0]}: expected $*, got $result" >&2
        cat "$tmp/output" "$tmp/home/calls" >&2
        exit 1
    fi
}

blocked() {
    local before
    before=$(git rev-parse HEAD)
    check_dots catch-up fail
    [[ $(git rev-parse HEAD) == "$before" ]]
}

check_dots catch-up ok

echo mine >notes
echo upstream >"$origin/README"
publish README
check_dots catch-up ok
[[ $(git rev-parse HEAD) == "$(git -C "$origin" rev-parse main)" && $(<notes) == mine ]]

echo changed >"$origin/README"
touch "$origin/new" "$origin/ignored"
publish README new ignored
echo local >README
blocked
[[ $(<README) == local ]]
git add README
blocked
[[ $(git show :README) == local ]]
git restore --staged --worktree README
for path in new ignored; do
    echo local >"$path"
    blocked
    [[ $(<"$path") == local ]]
    rm "$path"
done

# A stale origin/main must not be applied if fetch fails.
mv "$origin" "$tmp/offline"
blocked
mv "$tmp/offline" "$origin"
check_dots catch-up ok
[[ $(<README) == changed ]]

check_retry() {
    touch "$tmp/home/fail-$1"
    check_dots catch-up fail "$1"
    [[ $(git rev-parse HEAD) == "$(git -C "$origin" rev-parse main)" ]]
    rm "$tmp/home/fail-$1"
    check_dots catch-up ok "${2:-$1}"
    check_dots catch-up ok
}

touch "$origin/home/shared/.new"
publish home/shared/.new
echo local >home/shared/.local/bin/private
blocked
[[ $(<home/shared/.local/bin/private) == local ]]
rm home/shared/.local/bin/private
check_retry stow

echo '{"active_theme":"dark","apps":{"nvim":{"enabled":true}}}' >"$origin/$livery_config"
publish "$livery_config"
check_dots catch-up ok
cmp "$livery_config" "$origin/$livery_config"

# npm already installed the intermediate lockfile before Stow failed.
echo '{"lockfileVersion":3}' >"$origin/package-lock.json"
touch "$origin/home/shared/.another"
publish package-lock.json home/shared/.another
touch "$tmp/home/fail-stow"
check_dots catch-up fail $'npm\nstow'
cmp package-lock.json "$origin/package-lock.json"
rm "$tmp/home/fail-stow"
git -C "$origin" restore --source=HEAD~ -- package-lock.json
publish package-lock.json
check_dots catch-up ok $'npm\nstow'
[[ $(<package-lock.json) == '{}' ]]
check_dots catch-up ok

echo '# changed' >"$origin/$mise_dir/config.toml"
publish "$mise_dir/config.toml"
echo local >"$mise_dir/mise.lock"
blocked
[[ $(<"$mise_dir/mise.lock") == local ]]
git restore "$mise_dir/mise.lock"
config_calls=mise
if [[ $OSTYPE == darwin* ]]; then config_calls+=$'\nbootstrap'; fi
check_retry mise "$config_calls"

echo '# changed' >"$origin/$mise_dir/mise.lock"
publish "$mise_dir/mise.lock"
check_retry mise

echo '{"dependencies":{}}' >"$origin/$pi_manifest"
publish "$pi_manifest"
check_dots catch-up ok pi
check_dots catch-up ok

git commit -qm ahead -- notes
blocked

git config --local dots.peer 'IMF MBP'
git -C "$origin" config receive.denyCurrentBranch refuse
check_dots push fail
git -C "$origin" config receive.denyCurrentBranch updateInstead
touch "$tmp/home/fail-rex"
check_dots push ok 'rex IMF MBP'
[[ $(git rev-parse HEAD) == "$(git -C "$origin" rev-parse main)" ]]
check_dots push ok

git commit -qm diverged --allow-empty
echo diverged >"$origin/README"
publish README
blocked
echo 'dots catch-up: passed'
