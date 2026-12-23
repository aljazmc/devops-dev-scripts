#!/bin/bash

set -euo pipefail

## Checks the files of all environments without starting any, in a minute.

cd "$(dirname "$0")/.."

TOOLS=aljazmc/actions-debian:13.8-20261217@sha256:91ad6b7a05bdec457efd910062f76071c778b6ca05c528c89f5e64abe331dc9e
MODEL=libreoffice ## the other environments have copies of its files
GAMES_MODEL=heaps ## and the one for games copies of these
GAMES=(godot)
WEB_MODEL=lamp ## and the one for websites copies of these
WEB=(django drupal joomla laravel moodle wordpress)
PHP=(drupal joomla laravel moodle wordpress) ## those of them with the same toolbox

## what every environment has the same, but for its names, ports, formats and the image of its software
SHARED=(
    docker-compose.yml project.sh
    images/checkout images/forge.Dockerfile images/forge.sh images/git-credential-forge images/runner.sh
    template/.githooks/commit-msg template/.githooks/pre-push
    template/ci/commits.sh template/ci/release.sh template/ci/store.sh
)

## what only those have the same whose projects are scripts, games or websites
SHARED_SCRIPTS=(
    images/toolbox.Dockerfile
    template/.forgejo/workflows/ci.yml template/.forgejo/workflows/full.yml
    template/ci/build.sh template/ci/changed.sh template/ci/gallery.py template/ci/lint.sh
    template/tests/test_cli.py
)
SHARED_GAMES=(
    desktop.sh docker-compose.override.yml images/wine.Dockerfile
    template/.forgejo/workflows/ci.yml template/.forgejo/workflows/full.yml template/.forgejo/workflows/release.yml
    template/ruff.toml template/ci/build.sh template/ci/changed.sh template/ci/gallery.py template/ci/lint.sh
    template/ci/play.py template/tests/test_cli.py
)
SHARED_WEB=(
    docker-compose.override.yml site.sh
    images/database.sh images/dev.sh images/maintenance.py images/serve.sh
    template/.forgejo/workflows/ci.yml template/.forgejo/workflows/full.yml template/.forgejo/workflows/release.yml
    template/ruff.toml template/ci/build.sh template/ci/deploy.sh template/ci/e2e.py template/ci/e2e.sh
    template/ci/lint.sh template/ci/package.sh template/ci/with-database.sh
)
SHARED_PHP=(images/admin.sh images/apache.sh images/phpmyadmin.php images/toolbox.Dockerfile)

failed=0

fail() {

    echo "FAILED: $*" >&2
    failed=1

}

tools() {

    docker run --rm --network none --volume "$PWD:/repo:ro" --workdir /repo --env RUFF_NO_CACHE=true "$TOOLS" "$@"

}

normalized() {

    ## normalized <environment> <file>: the file without what may differ
    sed -E "s/$1/SOFTWARE/g
        s|^(FROM aljazmc/SOFTWARE-debian:).*|\1|
        s/^(DEFAULT_(FORGE|SITE)_PORT|CHECK_FORMATS|LOGIN)=[^ ]*/\1=/
        s/^(DEFAULT_REPO=SOFTWARE)-(scripts|games|site)/\1/
        s/^(IMPORTED)=.* ##/\1= ##/
        s/^( +format:) .*/\1/" "$1-dev/$2"

}

compare() {

    ## compare <model> <software> <file>...: the files of an environment with the ones of the model
    local model=$1 software=$2 file
    for file in "${@:3}"; do
        diff --label "$model-dev/$file" --label "$software-dev/$file" --unified \
            <(normalized "$model" "$file") <(normalized "$software" "$file") \
            || fail "$software-dev/$file is not like the one of $model-dev"
    done

}

echo "ShellCheck and Ruff"
mapfile -t scripts < <(git ls-files --cached --others --exclude-standard | grep -E '\.sh$|/\.githooks/|git-credential-forge$|/images/checkout$')
tools shellcheck "${scripts[@]}" || fail "ShellCheck"
for environment in *-dev; do
    tools ruff check --quiet --config "$environment/template/ruff.toml" "$environment/template" || fail "Ruff in $environment"
done

echo "Copies"
for environment in *-dev; do
    software=${environment%-dev}
    compare "$MODEL" "$software" "${SHARED[@]}"
    if [[ " $GAMES_MODEL ${GAMES[*]} " == *" $software "* ]]; then
        compare "$GAMES_MODEL" "$software" "${SHARED_GAMES[@]}"
    elif [[ " $WEB_MODEL ${WEB[*]} " == *" $software "* ]]; then
        compare "$WEB_MODEL" "$software" "${SHARED_WEB[@]}"
        [[ " ${PHP[*]} " != *" $software "* ]] || compare "$WEB_MODEL" "$software" "${SHARED_PHP[@]}"
    else
        compare "$MODEL" "$software" "${SHARED_SCRIPTS[@]}"
    fi
done

echo "Images"
while IFS= read -r image; do
    [[ $image =~ ^aljazmc/[a-z0-9-]+:[^@]+@sha256:[0-9a-f]{64}$ || $image =~ ^[a-z]+-dev/(forge|toolbox|wine)$ ]] \
        || fail "not an image of hub.docker.com/u/aljazmc with a tag and a digest: $image"
done < <(sed -nE 's/^ *(FROM|image:|ACTIONS_IMAGE:|TOOLBOX_IMAGE:) +(&[a-z]+ +)?([^* ][^ ]*).*/\3/p' \
    ./*-dev/docker-compose*.yml ./*-dev/images/*.Dockerfile ./*-dev/template/.forgejo/workflows/*.yml docs/examples/*.yml | sort -u)

echo "Workflows"
forge=$(docker build --quiet --provenance=false --file "$MODEL-dev/images/forge.Dockerfile" "$MODEL-dev/images")
for file in *-dev/template/.forgejo/workflows/*.yml; do
    docker run --rm --network none --volume "$PWD:/repo:ro" --workdir /repo "$forge" \
        forgejo-runner validate --workflow --path "$file" > /dev/null || fail "$file"
done

[[ $failed -eq 0 ]] && echo "PASS"
exit "$failed"
