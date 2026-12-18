## The one image for work and for CI: what passes in ./project.sh check passes on the runner, as both
## run in this image. Each image of aljazmc/godot-buildfor… has the export templates of one system.
## This one begins with the one for Linux, which can also run the games, and takes the templates of the
## others. Godot is the same in all three, and has to be: templates fit their own version only.
FROM aljazmc/actions-debian:13.8-20261217@sha256:91ad6b7a05bdec457efd910062f76071c778b6ca05c528c89f5e64abe331dc9e AS actions

FROM aljazmc/godot-buildformac:4.8-20261214@sha256:29c240b1862b99b562beaa600b4389545aba81f91f9dd3ebfad363f0afbdd0d2 AS macos

FROM aljazmc/godot-buildforwindows:4.8-20261214@sha256:28c358982b83294c266f03a9be3ed5d27bb30edd9aa2139a759ea1bb41f0e516 AS windows

FROM aljazmc/godot-buildforlinux:4.8-20261217@sha256:72a6665a3e5b266660d1a6f7c72f0c39b72dfa5d7707e800b2a7318f2bcf1c44

USER root

## xvfb is a screen in memory; Mesa, which draws without a graphics card, is there already
RUN apt-get update \
    && apt-get install -y --no-install-recommends git jq libatomic1 python3-pil xauth xorriso xvfb zip \
    && apt-get dist-clean

COPY --from=actions /usr/local/bin/node /usr/local/bin/ruff /usr/local/bin/
COPY --from=windows /usr/local/share/godot/export_templates /usr/local/share/godot/export_templates
COPY --from=macos /usr/local/share/godot/export_templates /usr/local/share/godot/export_templates
COPY --from=macos /usr/local/bin/makedmg.sh /usr/local/bin/
COPY checkout git-credential-forge /usr/local/bin/

## the repository belongs to you and not to the user of the container, which git refuses otherwise
RUN git config --system credential.helper forge \
    && git config --system init.defaultBranch main \
    && git config --system safe.directory '*' \
    && node --version

## Godot keeps the data of the games next to the templates, and your user may have another number
RUN chmod 777 /usr/local/share/godot

ENTRYPOINT []

USER 1000
