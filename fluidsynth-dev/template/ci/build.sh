#!/bin/bash

set -euo pipefail

## Builds the changed projects and tests the files: ci/build.sh <format>[,<format>...] [<commit to compare with>]

cd "$(dirname "$0")/.."

IFS=, read -r -a formats <<< "${1:?which format?}"
projects=$(ci/changed.sh "${2:-}")

while IFS= read -r project; do
    for format in "${formats[@]}"; do
        ./project.sh "$project" "$format" < /dev/null
    done
done <<< "$projects"

python3 -m unittest -v tests/test_exports.py
