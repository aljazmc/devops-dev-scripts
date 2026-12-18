#!/bin/bash

set -euo pipefail

## Variables

CALLED_FROM=$PWD ## for the paths in the arguments
cd "$(dirname "$0")"

ENVIRONMENT=godot-dev ## also the name in docker-compose.yml
DEFAULT_REPO=godot-games ## the repository made of template/
DEFAULT_FORGE_PORT=3007
DEFAULT_SITE_PORT=8087
CHECK_FORMATS=linux-x86_64,windows-x86_64 ## what ./project.sh check builds
IMPORTED=(.forgejo .githooks ci tests) ## what ./project.sh import adds to your repository
LOGIN= ## the page where an administrator logs in, if there is one

## Functions

compose() {

    docker compose --progress quiet "$@"

}

requirements() {

    local socket=/var/run/docker.sock
    if ! docker info > /dev/null 2>&1; then
        echo "Docker is not running, or you may not use it: https://docs.docker.com/engine/install/" >&2
        exit 1
    fi
    if ! docker compose version > /dev/null 2>&1; then
        echo "The plugin docker compose is missing: https://docs.docker.com/compose/install/" >&2
        exit 1
    fi
    if [[ ! -S $socket ]]; then
        echo "There is no $socket, through which the runner starts the jobs." >&2
        exit 1
    fi

}

random() {

    head -c 18 /dev/urandom | base64 | tr '+/' '-_'

}

