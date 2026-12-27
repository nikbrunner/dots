#!/usr/bin/env bash

DOTS_DIR="${DOTS_DIR:-$HOME/repos/nikbrunner/dots}"
_PACKAGES_SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

# shellcheck disable=SC1091
source "$_PACKAGES_SCRIPT_DIR/../log.sh"
# shellcheck disable=SC1091
source "$_PACKAGES_SCRIPT_DIR/detect-os.sh"

_packages_mise_dir() {
    printf '%s\n' "$DOTS_DIR/home/shared/.config/mise"
}

_packages_brewfile() {
    printf '%s\n' "$DOTS_DIR/install/mac/Brewfile"
}

_packages_unmanaged() {
    local entries key
    entries=$(git -C "$DOTS_DIR" config --local --get-all dots.unmanaged) || {
        [[ $? == 1 ]] && return 0
        return 1
    }
    while IFS= read -r key; do
        if [[ ! $key =~ ^(brew|cask|mise):[[:alnum:]@][[:alnum:]._@+:/-]*$ ]]; then
            log_fail "Invalid dots.unmanaged package: $key" >&2
            return 1
        fi
        printf '%s\n' "$key"
    done <<<"$entries"
}

_packages_brew_bundle() {
    local role unmanaged key
    local formulae=${HOMEBREW_BUNDLE_BREW_SKIP:-} casks=${HOMEBREW_BUNDLE_CASK_SKIP:-}
    if ! role=$(git -C "$DOTS_DIR" config --local --get-all dots.role) || [[ $role != laptop && $role != desktop ]]; then
        log_fail "Set dots.role to laptop or desktop in local Git config" >&2
        return 1
    fi
    unmanaged=$(_packages_unmanaged) || return 1
    while IFS= read -r key; do
        case $key in
        brew:*) formulae+="${formulae:+ }${key#brew:}" ;;
        cask:*) casks+="${casks:+ }${key#cask:}" ;;
        esac
    done <<<"$unmanaged"
    HOMEBREW_DOTS_ROLE="$role" HOMEBREW_BUNDLE_BREW_SKIP="$formulae" HOMEBREW_BUNDLE_CASK_SKIP="$casks" \
        brew bundle "$@" --file="$(_packages_brewfile)"
}

