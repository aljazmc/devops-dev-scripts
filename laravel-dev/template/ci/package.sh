#!/bin/bash

set -euo pipefail

## Packs the website into build/site.tar.gz, with everything it needs to run but the database and its
## password. The CI tests this file and deploys the same one, so what runs is what was tested.

cd "$(dirname "$0")/.."

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

## what git knows, or would know: neither your packages for development nor leftovers get in
git ls-files -z --cached --others --exclude-standard | while IFS= read -r -d '' file; do
    [[ ! -e $file && ! -L $file ]] || cp --parents --no-dereference --preserve=mode "$file" "$work/"
done
git log -1 --format='%h %s' > "$work/VERSION"
git diff --quiet HEAD || echo "$(git rev-parse --short HEAD) with changes" > "$work/VERSION"

## the downloads of the packages: those of the CI in /ci, or else here
export XDG_CACHE_HOME=${XDG_CACHE_HOME:-$PWD/.cache} npm_config_cache=${npm_config_cache:-$PWD/.cache/npm}
(cd "$work" && ci/app.sh build && rm -rf .forgejo .githooks tests .cache)

mkdir -p build
tar --create --gzip --sort=name --owner=0 --group=0 --numeric-owner --mtime="$(git log -1 --format=%cI)" \
    --directory "$work" --file build/site.tar.gz .
echo "Packed build/site.tar.gz, $(du -h build/site.tar.gz | cut -f 1), from $(cat "$work/VERSION")"
