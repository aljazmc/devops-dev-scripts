#!/bin/bash

set -euo pipefail

## Prints the projects to build, one per line: ci/changed.sh [<commit to compare with>]
## A repository with hundreds of projects can't build all of them for every change, so these are the
## ones whose folder changed. If a file they share changed, such as an exporter, or nothing at all,
## it's the first project, as a sample. The workflow `full` builds the rest.

cd "$(dirname "$0")/.."

CI_LIMIT=${CI_LIMIT:-5} ## more changed projects than these wait for the workflow `full`

projects() {

    ## a project is a folder with <name>.py, where <name> is the part of its name after the last hyphen
    local file dir
    while IFS= read -r file; do
        dir=${file%/*}
        [[ $file == "$dir/${dir##*[-/]}.py" ]] && echo "${dir#scripts/}"
    done < <(git ls-files --cached --others --exclude-standard 'scripts/*/*.py' | sort)
    return 0

}

## the first push of a branch has no commit before it, only zeros; a force push may name a lost one
base=${1:-}
if [[ -z $base ]] || ! git cat-file -e "$base^{commit}" 2> /dev/null; then
    base=$(git rev-parse --quiet --verify HEAD~1 || git hash-object -t tree /dev/null)
fi

files=$(git diff --name-only "$base"; git ls-files --others --exclude-standard)
mapfile -t all < <(projects)
[[ ${#all[@]} -gt 0 ]] || { echo "There is no project in scripts/." >&2; exit 1; }

selected=()
for project in "${all[@]}"; do
    grep -q "^scripts/$project/" <<< "$files" && selected+=("$project")
done

if [[ ${#selected[@]} -eq 0 ]]; then
    selected=("${all[0]}")
    echo "No project changed: building ${all[0]} as a sample." >&2
elif [[ ${#selected[@]} -gt $CI_LIMIT ]]; then
    echo "${#selected[@]} projects changed: building the first $CI_LIMIT (see CI_LIMIT)." >&2
    selected=("${selected[@]:0:CI_LIMIT}")
fi

printf '%s\n' "${selected[@]}"
