#!/bin/bash

set -euo pipefail

## Starts environments from nothing, waits for their first run, looks at the website, and
## removes them again: tests/smoke.sh [<environment>...]

cd "$(dirname "$0")/.."

environments=("$@")
[[ $# -gt 0 ]] || environments=(*-dev)

for environment in "${environments[@]}"; do
    environment=${environment%/}
    if [[ -e $environment/.env || -e $environment/workspace ]]; then
        echo "$environment is in use, and the test would remove your work: run ./project.sh clean there first." >&2
        exit 1
    fi
done

for environment in "${environments[@]}"; do
    environment=${environment%/}
    echo "== $environment"
    trap '"$environment/project.sh" clean --force' EXIT
    "$environment/project.sh" start
    "$environment/project.sh" ci
    "$environment/project.sh" start ## it has to work on what exists too
    # shellcheck disable=SC2016 # the variables are those of the container
    "$environment/project.sh" run bash -c 'curl --fail --silent --show-error http://site:8000/ | grep --only-matching "Deployed from [^<]*"'
    "$environment/project.sh" clean --force
    trap - EXIT
done

echo "PASS"