settings() {

    ## written once, so you can change them; the password is only used when the user is made
    if [[ ! -f .env ]]; then
        (
            umask 077
            cat << ENV > .env
## Settings of $ENVIRONMENT, read by docker-compose.yml. Run ./project.sh start after a change.
FORGE_PORT=${FORGE_PORT:-$DEFAULT_FORGE_PORT}
SITE_PORT=${SITE_PORT:-$DEFAULT_SITE_PORT}

## the user of the forge
FORGE_USER=dev
FORGE_PASSWORD=$(random)

## the author of your commits
GIT_NAME=dev
GIT_EMAIL=dev@localhost

## jobs at once, and what each may use
RUNNER_CAPACITY=2
JOB_MEMORY=4g
JOB_CPUS=$((($(nproc) + 1) / 2))

## your user, and the group of the socket of Docker
PROJECT_UID=$(id -u)
PROJECT_GID=$(id -g)
DOCKER_GID=$(stat --format %g /var/run/docker.sock)
ENV
            ## a website needs more: see docker-compose.override.yml
            [[ ! -f site.sh ]] || cat << ENV >> .env

## the dev site, with the repository in workspace/ that it shows, and the database
DEV_PORT=${DEV_PORT:-$((DEFAULT_SITE_PORT + 100))}
DEV_REPO=$DEFAULT_REPO
ADMIN_PORT=${ADMIN_PORT:-$((DEFAULT_SITE_PORT + 200))}

## the administrator of the website and of the dev site, whose name is FORGE_USER
ADMIN_PASSWORD=$(random)

## the two databases, and the key for sessions and forms
PRODUCTION_PASSWORD=$(random)
DEV_PASSWORD=$(random)
APP_SECRET=$(random)$(random)
ENV
        )
    fi

    ## .env wins over the variables of your shell, so the addresses below are the real ones
    set -a
    # shellcheck source=/dev/null # written above
    source .env
    REPO=${REPO:-$DEFAULT_REPO}
    set +a
    ADDRESS=http://$ENVIRONMENT.localhost:$FORGE_PORT

    if [[ ! $REPO =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
        echo "REPO is the name of a directory in workspace/, not: $REPO" >&2
        exit 1
    fi

}

container() {

    ## container <service> <command>...: runs a command in workspace/$REPO
    local service=$1 options=()
    shift
    [[ -t 0 && -t 1 ]] || options=(--no-TTY)
    ## Docker would create a directory that is missing, and as root
    [[ ! -d workspace/$REPO ]] || options+=(--workdir "/workspace/$REPO")
    compose --profile toolbox run --rm --no-deps "${options[@]}" "$service" "$@"

}

toolbox() {

    container toolbox "$@"

}

repository() {

    if [[ ! -d workspace/$REPO/.git ]]; then
        echo "There is no repository workspace/$REPO: run ./project.sh start, or see ./project.sh import." >&2
        exit 1
    fi

}

start() {

    requirements
    settings
    mkdir -p workspace

    echo "Building the images. The first time, the downloads take a few minutes."
    compose --profile toolbox build --quiet
    if ! compose up --detach --wait --wait-timeout 180 --remove-orphans; then
        echo "The environment has not started, see ./project.sh logs." >&2
        exit 1
    fi
    signing

    if [[ ! -d workspace/$DEFAULT_REPO ]]; then
        REPO=$DEFAULT_REPO
        if toolbox git -C /workspace ls-remote "$(remote)" > /dev/null 2>&1 < /dev/null; then
            toolbox git -C /workspace clone --quiet "$(remote)" "$REPO" < /dev/null
            toolbox git config core.hooksPath .githooks < /dev/null
        else
            template
        fi
    fi

    echo "
Forge:      $ADDRESS (user $FORGE_USER, password $FORGE_PASSWORD)
Runs:       $ADDRESS/$FORGE_USER/$DEFAULT_REPO/actions
Website:    http://$ENVIRONMENT.localhost:$SITE_PORT (after the first run on main)
Repository: workspace/$DEFAULT_REPO
Releases:   signed by release.key, which only you should have; release.pub checks them"
    [[ ! -f site.sh ]] || echo "Dev site:   http://dev.$ENVIRONMENT.localhost:$DEV_PORT (your files, after it has installed the packages)
Database:   http://admin.$ENVIRONMENT.localhost:$ADMIN_PORT (user dev, password $DEV_PASSWORD)"
    [[ -z $LOGIN ]] || echo "Login:      $LOGIN on both sites (user $FORGE_USER, password $ADMIN_PASSWORD)"

}

signing() {

    ## the key that signs releases, made once, next to .env. The forge keeps it as the secret SIGNING_KEY
    ## of your user, which all your repositories have, and release.pub checks the signatures.
    if [[ ! -f release.key ]]; then
        (umask 077; toolbox openssl genpkey -algorithm ed25519 < /dev/null > release.key.new)
        mv release.key.new release.key
        toolbox openssl pkey -pubout < release.key > release.pub
    fi
    # shellcheck disable=SC2016 # $key is the one of jq
    toolbox jq --null-input --rawfile key /dev/stdin '{ data: $key }' < release.key \
        | api user/actions/secrets/SIGNING_KEY --request PUT --data @- > /dev/null

}

remote() {

    echo "$ADDRESS/$FORGE_USER/$REPO.git"

}

template() {

    ## the first commit of the new repository, whose push starts the first run
    cp -R template "workspace/$REPO"
    toolbox bash -euc "
        git init --quiet
        git config core.hooksPath .githooks
        git remote add origin '$(remote)'
        git add --all
        git commit --quiet --message 'feat: start from the template of $ENVIRONMENT'
        git push --quiet --no-verify --set-upstream origin main
    " < /dev/null

}

import() {

    ## import <directory or address> [name]: your own repository, with the CI in a pull request
    local source=${1:-} mount=() file
    [[ -n $source ]] || usage
    settings

    if (cd "$CALLED_FROM" && [[ -d $source ]]); then
        source=$(cd "$CALLED_FROM" && cd "$source" && pwd)
        mount=(--volume "$source:/import:ro")
    fi
    REPO=${2:-$(basename "$source" .git)}
    settings
    if [[ -e workspace/$REPO ]]; then
        echo "workspace/$REPO exists already: give another name with ./project.sh import $1 <name>" >&2
        exit 1
    fi

    [[ ${#mount[@]} -eq 0 ]] || source=/import
    compose --profile toolbox run --rm --no-deps --no-TTY --workdir /workspace "${mount[@]}" \
        toolbox git clone --quiet "$source" "$REPO" < /dev/null

    toolbox bash -euc "
        git remote rename origin upstream
        git remote add origin '$(remote)'
        git switch --quiet --force-create main
        git push --quiet --no-verify --set-upstream origin main
        git switch --quiet --create ci/forgejo
    " < /dev/null

    ## files that the repository has already stay as they are
    while IFS= read -r file; do
        [[ -e workspace/$REPO/$file ]] || (cd template && cp --parents "$file" "../workspace/$REPO/")
    done < <(cd template && find "${IMPORTED[@]}" -type f ! -path '*/__pycache__/*')

    toolbox bash -euc "
        git config core.hooksPath .githooks
        git add ${IMPORTED[*]}
        git commit --quiet --message 'ci: check every change on the runner'
        git push --quiet --set-upstream origin ci/forgejo
    " < /dev/null
    pr

}

api() {

    ## api <path> [<options of curl>...]: asks the API of the forge
    # shellcheck disable=SC2016 # the variables are those of the toolbox
    toolbox bash -c 'curl --silent --show-error --fail-with-body --user "$FORGE_USER:$FORGE_PASSWORD" \
        --header "Content-Type: application/json" "${@:2}" "$FORGE_URL/api/v1/$1"' bash "$@"

}

pr() {

    ## opens a pull request from the branch you are on, with its first commit as the title
    local branch title address
    repository
    branch=$(toolbox git branch --show-current < /dev/null)
    if [[ -z $branch || $branch == main ]]; then
        echo "Create a branch first: ./project.sh git switch -c feat/something" >&2
        exit 1
    fi
    title=$(toolbox git log --reverse --format=%s origin/main..HEAD < /dev/null | head -n 1)
    if [[ -z $title ]]; then
        echo "The branch $branch has no commit that main doesn't have." >&2
        exit 1
    fi
    toolbox git push --quiet --set-upstream origin "$branch" < /dev/null
    # shellcheck disable=SC2016 # $branch and $title are those of jq
    address=$(toolbox jq --null-input --arg branch "$branch" --arg title "$title" \
        '{ base: "main", head: $branch, title: $title }' < /dev/null \
        | api "repos/$FORGE_USER/$REPO/pulls" --data @- \
        | toolbox jq --raw-output .html_url)
    echo "Pull request: $address"

}

ci() {

    ## waits for the CI of the commit you are on; if it failed, shows why and fails too
    local commit status state=pending tries=0 job name
    repository
    commit=$(toolbox git rev-parse HEAD < /dev/null)
    while [[ $state == pending ]]; do
        ## right after a push, the forge can be too busy to answer
        status=$(api "repos/$FORGE_USER/$REPO/commits/$commit/status" --retry 5 < /dev/null)
        state=$(toolbox jq --raw-output '[.statuses[]?.status] | if length == 0 then "none"
            elif any(. == "pending") then "pending" elif all(. == "success") then "success"
            else "failure" end' <<< "$status")
        if [[ $state == none ]]; then
            ## a run needs a moment to appear after the push
            tries=$((tries + 1))
            [[ $tries -lt 10 ]] || { echo "No run for ${commit:0:10}: is it pushed, to main or in a pull request?" >&2; exit 1; }
            state=pending
        fi
        [[ $state != pending ]] || sleep 3
    done

    toolbox jq --raw-output '.statuses[] | "\(.status)\t\(.context)\t\(.description)"' <<< "$status" | sort -k 2
    [[ $state != success ]] || return 0

    while IFS=$'\t' read -r job name; do
        printf '\n%s: %s%s\n' "$name" "$ADDRESS" "$job"
        log "$job"
    done < <(toolbox jq --raw-output '.statuses[] | select(.status != "success") | "\(.target_url)\t\(.context)"' <<< "$status")
    exit 1

}

log() {

    ## the end of the log of a job, up to the step that failed, without the times
    # shellcheck disable=SC2016 # the variables are those of the toolbox
    toolbox bash -c 'curl --silent --fail --user "$FORGE_USER:$FORGE_PASSWORD" "$FORGE_URL$1/attempt/1/logs"' bash "$1" < /dev/null \
        | sed "s/^[^ ]* //; /exitcode '/q" | tail -n 25 || echo "It has no log." >&2

}

check() {

    ## the same as the workflow ci, before you push
    repository
    toolbox bash -euc "ci/lint.sh; ci/build.sh '${1:-$CHECK_FORMATS}' origin/main" < /dev/null
    ## the environments for games have an image with Wine, to start the Windows builds
    [[ ! -f images/wine.Dockerfile ]] || container wine python3 ci/play.py windows < /dev/null

}

clean() {

    ## nothing to remove, as it was never started
    [[ -f .env ]] || return 0
    settings

    ## a job that is still running would hold the network and the volumes
    compose stop runner > /dev/null 2>&1 || true
    docker ps --all --quiet --filter "network=${ENVIRONMENT}_default" --filter "name=^FORGEJO-ACTIONS" \
        | xargs --no-run-if-empty docker rm --force --volumes > /dev/null
    compose --profile toolbox down --volumes --rmi local --remove-orphans
    ## Compose leaves a volume that it didn't create, such as the one of a restored backup
    docker volume rm --force "$ENVIRONMENT"_{forge,runner,credentials,site,ci,data,database} > /dev/null
    docker image ls --format '{{.Repository}}:{{.Tag}}' "$ENVIRONMENT/*" \
        | xargs --no-run-if-empty docker image rm > /dev/null 2>&1 || true

    rm -rf .env workspace release.key release.pub

}

usage() {

    echo "You should use: $0 start                      set up the environment and run it
            or: $0 stop                       stop it, and keep everything
            or: $0 status                     list the containers
            or: $0 logs [service]             show what the containers say
            or: $0 shell                      open a shell in the toolbox
            or: $0 run <command>...           run a command in the toolbox
            or: $0 git <arguments>...         run git in the toolbox
            or: $0 check [format,...]         check your change as the CI does
            or: $0 pr                         open a pull request from your branch
            or: $0 ci                         wait for the CI of your commit
            or: $0 import <repository> [name] bring your own repository
            or: $0 clean                      remove everything
REPO=<name> $0 ... works in workspace/<name> instead of workspace/$DEFAULT_REPO" >&2
    exit 1

}

command=${1:-}
[[ $# -eq 0 ]] || shift

case $command in
    start) start ;;
    stop) settings; compose stop ;;
    status) settings; compose ps --all ;;
    logs) settings; compose logs --tail 100 "$@" ;;
    shell) settings; repository; toolbox bash ;;
    run) [[ $# -gt 0 ]] || usage; settings; repository; toolbox "$@" ;;
    git) settings; repository; toolbox git "$@" ;;
    check) settings; check "$@" ;;
    pr) settings; pr ;;
    ci) settings; ci ;;
    import) import "$@" ;;
    clean) clean ;;
    *) usage ;;
esac
