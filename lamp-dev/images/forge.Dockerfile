## The forge (Forgejo: git hosting, pull requests, the pages of the CI) and its runner, which starts
## the jobs. Both are packages of Alpine, so the image needs nothing but aljazmc/actions-alpine.
FROM aljazmc/actions-alpine:3.25.0-20261214@sha256:c474a08c2092753d964cab1a874c71bc590c089c2dfc9e56f2a2f82a611f70a0

USER root

## ~15.0 takes fixes of 15.0, the release with long-term support, and never 16
RUN apk add --no-cache "forgejo-lts~15.0" "forgejo-runner~13.3" \
    && install -d -o actions -g actions /data /credentials

COPY forge.sh runner.sh /usr/local/bin/

USER actions
WORKDIR /data
