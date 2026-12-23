#!/bin/bash

set -euo pipefail

## The only script in ci/ that knows what this website is made of. The others call it:
##
##     install        Moodle, and packages for development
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

## Moodle comes as a package of moodle.org, with the composer.lock of its own packages. Change both lines
## for another version; the checksum is next to the package, in a file that ends with .sha256.
MOODLE=5.3.2
CHECKSUM=69ba3599264548129277efa3cc1a728c866d05e6ed67d810b4c04f2986b6d9ce

moodle() {

    ## unpacks Moodle into moodle/ with its packages, and puts links to the files of this repository into it
    local file=$XDG_CACHE_HOME/moodle-$MOODLE.tgz work major minor
    if [[ $(cat moodle/.version 2> /dev/null) != "$MOODLE" ]]; then
        mkdir -p "$XDG_CACHE_HOME"
        if ! sha256sum --check --status <<< "$CHECKSUM  $file" 2> /dev/null; then
            ## 5.3.2 is in stable503
            IFS=. read -r major minor _ <<< "$MOODLE"
            curl --fail --silent --show-error --location --retry 3 --output "$file" \
                "https://download.moodle.org/download.php/direct/stable$major$(printf %02d "$minor")/moodle-$MOODLE.tgz"
            sha256sum --check --quiet <<< "$CHECKSUM  $file"
        fi
        work=$(mktemp -d -p .)
        tar --extract --gzip --no-same-owner --strip-components=1 --file "$file" --directory "$work"
        chmod 755 "$work"
        composer install --working-dir="$work" --no-dev --no-progress --quiet --optimize-autoloader
        rm -rf moodle
        mv "$work" moodle
        echo "$MOODLE" > moodle/.version
    fi
    ln --symbolic --force --no-dereference ../config.php moodle/config.php
    ln --symbolic --force --no-dereference ../../../guestbook moodle/public/local/guestbook
    ln --symbolic --force --no-dereference ../../.htaccess moodle/public/.htaccess

}

install() {

    ## the dev site and ./project.sh check may both want to
    mkdir -p .cache
    (
        flock 9
        composer install --no-progress --quiet
        moodle
    ) 9> .cache/install

}

cli() {

    ## cli <script> <option>...: one of moodle/admin/cli/, with the setting of .htaccess
    php -d max_input_vars=5000 "moodle/admin/cli/$1.php" "${@:2}"

}

new() {

    ## the installer takes the password only as an argument, which everyone may read: it gets another one
    cli install_database --agree-license --lang=en --fullname=Guestbook --shortname=Guestbook \
        --summary="A guestbook made with Moodle" --adminuser="$ADMIN_USER" --adminpass="$(openssl rand -hex 16)" \
        --adminemail="$ADMIN_USER@example.com" > /dev/null
    php bin/admin-password.php
    echo "Installed Moodle $MOODLE, with the administrator $ADMIN_USER."

}

setup() {

    mkdir -p "${SHARED_DIR:-.}/moodledata"
    if php bin/installed.php; then
        ## the new versions in version.php of Moodle and of the plugin, with their steps in db/upgrade.php
        cli upgrade --non-interactive > /dev/null
    else
        new
    fi
    ## the pages, styles and texts of the code before stay in the caches otherwise
    cli purge_caches
    cli build_theme_css --themes=boost > /dev/null

}

check() {

    export APP_ENV=test APP_SECRET=test APP_URL=http://localhost ADMIN_USER=test ADMIN_PASSWORD=only-for-tests
    setup
    vendor/bin/phpunit

}

serve() {

    ## the tasks of Moodle every minute, for as long as the website runs: they are in its process group
    (while sleep 60; do cli cron > /dev/null || true; done) &
    exec apache.sh moodle/public "${1:?which port?}"

}

case ${1:-} in
    install) install ;;
    lint) composer validate --strict --quiet && vendor/bin/phpcs ;;
    test) check ;;
    audit) composer audit --locked ;;
    build) moodle ;;
    setup) setup ;;
    refresh) cli purge_caches ;;
    serve | dev) serve "${2:-}" ;;
    *) echo "You should use: $0 {install|lint|test|audit|build|setup|refresh|serve <port>|dev <port>}" >&2; exit 1 ;;
esac
