#!/bin/bash

set -euo pipefail

## The dev site: serves your files in workspace/ as they are, with the dev database, so a change is
## there when you reload the page. It starts with the environment and waits for the repository.

cd /workspace
if [[ ! -x $DEV_REPO/ci/app.sh ]] || ! git -C "$DEV_REPO" rev-parse --quiet --verify origin/main > /dev/null; then
    echo "Waiting for the repository workspace/$DEV_REPO."
    until [[ -x $DEV_REPO/ci/app.sh ]] && git -C "$DEV_REPO" rev-parse --quiet --verify origin/main > /dev/null; do
        sleep 1
    done
fi
cd "$DEV_REPO"

python3 /usr/local/bin/maintenance.py 8000 "The dev site installs its packages, see ./project.sh logs dev" &
trap 'kill "$!" 2> /dev/null' EXIT
if ! { database.sh wait && ci/app.sh install && ci/app.sh setup; }; then
    echo "The dev site can't start: the reason is above. Trying again in 20 seconds." >&2
    sleep 20
    exit 1
fi
kill "$!"
wait "$!" 2> /dev/null || true
trap - EXIT

echo "The dev site is ready."
exec ci/app.sh dev 8000
