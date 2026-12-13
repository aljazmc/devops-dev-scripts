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
export XDG_CACHE_HOME=${XDG_CACHE_HOME:-$PWD/.cache} PIP_DISABLE_PIP_VERSION_CHECK=1 PIP_NO_INPUT=1

## production has its packages in packages/, as a virtual environment can't be moved to another directory
if [[ -d packages ]]; then
    export PYTHONPATH=$PWD/packages
else
    PATH=$PWD/.venv/bin:$PATH
fi

install() {

    ## pip checks the hash of every file, and refuses packages that requirements.txt doesn't name;
    ## the dev site and ./project.sh check may both want to install
    mkdir -p .cache
    (
        flock 9
        [[ -x .venv/bin/python3 ]] || python3 -m venv .venv
        .venv/bin/pip install --quiet --require-hashes --requirement requirements.txt
    ) 9> .cache/install

}

lint() {

    ## the code itself is the business of Ruff, in ci/lint.sh; this looks at the settings for production
    APP_ENV=production APP_SECRET=$(printf '%060d' 0 | tr 0 x)yz12345 APP_URL=http://localhost \
        python3 manage.py check --deploy --fail-level WARNING

}

check() {

    ## a model that was changed without a migration would only fail on the website
    python3 manage.py makemigrations --check --dry-run
    python3 manage.py test

}

audit() {

    local work
    work=$(mktemp -d)
    python3 -m venv "$work"
    "$work/bin/pip" install --quiet pip-audit==2.10.1
    "$work/bin/pip-audit" --require-hashes --disable-pip --requirement requirements.txt

}

build() {

    python3 -m pip install --quiet --break-system-packages --require-hashes --target packages --requirement requirements.txt
    PYTHONPATH=packages APP_ENV=production APP_SECRET=not-used-here python3 manage.py collectstatic --no-input --verbosity 0

}

setup() {

    python3 manage.py migrate --no-input
    python3 manage.py administrator

}

case ${1:-} in
    install) install ;;
    lint) lint ;;
    test) check ;;
    audit) audit ;;
    build) build ;;
    setup) setup ;;
    refresh) ;;
    serve) exec python3 -m gunicorn --bind "0.0.0.0:${2:?which port?}" --workers 2 --threads 4 --access-logfile - config.wsgi ;;
    dev) exec python3 manage.py runserver "0.0.0.0:${2:?which port?}" ;;
    *) echo "You should use: $0 {install|lint|test|audit|build|setup|refresh|serve <port>|dev <port>}" >&2; exit 1 ;;
esac
