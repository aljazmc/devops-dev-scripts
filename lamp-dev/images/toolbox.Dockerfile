## The one image for work, for CI and for the website: what passes in ./project.sh check passes on the
## runner and runs in production, as all three have the same PHP, Apache and MariaDB. git, Node.js and
## the linters are in aljazmc/actions-alpine, like the forge; the rest are packages of Alpine.
FROM aljazmc/actions-alpine:3.25.0-20261212@sha256:14e81f632b5a6d7c4c470753fd5ba60633081ae6cc7e6577c6157a6e23025dbb

USER root

## The tools of GNU take options that those of Alpine don't know. phpMyAdmin brings a PHP 8.3 of its own,
## and the base image has 8.4: `php` has to be the one of the website.
RUN apk add --no-cache \
        apache2 bash composer coreutils curl findutils flock git grep gzip jq mariadb mariadb-client openssl \
        php85 php85-apache2 php85-bcmath php85-ctype php85-curl php85-dom php85-exif php85-fileinfo php85-gd \
        php85-iconv php85-intl php85-mbstring php85-mysqli php85-openssl php85-pcntl php85-pdo_mysql \
        php85-pecl-apcu php85-phar php85-posix php85-session php85-simplexml php85-sodium php85-tokenizer \
        php85-xml php85-xmlreader php85-xmlwriter php85-zip phpmyadmin sed setpriv tar \
    && ln -sf php85 /usr/bin/php \
    && install -d -o 1000 -g 1000 /data /site /var/lib/database

COPY admin.sh apache.sh database.sh dev.sh git-credential-forge maintenance.py serve.sh /usr/local/bin/
COPY phpmyadmin.php /etc/phpmyadmin/config.inc.php

## the repository belongs to you and not to the user of the container, which git refuses otherwise
RUN git config --system credential.helper forge \
    && git config --system init.defaultBranch main \
    && git config --system safe.directory '*'

USER 1000
