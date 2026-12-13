#!/bin/bash

FORMATS=(docx pdf png)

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

    find scripts -mindepth 1 -maxdepth 1 -type d ! -name __pycache__ \
        -printf '%f\n' | sort

}

output() {

    case "$2" in
        odf) echo "odf/$1.odt" ;;
        docbook|wordxml) echo "build/$1.$2.xml" ;;
        *) echo "build/$1.$2" ;;
    esac

}

run() {

    local script file
    script="export$2"
    [ "$2" = "odf" ] && script="saveodf"
    file=$(output "$1" "$2")

    if [ -e "$file" ]; then
        echo "Skipping $file (already exists)"
        return
    fi

    PROJECT="$1" python3 "scripts/$script.py" || {
        echo "FAILED: $script for $1" >&2
        status=1
    }

}

remove() {

    local file
    file=$(output "$1" "$2")

    if [ -e "$file" ]; then
        rm -f "$file"
        echo "Removed $file"
    fi

}

# warn about the fonts the design of a project names that are not installed:
# LibreOffice would substitute others, and the pages would not be the ones
# the name promises; the DESIGN in the project's script names them
fonts() {

    local missing
    command -v fc-list > /dev/null || return 0
    missing=$(python3 -I - "scripts/$1/${1##*-}.py" 2> /dev/null <<'EOF' | paste -sd, - | sed 's/,/, /g'
import runpy
import subprocess
import sys

design = runpy.run_path(sys.argv[1]).get("DESIGN", {})
keys = ("font", "heading_font", "chart_font", "chart_heading_font")
for font in sorted({design[key] for key in keys if isinstance(design.get(key), str)}):
    if not subprocess.run(["fc-list", f":family={font}", "family"],
                          capture_output=True, text=True, check=False).stdout.strip():
        print(font)
EOF
)
    [ -n "$missing" ] &&
        echo "Warning: $1 names fonts that are not installed: $missing" >&2
    return 0

}

process() {

    local format formats=("$2")
    [ "$2" = "all" ] && formats=("${FORMATS[@]}" odf)

    for format in "${formats[@]}"; do
        case "$3" in
            run) run "$1" "$format" ;;
            remove) remove "$1" "$format" ;;
        esac
    done

}

clean() {

    find . -type d -name __pycache__ -prune -exec rm -rf {} +
    rm -rf build odf .cache .config .ruff_cache

}

usage() {

    local IFS="|"
    echo "You should use: $0 clean" >&2
    echo "            or: $0 {all|<project>} {all|odf|${FORMATS[*]}}" >&2
    echo "            or: $0 {all|<project>} clean" >&2
    echo "            or: $0 {all|<project>} {odf|${FORMATS[*]}} clean" >&2
    echo "Projects: $(projects | head | paste -sd'\n' )" >&2
    exit 1

}

valid_format() {

    local format
    [ "$1" = "all" ] || [ "$1" = "odf" ] && return 0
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
elif projects | grep -Fxq -- "$1"; then
    targets=("$1")
else
    usage
fi

[ "$action" = "run" ] && { require soffice; require python3; }

for project in "${targets[@]}"; do
    [ "$action" = "run" ] && fonts "$project"
    process "$project" "$format" "$action"
done

exit "$status"
