# Security

A CI runner executes the code of whoever can push to it. On your own computer, with your
own code, that's you. Still, this is the part of DevOps where a small decision matters
most, so here is what this repository does, and what it doesn't.

> [!WARNING]
> The environments are for your own computer and for code you trust. Don't open the ports
> to the internet, and don't let strangers push or open pull requests.

## What is protected

| Risk | What's done |
| --- | --- |
| Others reach the forge, the website, the dev site or the database | the ports are open to `127.0.0.1` only, and the database has none |
| A job reads the database of a website, or its password | jobs are in another network, and the passwords are in no repository, secret or volume they get |
| Someone registers on the forge | registration is off |
| The password is guessed | it is random, in `.env`, which only you can read |
| A job controls Docker, and with it your computer | jobs don't get the socket of Docker |
| A workflow mounts `/` or the credentials of the runner | `valid_volumes` allows the volume of the website and `/ci` only; the runner ignores all others, and `--privileged` too |
| A job uses up the computer | limits for memory, CPUs and processes |
| A job gains more rights | `no-new-privileges`, and all capabilities dropped but five that package managers and git need |
| An image or an action is replaced by another | images are pinned by digest, and no action is downloaded: the forge serves none but its own |
| A release is replaced on its way | its checksums are signed with `release.key`, see [check a release](recipes.md#check-a-release) |

Don't believe it, try it. Push this to a branch as `.forgejo/workflows/probe.yml`, and read
the log on the forge:

```yaml
name: probe

on: [push]

jobs:
  probe:
    runs-on: toolbox
    container:
      image: libreoffice-dev/toolbox
      volumes: ["/etc:/host-etc"]
      options: --privileged --volume /:/host
    steps:
      - run: ls -d /host /host-etc /var/run/docker.sock || true
      - run: grep -E 'CapEff|NoNewPrivs' /proc/self/status
      - run: cat /sys/fs/cgroup/memory.max /sys/fs/cgroup/cpu.max
```

It says `[/etc] is not a valid volume, will be ignored`, finds none of the three, and has
the capabilities `cb`, which is not many. A privileged container would have `1ffffffffff`.

## What is not protected

- **The runner has the socket of Docker.** Whoever takes over the container `runner` is
  root on your computer. The jobs are kept away from it, but by the runner, not by a wall.
- **Root in a job is root of the kernel**, with few rights. A bug in the kernel is a way out.
- **Every workflow can deploy.** The rule "only from `main`" is in `ci.yml`, and a branch
  may change that file. Review changes of workflows like changes of passwords.
- **What is deployed can read the database.** A job can't, but the code it hands over runs in
  the container `site`, with its password. So whoever can deploy can read the data.
- **The dev site and the website share one database server**, with separate users. The dev site shows
  errors with all details, and its secret isn't secret. It is for you only.
- **Jobs reach the internet and the forge.** They need only the forge, but packages of
  Composer, npm and pip come from the internet, as do the images.
- **Every workflow can sign.** The secret `SIGNING_KEY` reaches a workflow of any branch
  that asks for it. A signature says that a release came from your forge, not that it was
  reviewed.
- **Jobs share `/ci`.** A job of one branch can put files into the cache of another.
- **`./desktop.sh` shares your screen**, in the environments for games. A program in that
  container can read your keys and see your windows, as with X11 outside of one. It is for
  your own game and editor. Jobs never get the screen; they draw on one in memory.
- **The connection is not encrypted.** For one computer that's fine. For more, put a proxy
  with TLS in front.

## More isolation: Docker in Docker

The jobs can have a Docker of their own, in a container. Then the runner doesn't need the
socket of yours, and a job sees neither your images nor your containers.

[`examples/docker-in-docker.yml`](examples/docker-in-docker.yml) adds it to any
environment, with `dockerd` of `aljazmc/actions-debian`:

```sh
cd libreoffice-dev
echo 'COMPOSE_FILE=docker-compose.yml:../docs/examples/docker-in-docker.yml' >> .env
./project.sh start
## the inner Docker knows none of your images, so hand it the toolbox, now and after changes of it
docker save libreoffice-dev/toolbox |
    docker compose exec -T docker docker --host unix:///run/inner/docker.sock load
```

In the environments for games and websites, write
`COMPOSE_FILE=docker-compose.yml:docker-compose.override.yml:../docs/examples/docker-in-docker.yml`
instead, as Docker Compose reads the override by itself only if you name no files. For games,
hand over the image `wine` too.

It isn't simply better:

| | Socket of your Docker (default) | Docker in Docker |
| --- | --- | --- |
| Who is powerful | the container `runner`, through the socket | the container `docker`, which is privileged |
| A job that breaks out | is in your system | is root in a privileged container, so one more step away |
| Images | shared, no extra space | stored twice, 2 GB and more |
| Start of a job | as fast | as fast, once the image is loaded |
| Your `docker ps` | shows the jobs | doesn't |

To go back, remove the line from `.env`, run `./project.sh start`, and remove what is left
with `docker volume rm libreoffice-dev_docker libreoffice-dev_socket`.

## Further steps

From less to more work. None of them is set up here:

- **[Rootless Docker](https://docs.docker.com/engine/security/rootless/)**: the whole
  daemon runs as your user, so its socket is worth no more than you are. The best next step
  on a computer that isn't only for experiments. `project.sh` looks for the socket at
  `/var/run/docker.sock`, so you would change that, and the mount in `docker-compose.yml`.
- **[User namespaces](https://docs.docker.com/engine/security/userns-remap/)**: root in a
  container is nobody outside.
- **A computer or a virtual machine for the runner only.** The usual way in companies.
  Forgejo can be elsewhere, as the runner calls it.
- **A fresh virtual machine for each job.** What GitHub does for its own runners. The
  runner command for that is `forgejo-runner one-job`.

For a public project, take one of the last two. GitHub says the same of its self-hosted
runners: [don't use them with public
repositories](https://docs.github.com/en/actions/reference/security/secure-use#hardening-for-self-hosted-runners),
as every fork could run code on your computer.
