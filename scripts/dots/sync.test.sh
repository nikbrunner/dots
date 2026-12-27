#!/usr/bin/env bash
set -Eeuo pipefail

cd "$(dirname "$0")/../.."
tmp=$(mktemp -d "${TMPDIR:-/tmp}/dots-sync-test.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
trap 'echo "sync.test.sh:$LINENO: $BASH_COMMAND" >&2; cat "$tmp"/{report,output,errors,calls} >&2' ERR
origin=$tmp/origin
home=$tmp/laptop
cli=home/shared/.local/bin/dots
mise_dir=home/shared/.config/mise
livery_config=home/shared/.config/black-atom/livery/config.json
pi_manifest=home/shared/.pi/agent/extensions/package.json
mkdir -p "$tmp"/{bin,laptop,desktop} "$origin"/{install/mac,scripts/dots,"$mise_dir","${cli%/*}","${pi_manifest%/*}","${livery_config%/*}"}
touch "$tmp"/{report,output,errors,calls}
for tool in bash git jq yq; do
    binary=$(type -P "$tool")
    if [[ $binary == */mise/shims/* ]]; then
        binary=${binary%/shims/*}/installs/$tool/latest/$tool
    fi
    [[ -x $binary ]]
    ln -s "$binary" "$tmp/bin/$tool"
done
export PATH="$tmp/bin:/usr/bin:/bin"

sandbox() {
    env -i HOME="$home" DOTS_DIR="$home/dots" PATH="$PATH:$home/.local/share/mise/shims" TMPDIR="$tmp" \
        GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=file "$@"
}

git() {
    sandbox git -c user.name=Test -c user.email=test@example.org "$@"
}

cat >"$tmp/bin/stow" <<'STUB'
#!/usr/bin/env bash
set -eu
calls=$HOME/../calls
run() {
    echo "$1" >>"$calls"
    [[ ! -f "$HOME/fail-$1" ]]
}
case "${0##*/} $*" in
    'brew bundle list '*)
        [[ $HOMEBREW_DOTS_ROLE == "${HOME##*/}" && ! -f $HOME/fail-list ]] || exit 1
        case "$*" in
            *--formula*) echo widget; if [[ -f $HOME/untapped ]]; then echo vendor/tap/other; fi ;;
            *--cask*) echo common; if [[ $HOMEBREW_DOTS_ROLE == laptop ]]; then echo screen; fi ;;
            *) exit 1 ;;
        esac ;;
    'brew tap') echo existing/tap ;;
    'brew list --versions --json')
        jq -n --arg v "$(<"$HOME/version")" --arg screen "$(<"$HOME/screen")" '{
            formulae: [{name:"widget",versions:[$v],linked_version:$v,optlinked_version:$v,pinned_version:null}],
            casks: [{token:"common",versions:["3.0"],pinned_version:null},
                (if $screen == "" then empty else {token:"screen",versions:[$screen],pinned_version:null} end)]
        }' ;;
    'brew info --json=v2 --installed')
        jq -n --arg screen "$(<"$HOME/screen")" '{
            formulae: [{name:"widget",full_name:"widget",versions:{stable:"1.0"},installed:[{installed_on_request:true}]}],
            casks: [{token:"common",version:"3.0",artifacts:[{app:["DotsSyncFixture.app"]}]},
                (if $screen == "" then empty else {token:"screen",version:"2.0"} end)]
        }' ;;
    'brew info --json=v2 --cask screen') echo '{"formulae":[],"casks":[{"token":"screen","version":"2.0"}]}' ;;
    'brew install --cask screen') run screen; echo 2.0 >"$HOME/screen" ;;
    "plutil -extract CFBundleShortVersionString raw -o - $HOME/Applications/DotsSyncFixture.app/Contents/Info.plist")
        [[ ! -e $HOME/broken-plist ]] || exit 1
        echo 3.0 ;;
    'mise ls --installed --json' | 'mise ls --global --current --json')
        jq -n --arg root "$HOME/.local/share/mise/installs/pi/1.0.0" \
            '{"npm:@earendil-works/pi-coding-agent":[{version:"1.0.0",active:true,install_path:$root}]}' ;;
    'mise bootstrap packages status '*)
        if [[ -f $HOME/bootstrap ]]; then cat "$HOME/bootstrap"; else
            echo '{"demo":{"available":true,"packages":[{"package":"tiny","desired_state":"present","requested_version":"1","installed_version":"1","state":"installed"}]}}'
        fi ;;
    "mise install --cd $DOTS_DIR/home/shared/.config/mise --locked") run mise ;;
    "mise bootstrap packages apply --cd $DOTS_DIR/home/shared/.config/mise --yes") run bootstrap; rm -f "$HOME/bootstrap" ;;
    'livery status') cat "$HOME/livery" ;;
    'launchctl print system/dev.kanata.keyboard')
        [[ -e $HOME/running ]] || exit 1
        echo 'state = running' ;;
    'launchctl print system/org.pqrs.Karabiner-VirtualHIDDevice-Daemon') echo 'state = running' ;;
    'systemextensionsctl list') echo 'Karabiner-DriverKit-VirtualHIDDevice activated enabled' ;;
    'brew --prefix') echo "$HOME/brew" ;;
    "cmp -s /usr/local/bin/kanata $HOME/brew/bin/kanata") exit 1 ;;
    'rex whoami --json') printf '{"host_id":"%s"}\n' "${HOME##*/}" ;;
    'rex -S Test '*' --timeout 5s whoami --json')
        [[ ! -e $HOME/offline ]] || exit 1
        printf '{"host_id":"%s"}\n' "${2#Test }" ;;
    'rex -S Test desktop run -s home --focus=false --label Dots sync --keep-open --wait --json -- /bin/zsh -c '*)
        run rex
        while [[ $1 != -- ]]; do shift; done
        shift
        code=0
        HOME="$TMPDIR/desktop" PATH="${PATH%:*}:$TMPDIR/desktop/.local/share/mise/shims" "$@" >"$HOME/block" || code=$?
        echo '{"block_ids":["block:test"]}'
        exit "$code" ;;
    'rex -S Test desktop capture -s home -b block:test --trim --unwrap') run capture; cat "$HOME/block" ;;
    'rex -S Test desktop block close -s home block:test') run close; rm "$HOME/block" ;;
    'npm ci')
        mkdir -p node_modules/demo
        echo '{"version":"1.0.0"}' >node_modules/demo/package.json
        run npm ;;
    'npm install --prefix home/shared/.pi/agent/extensions --ignore-scripts --no-save --no-package-lock --no-fund --no-audit') run pi ;;
    'install-skills.sh ') run skills ;;
    "stow --restow --target $HOME --dir $DOTS_DIR/home shared macos")
        run link
        git ls-files home/shared home/macos | while read -r path; do
            dest=$HOME/${path#home/*/}
            mkdir -p "${dest%/*}"
            ln -sf "$DOTS_DIR/$path" "$dest"
        done ;;
    *) echo "unexpected: ${0##*/} $*" >>"$calls"; exit 1 ;;
