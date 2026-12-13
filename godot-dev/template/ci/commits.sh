#!/bin/bash

set -euo pipefail

## Checks that commit messages are Conventional Commits on one line:
## ci/commits.sh <commit to compare with>, or ci/commits.sh --file <message> from the hook of git

TYPES='build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test'
status=0

check() {

    [[ $1 =~ ^(Merge|fixup!|squash!)\  ]] && return
    if [[ ! $1 =~ ^($TYPES)(\([a-z0-9._/-]+\))?!?:\ [^\ ].*[^.]$ ]]; then
        echo "Not a Conventional Commit, such as \"feat: add an invoice\": $1" >&2
        status=1
    elif [[ ${#1} -gt 72 ]]; then
        echo "Longer than 72 characters: $1" >&2
        status=1
    fi

}

if [[ ${1:-} == --file ]]; then
    check "$(head -n 1 "$2")"
else
    while IFS= read -r message; do
        check "$message"
    done < <(git log --no-merges --format=%s "${1:?compare with which commit?}..HEAD")
fi

exit "$status"
