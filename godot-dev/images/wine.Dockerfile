## Starts the Windows builds on Linux, with Wine and a screen in memory, to see if they work. It is an
## image of its own, as Wine is twice as big as everything else that the games need.
FROM aljazmc/actions-debian:13.8-20261214@sha256:99b5c63a4f51478e218d082e4134c1d31f18a51fbdd9ecb9cfda110128970235 AS actions

FROM aljazmc/wine-debian:11.23-20261214@sha256:ba244138aa5456a7630dccf8f8204615a65d4945e39262efc8bb5ac6f8000dd5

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
