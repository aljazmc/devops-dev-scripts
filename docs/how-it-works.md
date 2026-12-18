# How it works

## The parts

```mermaid
flowchart LR
    you([You]) -- edit --> workspace[(workspace/)]
    workspace --- toolbox
    toolbox -- git push --> forge
    you -- browser --> forge
    runner -- asks for jobs --> forge
    runner -- starts --> jobs[a container for each job]
    jobs -- results, artifacts --> forge
    jobs -- deploy --> site
    you -- browser --> site
```

| Container | Image | Job |
| --- | --- | --- |
| `forge` | `aljazmc/actions-alpine` with Forgejo | git, pull requests, releases, the pages of the CI |
| `runner` | the same | takes jobs from the forge and starts a container for each |
| `site` | `aljazmc/actions-alpine` | serves the website |
| `toolbox` | `aljazmc/<software>-debian` with git and Node.js | runs your commands, for as long as they take |
| `wine`, for games only | `aljazmc/wine-debian` with git and Node.js | starts the Windows builds in `./project.sh check` |
| `dev`, `admin`, `database`, for [websites](websites.md#the-parts) only | the toolbox | the dev site, a look into the database, and the database |
| jobs | the toolbox, the image of `wine`, or `aljazmc/actions-debian` | run the steps of a workflow |

[`docker-compose.yml`](../libreoffice-dev/docker-compose.yml) describes all of them, and
[`project.sh`](../libreoffice-dev/project.sh) saves you from typing the long commands.

### Only images of one profile

Every container starts from an image of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc). Two small Dockerfiles add
what is missing:

- [`forge.Dockerfile`](../libreoffice-dev/images/forge.Dockerfile) installs Forgejo and its
  runner, which are packages of Alpine, signed by Alpine.
- [`toolbox.Dockerfile`](../libreoffice-dev/images/toolbox.Dockerfile) installs git and
  curl from Debian, Node.js from `aljazmc/actions-debian`, and
  [`checkout`](../libreoffice-dev/images/checkout), which fetches the commit of a job with
  git. Node.js is there for the actions of others, if you want some; the workflows here use
  none, so a job pulls its image and nothing else.

The toolboxes for websites start from `aljazmc/actions-alpine`, or for Django
`aljazmc/actions-debian`, and the rest is packages.

