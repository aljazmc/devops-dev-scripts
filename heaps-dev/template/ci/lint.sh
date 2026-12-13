#!/bin/bash

set -euo pipefail

## The fast checks, which need no export. The CI runs them first, and git before every push.

cd "$(dirname "$0")/.."

shellcheck project.sh ci/*.sh .githooks/*
ruff check .
python3 -m unittest -v tests/test_cli.py
./project.sh all test
