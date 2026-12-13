## The forge (Forgejo: git hosting, pull requests, the pages of the CI) and its runner, which starts
## the jobs. Both are packages of Alpine, so the image needs nothing but aljazmc/actions-alpine.
FROM aljazmc/actions-alpine:3.25.0-20261212@sha256:14e81f632b5a6d7c4c470753fd5ba60633081ae6cc7e6577c6157a6e23025dbb

USER root

## ~15.0 takes fixes of 15.0, the release with long-term support, and never 16
RUN apk add --no-cache "forgejo-lts~15.0" "forgejo-runner~13.3" \
    && install -d -o actions -g actions /data /credentials

COPY forge.sh runner.sh /usr/local/bin/

USER actions
WORKDIR /data
