#!/usr/bin/env bash
set -Eeuo pipefail

cd "$(dirname "$0")/../.."
tmp=$(mktemp -d "${TMPDIR:-/tmp}/dots-sync-test.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
trap 'echo "sync.test.sh:$LINENO: $BASH_COMMAND" >&2; cat "$tmp"/{output,calls} >&2' ERR
mkdir -p "$tmp"/{bin,laptop,desktop}
touch "$tmp"/{output,calls}
for tool in bash git jq yq; do
    binary=$(type -P "$tool")
    if [[ $binary == */mise/shims/* ]]; then
        binary=${binary%/shims/*}/installs/$tool/latest/$tool
    fi
    [[ -x $binary ]]
    ln -s "$binary" "$tmp/bin/$tool"
done
export PATH="$tmp/bin:/usr/bin:/bin"
printf '[user]\nname = Test\nemail = test@example.org\n' >"$tmp/gitconfig"

sandbox() {
    env -i HOME="$tmp" PATH="$PATH" TMPDIR="$tmp" GIT_CONFIG_NOSYSTEM=1 \
        GIT_CONFIG_GLOBAL="$tmp/gitconfig" GIT_ALLOW_PROTOCOL=file "$@"
}

git() {
    sandbox git "$@"
}

cat >"$tmp/bin/brew" <<'STUB'
#!/usr/bin/env bash
set -eu
echo "${0##*/} $*" >>"$TMPDIR/calls"
file=$DOTS_DIR/install/mac/Brewfile
case "${0##*/} $*" in
    "brew bundle list --formula --file=$file") echo git ;;
    "brew bundle list --cask --file=$file") sed -n 's/^cask "\(.*\)"$/\1/p' "$file" ;;
    "brew bundle install --no-upgrade --file=$file")
        [[ ! -e $HOME/fail-brew ]] || exit 1
        if grep -Fxq 'cask "ardia"' "$file" && [[ ! -e $HOME/ardia ]]; then
            git rev-parse HEAD >"$HOME/ardia"
            echo 'installed ardia' >>"$TMPDIR/calls"
        fi ;;
    'helm repos pull --json') echo '{"pulled":[],"skipped":[],"failed":[],"summary":{"pulled":0,"skipped":0,"failed":0}}' ;;
    'mise bootstrap packages status --json '*)
        printf '{"brew":{"available":true,"packages":[{"package":"example","desired_state":"%s","requested_version":"latest","state":"installed"}]}}\n' "$(<"$HOME/desired")" ;;
    'mise install '* | 'mise bootstrap packages apply '* | 'stow '* | 'install-skills.sh ' | 'npm '*) ;;
    *) echo "unexpected: ${0##*/} $*" >&2; exit 1 ;;
esac
STUB
chmod +x "$tmp/bin/brew"
for tool in helm mise stow npm curl ssh sudo rex; do
    ln -s brew "$tmp/bin/$tool"
done

cli=home/shared/.local/bin/dots
brewfile=install/mac/Brewfile
seed=$tmp/seed
mkdir -p "$seed"/{scripts/dots,install/mac,home/shared/.config/mise,"${cli%/*}"}
cp "$cli" "$seed/$cli"
cp scripts/log.sh "$seed/scripts/"
cp scripts/dots/packages.sh "$seed/scripts/dots/"
cp "$tmp/bin/brew" "$seed/scripts/install-skills.sh"
cat >"$seed/scripts/dots/detect-os.sh" <<'STUB'
#!/usr/bin/env bash
get_os() { echo macos; }
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then get_os; fi
STUB
chmod +x "$seed/scripts/dots/detect-os.sh"
# Keep the real push flow, but give chores nothing to stage or clean.
{
    echo 'load_config() { :; }'
    echo 'dots_clean_sessions() { :; }'
    sed -n 's/^\(dots_stage_[a-z_]*\)() {$/\1() { return 1; }/p' scripts/dots/lib.sh
} >"$seed/scripts/dots/lib.sh"
printf '[bootstrap.packages]\n"brew:example" = "latest"\n' >"$seed/home/shared/.config/mise/config.toml"
echo 'brew "git"' >"$seed/$brewfile"
touch "$seed/notes"