The environments for games add a third, and their toolboxes are made of
[three images](games.md#how-one-linux-computer-builds-for-all), one for each system.

Few sources are easier to trust and to update than many. The price: these are packages of
a distribution, so a new version of Forgejo comes when Alpine has it.

## The way of a commit

1. **`git commit`** runs the hook [`commit-msg`](../libreoffice-dev/template/.githooks/commit-msg),
   which checks the message.
2. **`git push`** runs the hook [`pre-push`](../libreoffice-dev/template/.githooks/pre-push),
   which runs the linters. Both live in the repository; `git config core.hooksPath` points
   there, as git doesn't clone hooks for good reasons: they are programs of other people.
3. **The forge** stores the commit, reads `.forgejo/workflows/` in it, and makes jobs of
   the workflows whose `on:` fits.
4. **The runner** asks the forge for jobs every two seconds. It calls the forge and never
   the other way round, so a runner works behind a firewall, on a laptop, anywhere.
5. **The runner starts a container** with the image of the label in `runs-on:`, runs the
   steps, sends the log, and removes the container. Every job begins with an empty
   directory. That is why each starts with `checkout`.
6. **`lint`** comes first: it takes seconds, and nobody has to wait for a build of code
   with a typing error.
7. **`build`** is a *matrix*: one job for each format, side by side.
8. **[`ci/store.sh`](../libreoffice-dev/template/ci/store.sh)** carries the files from `build` to `deploy`,
   in the volume `/ci`, as the jobs share nothing else.
9. **`deploy`** runs for `main` only, and writes to the volume of the website. A website with
   a database [takes more care](websites.md#how-a-deployment-works).

## Decisions, and why

### One image for work and for CI

"It works on my machine" means that the machines differ. Here they don't: `./project.sh
check` and the job run the same scripts in the same image.

The environments for games have two images: Wine is twice as big as all the rest, and only
one check needs it. The rule holds all the same, as `check` uses both as well. Docker
Compose finds the second one in `docker-compose.override.yml`, which it reads by itself.

### Scripts in `ci/`, not in the YAML

The workflows call `ci/lint.sh` and `ci/build.sh` instead of listing commands. So the same
thing runs on your side, ShellCheck can read it, and moving to another CI means writing a
few lines of YAML again and nothing else.

### Only what changed

A repository like libreoffice-scripts has hundreds of documents, and building all of them
takes hours. [`ci/changed.sh`](../libreoffice-dev/template/ci/changed.sh) asks git which
project folders changed, and the rest is not built:

| Changed | Built |
| --- | --- |
| the folders of up to 5 projects | these projects |
| more projects | the first 5 (`CI_LIMIT`), and the log says so |
| only shared files, such as an exporter, or a README | the first project, as a sample |

This is a compromise. An exporter that breaks the twentieth project only gets noticed by
the workflow [`full`](../libreoffice-dev/template/.forgejo/workflows/full.yml) on Monday.
Fast feedback that finds nearly everything, with a slow check behind it, beats a perfect
check that everyone waits for.

### The cache, and why it takes no older key

The cache is a directory in the volume `/ci`, which every job has; `ci/store.sh restore`
and `save` copy `build/` from and to it. `project.sh` skips files that exist already. So
if the cache brings back `build/`, the job
is done in a moment. The key contains a hash of all scripts: any change makes a new key,
and everything is built again.

Examples on the internet often add `restore-keys:` to the action for caches, which takes
an older cache if there is no exact one. For downloads that's right. Here it would be a bug: the old picture would be
skipped as "already exists", tested, and deployed as new.

### Tests open the files

Blender renders a scene without a light happily, and exits with 0: the picture is black.
LibreOffice and Inkscape exit with 0 even if an export fails. So
[`tests/test_exports.py`](../libreoffice-dev/template/tests/test_exports.py) looks at the
result: does the PDF have the pages its name promises, and its fonts? Is there more than
one colour? Is there sound? Of [games](games.md#how-the-builds-are-tested), it starts them.

### One address, inside and outside

Forgejo hands out its own address, `ROOT_URL`, to browsers and to jobs: links in mails,
in the API and in the variables of a job point there. With `localhost` that fails, as
`localhost` in a job is the job. So the forge is `libreoffice-dev.localhost`:

- your browser sends every name that ends in `.localhost` to your own computer;
- in the network of Docker, the name is an alias of the container `forge`;
- the port is the same on both sides.

It has a nice side effect: browsers keep cookies by host name and ignore the port. With
`localhost` for all, a login to one forge would end the one to the other.

One exception: git and curl never ask the DNS for `.localhost`, they go straight to
themselves. In the toolbox, git therefore rewrites the address to `http://forge:…`, with
`insteadOf`.

### The numbers of the tasks

The runner names the container of a job `FORGEJO-ACTIONS-TASK-<number>_…`, and removes an
older one of the same name first. Every forge counts from 1. So with two environments on
one Docker, task 1 of the one killed task 1 of the other. Now every forge starts to count
from its port times a million; see `number_tasks` in
[`forge.sh`](../libreoffice-dev/images/forge.sh). It writes to the database of Forgejo
once, when it is new, as there is no setting for it.

### Files belong to you

The toolbox runs with your user id, so what it writes to `workspace/` is yours. Jobs run
as root of their container, as images for CI expect it, but they have no access to your
files: they get a checkout of their own.

## Where things are

| What | Where |
| --- | --- |
| your repositories | `workspace/` |
| settings and the password | `.env`, readable by you only |
| the data of the forge: repositories, pull requests, releases, secrets, logs | volume `<environment>_forge` |
| the caches of the CI, and the files that jobs hand on | volume `<environment>_ci` |
| the key that signs releases, and the one that checks them | `release.key`, readable by you only, and `release.pub` |
| the state of the runner | volume `<environment>_runner` |
| the registration of the runner | volume `<environment>_credentials` |
| the website | volume `<environment>_site` |
| of a website with a database: releases, backups, uploads | volume `<environment>_data` |
| its database | volume `<environment>_database` |