esac
STUB
chmod +x "$tmp/bin/stow"
for tool in brew mise npm livery helm rex sudo launchctl systemextensionsctl cmp plutil curl ssh; do
    ln -s stow "$tmp/bin/$tool"
done
cp "$tmp/bin/stow" "$origin/scripts/install-skills.sh"
cp "$cli" "$origin/$cli"
cp scripts/log.sh "$origin/scripts/"
cp scripts/dots/{lib,packages,detect-os}.sh "$origin/scripts/dots/"
cat >"$origin/install/mac/Brewfile" <<'BREW'
brew "widget"
cask "common"
cask "screen" if ENV["HOMEBREW_DOTS_ROLE"] == "laptop"
BREW
echo '{"brew:widget":"1.0","cask:common":"3.0","cask:screen":"2.0"}' >"$origin/install/mac/brew-versions.json"
printf 'ignored\nnode_modules/\n' >"$origin/.gitignore"
echo '{}' >"$origin/$livery_config"
echo '{"dependencies":{"demo":"1.0.0"}}' >"$origin/package.json"
echo '{"lockfileVersion":3,"packages":{"node_modules/demo":{"version":"1.0.0"}}}' >"$origin/package-lock.json"
echo '{"dependencies":{}}' >"$origin/$pi_manifest"
echo '{"skills":{}}' >"$origin/skills-lock.json"
printf '[tools]\n"npm:@earendil-works/pi-coding-agent" = "1.0.0"\n  [bootstrap.packages]\n' >"$origin/$mise_dir/config.toml"
printf '[[tools."npm:@earendil-works/pi-coding-agent"]]\nversion = "1.0.0"\n' >"$origin/$mise_dir/mise.lock"
touch "$origin/notes" "$origin/README" "$origin/home/shared/.profile"
git init -q -b main "$origin"
git -C "$origin" config receive.denyCurrentBranch updateInstead

