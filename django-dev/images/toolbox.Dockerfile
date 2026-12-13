## The one image for work, for CI and for the website: what passes in ./project.sh check passes on the
## runner and runs in production, as all three have the same Python and PostgreSQL. git, Node.js and the
## linters are in aljazmc/actions-debian; the rest are packages of Debian.
FROM aljazmc/actions-debian:13.8-20261212@sha256:189699bf0ac042d4cbe827c9dfc80d90bc55bab9af4757d28d9e35db12be9514

USER root

## PHP is only there for Adminer
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        adminer ca-certificates curl git jq libnss-wrapper php8.4-cgi php8.4-cli php8.4-pgsql postgresql-17 \
        python3 python3-venv \
    && apt-get dist-clean \
    && install -d -o 1000 -g 1000 /data /site /var/lib/database

COPY admin.sh database.sh dev.sh git-credential-forge maintenance.py serve.sh /usr/local/bin/

## the repository belongs to you and not to the user of the container, which git refuses otherwise
RUN git config --system credential.helper forge \
    && git config --system init.defaultBranch main \
    && git config --system safe.directory '*'

USER 1000
