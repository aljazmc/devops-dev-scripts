#!/bin/bash

set -euo pipefail

## Writes requirements.txt after a change of requirements.in: all packages with their versions and the
## hashes of their files, so that nobody can slip another file in. ci/lock.sh --upgrade takes the
## newest versions that requirements.in allows.

cd "$(dirname "$0")/.."

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python3 -m venv "$work"
"$work/bin/pip" install --quiet pip-tools==7.6.0
CUSTOM_COMPILE_COMMAND=ci/lock.sh "$work/bin/pip-compile" --quiet --generate-hashes --strip-extras \
    --allow-unsafe "$@" --output-file requirements.txt requirements.in
