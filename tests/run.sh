#!/bin/bash

set -euo pipefail

## Checks the files of all environments without starting any, in a minute.

cd "$(dirname "$0")/.."

TOOLS=aljazmc/actions-debian:13.8-20261212@sha256:189699bf0ac042d4cbe827c9dfc80d90bc55bab9af4757d28d9e35db12be9514
MODEL=libreoffice ## the other environments have copies of its files

## what every environment has the same, but for its names, ports, formats and the image of its software
SHARED=(
    docker-compose.yml project.sh
    images/forge.Dockerfile images/forge.sh images/git-credential-forge images/runner.sh images/toolbox.Dockerfile
    template/.forgejo/workflows/ci.yml template/.forgejo/workflows/full.yml
    template/.githooks/commit-msg template/.githooks/pre-push
    template/ci/build.sh template/ci/changed.sh template/ci/commits.sh template/ci/gallery.py
    template/ci/lint.sh template/ci/release.sh template/tests/test_cli.py
)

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
        s/^(DEFAULT_(FORGE|SITE)_PORT|CHECK_FORMATS)=[^ ]*/\1=/
        s/^( +format:) .*/\1/" "$1-dev/$2"

}

echo "ShellCheck and Ruff"
mapfile -t scripts < <(git ls-files --cached --others --exclude-standard | grep -E '\.sh$|/\.githooks/|git-credential-forge$')
tools shellcheck "${scripts[@]}" || fail "ShellCheck"
for environment in *-dev; do
    tools ruff check --quiet --config "$environment/template/ruff.toml" "$environment/template" || fail "Ruff in $environment"
done

echo "Copies"
for environment in *-dev; do
    for file in "${SHARED[@]}"; do
        diff --label "$MODEL-dev/$file" --label "$environment/$file" --unified \
            <(normalized "$MODEL" "$file") <(normalized "${environment%-dev}" "$file") \
            || fail "$environment/$file is not like the one of $MODEL-dev"
    done
done

echo "Images"
while IFS= read -r image; do
    [[ $image =~ ^aljazmc/[a-z0-9-]+:[^@]+@sha256:[0-9a-f]{64}$ || $image =~ ^[a-z]+-dev/(forge|toolbox)$ ]] \
        || fail "not an image of hub.docker.com/u/aljazmc with a tag and a digest: $image"
done < <(sed -nE 's/^ *(FROM|image:|ACTIONS_IMAGE:|TOOLBOX_IMAGE:) +(&[a-z]+ +)?([^* ][^ ]*).*/\3/p' \
    ./*-dev/docker-compose.yml ./*-dev/images/*.Dockerfile ./*-dev/template/.forgejo/workflows/*.yml docs/examples/*.yml | sort -u)

echo "Workflows"
forge=$(docker build --quiet --provenance=false --file "$MODEL-dev/images/forge.Dockerfile" "$MODEL-dev/images")
for file in *-dev/template/.forgejo/workflows/*.yml; do
    docker run --rm --network none --volume "$PWD:/repo:ro" --workdir /repo "$forge" \
        forgejo-runner validate --workflow --path "$file" > /dev/null || fail "$file"
done

[[ $failed -eq 0 ]] && echo "PASS"
exit "$failed"
