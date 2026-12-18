#!/bin/bash

set -euo pipefail

## Starts Forgejo. The first time, it makes the secrets, the user and the registration of the runner.

umask 077

secret() {

    ## secret <name> <command>...: made once, then kept in the volume
    mkdir -p /data/secrets
    [[ -s /data/secrets/$1 ]] || "${@:2}" > "/data/secrets/$1"
    cat "/data/secrets/$1"

}

random() {

    head -c 20 /dev/urandom | od -An -v -tx1 | tr -d ' \n'

}

configure() {

    cat << INI > /data/app.ini
APP_NAME = $ENVIRONMENT
RUN_USER = actions
RUN_MODE = prod
WORK_PATH = /data

[server]
PROTOCOL = http
HTTP_PORT = $FORGE_PORT
ROOT_URL = $FORGE_ADDRESS
LOCAL_ROOT_URL = http://localhost:$FORGE_PORT/
STATIC_ROOT_PATH = /usr/share/webapps/forgejo
DISABLE_SSH = true
LFS_START_SERVER = true
LFS_JWT_SECRET = $(secret lfs forgejo generate secret LFS_JWT_SECRET)

[database]
DB_TYPE = sqlite3
PATH = /data/forgejo.db

[security]
INSTALL_LOCK = true
SECRET_KEY = $(secret key forgejo generate secret SECRET_KEY)
INTERNAL_TOKEN = $(secret internal forgejo generate secret INTERNAL_TOKEN)

[oauth2]
JWT_SECRET = $(secret jwt forgejo generate secret JWT_SECRET)

[service]
DISABLE_REGISTRATION = true

[repository]
ROOT = /data/git
; git push to a repository that doesn't exist creates it
ENABLE_PUSH_CREATE_USER = true
DEFAULT_PUSH_CREATE_PRIVATE = false

[actions]
ENABLED = true
## a workflow takes actions from this forge only, and never from the internet
DEFAULT_ACTIONS_URL = self
ARTIFACT_RETENTION_DAYS = 14
LOG_RETENTION_DAYS = 90

[cron.update_checker]
ENABLED = false

[log]
MODE = console
LEVEL = Warn
INI

}

forge() {

    forgejo --config /data/app.ini "$@"

}

number_tasks() {

    ## The runner names the container of a job after the number of its task, and removes one that has
    ## the name already. Two forges on one computer would both count from 1, and their runners remove
    ## each other's jobs: so each counts from its port, which no other can have.
    [[ ! -f /data/tasks-numbered ]] || return 0
    python3 -I - /data/forgejo.db "$((FORGE_PORT * 1000000))" << 'PY'
import sqlite3
import sys

with sqlite3.connect(sys.argv[1]) as database:
    database.execute("DELETE FROM sqlite_sequence WHERE name = 'action_task'")
    database.execute("INSERT INTO sqlite_sequence (name, seq) VALUES ('action_task', ?)",
                     (int(sys.argv[2]),))
PY
    touch /data/tasks-numbered

}

configure
forge migrate > /dev/null
number_tasks

if [[ ! -f /data/user-created ]]; then
    forge admin user create --admin --username "$FORGE_USER" --password "$FORGE_PASSWORD" \
        --email "$FORGE_USER@localhost.localdomain" --must-change-password=false
    touch /data/user-created
fi

## the runner may read its credentials, but not the data of the forge
token=$(secret runner random)
uuid=$(forge forgejo-cli actions register --name "$ENVIRONMENT" --secret "$token")
printf 'uuid=%s\ntoken=%s\n' "$uuid" "$token" > /credentials/runner

exec forgejo --config /data/app.ini web
