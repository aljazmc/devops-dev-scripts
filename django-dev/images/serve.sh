#!/bin/bash

set -euo pipefail

## The website: runs the release that is live, and deploys new ones.
##
## A job of the CI can only put an archive into /site/incoming. Everything after that happens here, where
## the password of the database is: a job never sees it. Commands for this container, see ./site.sh:
##
##     serve.sh releases | rollback [<release>] | backup | restore

export PORT=8000 CANDIDATE_PORT=8001
RELEASES=/data/releases
BACKUPS=/data/backups
KEEP=5 ## releases, and backups
server=

say() {

    echo "$(date --utc +%H:%M:%S) $*"

}

current() {

    [[ ! -L /data/current ]] || basename "$(readlink /data/current)"

}

## Running it

start() {

    ## start <port> <directory>: the process gets a group of its own, as the servers have children
    cd "$2"
    APP_VERSION=$(cat VERSION) setsid ci/app.sh serve "$1" &
    server=$!
    cd /

}

maintenance() {

    setsid python3 /usr/local/bin/maintenance.py "$PORT" "$1" &
    server=$!

}

stop() {

    [[ -n $server ]] || return 0
    kill -- "-$server" 2> /dev/null || true
    wait "$server" 2> /dev/null || true
    server=

}

healthy() {

    ## healthy <port>: the start page answers with 200, which needs the database as well
    local tries
    for ((tries = 0; tries < 30; tries++)); do
        curl --silent --fail --max-time 10 --output /dev/null --header "Host: ${APP_URL#*://}" \
            "http://localhost:$1/" && return 0
        kill -0 "$server" 2> /dev/null || return 1
        sleep 1
    done
    return 1

}

live() {

    ## live: serves what /data/current points to
    stop
    if [[ -L /data/current ]]; then
        start "$PORT" "$(readlink -f /data/current)"
    else
        maintenance "Nothing is deployed yet."
    fi

}

## Deploying

backup() {

    local file=$BACKUPS/$1.sql.gz
    (umask 077 && database.sh dump | gzip > "$file.part") && mv "$file.part" "$file"

}

migrate() {

    ## migrate <directory>: the new release changes the database, and has to answer on another port
    (cd "$1" && ci/app.sh setup) || return 1
    start "$CANDIDATE_PORT" "$1"
    local result=0
    healthy "$CANDIDATE_PORT" || result=1
    stop
    return "$result"

}

deploy() {

    ## deploy <archive>
    local id=$1 release status=/site/status/$1
    id=$(basename "$id" .tar.gz)
    status=/site/status/$id
    release=$RELEASES/$id
    if [[ ! $id =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ || -e $release ]]; then
        say "Not a name for a new release: $id"
        rm -f "$1"
        return
    fi

    (
        say "Unpacking $id"
        mkdir "$release" && tar --extract --gzip --no-same-owner --file "$1" --directory "$release"
    ) > "$status.log" 2>&1 || { refuse "$id" "The archive can't be unpacked."; rm -f "$1"; return; }
    rm -f "$1"

    stop
    maintenance "A new version is being installed. Back in a moment."
    local page=$server
    server=
    {
        say "Backing up the database" \
            && backup "$id" \
            && say "Preparing the database, and trying the new release" \
            && migrate "$release"
    } >> "$status.log" 2>&1 && result=live || result=failed
    server=$page
    stop

    if [[ $result == live ]]; then
        switch "$id"
        say "$id is live" | tee --append "$status.log"
        echo live > "$status"
        prune
    else
        if [[ -f $BACKUPS/$id.sql.gz ]]; then
            say "Putting the database back" >> "$status.log"
            gunzip --stdout "$BACKUPS/$id.sql.gz" | database.sh restore >> "$status.log" 2>&1 \
                || say "That failed too: see ./site.sh restore" >> "$status.log"
        fi
        refuse "$id" "The release doesn't work. $([[ -L /data/current ]] && echo "$(current) stays live." || echo "Nothing is live.")"
        live
    fi

}

refuse() {

    say "$2" | tee --append "/site/status/$1.log"
    echo failed > "/site/status/$1"
    rm -rf "${RELEASES:?}/$1"

}

