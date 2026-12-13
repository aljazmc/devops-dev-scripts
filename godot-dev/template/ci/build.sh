#!/bin/bash

set -euo pipefail

## Builds the changed games, tests the files and starts what runs here:
## ci/build.sh <format>[,<format>...] [<commit to compare with>]

cd "$(dirname "$0")/.."

IFS=, read -r -a formats <<< "${1:?which format?}"
games=$(ci/changed.sh "${2:-}")

while IFS= read -r game; do
    for format in "${formats[@]}"; do
        ./project.sh "$game" "$format" < /dev/null
    done
done <<< "$games"

python3 -m unittest -v tests/test_exports.py
python3 ci/play.py linux
