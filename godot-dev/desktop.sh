#!/bin/bash

set -euo pipefail

## Runs a command of the toolbox with windows on your desktop, your graphics card and sound:
## ./desktop.sh <command>...
## The container gets your screen for that, so it can see other windows and your keys, as every program
## with X11 can. The jobs of the CI never do.

cd "$(dirname "$0")"

ENVIRONMENT=godot-dev
REPO=${REPO:-godot-games}

[[ $# -gt 0 ]] || { echo "You should use: $0 <command>..., such as: $0 ./project.sh stars play" >&2; exit 1; }
[[ -n ${DISPLAY:-} ]] || { echo "There is no desktop: DISPLAY is empty." >&2; exit 1; }
if [[ ! -d workspace/$REPO ]] || ! docker image inspect "$ENVIRONMENT/toolbox" > /dev/null 2>&1; then
    echo "There is no workspace/$REPO or no toolbox: run ./project.sh start first." >&2
    exit 1
fi

options=(
    --rm --init
    --user "$(id -u):$(id -g)"
    --security-opt no-new-privileges --cap-drop ALL
    --env HOME=/home/dev --tmpfs "/home/dev:mode=1777,exec"
    --volume "$PWD/workspace:/workspace" --workdir "/workspace/$REPO"
    --env DISPLAY --volume /tmp/.X11-unix:/tmp/.X11-unix
)
[[ ! -t 0 || ! -t 1 ]] || options+=(--interactive --tty)

## the password of the screen
authority=${XAUTHORITY:-$HOME/.Xauthority}
[[ ! -f $authority ]] || options+=(--volume "$authority:/run/desktop/xauthority:ro")

## the graphics card; without it, Mesa draws with the processor
for device in /dev/dri/*; do
    [[ -c $device ]] || continue
    options+=(--device "$device" --group-add "$(stat --format %g "$device")")
done

## sound, through PulseAudio or PipeWire
pulse=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/pulse/native
[[ ! -S $pulse ]] || options+=(--volume "$pulse:/run/desktop/pulse" --env PULSE_SERVER=unix:/run/desktop/pulse)

## The password is stored under the name of your computer, and the container has another one: ffff
## makes it valid for every name.
# shellcheck disable=SC2016 # the variables are those of the container
exec docker run "${options[@]}" "$ENVIRONMENT/toolbox" bash -c '
    if [[ -f /run/desktop/xauthority ]]; then
        touch "$HOME/.Xauthority"
        xauth -i -f /run/desktop/xauthority nlist 2> /dev/null | sed "s/^..../ffff/" | xauth nmerge -
    fi
    exec "$@"' bash "$@"
