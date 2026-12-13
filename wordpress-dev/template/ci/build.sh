#!/bin/bash

set -euo pipefail

## What the CI does after the linters: ci/build.sh <stage>[,<stage>...]
##
##     test       runs the tests of the code, with a database of their own
##     release    packs build/site.tar.gz, starts it as the website does, and uses it like a visitor

cd "$(dirname "$0")/.."

IFS=, read -r -a stages <<< "${1:?which stage?}"

for stage in "${stages[@]}"; do
    case $stage in
        test) ci/app.sh install && ci/with-database.sh ci/app.sh test ;;
        release) ci/package.sh && ci/with-database.sh ci/e2e.sh build/site.tar.gz ;;
        *) echo "There is no stage $stage, only test and release." >&2; exit 1 ;;
    esac
done
