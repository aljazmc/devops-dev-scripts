#!/bin/bash

set -euo pipefail

## Starts environments from nothing, waits for their first run, looks at the website, makes a
## release and checks its signature, and removes them again: tests/smoke.sh [<environment>...]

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

release() {

    ## release <environment>: tags main, waits for the release, and checks its files with release.pub
    local environment=$1 repo
    repo=$(sed -n 's/^DEFAULT_REPO=\([^ ]*\).*/\1/p' "$environment/project.sh")
    "$environment/project.sh" git tag v0.0.1
    "$environment/project.sh" git push --quiet origin v0.0.1
    # shellcheck disable=SC2016 # the variables are those of the toolbox
    "$environment/project.sh" run bash -euc '
        api=$FORGE_URL/api/v1/repos/$FORGE_USER/$1/releases/tags/v0.0.1
        for _ in $(seq 120); do
            release=$(curl --silent --fail --user "$FORGE_USER:$FORGE_PASSWORD" "$api") \
                && jq --exit-status ".assets[] | select(.name == \"SHA256SUMS.sig\")" <<< "$release" > /dev/null && break
            sleep 10
        done
        cd "$(mktemp -d)"
        jq --raw-output ".assets[] | \"\(.name)\t\(.browser_download_url)\"" <<< "$release" \
            | while IFS=$(printf "\t") read -r name url; do
                curl --silent --fail --user "$FORGE_USER:$FORGE_PASSWORD" --output "$name" "$FORGE_URL/${url#*://*/}"
            done
        openssl pkeyutl -verify -pubin -inkey <(printf "%s\n" "$2") -rawin -in SHA256SUMS -sigfile SHA256SUMS.sig
        sha256sum --check --quiet SHA256SUMS
    ' bash "$repo" "$(cat "$environment/release.pub")" < /dev/null

}

for environment in "${environments[@]}"; do
    environment=${environment%/}
    echo "== $environment"
    trap '"$environment/project.sh" clean' EXIT
    "$environment/project.sh" start
    "$environment/project.sh" ci
    "$environment/project.sh" start ## it has to work on what exists too
    ## some websites answer to their own address only, so curl asks for that one and goes to the container
    port=$(sed -n 's/^SITE_PORT=//p' "$environment/.env")
    "$environment/project.sh" run curl --fail --silent --show-error --connect-to ::site:8000 \
        "http://$environment.localhost:$port/" | grep --only-matching "Deployed from [^<]*"
    release "$environment"
    "$environment/project.sh" clean
    trap - EXIT
done

echo "PASS"
