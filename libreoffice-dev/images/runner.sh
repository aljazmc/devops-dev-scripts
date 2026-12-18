#!/bin/bash

set -euo pipefail

## Starts the runner: it asks the forge for jobs, and starts each in a container of its own.

## written by forge.sh
uuid=$(sed -n 's/^uuid=//p' /credentials/runner)
token=$(sed -n 's/^token=//p' /credentials/runner)

umask 077

## /ci: the volume where ci/store.sh keeps caches and the files that jobs hand on.
## --user=root: the checkout belongs to root, so the steps have to run as root too. It is root of the
## container only: without capabilities that matter, without the socket of Docker, and within limits.
cat << YAML > /data/config.yml
log:
  level: info
runner:
  capacity: $RUNNER_CAPACITY
  timeout: 1h
  shutdown_timeout: 30s
  labels:
    - toolbox:docker://$TOOLBOX_IMAGE
    - ubuntu-latest:docker://$ACTIONS_IMAGE
container:
  network: $NETWORK
  privileged: false
  docker_host: "-"
  force_pull: false
  options: --user=root --security-opt=no-new-privileges --cap-drop=ALL --cap-add=CHOWN --cap-add=DAC_OVERRIDE --cap-add=FOWNER --cap-add=SETUID --cap-add=SETGID --memory=$JOB_MEMORY --cpus=$JOB_CPUS --pids-limit=2048 --volume=$CI_VOLUME:/ci
  valid_volumes:
    - $SITE_VOLUME
    - $CI_VOLUME
## no cache server: the jobs keep their caches in /ci, with ci/store.sh
cache:
  enabled: false
server:
  connections:
    forge:
      url: $FORGE_URL
      uuid: $uuid
      token: $token
YAML

exec forgejo-runner --config /data/config.yml daemon
