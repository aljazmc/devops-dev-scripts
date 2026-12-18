## The one image for work and for CI: what passes in ./project.sh check passes on the runner, as both
## run in this image. The software comes from aljazmc/gimp-debian, and what the actions of a
## workflow need on top, git and Node.js, from Debian and from aljazmc/actions-debian.
FROM aljazmc/actions-debian:13.8-20261217@sha256:91ad6b7a05bdec457efd910062f76071c778b6ca05c528c89f5e64abe331dc9e AS actions

FROM aljazmc/gimp-debian:3.0.4-20261214@sha256:24615a3b08ea0497fb45797f297092aab1423862325e7b03448ffea2b39ccf45

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git jq libatomic1 \
    && apt-get dist-clean

COPY --from=actions /usr/local/bin/node /usr/local/bin/node
COPY checkout git-credential-forge /usr/local/bin/

## the repository belongs to you and not to the user of the container, which git refuses otherwise
RUN git config --system credential.helper forge \
    && git config --system init.defaultBranch main \
    && git config --system safe.directory '*' \
    && node --version

USER 1000
