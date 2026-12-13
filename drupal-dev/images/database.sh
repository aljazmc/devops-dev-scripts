#!/bin/bash

set -euo pipefail

## The database, for MariaDB and PostgreSQL alike:
##
##     database.sh serve      runs the server, with one database for the website and one for the dev site
##     database.sh wait       waits until the database answers
##     database.sh dump       prints the database as SQL
##     database.sh restore    replaces the database by the SQL from stdin
##
## All but serve use DB_HOST, DB_NAME, DB_USER and DB_PASSWORD.

DATA=/var/lib/database
export MYSQL_PWD=${DB_PASSWORD:-} PGPASSWORD=${DB_PASSWORD:-} PGCONNECT_TIMEOUT=5
PATH=$PATH:$(printf '%s:' /usr/lib/postgresql/*/bin)

mariadb_here() {

    command -v mariadbd > /dev/null

}

accounts() {

    ## runs at every start, so a password that you change in .env is changed here too;
    ## each user sees its own database only
    local name password
    for name in production dev; do
        [[ $name == production ]] && password=$PRODUCTION_PASSWORD || password=$DEV_PASSWORD
        if mariadb_here; then
            cat << SQL
CREATE DATABASE IF NOT EXISTS $name CHARACTER SET utf8mb4;
CREATE OR REPLACE USER $name IDENTIFIED BY '$password';
GRANT ALL ON $name.* TO $name;
SQL
        else
            cat << SQL
SELECT 'CREATE ROLE $name' WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = '$name') \gexec
ALTER ROLE $name LOGIN PASSWORD '$password';
SELECT 'CREATE DATABASE $name OWNER $name' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = '$name') \gexec
REVOKE CONNECT ON DATABASE $name FROM PUBLIC;
SQL
        fi
    done

}

serve() {

    umask 077
    if mariadb_here; then
        [[ -d $DATA/mysql ]] || mariadb-install-db --datadir="$DATA" --auth-root-authentication-method=normal \
            --skip-test-db > /dev/null
        accounts > /tmp/accounts.sql
        exec mariadbd --no-defaults --datadir="$DATA" --socket=/tmp/database.sock --bind-address=0.0.0.0 \
            --skip-name-resolve --init-file=/tmp/accounts.sql
    fi

    if [[ ! -f $DATA/server/PG_VERSION ]]; then
        initdb --pgdata="$DATA/server" --username=postgres --encoding=UTF8 --locale=C.UTF-8 \
            --auth-local=trust --auth-host=scram-sha-256 > /dev/null
        echo 'host all all all scram-sha-256' >> "$DATA/server/pg_hba.conf"
    fi
    pg_ctl --pgdata="$DATA/server" --options="-c listen_addresses='' -k /tmp" --wait --silent start
    accounts | psql --quiet --host=/tmp --username=postgres --set=ON_ERROR_STOP=1
    pg_ctl --pgdata="$DATA/server" --wait --silent stop
    exec postgres -D "$DATA/server" -c listen_addresses='*' -k /tmp

}

client() {

    if mariadb_here; then
        mariadb --no-defaults --skip-ssl --host="$DB_HOST" --port="${DB_PORT:-3306}" --user="$DB_USER" "$DB_NAME"
    else
        psql --quiet --set=ON_ERROR_STOP=1 --host="$DB_HOST" --port="${DB_PORT:-5432}" --username="$DB_USER" "$DB_NAME"
    fi

}

wait_for() {

    local tries
    for ((tries = 0; tries < 60; tries++)); do
        client <<< 'SELECT 1;' > /dev/null 2>&1 && return
        sleep 1
    done
    echo "The database $DB_NAME on $DB_HOST doesn't answer." >&2
    exit 1

}

dump() {

    if mariadb_here; then
        mariadb-dump --no-defaults --skip-ssl --host="$DB_HOST" --port="${DB_PORT:-3306}" --user="$DB_USER" \
            --single-transaction --no-tablespaces "$DB_NAME"
    else
        pg_dump --host="$DB_HOST" --port="${DB_PORT:-5432}" --username="$DB_USER" --no-owner --no-privileges "$DB_NAME"
    fi

}

restore() {

    ## an empty database first: a table that the dump doesn't know would stay, and the next migration fail
    if mariadb_here; then
        client <<< "DROP DATABASE $DB_NAME; CREATE DATABASE $DB_NAME CHARACTER SET utf8mb4;"
    else
        client <<< 'DROP SCHEMA public CASCADE; CREATE SCHEMA public;' 2> /dev/null
        ## the dump makes the schema itself, if it was made by pg_dump
        sed 's/^CREATE SCHEMA public;$//' | client > /dev/null
        return
    fi
    client

}

case ${1:-} in
    serve) serve ;;
    wait) wait_for ;;
    dump) dump ;;
    restore) restore ;;
    *) echo "You should use: $0 {serve|wait|dump|restore}" >&2; exit 1 ;;
esac
