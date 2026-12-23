#!/bin/bash

set -euo pipefail

## Starts a packed website as production does, and uses it like a visitor: ci/e2e.sh <archive>
## Run it with ci/with-database.sh, which brings the database.

archive=$(realpath "${1:?which archive?}")

## a web server doesn't run as root, which is who the steps of a job are
if [[ $(id -u) -eq 0 ]]; then
    exec setpriv --reuid=1000 --regid=1000 --clear-groups "$0" "$archive"
fi

work=$(mktemp -d)
port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
server=

cleanup() {

    [[ -z $server ]] || { kill -- "-$server" 2> /dev/null && wait "$server" 2> /dev/null; } || true
    rm -rf "$work" 2> /dev/null || { chmod -R u+w "$work" && rm -rf "$work"; }

}

trap cleanup EXIT

export HOME=$work/home SHARED_DIR=$work/shared APP_ENV=production APP_URL=http://localhost:$port
export APP_SECRET=only-for-this-test-and-no-secret-at-all-0000000000 ADMIN_USER=admin ADMIN_PASSWORD=only-for-this-test
mkdir -p "$work/site" "$HOME" "$SHARED_DIR"
tar --extract --gzip --file "$archive" --directory "$work/site"
cd "$work/site"
APP_VERSION=$(cat VERSION)
export APP_VERSION

run() {

    ## a process group of its own, as the servers have children
    setsid ci/app.sh serve "$port" >> "$work/log" 2>&1 &
    server=$!

}

echo "Setting up an empty database"
ci/app.sh setup
run
curl --silent --retry 30 --retry-delay 1 --retry-all-errors --fail --output /dev/null "$APP_URL" || true
kill -- "-$server" 2> /dev/null || true
wait "$server" 2> /dev/null || true

echo "And once more: every deployment finds a database, with the release before next to it"
cp --archive "$work/site" "$work/next"
cd "$work/next"
ci/app.sh setup
run

if ! python3 ci/e2e.py "$APP_URL"; then
    echo "What the server printed:" >&2
    tail -n 60 "$work/log" >&2
    exit 1
fi
