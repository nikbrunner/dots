#!/usr/bin/env bash
# Restore the third-party skills listed in skills-lock.json and link each installed skill into
# home/shared/.agents/skills. Stow links the ~/.agents, ~/.claude and ~/.claude-work views of that
# folder.
set -e

dots_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
installed="$dots_dir/.agents/skills"
target="$dots_dir/home/shared/.agents/skills"
relative_target="../../../../.agents/skills"

(cd "$dots_dir" && npx -y skills experimental_install >/dev/null)

mkdir -p "$target"

_resolve_link() {
    local link="$1"
    local raw dir

    raw="$(readlink "$link")"
    if [[ "$raw" == /* ]]; then
        printf '%s\n' "$raw"
        return
    fi

    dir="$(dirname "$link")"
    while [[ "$raw" == ../* ]]; do
        dir="$(dirname "$dir")"
        raw="${raw#../}"
    done
    printf '%s/%s\n' "$dir" "$raw"
}

for link in "$target"/*; do
    if [[ -L "$link" && ! -e "$link" ]]; then
        resolved="$(_resolve_link "$link")"
        case "$resolved" in
        "$installed"/*)
            rm "$link"
            echo "removed stale $link"
            ;;
        esac
    fi
done

while IFS= read -r name; do
    [[ -d "$installed/$name" ]] || continue
    dest="$target/$name"

    if [[ -e "$dest" && ! -L "$dest" ]]; then
        echo "skipped $dest: a real file or directory is in the way" >&2
        continue
    fi

    ln -sfn "$relative_target/$name" "$dest"
    echo "linked $dest"
done < <(jq -r '.skills | keys[]' "$dots_dir/skills-lock.json")