switch() {

    ln --symbolic --no-dereference --force "$RELEASES/$1" /data/next
    mv --no-target-directory /data/next /data/current
    live

}

prune() {

    local old
    while IFS= read -r old; do
        [[ $old == "$(current)" ]] || rm -rf "${RELEASES:?}/$old"
    done < <(releases_by_age | tail -n "+$((KEEP + 1))")
    find "$BACKUPS" -name '*.sql.gz' -printf '%T@ %p\n' | sort --reverse --numeric-sort | tail -n "+$((KEEP + 1))" \
        | cut -d ' ' -f 2- | xargs --no-run-if-empty rm -f
    find /site/status -type f -mtime +7 -delete

}

releases_by_age() {

    find "$RELEASES" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort --reverse

}

## What ./site.sh asks for. The loop below does the work, as only it can stop the server.

ask() {

    ## ask <what> [<argument>]
    rm -f /data/answer
    echo "$*" > /data/request.part
    mv /data/request.part /data/request
    until [[ -f /data/answer ]]; do
        sleep 0.5
    done
    cat /data/answer
    grep -q '^Done' /data/answer

}

answer() {

    local what argument
    read -r what argument < /data/request
    rm -f /data/request
    case $what in
        rollback)
            switch "$argument"
            (cd "$RELEASES/$argument" && ci/app.sh refresh) || true
            if healthy "$PORT"; then
                echo "Done: $argument is live. The database is as it was." > /data/answer.part
            else
                echo "$argument is live, but doesn't answer: see ./project.sh logs site" > /data/answer.part
            fi
            ;;
        restore)
            stop
            maintenance "The database is being restored."
            if gunzip --stdout /data/restore.sql.gz | database.sh restore; then
                echo "Done: the database is restored." > /data/answer.part
            else
                echo "The database can't be restored: see ./project.sh logs site" > /data/answer.part
            fi
            rm -f /data/restore.sql.gz
            live
            [[ ! -L /data/current ]] || (cd /data/current/ && ci/app.sh refresh) || true
            ;;
    esac
    mv /data/answer.part /data/answer

}

main() {

    umask 022
    mkdir -p "$RELEASES" "$BACKUPS" /data/shared /site/incoming /site/status
    chmod 700 "$BACKUPS"
    rm -f /data/request /data/answer
    trap 'stop; exit 0' TERM INT
    ## a deployment that was interrupted, such as by a stop, didn't happen: nobody switched to it yet
    database.sh wait
    live

    local archive
    while true; do
        for archive in /site/incoming/*.tar.gz; do
            [[ ! -f $archive ]] || deploy "$archive"
        done
        [[ ! -f /data/request ]] || answer
        if ! kill -0 "$server" 2> /dev/null; then
            say "The server has ended: starting it again"
            sleep 2
            live
        fi
        ## in the background, so that a signal doesn't have to wait
        sleep 1 &
        wait "$!" || true
    done

}

case ${1:-} in
    "") main ;;
    releases)
        while IFS= read -r release; do
            [[ $release == "$(current)" ]] && mark='*' || mark=' '
            echo "$mark $release  $(cat "$RELEASES/$release/VERSION")"
        done < <(releases_by_age)
        ;;
    rollback)
        release=${2:-$(releases_by_age | sed "0,/^$(current)\$/d" | head -n 1)}
        if [[ -z $release || ! $release =~ ^[A-Za-z0-9._-]+$ || ! -d $RELEASES/$release ]]; then
            echo "There is no such release, or none before this one: see ./site.sh releases" >&2
            exit 1
        fi
        ask rollback "$release"
        ;;
    backup) database.sh dump | gzip ;;
    restore)
        (umask 077 && cat > /data/restore.sql.gz)
        if ! gunzip --test /data/restore.sql.gz 2> /dev/null; then
            echo "Not a file of ./site.sh backup. The database is as it was." >&2
            exit 1
        fi
        ask restore
        ;;
    *) echo "You should use: $0 [releases|rollback [<release>]|backup|restore]" >&2; exit 1 ;;
esac
