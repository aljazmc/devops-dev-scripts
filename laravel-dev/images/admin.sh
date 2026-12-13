#!/bin/bash

set -euo pipefail

## phpMyAdmin, to look into the databases. Alpine made it for PHP 8.3, so that is what runs it.

## encrypts the password in the cookie; a new one at every start only means to log in again
COOKIE_SECRET=$(head -c 16 /dev/urandom | od -An -v -tx1 | tr -d ' \n')
export COOKIE_SECRET PHP_CLI_SERVER_WORKERS=4

exec php83 -S 0.0.0.0:8000 -t /usr/share/webapps/phpmyadmin
