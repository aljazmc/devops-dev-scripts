## The one image for work and for CI: what passes in ./project.sh check passes on the runner, as both
## run in this image. The software comes from aljazmc/libreoffice-debian, and what the actions of a
## workflow need on top, git and Node.js, from Debian and from aljazmc/actions-debian.
FROM aljazmc/actions-debian:13.8-20261214@sha256:99b5c63a4f51478e218d082e4134c1d31f18a51fbdd9ecb9cfda110128970235 AS actions

FROM aljazmc/libreoffice-debian:26.8.3.1-20261214@sha256:ece6e826941df742691eae5b3e3793d17d382f9eab8b710b751433ce000edabb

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
