## The one image for work and for CI: what passes in ./project.sh check passes on the runner, as both
## run in this image. Each image of aljazmc/heaps-buildfor… builds for one system. This one begins with
## the one for Linux, which can also run the games, and takes from the others what they have on top.
## It is for x86-64 only, as the JIT of HashLink is.
FROM aljazmc/actions-debian:13.8-20261217@sha256:91ad6b7a05bdec457efd910062f76071c778b6ca05c528c89f5e64abe331dc9e AS actions

FROM aljazmc/heaps-buildformac:2.1.0-20261214@sha256:01ee1737a04b7648efa528a766ea2c645351c269444e311c0c6f5997635848a9 AS macos

FROM aljazmc/heaps-buildforwindows:2.1.0-20261214@sha256:84371c07e4c6811a91c530ca3c80d12328944641d396696c5ff1be77c70599fa AS windows

FROM aljazmc/heaps-buildforlinux:2.1.0-20261214@sha256:10955b2c22727fe47c10b32f227e2fec95f7d0a3215cb84e778351320bbae3dd

USER root

## xvfb is a screen in memory, and libgl1-mesa-dri draws without a graphics card
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl jq libatomic1 libegl1 libgl1-mesa-dri \
        python3-pil xauth xorriso xvfb zip \
    && apt-get dist-clean

COPY --from=actions /usr/local/bin/node /usr/local/bin/ruff /usr/local/bin/
COPY --from=windows /usr/local/hashlink-win64 /usr/local/hashlink-win64
COPY --from=windows /usr/local/bin/bundle.sh /usr/local/bin/bundle-windows.sh
COPY --from=macos /usr/local/hashlink-macos /usr/local/hashlink-macos
COPY --from=macos /usr/src/hashlink /usr/src/hashlink-macos
COPY --from=macos /usr/local/bin/bundle.sh /usr/local/bin/bundle-macos.sh
COPY --from=macos /usr/local/bin/makedmg.sh /usr/local/bin/
COPY checkout git-credential-forge /usr/local/bin/

ENV HASHLINK_WIN64=/usr/local/hashlink-win64 \
    HASHLINK_MACOS=/usr/local/hashlink-macos \
    HAXELIB_PATH=/usr/local/haxelib \
    HAXELIB_PATH_MACOS=/usr/local/haxelib-macos

## The libraries of Haxe, which the images download at their first start. They are here twice, as
## Linux and Windows have HashLink 1.16 and macOS a build of HashLink 2, and a game has to be compiled
## with the hlsdl of the HashLink that runs it.
RUN for version in "" -macos; do \
        export HAXELIB_PATH=/usr/local/haxelib$version \
        && mkdir "$HAXELIB_PATH" \
        && haxelib --quiet install format 3.8.0 \
        && haxelib --quiet install heaps "$HEAPS_VERSION" \
        && haxelib --quiet install utest 1.13.2 \
        && haxelib dev hashlink "/usr/src/hashlink$version/other/haxelib" \
        && haxelib dev hlopenal "/usr/src/hashlink$version/libs/openal" \
        && haxelib dev hlsdl "/usr/src/hashlink$version/libs/sdl" \
        || exit 1; \
    done

## the repository belongs to you and not to the user of the container, which git refuses otherwise
RUN git config --system credential.helper forge \
    && git config --system init.defaultBranch main \
    && git config --system safe.directory '*' \
    && node --version

## the entrypoint of the image would install the libraries and take over the directory
ENTRYPOINT []

USER 1000