publish() {
    git -C "$origin" add -f -- "$@"
    git -C "$origin" commit -qm "update $*"
}

on() {
    home=$tmp/$1
    cd "$home/dots"
}

publish .
for role in laptop desktop; do
    git clone -q "file://$origin" "$tmp/$role/dots"
    on "$role"
    git config dots.role "$role"
    if [[ $role == laptop ]]; then git config dots.peer 'Test desktop'; else git config dots.peer 'Test laptop'; fi
    mkdir -p "$home/repos/nikbrunner" "$home/Applications/DotsSyncFixture.app" "$home/.local/share/mise/shims"
    ln -s "$tmp/bin/stow" "$home/.local/share/mise/shims/pi"
    ln -s "$home/dots" "$home/repos/nikbrunner/dots"
    echo 1.0 >"$home/version"
    touch "$home/screen" "$home/livery"
    mkdir -p node_modules/demo
    echo '{"version":"1.0.0"}' >node_modules/demo/package.json
    sandbox stow --restow --target "$home" --dir "$home/dots/home" shared macos
done

check_dots() {
    local expect=$1 calls=$2 result=ok
    shift 2
    : >"$tmp/calls"
    sandbox bash "$cli" "$@" </dev/null >"$tmp/output" 2>"$tmp/errors" || result=fail
    if [[ $result != "$expect" || $(<"$tmp/calls") != "$calls" ]]; then
        echo "line ${BASH_LINENO[*]}: dots $*: expected $expect [$calls], got $result" >&2
        return 1
    fi
}

report() {
    jq -e "$1" "$tmp/report" >/dev/null || {
        echo "line ${BASH_LINENO[*]}: expected $1" >&2
        return 1
    }
}

inspect() {
    check_dots ok '' sync inspect
    cp "$tmp/output" "$tmp/report"
    report '(.operations | type == "array") and (.blockers | type == "array") and (.pending | type == "array")'
    approval=$(jq -r .approval "$tmp/report")
}

apply() {
    local calls=$1 op
    shift
    for op in "$@"; do
        report ".operations | index(\"$op\") != null"
    done
    check_dots ok "$calls" sync apply "$approval" "$@"
}

blocked() {
    local before
    before=$(git rev-parse HEAD)
    inspect
    report '.blockers | length > 0'
    check_dots fail '' sync apply "$approval" fast-forward
    [[ $(git rev-parse HEAD) == "$before" ]]
}

advance() {
    inspect
    apply '' fast-forward
    [[ $(git rev-parse HEAD) == "$(git -C "$origin" rev-parse HEAD)" ]]
}

