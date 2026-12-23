#!/bin/bash

set -euo pipefail

## Makes a release of the forge from a tag and the files of build/: ci/release.sh <tag>
## GITHUB_API_URL and GITHUB_REPOSITORY are there in every job, and GITHUB_TOKEN is the token of the job.
## With SIGNING_KEY, the private key that ./project.sh start made, SHA256SUMS gets a signature.

cd "$(dirname "$0")/.."

tag=${1:?which tag?}
api=$GITHUB_API_URL/repos/$GITHUB_REPOSITORY

notes() {

    ## the commits since the tag before, by their types
    local previous range=$tag
    previous=$(git describe --tags --abbrev=0 "$tag^" 2> /dev/null) && range=$previous..$tag
    section "Features" '^feat' "$range"
    section "Fixes" '^fix' "$range"
    printf '## Checksums\n\nCompare the files with: sha256sum --check SHA256SUMS\n'
    [[ ! -f build/SHA256SUMS.sig ]] || printf '\nCheck that SHA256SUMS comes from you, with release.pub of the environment:\n\n    openssl pkeyutl -verify -pubin -inkey release.pub -rawin -in SHA256SUMS -sigfile SHA256SUMS.sig\n'

}

section() {

    local commits
    commits=$(git log --no-merges --extended-regexp --grep "$2" --format='- %s (%h)' "$3")
    [[ -z $commits ]] || printf '## %s\n\n%s\n\n' "$1" "$commits"

}

request() {

    ## the token goes in through a file descriptor, as everyone may read the arguments of a process
    curl --fail-with-body --silent --show-error --config <(printf 'header = "Authorization: token %s"\n' "$GITHUB_TOKEN") "$@"

}

sums=$(cd build && find . -type f ! -name SHA256SUMS -printf '%P\0' | sort -z | xargs -0 sha256sum)
echo "$sums" > build/SHA256SUMS
if [[ -n ${SIGNING_KEY:-} ]]; then
    openssl pkeyutl -sign -rawin -inkey <(printf '%s\n' "$SIGNING_KEY") -in build/SHA256SUMS -out build/SHA256SUMS.sig
fi

id=$(jq --null-input --arg tag "$tag" --arg notes "$(notes)" '{ tag_name: $tag, name: $tag, body: $notes }' \
    | request --header 'Content-Type: application/json' --data @- "$api/releases" | jq .id)

find build -type f -print0 | while IFS= read -r -d '' file; do
    name=$(jq --null-input --raw-output --arg name "${file##*/}" '$name | @uri')
    request --form "attachment=@\"$file\"" --output /dev/null "$api/releases/$id/assets?name=$name"
    echo "Uploaded $file"
done
