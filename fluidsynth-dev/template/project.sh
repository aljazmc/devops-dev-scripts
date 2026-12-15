#!/bin/bash

FORMATS=(flac mp3 opus wav)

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

    # a project is a folder of scripts/ holding <name>.py, where <name> is the
    # part of the folder name after its last hyphen
    local dir
    while IFS= read -r dir; do
        [ -f "scripts/$dir/${dir##*-}.py" ] && echo "$dir"
    done < <(find scripts -mindepth 1 -maxdepth 1 -type d ! -name __pycache__ ! -name '.*' -printf '%P\n') | sort

}

output() {

    case "$2" in
        npy) echo "npy/$1.npy" ;;
        alac) echo "build/$1-alac.m4a" ;;
        *) echo "build/$1.$2" ;;
    esac

}

run() {

    local script file
    script="export$2"
    [ "$2" = "npy" ] && script="savenpy"
    file=$(output "$1" "$2")

    if [ -e "$file" ]; then
        echo "Skipping $file (already exists)"
        return
    fi

    if python3 "scripts/$script.py" "$1"; then
        echo "Created $file"
    else
        echo "FAILED: $script for $1" >&2
        status=1
    fi

}

remove() {

    local file
    file=$(output "$1" "$2")

    if [ -e "$file" ]; then
        rm -f "$file"
        echo "Removed $file"
    fi

}

process() {

    local format formats=("$2")
    [ "$2" = "all" ] && formats=("${FORMATS[@]}" npy)

    for format in "${formats[@]}"; do
        case "$3" in
            run) run "$1" "$format" ;;
            remove) remove "$1" "$format" ;;
        esac
    done

}

clean() {

    find . -type d -name __pycache__ -prune -exec rm -rf {} +
    rm -rf build npy .cache .config .ruff_cache

}

usage() {

    local IFS="|"
    echo "You should use: $0 clean" >&2
    echo "            or: $0 {all|<project>} {all|npy|${FORMATS[*]}}" >&2
    echo "            or: $0 {all|<project>} clean" >&2
    echo "            or: $0 {all|<project>} {npy|${FORMATS[*]}} clean" >&2
    echo "Projects: $(projects | head | paste -sd'\n')" >&2
    exit 1

}

valid_format() {

    local format
    [ "$1" = "all" ] || [ "$1" = "npy" ] && return 0
    for format in "${FORMATS[@]}"; do
        [ "$1" = "$format" ] && return 0
    done
    return 1

}

[ "$1" = "clean" ] && [ $# -eq 1 ] && { clean; exit; }

if [ $# -eq 2 ] && [ "$2" = "clean" ]; then
    format="all"
    action="remove"
elif [ $# -eq 3 ] && [ "$3" = "clean" ]; then
    format="$2"
    action="remove"
elif [ $# -eq 2 ]; then
    format="$2"
    action="run"
else
    usage
fi

valid_format "$format" || usage

if [ "$1" = "all" ]; then
    mapfile -t targets < <(projects)
elif [ -d "scripts/$1" ]; then
    targets=("$1")
else
    usage
fi

if [ "$action" = "run" ]; then
    require python3
    require fluidsynth
    require ffmpeg
    python3 -c "import numpy" 2>/dev/null || { echo "numpy is required but was not found" >&2; exit 1; }
fi

for project in "${targets[@]}"; do
    process "$project" "$format" "$action"
done

exit "$status"
