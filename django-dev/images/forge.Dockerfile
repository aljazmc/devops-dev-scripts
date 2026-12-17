## The forge (Forgejo: git hosting, pull requests, the pages of the CI) and its runner, which starts
## the jobs. Both are packages of Alpine, so the image needs nothing but aljazmc/actions-alpine.
FROM aljazmc/actions-alpine:3.25.1-20261217@sha256:4c2b16b0b7086c67287b3e63e419a82df2e78d5215a33fefe0b3a14a7aab2487

USER root

## ~15.0 takes fixes of 15.0, the release with long-term support, and never 16
RUN apk add --no-cache "forgejo-lts~15.0" "forgejo-runner~13.3" \
    && install -d -o actions -g actions /data /credentials

COPY forge.sh runner.sh /usr/local/bin/

USER actions
WORKDIR /data