cd "$tmp"
git init -q -b main seed
git -C seed add .
git -C seed commit -qm initial
initial=$(git -C seed rev-parse HEAD)
git clone -q --bare seed origin.git
for role in laptop desktop; do
    git clone -q "$tmp/origin.git" "$role/dots"
    git -C "$role/dots" config dots.role "$role"
done

check_dots() {
    local home=$tmp/$1 result=ok
    : >calls
    sandbox HOME="$home" DOTS_DIR="$home/dots" "$home/dots/$cli" "$2" <<<n >output 2>&1 || result=fail
    if [[ $result != "$3" ]]; then
        echo "line ${BASH_LINENO[*]}: $1 dots $2 expected $3, got $result" >&2
        return 1
    fi
}

blocked_pull() {
    local before
    before=$(git -C desktop/dots rev-parse HEAD)
    check_dots desktop pull fail
    [[ ! -s calls && $(git -C desktop/dots rev-parse HEAD) == "$before" ]]
}

echo 'cask "ardia"' >>"laptop/dots/$brewfile"
git -C laptop/dots commit -qm 'Add Ardia' -- "$brewfile"
published=$(git -C laptop/dots rev-parse HEAD)

echo mine >laptop/dots/notes
git -C laptop/dots add notes
check_dots laptop push fail
[[ $(git -C laptop/dots show :notes) == mine && $(git -C origin.git rev-parse main) == "$initial" ]]
git -C laptop/dots restore --staged --worktree notes
check_dots laptop push ok
[[ ! -s calls && $(git -C origin.git rev-parse main) == "$published" ]]
[[ $(git -C desktop/dots rev-parse HEAD) == "$initial" && ! -e desktop/ardia ]]

# An offline or dirty receiver must wait, even when the edit would merge cleanly.
mv origin.git offline
blocked_pull
mv offline origin.git
echo mine >desktop/dots/notes
blocked_pull
[[ $(<desktop/dots/notes) == mine && -z $(git -C desktop/dots stash list) ]]
git -C desktop/dots add notes
blocked_pull
[[ $(git -C desktop/dots show :notes) == mine ]]
git -C desktop/dots restore --staged --worktree notes

echo present >desktop/desired
check_dots desktop pull ok
[[ $(git -C desktop/dots rev-parse HEAD) == "$published" && $(<desktop/ardia) == "$published" ]]
grep -q '^mise bootstrap packages apply ' calls
grep -q '^stow ' calls

echo absent >desktop/desired
check_dots desktop pull fail
grep -q '^mise bootstrap packages status ' calls
[[ $(<calls) != *'mise bootstrap packages apply '* ]]
echo present >desktop/desired

# A missing app needs setup even at the same commit. A failed install stays retryable.
rm desktop/ardia
touch desktop/fail-brew
check_dots desktop pull fail
grep -q '^brew bundle install --no-upgrade ' calls
[[ ! -e desktop/ardia ]]
rm desktop/fail-brew
check_dots desktop pull ok
[[ $(<desktop/ardia) == "$published" ]]
check_dots desktop pull ok
[[ $(<desktop/ardia) == "$published" && $(<calls) != *'installed ardia'* ]]

# Make ordinary git pull willing to merge, so the CLI must enforce fast-forward only.
git -C desktop/dots config pull.rebase false
git -C desktop/dots commit -qm local --allow-empty
git -C laptop/dots commit -qm upstream --allow-empty
check_dots laptop push ok
[[ $(git -C origin.git rev-parse main) == "$(git -C laptop/dots rev-parse HEAD)" ]]
blocked_pull
echo 'dots push/pull: passed'
