#!/bin/bash

FORMATS=(linux-x86_64 linux-arm64 windows-x86_64 windows-arm64 macos-universal)

status=0

cd "$(dirname "$0")" || exit 1

require() {

    local bin
    if bin=$(command -v "$1"); then
        echo "$1 found at: $bin"
    else
        echo "$1 is required but was not found" >&2
        exit 1
    fi

}

projects() {

    ## a game is a folder in games/ with a project.godot
    find games -mindepth 2 -maxdepth 2 -name project.godot -printf '%h\n' | sed 's|^games/||' | sort

}

output() {

    case "$2" in
        linux-*) echo "build/$1-$2.sh" ;;
        windows-*) echo "build/$1-$2.zip" ;;
        macos-*) echo "build/$1-$2.dmg" ;;
    esac

}

engine() {

    ## engine <game> <arguments of godot>...: shows what it printed only if something went wrong. Godot
    ## exits with 0 even if a script has errors, and exports a game that can't start.
    local log result
    log=$(mktemp)
    godot --headless --path "games/$1" "${@:2}" > "$log" 2>&1
    result=$?
    if grep -Eq '^(SCRIPT )?ERROR' "$log"; then
        result=1
    fi
    [[ $result -eq 0 ]] || cat "$log" >&2
    rm -f "$log"
    return "$result"

}

bundle() (

    ## bundle <game> <format> <absolute path of the output>: the formats are the names of the presets in
    ## export_presets.cfg. The scripts makesh.sh and makedmg.sh are from aljazmc/godot-buildfor….
    set -e
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT

    case "$2" in
        linux-*)
            engine "$1" --export-release "$2" "$tmp/$1"
            makesh.sh "$tmp" "$1" "$3"
            ;;
        windows-*)
            engine "$1" --export-release "$2" "$tmp/$1.exe"
            (cd "$tmp" && zip -q "$3" "$1.exe")
            ;;
        macos-*)
            engine "$1" --export-release "$2" "$tmp/$1.zip"
            unzip -q "$tmp/$1.zip" -d "$tmp"
            makedmg.sh "$tmp"/*.app "$3" 2> /dev/null
            ;;
    esac

)

current() {

    ## whether a file is newer than everything it is made of. In the CI it comes from a cache whose
    ## key is the hash of all that, and there every checkout is newer.
    [[ -e $2 ]] || return 1
    [[ -n ${CI:-} || -z $(find project.sh "games/$1" -name .godot -prune -o -newer "$2" -print -quit) ]]

}

run() {

    local file result
    file=$(output "$1" "$2")

    if current "$1" "$file"; then
        echo "Skipping $file (nothing has changed)"
        return
    fi

    mkdir -p build
    rm -f "$file"
    ## not in the condition of the if: Bash ignores the set -e of bundle there, and goes on after an error
    bundle "$1" "$2" "$PWD/$file"
    result=$?
    if [[ $result -eq 0 && -s $file ]]; then
        echo "Built $file"
    else
        echo "FAILED: $2 for $1" >&2
        rm -f "$file"
        status=1
    fi

}

tests() {

    local script
    for script in "games/$1"/tests/test_*.gd; do
        [[ -f $script ]] || { echo "No tests: games/$1 has no tests/test_*.gd"; return; }
        if engine "$1" --script "tests/${script##*/}"; then
            echo "OK: $script"
        else
            echo "FAILED: $script" >&2
            status=1
        fi
    done

}

play() {

    ## needs a screen, such as the one of ./desktop.sh
    godot --path "games/$1" || status=1

}

remove() {

    local file
    file=$(output "$1" "$2")

    if [[ -e $file ]]; then
        rm -f "$file"
        echo "Removed $file"
    fi

}

usage() {

    local IFS="|"
    echo "You should use: $0 clean" >&2
    echo "            or: $0 {all|<game>} {all|${FORMATS[*]}}" >&2
    echo "            or: $0 {all|<game>} {all|${FORMATS[*]}} clean" >&2
    echo "            or: $0 {all|<game>} test" >&2
    echo "            or: $0 <game> play" >&2
    echo "Games: $(projects | paste -sd' ')" >&2
    exit 1

}

if [[ $# -eq 1 && $1 == clean ]]; then
    rm -rf build .ruff_cache
    exit
fi

[[ $# -eq 2 || ( $# -eq 3 && $3 == clean ) ]] || usage

if [[ $1 == all ]]; then
    mapfile -t targets < <(projects)
elif projects | grep -Fxq -- "$1"; then
    targets=("$1")
else
    usage
fi

action=run
formats=("$2")
case $2 in
    all) formats=("${FORMATS[@]}") ;;
    test) action=tests ;;
    play) [[ ${#targets[@]} -eq 1 && $1 != all ]] || usage; action=play ;;
    *) printf '%s\n' "${FORMATS[@]}" | grep -Fxq -- "$2" || usage ;;
esac

if [[ $# -eq 3 ]]; then
    [[ $action == run ]] || usage
    action=remove
else
    require godot
fi

for target in "${targets[@]}"; do
    ## Godot turns the files of a game into its own formats first, and learns the names of the classes
    if [[ $action != remove ]] && ! engine "$target" --import; then
        echo "FAILED: the import of $target" >&2
        status=1
        continue
    fi
    for format in "${formats[@]}"; do
        case $action in
            run) run "$target" "$format" ;;
            remove) remove "$target" "$format" ;;
            tests) tests "$target" ;;
            play) play "$target" ;;
        esac
    done
done

exit "$status"
