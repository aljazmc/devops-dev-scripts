#!/bin/bash

set -euo pipefail

## Keeps files in /ci, a volume that every job of the runner has. It does what the actions for caches
## and artifacts did, which would have to be downloaded:
##
##     restore <key> <directory>        brings back the files saved under <key>, if there are any
##     save <key> <directory>           saves them under <key>, unless a job did so already
##     put <name> <file or directory>   hands files on to the later jobs of the run
##     get <directory> [<name>...]      takes the files of these, together; with no name, of all of
##                                      them, each in a directory of its name
##
## Caches that nobody used for a week go, and the files of runs after three days.

caches=/ci/caches
runs=/ci/runs
run=$runs/${GITHUB_RUN_ID:?ci/store.sh is for the jobs of the CI}

usage() {

    echo "You should use: $0 {restore <key> <directory>|save <key> <directory>|put <name> <path>...|get <directory> [<name>...]}" >&2
    exit 1

}

prune() {

    ## prune <directory> <days>
    find "$1" -mindepth 1 -maxdepth 1 -mtime "+$2" -exec rm -rf {} + 2> /dev/null || true

}

case ${1:-} in
    restore)
        [[ $# -eq 3 ]] || usage
        if [[ -d $caches/$2 ]]; then
            mkdir -p "$3"
            cp -a "$caches/$2/." "$3/"
            touch "$caches/$2"
            echo "Restored $3 from the cache $2"
        else
            echo "No cache $2 yet"
        fi
        ;;
    save)
        [[ $# -eq 3 ]] || usage
        [[ ! -d $caches/$2 && -d $3 ]] || exit 0
        mkdir -p "$caches"
        prune "$caches" 7
        new=$(mktemp -d "$caches/.new.XXXXXX")
        cp -a "$3/." "$new/"
        ## a job that ran at the same time may have been faster, and its files are as good
        mv --no-target-directory "$new" "$caches/$2" 2> /dev/null || rm -rf "$new"
        echo "Saved $3 as the cache $2"
        ;;
    put)
        [[ $# -ge 3 ]] || usage
        mkdir -p "$run/$2"
        prune "$runs" 3
        for path in "${@:3}"; do
            [[ -e $path ]] || { echo "There is no $path to hand on"; continue; }
            if [[ -d $path ]]; then cp -a "$path/." "$run/$2/"; else cp -a "$path" "$run/$2/"; fi
        done
        ;;
    get)
        [[ $# -ge 2 ]] || usage
        mkdir -p "$2"
        if [[ $# -gt 2 ]]; then
            for name in "${@:3}"; do
                cp -a "$run/$name/." "$2/"
            done
        else
            for path in "$run"/*/; do
                name=$(basename "$path")
                mkdir -p "$2/$name"
                cp -a "$path." "$2/$name/"
            done
        fi
        ;;
    *) usage ;;
esac
