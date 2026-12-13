#!/bin/bash

set -euo pipefail

## Prints the games to build, one per line: ci/changed.sh [<commit to compare with>]
## These are the ones whose folder changed. If only files they share changed, such as project.sh, or
## nothing at all, it's the first game, as a sample. The workflow `full` builds the rest.

cd "$(dirname "$0")/.."

CI_LIMIT=${CI_LIMIT:-5} ## more changed games than these wait for the workflow `full`

## the first push of a branch has no commit before it, only zeros; a force push may name a lost one
base=${1:-}
if [[ -z $base ]] || ! git cat-file -e "$base^{commit}" 2> /dev/null; then
    base=$(git rev-parse --quiet --verify HEAD~1 || git hash-object -t tree /dev/null)
fi

files=$(git diff --name-only "$base"; git ls-files --others --exclude-standard)
mapfile -t all < <(find games -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
[[ ${#all[@]} -gt 0 ]] || { echo "There is no game in games/." >&2; exit 1; }

selected=()
for game in "${all[@]}"; do
    grep -q "^games/$game/" <<< "$files" && selected+=("$game")
done

if [[ ${#selected[@]} -eq 0 ]]; then
    selected=("${all[0]}")
    echo "No game changed: building ${all[0]} as a sample." >&2
elif [[ ${#selected[@]} -gt $CI_LIMIT ]]; then
    echo "${#selected[@]} games changed: building the first $CI_LIMIT (see CI_LIMIT)." >&2
    selected=("${selected[@]:0:CI_LIMIT}")
fi

printf '%s\n' "${selected[@]}"
