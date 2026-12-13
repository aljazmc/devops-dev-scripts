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

wp() {

    ## the steps of a job are root, which this tool doesn't like
    vendor/bin/wp --path=web/wp --allow-root "$@"

}

install() {

    ## the dev site and ./project.sh check may both want to
    mkdir -p .cache
    flock .cache/install composer install --no-progress --quiet

}

setup() {

    ## what people upload outlives a release
    if [[ -n ${SHARED_DIR:-} && ! -L web/content/uploads ]]; then
        mkdir -p "$SHARED_DIR/uploads"
        rm -rf web/content/uploads
        ln -s "$SHARED_DIR/uploads" web/content/uploads
    fi

    if ! wp core is-installed 2> /dev/null; then
        ## the password through stdin, as everyone may read the arguments of a process
        wp core install --url="$APP_URL" --title=Guestbook --admin_user="$ADMIN_USER" \
            --admin_email="$ADMIN_USER@example.com" --skip-email --prompt=admin_password <<< "$ADMIN_PASSWORD" > /dev/null
        echo "Installed WordPress, with the administrator $ADMIN_USER."
    fi
    wp core update-db
    wp theme activate guestbook
    wp plugin activate guestbook
    wp eval 'Guestbook\migrate();'
    wp rewrite structure '/%postname%/' > /dev/null

}

check() {

    APP_ENV=test APP_SECRET=test APP_URL=http://localhost ADMIN_USER=test ADMIN_PASSWORD=test setup
    vendor/bin/phpunit

}

case ${1:-} in
    install) install ;;
    lint) composer validate --strict --quiet && vendor/bin/phpcs ;;
    test) check ;;
    audit) composer audit --locked ;;
    build) composer install --no-progress --quiet --no-dev --classmap-authoritative ;;
    setup) setup ;;
    refresh) wp cache flush && wp transient delete --all ;;
    serve | dev) exec apache.sh web "${2:?which port?}" ;;
    *) echo "You should use: $0 {install|lint|test|audit|build|setup|refresh|serve <port>|dev <port>}" >&2; exit 1 ;;
esac
