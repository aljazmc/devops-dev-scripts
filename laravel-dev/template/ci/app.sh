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
##     artisan        the tool of Laravel, with the settings below
##
## The settings come from the environment: APP_ENV, APP_URL, APP_SECRET, APP_VERSION, DB_HOST, DB_PORT,
## DB_NAME, DB_USER, DB_PASSWORD, ADMIN_USER, ADMIN_PASSWORD, and SHARED_DIR for files that outlive a release.

cd "$(dirname "$0")/.."
export XDG_CACHE_HOME=${XDG_CACHE_HOME:-$PWD/.cache} COMPOSER_NO_INTERACTION=1
export npm_config_cache=${npm_config_cache:-$PWD/.cache/npm} npm_config_update_notifier=false npm_config_fund=false

## the same settings under the names that Laravel knows, so there is no file .env to lose
export DB_CONNECTION=mariadb DB_DATABASE=${DB_NAME:-} DB_USERNAME=${DB_USER:-} LOG_CHANNEL=stderr
export SESSION_DRIVER=file CACHE_STORE=database QUEUE_CONNECTION=sync
APP_KEY=base64:$(printf '%s' "${APP_SECRET:-only-for-tests}" | openssl dgst -sha256 -binary | base64)
APP_DEBUG=$([[ ${APP_ENV:-} != development ]] && echo false || echo true)
export APP_KEY APP_DEBUG APP_NAME=Guestbook

install() {

    ## the dev site and ./project.sh check may both want to
    mkdir -p .cache
    (
        flock 9
        composer install --no-progress --quiet
        npm ci --ignore-scripts --no-audit --loglevel=error
        npm run build --silent -- --logLevel=warn
    ) 9> .cache/install

}

audit() {

    composer audit --locked
    npm audit

}

build() {

    composer install --no-progress --quiet --no-dev --classmap-authoritative
    npm ci --ignore-scripts --no-audit --loglevel=error
    npm run build --silent -- --logLevel=warn
    rm -rf node_modules

}

setup() {

    ## what visitors upload outlives a release
    if [[ -n ${SHARED_DIR:-} && ! -L storage/app ]]; then
        mkdir -p "$SHARED_DIR/app"
        rm -rf storage/app
        ln -s "$SHARED_DIR/app" storage/app
    fi
    php artisan migrate --force

}

serve() {

    ## reads the settings, routes and views once, instead of at every visit
    php artisan optimize --quiet
    exec apache.sh public "$1"

}

dev() {

    php artisan optimize:clear --quiet
    ## builds the design again after every change
    npm run watch --silent -- --logLevel=warn &
    exec apache.sh public "$1"

}

case ${1:-} in
    install) install ;;
    lint) composer validate --strict --quiet && vendor/bin/pint --test ;;
    test) vendor/bin/phpunit ;;
    audit) audit ;;
    build) build ;;
    setup) setup ;;
    refresh) php artisan cache:clear ;;
    serve) serve "${2:?which port?}" ;;
    dev) dev "${2:?which port?}" ;;
    artisan) exec php artisan "${@:2}" ;;
    *) echo "You should use: $0 {install|lint|test|audit|build|setup|refresh|serve <port>|dev <port>|artisan <command>}" >&2; exit 1 ;;
esac
