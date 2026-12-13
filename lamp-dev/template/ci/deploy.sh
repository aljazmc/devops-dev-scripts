#!/bin/bash

set -euo pipefail

## Hands a packed website to the server, and waits for what it says: ci/deploy.sh <archive> <directory>
## The server installs it, see images/serve.sh of the environment. This job has no password of the
## database, and needs none.

archive=${1:?which archive?}
drop=${2:?where is the drop box?}

## the time first, so the names sort by age
id=$(date --utc +%Y%m%dT%H%M%S)-$(git rev-parse --short HEAD)
cp "$archive" "$drop/incoming/$id.part"
chmod 644 "$drop/incoming/$id.part"
mv "$drop/incoming/$id.part" "$drop/incoming/$id.tar.gz"
echo "Handed over $id"

for ((seconds = 0; seconds < 600; seconds++)); do
    if [[ -f $drop/status/$id ]]; then
        cat "$drop/status/$id.log"
        [[ $(cat "$drop/status/$id") == live ]] && exit 0
        exit 1
    fi
    sleep 1
done

echo "The server says nothing: see ./project.sh logs site" >&2
exit 1
