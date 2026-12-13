#!/bin/bash

set -euo pipefail

## The only script in ci/ that knows what this website is made of. The others call it:
##
##     install        Joomla, and packages for development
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

## Joomla is no package of Composer. Change both lines for another version; the checksum is in the
## release at https://github.com/joomla/joomla-cms/releases.
JOOMLA=6.2.2
CHECKSUM=b8987dfdef77427af23f5133670d847411f922fceefac24154a191905fb32283

joomla() {

    ## unpacks Joomla into joomla/, and puts links to the files of this repository into it
    local file=$XDG_CACHE_HOME/joomla-$JOOMLA.tar.gz work
    if [[ $(cat joomla/.version 2> /dev/null) != "$JOOMLA" ]]; then
        mkdir -p "$XDG_CACHE_HOME"
        if ! sha256sum --check --status <<< "$CHECKSUM  $file" 2> /dev/null; then
            curl --fail --silent --show-error --location --retry 3 --output "$file" \
                "https://github.com/joomla/joomla-cms/releases/download/$JOOMLA/Joomla_$JOOMLA-Stable-Full_Package.tar.gz"
            sha256sum --check --quiet <<< "$CHECKSUM  $file"
        fi
        work=$(mktemp -d -p .)
        tar --extract --gzip --no-same-owner --file "$file" --directory "$work"
        chmod 755 "$work"
        ## Joomla sends every visitor to the installer if it finds one, so it waits outside
        rm -rf installer
        mv "$work/installation" installer
        mv "$work/htaccess.txt" "$work/.htaccess"
        ## pictures that you have uploaded stay
        if [[ -d joomla/images ]]; then
            cp --recursive --no-clobber joomla/images/. "$work/images/"
        fi
        rm -rf joomla
        mv "$work" joomla
        echo "$JOOMLA" > joomla/.version
    fi
    ln --symbolic --force --no-dereference ../configuration.php joomla/configuration.php
    ln --symbolic --force --no-dereference ../../component/site joomla/components/com_guestbook
    ln --symbolic --force --no-dereference ../../../component/admin joomla/administrator/components/com_guestbook
    ln --symbolic --force --no-dereference ../../component/media joomla/media/com_guestbook

}

install() {

    ## the dev site and ./project.sh check may both want to
    mkdir -p .cache
    (
        flock 9
        composer install --no-progress --quiet
        joomla
    ) 9> .cache/install

}

console() {

    php joomla/cli/joomla.php --no-interaction "$@"

}

new() {

    ## the installer writes a configuration.php with the password, and removes itself
    rm -f joomla/configuration.php
    cp --recursive installer joomla/installation
    php joomla/installation/joomla.php install --no-interaction --quiet --site-name=Guestbook \
        --admin-user="$ADMIN_USER" --admin-username="$ADMIN_USER" --admin-password="$ADMIN_PASSWORD" \
        --admin-email="$ADMIN_USER@example.com" --db-type=mysqli --db-host="$DB_HOST:${DB_PORT:-3306}" \
        --db-user="$DB_USER" --db-pass="$DB_PASSWORD" --db-name="$DB_NAME" --db-prefix=jml_
    rm -rf joomla/installation joomla/configuration.php
    ln --symbolic ../configuration.php joomla/configuration.php

    console extension:discover --quiet
    console extension:discover:install --quiet
    php bin/start-page.php
    echo "Installed Joomla $JOOMLA, with the administrator $ADMIN_USER."

}

setup() {

    ## what people upload outlives a release
    if [[ -n ${SHARED_DIR:-} && ! -L joomla/images ]]; then
        mkdir -p "$SHARED_DIR/images"
        cp --recursive --no-clobber joomla/images/. "$SHARED_DIR/images/"
        rm -rf joomla/images
        ln --symbolic "$SHARED_DIR/images" joomla/images
    fi

    if php bin/installed.php; then
        ## the files in sql/updates/ of Joomla and of the component that are new
        console maintenance:database --fix
        console cache:clean --quiet
    else
        new
    fi

}

check() {

    export APP_ENV=test APP_SECRET=test APP_URL=http://localhost ADMIN_USER=test ADMIN_PASSWORD=only-for-tests
    setup
    vendor/bin/phpunit

}

case ${1:-} in
    install) install ;;
    lint) composer validate --strict --quiet && vendor/bin/phpcs ;;
    test) check ;;
    audit) composer audit --locked ;;
    build) joomla ;;
    setup) setup ;;
    refresh) console cache:clean --quiet ;;
    serve | dev) exec apache.sh joomla "${2:?which port?}" ;;
    *) echo "You should use: $0 {install|lint|test|audit|build|setup|refresh|serve <port>|dev <port>}" >&2; exit 1 ;;
esac
