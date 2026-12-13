## The one image for work and for CI: what passes in ./project.sh check passes on the runner, as both
## run in this image. Each image of aljazmc/godot-buildfor… has the export templates of one system.
## This one begins with the one for Linux, which can also run the games, and takes the templates of the
## others. Godot is the same in all three, and has to be: templates fit their own version only.
FROM aljazmc/actions-debian:13.8-20261212@sha256:189699bf0ac042d4cbe827c9dfc80d90bc55bab9af4757d28d9e35db12be9514 AS actions

FROM aljazmc/godot-buildformac:4.8-20261212@sha256:b1d9161d0d8c8b485717458a96cbf62b6bc2319d2e8ccc0c528d9126530302ee AS macos

FROM aljazmc/godot-buildforwindows:4.8-20261212@sha256:bb5727eaa64ec6661bc80be838959a01eebfaf4b41601f27ef1ad3a02238e8e8 AS windows

FROM aljazmc/godot-buildforlinux:4.8-20261212@sha256:dc76da7e13290178873248013c05741d961df149e329b4b4891883c4c5eb7501

USER root

## xvfb is a screen in memory; Mesa, which draws without a graphics card, is there already
RUN apt-get update \
    && apt-get install -y --no-install-recommends git jq libatomic1 python3-pil xauth xorriso xvfb zip \
    && apt-get dist-clean

COPY --from=actions /usr/local/bin/node /usr/local/bin/ruff /usr/local/bin/
COPY --from=windows /usr/local/share/godot/export_templates /usr/local/share/godot/export_templates
COPY --from=macos /usr/local/share/godot/export_templates /usr/local/share/godot/export_templates
COPY --from=macos /usr/local/bin/makedmg.sh /usr/local/bin/
COPY git-credential-forge /usr/local/bin/

## the repository belongs to you and not to the user of the container, which git refuses otherwise
RUN git config --system credential.helper forge \
    && git config --system init.defaultBranch main \
    && git config --system safe.directory '*' \
    && node --version

## Godot keeps the data of the games next to the templates, and your user may have another number
RUN chmod 777 /usr/local/share/godot

ENTRYPOINT []

USER 1000
