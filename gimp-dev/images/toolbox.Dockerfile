## The one image for work and for CI: what passes in ./project.sh check passes on the runner, as both
## run in this image. The software comes from aljazmc/gimp-debian, and what the actions of a
## workflow need on top, git and Node.js, from Debian and from aljazmc/actions-debian.
FROM aljazmc/actions-debian:13.8-20261212@sha256:189699bf0ac042d4cbe827c9dfc80d90bc55bab9af4757d28d9e35db12be9514 AS actions

FROM aljazmc/gimp-debian:3.0.4-20261212@sha256:008e747f0770e58c14251c76740e38a29c839d62317ca6ff6d30642ee32fe23d

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git jq libatomic1 \
    && apt-get dist-clean

COPY --from=actions /usr/local/bin/node /usr/local/bin/node
COPY git-credential-forge /usr/local/bin/

## the repository belongs to you and not to the user of the container, which git refuses otherwise
RUN git config --system credential.helper forge \
    && git config --system init.defaultBranch main \
    && git config --system safe.directory '*' \
    && node --version

USER 1000
