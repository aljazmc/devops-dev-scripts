#!/bin/bash

set -euo pipefail

## The fast checks, without a database. The CI runs them first, and git before every push.

cd "$(dirname "$0")/.."

shellcheck ci/*.sh .githooks/*
ruff check .
ci/app.sh install
ci/app.sh lint
