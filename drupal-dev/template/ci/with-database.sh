#!/bin/bash

set -euo pipefail

## Runs a command with an empty database that is gone afterwards: ci/with-database.sh <command>...
## Every test starts from nothing then, jobs can run side by side, and nobody needs a password of a
## real database. It is the same server as the one of the website, not a small stand-in.

PATH=$PATH:$(printf '%s:' /usr/lib/postgresql/*/bin)
work=$(mktemp -d)
DB_PORT=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
export DB_PORT DB_HOST=127.0.0.1 DB_NAME=test DB_USER=test DB_PASSWORD=test
server=

as_user() {

    ## a database server doesn't run as root, which is who the steps of a job are
    if [[ $(id -u) -eq 0 ]]; then
        setpriv --reuid=1000 --regid=1000 --clear-groups "$@"
    else
        "$@"
    fi

}

cleanup() {

    [[ -z $server ]] || { kill "$server" 2> /dev/null && wait "$server" 2> /dev/null; } || true
    rm -rf "$work"

}

trap cleanup EXIT

if [[ $(id -u) -eq 0 ]]; then
    chown 1000:1000 "$work"
elif ! id -un > /dev/null 2>&1 && [[ -e /usr/lib/x86_64-linux-gnu/libnss_wrapper.so || -e /usr/lib/aarch64-linux-gnu/libnss_wrapper.so ]]; then
    ## PostgreSQL wants to know the name of its user, and yours has none in the container
    echo "you:x:$(id -u):$(id -g)::/:/bin/sh" > "$work/passwd"
    echo "you:x:$(id -g):" > "$work/group"
    export LD_PRELOAD=libnss_wrapper.so NSS_WRAPPER_PASSWD=$work/passwd NSS_WRAPPER_GROUP=$work/group
fi

if command -v mariadbd > /dev/null; then
    ## one statement on each line, as the server wants it
    printf '%s\n' "CREATE DATABASE test CHARACTER SET utf8mb4;" "GRANT ALL ON *.* TO test IDENTIFIED BY 'test';" \
        > "$work/accounts.sql"
    chmod 644 "$work/accounts.sql"
    as_user mariadb-install-db --datadir="$work/data" --auth-root-authentication-method=normal --skip-test-db > /dev/null
    as_user mariadbd --no-defaults --datadir="$work/data" --socket="$work/socket" --bind-address=127.0.0.1 \
        --port="$DB_PORT" --init-file="$work/accounts.sql" --skip-log-bin --innodb-flush-log-at-trx-commit=0 \
        > "$work/log" 2>&1 &
    server=$!
else
    echo test > "$work/password"
    chmod 644 "$work/password"
    as_user initdb --pgdata="$work/data" --username=test --pwfile="$work/password" --auth=scram-sha-256 \
        --encoding=UTF8 --locale=C.UTF-8 > /dev/null
    as_user postgres --single -D "$work/data" postgres <<< "CREATE DATABASE test" > /dev/null 2>&1
    as_user postgres -D "$work/data" -k "$work" -p "$DB_PORT" -c listen_addresses=127.0.0.1 -c fsync=off \
        > "$work/log" 2>&1 &
    server=$!
fi

if ! database.sh wait; then
    tail -n 30 "$work/log" >&2
    exit 1
fi

"$@"
