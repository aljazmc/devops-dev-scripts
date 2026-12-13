## Starts the Windows builds on Linux, with Wine and a screen in memory, to see if they work. It is an
## image of its own, as Wine is twice as big as everything else that the games need.
FROM aljazmc/actions-debian:13.8-20261212@sha256:189699bf0ac042d4cbe827c9dfc80d90bc55bab9af4757d28d9e35db12be9514 AS actions

FROM aljazmc/wine-debian:11.23-20261212@sha256:0dff21b6d0222b45bb66154106f337bd03aa743da3d6e0d7b17ab84ae18b538e

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends git libatomic1 python3-pil xauth xvfb \
    && apt-get dist-clean

COPY --from=actions /usr/local/bin/node /usr/local/bin/node

## no Mono and no Gecko: the games need neither .NET nor a browser, and Wine would ask in a window
## whether to download them, and wait for an answer
ENV WINEDLLOVERRIDES=mscoree,mshtml= \
    WINEDEBUG=-all

RUN git config --system safe.directory '*' \
    && node --version

ENTRYPOINT []

USER 1000