# Rex must identify the other checkout, return its exit status and close each block.
on laptop
touch "$home/offline"
check_dots fail '' sync peer inspect
jq -e '.status == "pending" and .peer == "Test desktop"' "$tmp/output" >/dev/null
rm "$home/offline"
git config dots.peer 'Test laptop'
check_dots fail '' sync peer inspect
git config dots.peer 'Test desktop'
git -C "$tmp/desktop/dots" config dots.peer 'Test wrong'
check_dots fail $'rex\ncapture\nclose' sync peer inspect
git -C "$tmp/desktop/dots" config dots.peer 'Test laptop'
check_dots ok $'rex\ncapture\nclose' sync peer inspect
jq -e '.role == "desktop" and .peer == "Test laptop" and .operations == ["verify"]' "$tmp/output" >/dev/null
remote_approval=$(jq -er .approval "$tmp/output")
check_dots fail $'rex\ncapture\nclose' sync peer apply invalid verify
jq -e '.role == "desktop" and .status == "pending"' "$tmp/output" >/dev/null
[[ ! -e $home/block && ! -e $tmp/desktop/dots/.git/dots-catch-up.applied ]]
check_dots ok $'rex\ncapture\nclose' sync peer apply "$remote_approval" verify
jq -e '.role == "desktop" and .status == "verified"' "$tmp/output" >/dev/null

# The peer approval must have changed only the desktop.
on desktop
git config --unset dots.role
blocked
git config dots.role unknown
blocked
git config dots.role desktop
inspect
report '.role == "desktop" and .status == "verified" and .operations == [] and .applied == .head'

# Even a running service can have the wrong binary. No restart or sudo is allowed.
git config dots.service dev.kanata.keyboard
inspect
report '.status == "pending" and any(.pending[]; contains("Service not running: dev.kanata.keyboard"))'
touch "$home/running"
inspect
report '.status == "pending" and .pending == ["Kanata service binary differs from Brew"] and .operations == []'
git config --unset dots.service

# Neither inspecting nor declining a run can record a baseline.
on laptop
inspect
report '.role == "laptop" and .head == .target and (.operations | index("install:cask:screen")) != null'
first=$approval
check_dots fail '' sync apply "$approval"
check_dots fail '' sync apply "$approval" install:cask:screen unknown
inspect
[[ $approval == "$first" && ! -s $home/screen && ! -e .git/dots-catch-up.applied ]]

# Package drift and a missing link are independent even at the same commit.
echo 1.1 >"$home/version"
check_dots fail '' sync apply "$approval" install:cask:screen
inspect
report '.head == .target and any(.packages[]; .name == "brew:widget" and .observed == "1.1" and (.reason | contains("no verified baseline")))'
echo 1.0 >"$home/version"
rm "$home/.local/bin/dots"
inspect
report '.operations | index("link") != null'
touch "$home/fail-screen"
check_dots fail screen sync apply "$approval" install:cask:screen
rm "$home/fail-screen"
inspect
apply screen install:cask:screen
[[ ! -e $home/.local/bin/dots ]]
inspect
apply link link
[[ $home/.local/bin/dots -ef $cli ]]
inspect
apply '' verify
inspect
report '.status == "verified" and .operations == [] and .pending == [] and .blockers == []'
first=$approval
cksum .git/dots-* >"$tmp/baseline"
inspect
[[ $approval == "$first" && -z $(git status --porcelain) ]]
cksum .git/dots-* | /usr/bin/cmp "$tmp/baseline" -

# The same local drift after verification is a candidate, not an automatic downgrade.
echo 1.1 >"$home/version"
inspect
report '.status == "pending" and .operations == [] and any(.packages[]; .name == "brew:widget" and (.reason | contains("candidate update")))'
echo 1.0 >"$home/version"

