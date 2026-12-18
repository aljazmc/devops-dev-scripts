# devops-dev-scripts

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Environments](https://img.shields.io/badge/environments-13-0a7bbb)](#environments)
[![Images: aljazmc](https://img.shields.io/badge/images-hub.docker.com%2Fu%2Faljazmc-2496ed?logo=docker&logoColor=white)](https://hub.docker.com/u/aljazmc)
[![CI: self-hosted](https://img.shields.io/badge/CI-self--hosted%20Forgejo-ff6600?logo=forgejo&logoColor=white)](https://forgejo.org/)
[![Conventional Commits](https://img.shields.io/badge/Conventional%20Commits-1.0.0-fe5196?logo=conventionalcommits&logoColor=white)](CONTRIBUTING.md#commits)

**A whole DevOps setup on your own computer, one command each.** Pick Blender, GIMP,
Inkscape, FluidSynth, LibreOffice, Heaps, Godot, PHP, Django, Drupal, Joomla, Laravel or WordPress.
`./project.sh start` gives you a git server with
pull requests, a CI runner that builds and tests every change, releases, and a website
that is deployed from `main`. Everything runs in Docker, and nothing leaves your computer.

The projects are pictures, scenes, music and documents made by scripts, as in
[blender-scripts](https://github.com/aljazmc/blender-scripts),
[gimp-scripts](https://github.com/aljazmc/gimp-scripts),
[inkscape-scripts](https://github.com/aljazmc/inkscape-scripts),
[fluidsynth-scripts](https://github.com/aljazmc/fluidsynth-scripts) and
[libreoffice-scripts](https://github.com/aljazmc/libreoffice-scripts). You can start from
a small example, or [import](#your-own-repository) one of those. Two environments make
[games](docs/games.md), and build them for Linux, Windows and macOS on your Linux computer.
Six make [websites](docs/websites.md) with a database, and deploy them with migrations,
backups and a way back.

This is an experimental repository, for learning: it is small enough to read in an
evening, and the [documentation](#documentation) explains the decisions and what else you
could have chosen.

## Quick start

```sh
git clone https://github.com/aljazmc/devops-dev-scripts.git
cd devops-dev-scripts/libreoffice-dev       # or any other environment
./project.sh start
./project.sh ci                             # waits for the first run
```

The first start takes some minutes, mostly for downloads, and the next ones seconds. It
prints the addresses and the password. Open the website at
http://libreoffice-dev.localhost:8085: the page you see was built, tested and deployed by
your own runner.

Then make [your first change](docs/first-change.md), from a branch to a release.

## Requirements

- GNU/Linux with Bash, and [Docker](https://docs.docker.com/engine/install/) 25 or newer with its
  plugin `docker compose` 2.24.4 or newer, running
- 4 GB of free memory for one environment
- about 6 GB of disk space for one environment, or 15 GB for the first five; about 12 GB
  for one of those for games, or 15 GB for both, as they have Wine; about 5 GB for one of
  those for websites
- for `heaps-dev`, an x86-64 processor

Git, Python, the linters and the programs themselves are in the images. You don't have to
install any of them, not even git: `./project.sh git` has one.

## Environments

| Environment | Makes | Forge | Website |
| --- | --- | --- | --- |
| [blender-dev](blender-dev/) | 3D scenes, as pictures, videos and glTF | http://blender-dev.localhost:3001 | http://blender-dev.localhost:8081 |
| [gimp-dev](gimp-dev/) | pictures made of pixels | http://gimp-dev.localhost:3002 | http://gimp-dev.localhost:8082 |
| [inkscape-dev](inkscape-dev/) | vector graphics | http://inkscape-dev.localhost:3003 | http://inkscape-dev.localhost:8083 |
| [fluidsynth-dev](fluidsynth-dev/) | music | http://fluidsynth-dev.localhost:3004 | http://fluidsynth-dev.localhost:8084 |
| [libreoffice-dev](libreoffice-dev/) | documents | http://libreoffice-dev.localhost:3005 | http://libreoffice-dev.localhost:8085 |
| [heaps-dev](heaps-dev/) | games in Haxe, for Linux, Windows and macOS | http://heaps-dev.localhost:3006 | http://heaps-dev.localhost:8086 |
| [godot-dev](godot-dev/) | games with an editor, for the same, and for arm64 | http://godot-dev.localhost:3007 | http://godot-dev.localhost:8087 |
| [lamp-dev](lamp-dev/) | websites in plain PHP, with MariaDB | http://lamp-dev.localhost:3008 | http://lamp-dev.localhost:8088 |
| [django-dev](django-dev/) | websites with Django and PostgreSQL | http://django-dev.localhost:3009 | http://django-dev.localhost:8089 |
| [drupal-dev](drupal-dev/) | websites with Drupal 12 and MariaDB | http://drupal-dev.localhost:3010 | http://drupal-dev.localhost:8090 |
| [joomla-dev](joomla-dev/) | websites with Joomla and MariaDB | http://joomla-dev.localhost:3011 | http://joomla-dev.localhost:8091 |
| [laravel-dev](laravel-dev/) | websites with Laravel and MariaDB | http://laravel-dev.localhost:3012 | http://laravel-dev.localhost:8092 |
| [wordpress-dev](wordpress-dev/) | websites with WordPress and MariaDB | http://wordpress-dev.localhost:3013 | http://wordpress-dev.localhost:8093 |

They work the same way and don't depend on each other, so learn one and you know all of
them. They can run at the same time. The `README.md` of each tells what is special about
its software in a CI.

## What you get

| Practice | Here |
| --- | --- |
| Version control and review | a [Forgejo](https://forgejo.org/) server, with pull requests |
| The same environment for everyone | one image, the *toolbox*, for your work and for the CI |
| Continuous integration | every pull request is linted, built and tested, see [`ci.yml`](libreoffice-dev/template/.forgejo/workflows/ci.yml) |
| Tests of the results | the tests open the files and look for empty pages, silence and black pictures; games are started, for Windows in Wine, and websites are used like a visitor does |
| Early feedback | `./project.sh check` runs the same before you push, and git hooks check the commits |
| Fast pipelines | only changed projects are built, formats in parallel, and results are cached |
| Continuous delivery | a tag becomes a release with files, checksums and notes, see [`release.yml`](libreoffice-dev/template/.forgejo/workflows/release.yml) |
| Signed releases | the checksums of a release are signed with a key of your environment, `release.key`, and `release.pub` checks them |
| Continuous deployment | `main` goes to the website without a hand |
| Safe changes of a database | a backup before every deployment, a try on another port, and the old release if it fails, see [websites](docs/websites.md#how-a-deployment-works) |
| Scheduled checks | a full build of everything every Monday, see [`full.yml`](libreoffice-dev/template/.forgejo/workflows/full.yml) |
| Everything as code | the servers, images, pipelines and settings are files in this repository |
| Reproducible builds | images pinned by digest, and no actions: a job pulls nothing but its image |
| Least privilege | jobs without the socket of Docker, with few capabilities and limits for memory and CPUs, see [security](docs/security.md) |

## Commands

Run them in the directory of the environment.

| Command | What it does |
| --- | --- |
| `./project.sh start` | sets up the environment and runs it; also after a change of `.env` |
| `./project.sh stop` | stops it, and keeps everything |
| `./project.sh status`, `logs [service]` | list the containers, show what they say |
| `./project.sh shell` | opens a shell in the toolbox, in your repository |
| `./project.sh run <command>…` | runs one command there, such as `./project.sh run ./project.sh all png` |
| `./project.sh git …` | runs git there, which knows the password of the forge |
| `./project.sh check [format,…]` | checks your change as the CI does, before you push |
| `./project.sh pr` | pushes your branch and opens a pull request |
| `./project.sh ci` | waits for the CI of your commit, and shows the log if it fails |
| `./project.sh import <repository> [name]` | brings your own repository |
| `./project.sh clean` | removes everything, without asking |

The environments for games have one more: `./desktop.sh <command>` runs a command of the
toolbox [with windows on your desktop](docs/games.md#on-your-desktop), such as a game or the
editor of Godot.

Those for websites have [`./site.sh`](docs/websites.md#the-parts), to go back to an older release, to back
up the database, and to run a command on the dev site.

Your repositories are in `workspace/`. Edit them with the editor you like: the files
belong to you, not to root.

> [!CAUTION]
> `./project.sh clean` removes **your repositories** in `workspace/` too, and the forge
> with its pull requests and releases. It doesn't ask first. There is a recipe for a
> [backup](docs/recipes.md#back-up-and-restore).

### Your own repository

```sh
./project.sh import ~/Projects/blender-scripts           # a directory
./project.sh import https://github.com/aljazmc/blender-scripts.git my-scripts
REPO=my-scripts ./project.sh ci
```

`import` clones it into `workspace/`, pushes it to the forge, and opens a pull request
that adds the workflows and the tests. The original stays as it is. `REPO=<name>` tells
every command which repository you mean.

The CI expects what the five repositories above have in common: `./project.sh <project>
<format>` writes to `build/`, and a project is a folder `scripts/<name>/` with a script
named after the part behind the last hyphen. For anything else, change the files in `ci/`.
Games have [another way in](docs/games.md#one-that-you-have-already), and so have
[websites](docs/websites.md#your-own-website).

### Settings

`start` writes them to `.env` once, and you can change them there.

| Setting | Meaning |
| --- | --- |
| `FORGE_PORT`, `SITE_PORT` | the ports; also possible for the first start: `FORGE_PORT=4000 ./project.sh start` |
| `FORGE_USER`, `FORGE_PASSWORD` | the user of the forge; used when it is made, so later changes need the forge too |
| `GIT_NAME`, `GIT_EMAIL` | the author of your commits |
| `RUNNER_CAPACITY` | how many jobs run at once |
| `JOB_MEMORY`, `JOB_CPUS` | what one job may use |
| `DEV_PORT`, `ADMIN_PORT` | websites only: the ports of the dev site and of phpMyAdmin or Adminer |
| `DEV_REPO` | websites only: the repository that the dev site shows |
| `ADMIN_PASSWORD`, `PRODUCTION_PASSWORD`, `DEV_PASSWORD`, `APP_SECRET` | websites only: the passwords of the administrator and the two databases, and the key for sessions; used when the website is made |

## Documentation

| Read | To learn |
| --- | --- |
| [Your first change](docs/first-change.md) | the daily path: branch, check, pull request, merge, release. Start here. |
| [How it works](docs/how-it-works.md) | the parts, the way of a commit through them, and why they are like that |
| [Games](docs/games.md) | how one Linux computer builds for three systems, how the builds are tested, and what can't be |
| [Websites](docs/websites.md) | deployments with a database: migrations, backups, going back, and the six compared |
| [Recipes](docs/recipes.md) | examples to copy: protect `main`, compare versions, add a format, back up |
| [Security](docs/security.md) | what a job can do, what it can't, and how to isolate it further |
| [Alternatives](docs/alternatives.md) | other forges, runners, registries and tools, and when to choose them |
| [Exercises](docs/exercises.md) | things to try and to break, from easy to hard |

## Troubleshooting

| Problem | What to do |
| --- | --- |
| `port is already allocated` | Another program uses the port. Change `FORGE_PORT` or `SITE_PORT` in `.env` and start again. |
| The browser doesn't find `….localhost` | Most browsers send these names to your computer by themselves. If yours doesn't, use `http://localhost:<port>`. |
| `permission denied` with the socket of Docker | Add yourself to the group: `sudo usermod -aG docker "$USER"`, and log in again. |
| A job waits and never starts | `./project.sh logs runner`. The label in `runs-on:` has to be `toolbox` or `ubuntu-latest`. |
| The log of a job says `Killed` | It ran out of memory. Raise `JOB_MEMORY` in `.env`. |
| `range of CPUs is from 0.01 to …` | `JOB_CPUS` is more than your computer has. |
| `No run for …` | `ci.yml` runs for `main` and for pull requests. Open one: `./project.sh pr`. |
| The push is refused by a hook | It ran `ci/lint.sh`, and its messages are above. `git push --no-verify` skips it; the CI doesn't. |
| A release has no `SHA256SUMS.sig` | The forge lost the secret `SIGNING_KEY`. `./project.sh start` gives it back. |
| `There is no desktop` or no window opens | `./desktop.sh` needs `DISPLAY`, so run it in a terminal of your desktop and not over SSH. |
| A game draws slowly | The container has no access to your graphics card, see [on your desktop](docs/games.md#on-your-desktop). |
| The dev site says `The dev site installs its packages` | It is still busy, or it failed: `./project.sh logs dev`. |
| The website stays as it was after a merge | The new release didn't work, and the old one went on. `./project.sh ci` shows why. |
| I forgot the password | It is in `.env`. |
| Something is broken beyond repair | `./project.sh clean` and `./project.sh start` begin from nothing. Mind the caution above. |

## Contributing

Ideas and corrections are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). The software in the images keeps its own license: among others, Forgejo is
under the GPL-3.0-or-later, and the `README.md` of each environment names the one of its
program.
