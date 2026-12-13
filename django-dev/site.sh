#!/bin/bash

set -euo pipefail

## What a website needs beyond ./project.sh: the dev site and the releases of the live one.

cd "$(dirname "$0")"

usage() {

    echo "You should use: $0 run <command>...           run a command on the dev site, with its database
            or: $0 releases                   list the releases, with a * at the live one
            or: $0 rollback [release]         go back to the release before, or to this one
            or: $0 backup > <file>            save the database of the website
            or: $0 restore < <file>           replace it by a saved one
            or: $0 copy                       copy the database of the website to the dev site" >&2
    exit 1

}

[[ $# -gt 0 ]] || usage
if [[ ! -f .env ]]; then
    echo "There is no environment yet: run ./project.sh start" >&2
    exit 1
fi

inside() {

    ## inside <service> <command>...
    local options=()
    [[ -t 0 && -t 1 ]] || options=(--no-TTY)
    docker compose exec "${options[@]}" "$@"

}

repository() {

    sed -n 's/^DEV_REPO=//p' .env

}

case $1 in
    run) [[ $# -gt 1 ]] || usage; inside --workdir "/workspace/$(repository)" dev "${@:2}" ;;
    releases) inside site serve.sh releases ;;
    rollback) inside site serve.sh rollback "${@:2}" ;;
    backup)
        if [[ -t 1 ]]; then
            echo "Say where to: $0 backup > backup.sql.gz" >&2
            exit 1
        fi
        docker compose exec --no-TTY site serve.sh backup
        ;;
    restore)
        if [[ -t 0 ]]; then
            echo "Say from where: $0 restore < backup.sql.gz" >&2
            exit 1
        fi
        docker compose exec --no-TTY site serve.sh restore
        ;;
    copy)
        docker compose exec --no-TTY site database.sh dump < /dev/null | docker compose exec --no-TTY dev database.sh restore
        ## the addresses and caches in it are those of the website
        inside --workdir "/workspace/$(repository)" dev ci/app.sh setup < /dev/null
        echo "The dev site has the data of the website now."
        ;;
    *) usage ;;
esac
