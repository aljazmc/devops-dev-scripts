## The one image for work and for CI: what passes in ./project.sh check passes on the runner, as both
## run in this image. Each image of aljazmc/heaps-buildfor… builds for one system. This one begins with
## the one for Linux, which can also run the games, and takes from the others what they have on top.
## It is for x86-64 only, as the JIT of HashLink is.
FROM aljazmc/actions-debian:13.8-20261212@sha256:189699bf0ac042d4cbe827c9dfc80d90bc55bab9af4757d28d9e35db12be9514 AS actions

FROM aljazmc/heaps-buildformac:2.1.0-20261212@sha256:6afbce95dd0c46844e10adab318a0e6493130a3ae72a68ee950411af1354e520 AS macos

FROM aljazmc/heaps-buildforwindows:2.1.0-20261212@sha256:176c5c890a070ee0b484c0cbce0b7bd2a9c87491b657b2a7df42367d6318ef86 AS windows

FROM aljazmc/heaps-buildforlinux:2.1.0-20261212@sha256:c847172fca6c4211be4b45fcc980172dad85af6bec620f06bd0d48bec4ee039b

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
COPY git-credential-forge /usr/local/bin/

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