# Both install records still match. The application and active executable do not.
rmdir "$home/Applications/DotsSyncFixture.app"
inspect
report '.status == "pending" and .inventory.brew["cask:common"].installed == ["3.0"] and any(.pending[]; contains("app missing"))'
mkdir "$home/Applications/DotsSyncFixture.app"
touch "$home/broken-plist"
inspect
report '.status == "pending" and any(.pending[]; contains("unreadable app version"))'
rm "$home/broken-plist" "$home/.local/share/mise/shims/pi"
inspect
report '.status == "pending" and any(.pending[]; contains("executable missing"))'
ln -s "$tmp/bin/stow" "$home/.local/share/mise/shims/pi"
ln -s stow "$tmp/bin/pi"
inspect
report '.status == "pending" and any(.packages[]; (.name | endswith("pi-coding-agent")) and (.reason | contains("alternative install")))'
rm "$tmp/bin/pi"

# A health-only npm repair can install the right version before a later step fails.
rm node_modules/demo/package.json
inspect
report '.setup == [] and .operations == ["npm"]'
touch "$home/fail-npm"
check_dots fail npm sync apply "$approval" npm
jq -e '.version == "1.0.0"' node_modules/demo/package.json >/dev/null
rm "$home/fail-npm"
inspect
report '.health.operations == [] and .operations == ["npm"]'
apply npm npm
inspect
report '.status == "verified" and .operations == []'

# Stow must not expose an edited tracked file that was previously unlinked.
rm "$home/.profile"
echo private >home/shared/.profile
inspect
report 'any(.blockers[]; contains("home/shared/.profile")) and (.operations | index("link") == null)'
check_dots fail '' sync apply "$approval" link
[[ ! -e $home/.profile && $(<home/shared/.profile) == private ]]
git restore home/shared/.profile
inspect
apply link link

# brew info may clone a tap that is absent on this Mac.
touch "$home/untapped"
inspect
report 'any(.packages[]; .name == "brew:vendor/tap/other" and .operation == null and (.reason | contains("unavailable")))'
rm "$home/untapped"

# Broken membership must never turn installed packages into removal candidates.
touch "$home/fail-list"
inspect
report '(.blockers | length > 0) and all(.operations[]; startswith("remove:") | not)'
rm "$home/fail-list"

# Show edited setup code without sourcing it.
cat >>scripts/dots/packages.sh <<'UNREVIEWED'
touch "$HOME/sourced"
UNREVIEWED
blocked
[[ ! -e $home/sourced ]]
git restore scripts/dots/packages.sh

# Publish in both directions. The desktop missed two commits; its first approval expires.
echo mine >notes
echo first >README
git commit -qm first -- README
inspect
check_dots fail '' sync apply "$approval" fast-forward
apply '' publish
on desktop
echo mine >notes
before=$(git rev-parse origin/main)
inspect
report '.operations == ["fast-forward"]'
[[ $(git rev-parse origin/main) == "$before" && ! -e .git/FETCH_HEAD ]]
echo second >"$origin/README"
publish README
check_dots fail '' sync apply "$approval" fast-forward
[[ ! -s README ]]
advance
[[ $(<README) == second && $(<notes) == mine ]]
echo back >README
git commit -qm back -- README
inspect
apply '' publish
on laptop
advance
[[ $(<README) == back && $(<notes) == mine && ! -s $origin/notes ]]
git restore notes

# Overlaps include staged, untracked and ignored paths. An offline origin cannot use a cached tip.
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
inspect
mv "$origin" "$tmp/offline"
check_dots fail '' sync apply "$approval" fast-forward
blocked
mv "$tmp/offline" "$origin"
advance
[[ $(<README) == changed ]]

retry() {
    local step=$1
    advance
    inspect
    touch "$home/fail-$step"
    check_dots fail "$step" sync apply "$approval" "$@"
    [[ $(git rev-parse HEAD) == "$(git -C "$origin" rev-parse main)" ]]
    rm "$home/fail-$step"
    inspect
    apply "$(printf '%s\n' "$@")" "$@"
    inspect
    report ".operations | index(\"$step\") == null"
}

touch "$origin/home/shared/.new"
publish home/shared/.new
echo local >home/shared/.local/bin/private
blocked
[[ $(<home/shared/.local/bin/private) == local ]]
rm home/shared/.local/bin/private
retry link

