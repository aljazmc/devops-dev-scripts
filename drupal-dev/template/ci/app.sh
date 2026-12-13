#!/bin/bash

set -euo pipefail

## The only script in ci/ that knows what this website is made of. The others call it:
##
##     install        packages for development
##     lint, test     the checks; test needs a database
##     audit          known holes in the packages
##     build          makes this directory ready for production
##     setup          brings the database to the state that this code needs
##     refresh        forgets what was remembered for another version of the code
##     serve, dev     runs the website on a port
##
## The settings come from the environment: APP_ENV, APP_URL, APP_SECRET, APP_VERSION, DB_HOST, DB_PORT,
## DB_NAME, DB_USER, DB_PASSWORD, ADMIN_USER, ADMIN_PASSWORD, and SHARED_DIR for files that outlive a release.

cd "$(dirname "$0")/.."
export XDG_CACHE_HOME=${XDG_CACHE_HOME:-$PWD/.cache} COMPOSER_NO_INTERACTION=1

dr() {

    ## the command of Drupal 12, which Drush gives most of what it can do here
    vendor/bin/dr --no-interaction "$@"

}

install() {

    ## the dev site and ./project.sh check may both want to
    mkdir -p .cache
    flock .cache/install composer install --no-progress --quiet

}

setup() {

    ## what people upload outlives a release
    if [[ -n ${SHARED_DIR:-} && ! -L web/sites/default/files ]]; then
        mkdir -p "$SHARED_DIR/files"
        rm -rf web/sites/default/files
        ln -s "$SHARED_DIR/files" web/sites/default/files
    fi

    ## the commands for settings are there once Drupal is installed
    if ! dr config:get system.site uuid > /dev/null 2>&1; then
        php bin/install.php
    elif [[ $APP_ENV == development ]]; then
        ## config/sync would replace what you have set with the mouse and not exported yet
        dr updatedb
        dr cache:rebuild
    else
        ## the functions guestbook_update_…, config/sync, and empty caches, in the order of Drupal
        dr deploy
    fi

}

check() {

    export APP_ENV=test APP_SECRET=test APP_URL=http://localhost ADMIN_USER=test ADMIN_PASSWORD=test
    setup
    vendor/bin/phpunit

}

case ${1:-} in
    install) install ;;
    lint) composer validate --strict --quiet && vendor/bin/phpcs ;;
    test) check ;;
    audit) composer audit --locked ;;
    ## not --classmap-authoritative: Drupal defines some classes only while it runs
    build) composer install --no-progress --quiet --no-dev --optimize-autoloader ;;
    setup) setup ;;
    refresh) dr cache:rebuild ;;
    serve | dev) exec apache.sh web "${2:?which port?}" ;;
    *) echo "You should use: $0 {install|lint|test|audit|build|setup|refresh|serve <port>|dev <port>}" >&2; exit 1 ;;
esac
