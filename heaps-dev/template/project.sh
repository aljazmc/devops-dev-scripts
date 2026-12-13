#!/bin/bash

FORMATS=(linux-x86_64 windows-x86_64 macos-x86_64)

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

    ## a game is a folder in games/ with a game.hxml
    find games -mindepth 2 -maxdepth 2 -name game.hxml -printf '%h\n' | sed 's|^games/||' | sort

}

output() {

    case "$2" in
        linux-*) echo "build/$1-$2.sh" ;;
        windows-*) echo "build/$1-$2.zip" ;;
        macos-*) echo "build/$1-$2.dmg" ;;
    esac

}

compile() {

    ## compile <game> <format> <file>: macOS has another HashLink, so its libraries are others too
    local libraries=$HAXELIB_PATH
    [[ $2 != macos-* ]] || libraries=$HAXELIB_PATH_MACOS
    HAXELIB_PATH=$libraries haxe --cwd "games/$1" game.hxml --hl "$3"

}

bundle() (

    ## bundle <game> <format> <absolute path of the output>: the bytecode, HashLink and its libraries.
    ## The scripts are from the images aljazmc/heaps-buildfor…, and write to dist/ where they are.
    set -e
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    compile "$1" "$2" "$tmp/$1.hl"
    ## the files that a game loads while it runs
    [[ ! -d games/$1/res ]] || cp -R "games/$1/res" "$tmp/"
    cd "$tmp"

    case "$2" in
        linux-*)
            bundle.sh "$1.hl"
            makesh.sh "dist/$1" "$1" "$3"
            ;;
        windows-*)
            bundle-windows.sh "$1.hl"
            mv "dist/$1-win64.zip" "$3"
            ;;
        macos-*)
            bundle-macos.sh "$1.hl"
            makedmg.sh "dist/$1.app" "$3" 2> /dev/null
            ;;
    esac

)

current() {

    ## whether a file is newer than everything it is made of. In the CI it comes from a cache whose
    ## key is the hash of all that, and there every checkout is newer.
    [[ -e $2 ]] || return 1
    [[ -n ${CI:-} || -z $(find project.sh "games/$1" -newer "$2" -print -quit) ]]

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

    [[ -f games/$1/test.hxml ]] || { echo "No tests: games/$1 has no test.hxml"; return; }
    haxe --cwd "games/$1" test.hxml || { echo "FAILED: the tests of $1" >&2; status=1; }

}

play() {

    ## Needs a screen, such as the one of ./desktop.sh. hl finds the files of the game where it runs, and
    ## without the variable, SDL would keep Ctrl+C for itself.
    local tmp
    tmp=$(mktemp -d)
    compile "$1" linux-x86_64 "$tmp/$1.hl" && (cd "games/$1" && SDL_NO_SIGNAL_HANDLERS=1 hl "$tmp/$1.hl") || status=1
    rm -rf "$tmp"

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
    require haxe
fi

for target in "${targets[@]}"; do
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