# npm already installed the intermediate lockfile before Stow failed. The revert needs npm again.
jq '.name = "intermediate"' package-lock.json >"$origin/package-lock.json"
touch "$origin/home/shared/.another"
publish package-lock.json home/shared/.another
advance
inspect
touch "$home/fail-link"
check_dots fail $'npm\nlink' sync apply "$approval" npm link
/usr/bin/cmp package-lock.json "$origin/package-lock.json"
rm "$home/fail-link"
inspect
report '.operations | index("npm") == null and index("link") != null'
git -C "$origin" restore --source=HEAD~ -- package-lock.json
publish package-lock.json
advance
inspect
apply $'npm\nlink' npm link
/usr/bin/cmp package-lock.json "$origin/package-lock.json"

echo '# changed' >>"$origin/$mise_dir/config.toml"
publish "$mise_dir/config.toml"
echo local >"$mise_dir/mise.lock"
blocked
[[ $(<"$mise_dir/mise.lock") == local ]]
git restore "$mise_dir/mise.lock"
advance

# A setup diff or saved retry must never authorize removal or an unavailable provider.
unsafe_bootstrap() {
    echo "$1" >"$home/bootstrap"
    inspect
    report '.status == "pending" and .health.bootstrapBlocked and (.operations | index("bootstrap") == null)'
    check_dots fail '' sync apply "$approval" bootstrap
}
unsafe_bootstrap '{"demo":{"available":true,"packages":[{"package":"tiny","desired_state":"absent","requested_version":"1"}]}}'
echo '{}' >"$home/bootstrap"
inspect
report '.status == "failed" and .blockers != [] and .operations == []'
check_dots fail '' sync apply "$approval" bootstrap
missing='{"demo":{"available":true,"packages":[{"package":"tiny","desired_state":"present","requested_version":"1","state":"missing"}]}}'
echo "$missing" >"$home/bootstrap"
inspect
touch "$home/fail-mise"
check_dots fail mise sync apply "$approval" mise bootstrap
rm "$home/fail-mise"
unsafe_bootstrap '{"demo":{"available":false,"packages":[{"package":"tiny","desired_state":"present","requested_version":"1"}]}}'
echo "$missing" >"$home/bootstrap"
inspect
apply $'mise\nbootstrap' mise bootstrap
inspect
report '.operations | index("mise") == null and index("bootstrap") == null'
echo '# changed' >>"$origin/$mise_dir/mise.lock"
publish "$mise_dir/mise.lock"
retry mise

echo '{"name":"extensions","dependencies":{}}' >"$origin/$pi_manifest"
echo '{"version":1,"skills":{}}' >"$origin/skills-lock.json"
publish "$pi_manifest" skills-lock.json
advance
inspect
apply $'pi\nskills' pi skills
inspect
report '.operations | index("pi") == null and index("skills") == null'

# A matching theme name alone does not verify its links. No automatic reapply.
echo '{"active_theme":"dark","apps":{"rex":{"enabled":true}}}' >"$origin/$livery_config"
publish "$livery_config"
advance
printf 'theme dark\nrex enabled linked linked=false config=ok\n' >"$home/livery"
inspect
report '.status == "pending" and (.pending | tostring | contains("rex"))'
printf 'theme dark\nrex enabled linked linked=true config=ok\n' >"$home/livery"
inspect
report '.pending | tostring | contains("rex") | not'
/usr/bin/cmp "$livery_config" "$origin/$livery_config"

# Ordinary pushes still obey the remote and never wake the peer.
echo ahead >notes
git commit -qm ahead -- notes
git -C "$origin" config receive.denyCurrentBranch refuse
check_dots fail '' push
git -C "$origin" config receive.denyCurrentBranch updateInstead
check_dots ok '' push
[[ $(git rev-parse HEAD) == "$(git -C "$origin" rev-parse main)" ]]
check_dots ok '' push

git commit -qm diverged --allow-empty
echo diverged >"$origin/README"
publish README
blocked
echo 'dots sync: passed'
