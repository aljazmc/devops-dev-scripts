## Starts the Windows builds on Linux, with Wine and a screen in memory, to see if they work. It is an
## image of its own, as Wine is twice as big as everything else that the games need.
FROM aljazmc/actions-debian:13.8-20261217@sha256:91ad6b7a05bdec457efd910062f76071c778b6ca05c528c89f5e64abe331dc9e AS actions

FROM aljazmc/wine-debian:11.23-20261217@sha256:7baf7aaffec60c9a672c03ed2403b4afabdbefc443a19a607cd29a1a5f1bce0f

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends git libatomic1 python3-pil xauth xvfb \
    && apt-get dist-clean

COPY --from=actions /usr/local/bin/node /usr/local/bin/node
COPY checkout /usr/local/bin/

## no Mono and no Gecko: the games need neither .NET nor a browser, and Wine would ask in a window
## whether to download them, and wait for an answer
ENV WINEDLLOVERRIDES=mscoree,mshtml= \
    WINEDEBUG=-all

RUN git config --system safe.directory '*' \
    && node --version

ENTRYPOINT []

USER 1000
