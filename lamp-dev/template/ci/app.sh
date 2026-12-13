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

install() {

    ## the dev site and ./project.sh check may both want to
    mkdir -p .cache
    flock .cache/install composer install --no-progress --quiet

}

lint() {

    composer validate --strict --quiet
    vendor/bin/phpcs

}

case ${1:-} in
    install) install ;;
    lint) lint ;;
    test) vendor/bin/phpunit ;;
    audit) composer audit --locked ;;
    build) composer install --no-progress --quiet --no-dev --classmap-authoritative ;;
    setup) php bin/migrate.php ;;
    refresh) ;;
    serve | dev) exec apache.sh public "${2:?which port?}" ;;
    *) echo "You should use: $0 {install|lint|test|audit|build|setup|refresh|serve <port>|dev <port>}" >&2; exit 1 ;;
esac