_packages_brew_lists() {
    local kind names name keys=()
    for kind in formula cask; do
        names=$(_packages_brew_bundle list "--$kind") || return 1
        [[ -n $names ]] || continue
        while IFS= read -r name; do
            if [[ ! $name =~ ^[[:alnum:]@][[:alnum:]._@+/-]*$ ]]; then
                log_fail "Invalid Brewfile $kind list" >&2
                return 1
            fi
            keys+=("${kind/formula/brew}:$name")
        done <<<"$names"
    done
    if [[ ${#keys[@]} == 0 ]]; then
        log_fail "Empty Brewfile package list" >&2
        return 1
    fi
    printf '%s\n' "${keys[@]}"
}

# Only call after reviewing the local Brewfile. Bundle evaluates Ruby even for list.
_packages_brew_inventory() (
    set -o pipefail
    export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1
    # With the API disabled, even `brew info` can try to install the core tap.
    unset HOMEBREW_NO_INSTALL_FROM_API
    local declared versions prefix receipts packages key binary binaries app actual apps path
    declared=$(_packages_brew_lists) || return 1
    versions=$(brew list --versions --json) || return 1
    prefix=$(brew --prefix) || return 1
    [[ $prefix == /* ]] || return 1

    # `info` can omit third-party formulae. Receipts also retain the original
    # source path after a tap migration, and installed_on_request for casks.
    shopt -s nullglob
    receipts=$(jq -nc '
        reduce inputs as $r ({};
            (input_filename | split("/")) as $path |
            (if $path[-2] == ".metadata" then "cask:" else "brew:" end) + $path[-3] as $key |
            .[$key].direct = (.[$key].direct or $r.installed_on_request == true) |
            .[$key].taps += ([$r.source.tap, ($r.source.path // "" |
                capture("/Taps/(?<org>[^/]+)/homebrew-(?<repo>[^/]+)/") | "\(.org)/\(.repo)")]
                | map(select(. != null and . != "homebrew/core"))))' \
        "$prefix"/Cellar/*/*/INSTALL_RECEIPT.json "$prefix"/Caskroom/*/.metadata/INSTALL_RECEIPT.json </dev/null) || return 1
    packages=$(brew info --json=v2 --installed | jq -ecs --arg declared "$declared" \
        --argjson versions "$versions" --argjson receipts "$receipts" '
        def valid: type == "string" and length > 0;
        def inventory: (.formulae | type == "array") and (.casks | type == "array") and
            (.formulae + .casks | length > 0);
        if length != 1 or (.[0] | inventory | not) or ($versions | inventory | not) then
            error("Empty or invalid Homebrew inventory") end |
        .[0] as $info |
        INDEX($info.formulae[]; .name) as $formulae |
        INDEX($info.casks[]; .token) as $casks |
        def available:
            if .disabled then null
            elif .token then .version
            elif .versions.stable and (.revision // 0) > 0 then "\(.versions.stable)_\(.revision)"
            else .versions.stable end;
        def record($meta; $direct):
            if (.versions | type != "array" or length == 0 or any(.[]; valid | not)) then
                error("Invalid installed versions") end |
            {installed:(.versions | unique), linked:.linked_version, optlinked:.optlinked_version,
             pinned:.pinned_version, direct:$direct, actual:$meta.bundle_short_version,
             keg_only:($meta.keg_only == true), available:($meta | available), alternative:null};
        def match_key($names):
            . as $declared | first($names[] | select($declared[.].declared)) // $names[0];
        reduce ($declared | split("\n")[]) as $key ({};
            ($key | split(":")[1]) as $name |
            (if $key | startswith("brew:") then $formulae[$name] else $casks[$name] end) as $meta |
            .[$key] = {installed:[], linked:null, optlinked:null, pinned:null, direct:false,
                actual:null, available:($meta | available), alternative:null, declared:true}) |
        reduce $versions.formulae[] as $f (.;
            $formulae[$f.name] as $meta |
            $receipts["brew:" + $f.name] as $receipt |
            ([$f.name, $meta.aliases[]?, $meta.oldnames[]?] | unique) as $short |
            ([$receipt.taps[]? as $tap | $short[] | $tap + "/" + .] +
                [$meta.full_name, $f.name] + $short | map(select(. != null) | "brew:" + .)) as $names |
            match_key($names) as $key |
            (any(keys[]; startswith("brew:") and (split("/")[-1] == $f.name))) as $ambiguous |
            (if ($receipt.taps | length) > 0 and ($receipt.taps | index($meta.tap)) == null then null else $meta end) as $source |
            ($f | record($source; ($receipt.direct == true or any($source.installed[]?; .installed_on_request == true)))) as $row |
            if $ambiguous and (has($key) | not) then . else .[$key] = ($row + {declared:has($key)}) end) |
        reduce $versions.casks[] as $c (.;
            $casks[$c.token] as $meta |
            match_key([$c.token, $meta.old_tokens[]?] | map("cask:" + .)) as $key |
            ($c | record($meta; ($meta.installed_on_request == true or $receipts["cask:" + $c.token].direct == true))) as $row |
            (first($meta.artifacts[]?.app? | select(type == "array") | .[1].target // .[0]) // null) as $app |
            .[$key] = ($row + {declared:has($key), app:$app, appMissing:false})) |
        with_entries(select(.value.declared or .value.direct))') || return 1

    # Resolve executables without running anything found on PATH.
    binaries=$(while IFS= read -r key; do
        binary=${key#brew:}
        binary=$(type -P -- "${binary##*/}") || continue
        printf '%s\t%s\n' "$key" "$binary"
    done < <(jq -r 'keys[] | select(startswith("brew:"))' <<<"$packages"))
    # A receipt can outlive the app or its metadata.
    apps=$(while IFS=$'\t' read -r key app; do
        path="/Applications/${app##*/}"
        [[ -d $path ]] || path="$HOME/Applications/${app##*/}"
        if [[ ! -d $path ]]; then
            printf '%s\tmissing\n' "$key"
        elif actual=$(plutil -extract CFBundleShortVersionString raw -o - "$path/Contents/Info.plist" 2>/dev/null) && [[ -n $actual ]]; then
            printf '%s\tversion\t%s\n' "$key" "$actual"
        else
            printf '%s\tunreadable\n' "$key"
        fi
    done < <(jq -r 'to_entries[] | select(.value.app) | [.key,.value.app] | @tsv' <<<"$packages"))
    jq -ce --arg binaries "$binaries" --arg apps "$apps" --arg prefix "$prefix/" '
        reduce ($apps | split("\n")[] | split("\t")) as [$key, $state, $actual] (.;
            .[$key].appMissing = ($state == "missing") | .[$key].actual = $actual) |
        reduce ($binaries | split("\n")[] | split("\t")) as [$key, $path] (.;
            .[$key].binary = $path |
            if $path | startswith($prefix) then . else .[$key].alternative = $path end)' <<<"$packages"
)

_packages_mise_inventory() (
    set -o pipefail
    local expected installed current
    expected=$(yq -p=toml -o=json '.tools' "$(_packages_mise_dir)/mise.lock" | jq -ce 'map_values(map(.version))') || return 1
    cd "$HOME" || return 1
    export MISE_OFFLINE=1 MISE_AUTO_INSTALL=0
    # --global hides extras; the lock alone can include other platforms.
    installed=$(mise ls --installed --json) || return 1
    current=$(mise ls --global --current --json) || return 1
    local pi claude
    pi=$(type -P pi) || pi=''
    claude=$(type -P claude) || claude=''
    jq -ces --argjson expected "$expected" --argjson current "$current" \
        --arg pi "$pi" --arg claude "$claude" --arg shims "${MISE_DATA_DIR:-$HOME/.local/share/mise}/shims/" '
        def tools: type == "object" and length > 0 and all(.[]; type == "array" and length > 0);
        if length != 1 or (.[0] | tools | not) or ($expected | tools | not) or ($current | tools | not) then
            error("Empty or invalid mise inventory or lock") end |
        .[0] as $installed |
        reduce (($current + $installed) | keys[]) as $name ({};
            ($installed[$name] // []) as $rows |
            (if $name == "npm:@earendil-works/pi-coding-agent" then $pi
             elif $name == "npm:@anthropic-ai/claude-code" then $claude else null end) as $bin |
            .["mise:" + $name] = {installed:([$rows[].version] | unique), executableMissing:($bin == ""),
                alternative:(if ($bin // "") == "" or ($bin | startswith($shims)) or
                    any($rows[]; .install_path as $root | .active and $root != null and ($bin | startswith($root + "/")))
                    then null else $bin end),
                active:([$rows[] | select(.active) | .version] | unique),
                expected:(($expected[$name] // []) | unique),
                declared:($current | has($name)), direct:($rows | length > 0)}) |
        if any(.[] | (.installed + .expected)[]; type != "string" or length == 0) then
            error("Invalid mise version") else . end' <<<"$installed"
)

_packages_inventory() {
    local brew mise unmanaged
    unmanaged=$(_packages_unmanaged) || return 1
    brew=$(_packages_brew_inventory) || return 1
    mise=$(_packages_mise_inventory) || return 1
    jq -ncS --argjson brew "$brew" --argjson mise "$mise" --arg unmanaged "$unmanaged" \
        '{brew:$brew, mise:$mise, unmanaged:($unmanaged | split("\n") | unique)}'
}

_packages_arch_packages() {
    awk '!/^[[:space:]]*#/ && NF { print $1 }' "$DOTS_DIR/install/linux/pkglist.txt"
}

_packages_run_mise() {
    if ! command -v mise >/dev/null 2>&1; then
        log_warn "mise not found — skipping mise packages"
        return 1
    fi

    local unmanaged key disabled=${MISE_DISABLE_TOOLS:-}
    if [[ $(get_os) == macos ]]; then
        unmanaged=$(_packages_unmanaged) || return 1
        while IFS= read -r key; do
            [[ $key == mise:* ]] && disabled+="${disabled:+,}${key#mise:}"
        done <<<"$unmanaged"
    fi
    if [[ "${1:-}" == "--upgrade" ]]; then
        MISE_DISABLE_TOOLS="$disabled" mise upgrade --cd "$(_packages_mise_dir)"
    else
        MISE_DISABLE_TOOLS="$disabled" mise install --cd "$(_packages_mise_dir)" --locked
    fi
}

_packages_run_mise_bootstrap() {
    if ! command -v mise >/dev/null 2>&1; then
        log_warn "mise not found — skipping mise bootstrap packages"
        return 1
    fi

    local dir packages status
    dir=$(_packages_mise_dir)
    if [[ $(get_os) == macos ]]; then
        packages=$(yq -p=toml -o=json '.bootstrap.packages' "$dir/config.toml") || return 1
        if [[ $packages != null ]]; then
            status=$(mise bootstrap packages status --json --cd "$dir") || return 1
            if ! jq -es '
                def nonempty: type == "string" and length > 0;
                length == 1 and (.[0] | type == "object" and length > 0 and
                    all(.[]; .available == true and (.packages | type == "array" and length > 0) and
                        all(.packages[]; (.package | nonempty) and .desired_state == "present" and
                            (.requested_version | nonempty))))' <<<"$status" >/dev/null; then
                log_fail "Review invalid, unavailable or removal-only mise bootstrap packages" >&2
                return 1
            fi
        fi
    fi
    mise bootstrap packages apply --cd "$dir" --yes
}

_packages_run_brew() {
    _packages_brew_lists >/dev/null || return 1
    if [[ "${1:-}" == "--upgrade" ]]; then
        _packages_brew_bundle install --upgrade
    else
        _packages_brew_bundle install --no-upgrade
    fi
}

_packages_run_arch() {
    local package_manager
    local packages=()

    if [[ -f "$DOTS_DIR/install/linux/pkglist.txt" ]]; then
        mapfile -t packages < <(_packages_arch_packages)
    fi

    if [[ ${#packages[@]} -eq 0 ]]; then
        log_info "No Arch packages declared"
        return 0
    fi

    if command -v paru >/dev/null 2>&1; then
        package_manager=(paru)
    elif command -v pacman >/dev/null 2>&1; then
        package_manager=(sudo pacman)
    else
        log_warn "Neither paru nor pacman found — skipping Arch packages"
        return 1
    fi

    "${package_manager[@]}" -S --needed --noconfirm "${packages[@]}"
}

packages_install() {
    local upgrade=false
    local failures=0
    local os

    [[ "${1:-}" == "--upgrade" ]] && upgrade=true
    os=$(get_os)

    if [[ $os == macos ]]; then
        if [[ $upgrade == true ]]; then
            log_section "Upgrade Homebrew packages"
        else
            log_section "Install Homebrew packages"
        fi
        _packages_run_brew "$@" || return 1
    fi

    if [[ "$upgrade" == true ]]; then
        log_section "Upgrade mise tools"
        _packages_run_mise --upgrade || failures=$((failures + 1))
    else
        log_section "Install mise tools"
        _packages_run_mise || failures=$((failures + 1))
    fi

    log_section "Install mise bootstrap packages"
    _packages_run_mise_bootstrap || failures=$((failures + 1))

    case "$os" in
    macos) ;;
    arch)
        log_section "Install Arch packages"
        _packages_run_arch || failures=$((failures + 1))
        ;;
    linux)
        log_info "No native package declaration for Linux"
        ;;
    *)
        log_warn "Unsupported OS: $os"
        failures=$((failures + 1))
        ;;
    esac

    [[ "$failures" -eq 0 ]]
}

_packages_remove_candidate_files() {
    rm -f "$1" "$2"
}

_packages_add_candidate() {
    local candidates_file="$1"
    local timestamp="$2"
    local kind="$3"
    local name="$4"
    local version="$5"
    local label="$6"

    printf '%s\t%s\t%s\t%s\t%s\n' "$timestamp" "$kind" "$name" "$version" "$label" >>"$candidates_file"
}

_packages_epoch_from_date() {
    local value="$1"
    local epoch

    [[ -z "$value" || "$value" == "(null)" ]] && return 1
    if [[ "$OSTYPE" == darwin* ]]; then
        epoch=$(date -j -f '%Y-%m-%d %H:%M:%S %z' "$value" '+%s' 2>/dev/null) || return 1
    else
        epoch=$(date -d "$value" '+%s' 2>/dev/null) || return 1
    fi
    [[ "$epoch" =~ ^[0-9]+$ ]] || return 1
    printf '%s\n' "$epoch"
}

_packages_stat_epoch() {
    local path="$1"
    local epoch

    [[ -e "$path" ]] || return 1
    if [[ "$OSTYPE" == darwin* ]]; then
        epoch=$(stat -f '%a' "$path" 2>/dev/null) || return 1
    else
        epoch=$(stat -c '%X' "$path" 2>/dev/null) || return 1
    fi
    [[ "$epoch" =~ ^[0-9]+$ ]] || return 1
    printf '%s\n' "$epoch"
}

_packages_format_timestamp() {
    local epoch="$1"

    if [[ -z "$epoch" || "$epoch" -ge 9999999999 ]]; then
        printf '%s\n' "unknown"
    elif [[ "$OSTYPE" == darwin* ]]; then
        date -r "$epoch" '+%Y-%m-%d' 2>/dev/null || printf '%s\n' "unknown"
    else
        date -d "@$epoch" '+%Y-%m-%d' 2>/dev/null || printf '%s\n' "unknown"
    fi
}

_packages_cask_app_path() {
    local name="$1"
    local app
    local root

    app=$(brew info --json=v2 --installed "$name" 2>/dev/null | jq -r '.casks[0].artifacts[]?.app[]? // empty' | head -1)
    [[ -z "$app" ]] && return 1

    for root in /Applications "$HOME/Applications"; do
        if [[ -d "$root/$app" ]]; then
            printf '%s\n' "$root/$app"
            return 0
        fi
    done
    return 1
}

_packages_brew_last_used() {
    local kind="$1"
    local name="$2"
    local path
    local value
    local epoch

    if [[ "$kind" == "brew-cask" ]]; then
        path=$(_packages_cask_app_path "$name") || true
        if [[ -n "$path" ]] && command -v mdls >/dev/null 2>&1; then
            value=$(mdls -raw -name kMDItemLastUsedDate "$path" 2>/dev/null) || true
            epoch=$(_packages_epoch_from_date "$value") || true
            [[ -n "$epoch" ]] && printf '%s\n' "$epoch" && return 0
        fi
    elif [[ "$kind" == "brew-formula" ]]; then
        path=$(brew --prefix "$name" 2>/dev/null) || true
        epoch=$(_packages_stat_epoch "$path") || true
        [[ -n "$epoch" ]] && printf '%s\n' "$epoch" && return 0
    fi

    printf '%s\n' 9999999999
}

_packages_mise_last_used() {
    local name="$1"
    local version="$2"
    local path
    local epoch

    path=$(mise where "$name@$version" 2>/dev/null) || true
    epoch=$(_packages_stat_epoch "$path") || true
    [[ -n "$epoch" ]] && printf '%s\n' "$epoch" && return 0
    printf '%s\n' 9999999999
}

_packages_arch_last_used() {
    local name="$1"
    local path
    local epoch

    path=$(pacman -Ql "$name" 2>/dev/null | awk '$1 ~ /^\/usr\/bin\// { print $1; exit }') || true
    epoch=$(_packages_stat_epoch "$path") || true
    [[ -n "$epoch" ]] && printf '%s\n' "$epoch" && return 0
    printf '%s\n' 9999999999
}

_packages_collect_mac() {
    local candidates_file="$1"
    local inventory extras key kind name version timestamp date_label label
    inventory=$(_packages_inventory) || return 1
    extras=$(jq -r '
        .unmanaged as $skip | (.brew + .mise) | to_entries[] |
        .key as $key | select(($skip | index($key)) == null) |
        select(.value.direct and (.value.declared | not) and (.value.active | length == 0)) |
        (if $key | startswith("mise:") then .value.installed[] else "unknown" end) as $version |
        [$key, $version] | @tsv' <<<"$inventory") || return 1
    while IFS=$'\t' read -r key version; do
        [[ -n $key ]] || continue
        name=${key#*:}
        case $key in
        brew:*)
            kind="brew-formula"
            label="Homebrew formula: $name [filesystem access"
            timestamp=$(_packages_brew_last_used "$kind" "$name")
            ;;
        cask:*)
            kind="brew-cask"
            label="Homebrew cask: $name [last used"
            timestamp=$(_packages_brew_last_used "$kind" "$name")
            ;;
        mise:*)
            kind=mise
            label="mise tool: $name@$version [filesystem access"
            timestamp=$(_packages_mise_last_used "$name" "$version")
            ;;
        esac
        date_label=$(_packages_format_timestamp "$timestamp")
        _packages_add_candidate "$candidates_file" "$timestamp" "$kind" "$name" "$version" "$label: $date_label]" || return 1
    done <<<"$extras"
}

_packages_collect_mise() {
    local candidates_file="$1"
    local installed current
    local name version timestamp date_label

    command -v mise >/dev/null 2>&1 || return 0
    command -v jq >/dev/null 2>&1 || return 0

    installed=$(mise ls --global --installed --json 2>/dev/null) || return 0
    current=$(mise ls --global --current --json 2>/dev/null) || current='{}'

    while IFS= read -r name; do
        [[ -z "$name" ]] && continue
        if jq -e --arg name "$name" 'has($name)' <<<"$current" >/dev/null; then
            while IFS=$'\t' read -r version; do
                [[ -z "$version" ]] && continue
                if ! jq -e --arg name "$name" --arg version "$version" '.[$name][]? | select(.version == $version)' <<<"$current" >/dev/null; then
                    log_info "Extra mise version retained: $name@$version"
                fi
            done < <(jq -r --arg name "$name" '.[$name][]?.version // empty' <<<"$installed")
            continue
        fi
        while IFS=$'\t' read -r version; do
            [[ -z "$version" ]] && continue
            timestamp=$(_packages_mise_last_used "$name" "$version")
            date_label=$(_packages_format_timestamp "$timestamp")
            _packages_add_candidate "$candidates_file" "$timestamp" mise "$name" "$version" "mise tool: $name@$version [filesystem access: $date_label]"
        done < <(jq -r --arg name "$name" '.[$name][]?.version // empty' <<<"$installed")
    done < <(jq -r 'keys[]' <<<"$installed")
}

_packages_collect_arch() {
    local candidates_file="$1"
    local declared_file="$DOTS_DIR/install/linux/pkglist.txt"
    local name timestamp date_label
    local -A declared=()
    local query_command=(pacman)

    [[ -f "$declared_file" ]] || return 0
    if ! command -v pacman >/dev/null 2>&1; then
        command -v paru >/dev/null 2>&1 || return 0
        query_command=(paru)
    fi

    while IFS= read -r name; do
        [[ -n "$name" ]] && declared["$name"]=1
    done < <(_packages_arch_packages)

    while IFS= read -r name; do
        [[ -z "$name" || -n "${declared[$name]:-}" ]] && continue
        timestamp=$(_packages_arch_last_used "$name")
        date_label=$(_packages_format_timestamp "$timestamp")
        _packages_add_candidate "$candidates_file" "$timestamp" arch "$name" unknown "Arch package: $name [filesystem access: $date_label]"
    done < <("${query_command[@]}" -Qqe 2>/dev/null || true)
}

_packages_uninstall() {
    local kind="$1"
    local name="$2"
    local version="$3"

    case "$kind" in
    brew-formula)
        brew uninstall --formula "$name"
        ;;
    brew-cask)
        brew uninstall --cask "$name"
        ;;
    mise)
        mise uninstall "$name@$version"
        ;;
    arch)
        if command -v paru >/dev/null 2>&1; then
            paru -Rns --noconfirm "$name"
        else
            sudo pacman -Rns --noconfirm "$name"
        fi
        ;;
    esac
}

_packages_pick() {
    local header="$1"
    shift
    local options=("$@")
    local choice
    local index
    local selected=()

    if command -v gum >/dev/null 2>&1; then
        gum choose --no-limit --header "$header" "${options[@]}"
        return
    fi

    echo "$header"
    for index in "${!options[@]}"; do
        printf '  [%s] %s\n' "$((index + 1))" "${options[$index]}"
    done
    printf 'Selection (comma-separated, blank to cancel): '
    read -r choice
    [[ -z "$choice" ]] && return 0
    IFS=',' read -ra selected <<<"$choice"
    for index in "${selected[@]}"; do
        [[ "$index" =~ ^[0-9]+$ && "$index" -ge 1 && "$index" -le ${#options[@]} ]] || continue
        printf '%s\n' "${options[$((index - 1))]}"
    done
}

packages_purge() {
    local dry_run=false
    local os
    local candidates_file sorted_file
    local timestamp kind name version label
    local selected selected_id id
    local -A candidate_kind=()
    local -A candidate_name=()
    local -A candidate_version=()
    local -A candidate_label=()
    local ids=()
    local labels=()
    local selected_ids=()
    local failures=0

    [[ "${1:-}" == "--dry-run" ]] && dry_run=true
    os=$(get_os)
    candidates_file=$(mktemp)
    sorted_file=$(mktemp)

    if [[ $os == macos ]]; then
        if ! _packages_collect_mac "$candidates_file"; then
            _packages_remove_candidate_files "$candidates_file" "$sorted_file"
            log_fail "Cannot determine installed and declared packages. Purge cancelled." >&2
            return 1
        fi
    else
        _packages_collect_mise "$candidates_file"
        if [[ $os == arch ]]; then _packages_collect_arch "$candidates_file"; fi
    fi

    sort -t $'\t' -k1,1n -k5,5 "$candidates_file" >"$sorted_file"

    while IFS=$'\t' read -r timestamp kind name version label; do
        [[ -z "$kind" ]] && continue
        id="$kind:$name${version:+@$version}"
        candidate_kind["$id"]="$kind"
        candidate_name["$id"]="$name"
        candidate_version["$id"]="$version"
        candidate_label["$id"]="$label"
        ids+=("$id")
        labels+=("$label")
        printf '%s\n' "$label"
    done <"$sorted_file"

    if [[ ${#ids[@]} -eq 0 ]]; then
        log_okay "No undeclared packages found"
        _packages_remove_candidate_files "$candidates_file" "$sorted_file"
        return 0
    fi

    if [[ "$dry_run" == true ]]; then
        log_info "Dry run — no packages were removed"
        _packages_remove_candidate_files "$candidates_file" "$sorted_file"
        return 0
    fi

    selected=$(_packages_pick "Select packages to uninstall (oldest first):" "${labels[@]}") || true
    [[ -z "$selected" ]] && {
        log_info "No packages selected"
        _packages_remove_candidate_files "$candidates_file" "$sorted_file"
        return 0
    }

    while IFS= read -r selected; do
        [[ -z "$selected" ]] && continue
        selected_id=""
        for id in "${ids[@]}"; do
            if [[ "$selected" == "${candidate_label[$id]}" || "${candidate_label[$id]}" == "$selected"* ]]; then
                selected_id="$id"
                break
            fi
        done
        [[ -n "$selected_id" ]] && selected_ids+=("$selected_id")
    done <<<"$selected"

    [[ ${#selected_ids[@]} -eq 0 ]] && {
        log_info "No packages selected"
        _packages_remove_candidate_files "$candidates_file" "$sorted_file"
        return 0
    }

    if ! confirm "Uninstall ${#selected_ids[@]} selected package(s)?"; then
        log_info "Uninstall cancelled"
        _packages_remove_candidate_files "$candidates_file" "$sorted_file"
        return 0
    fi

    for id in "${selected_ids[@]}"; do
        kind="${candidate_kind[$id]}"
        name="${candidate_name[$id]}"
        version="${candidate_version[$id]}"
        log_info "Removing ${candidate_label[$id]}"
        _packages_uninstall "$kind" "$name" "$version" || failures=$((failures + 1))
    done

    _packages_remove_candidate_files "$candidates_file" "$sorted_file"
    [[ "$failures" -eq 0 ]]
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    packages_install "$@"
fi
