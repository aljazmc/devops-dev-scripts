# gimp-dev

Pictures made by Python scripts in GIMP, layer by layer, with a forge, a CI and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Forge | http://gimp-dev.localhost:3002 |
| Runs of the CI | http://gimp-dev.localhost:3002/dev/gimp-scripts/actions |
| Website, deployed from `main` | http://gimp-dev.localhost:8082 |

The user is `dev`. `start` prints the password, and it is in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.

## The project

`start` makes the repository `workspace/gimp-scripts` of [`template/`](template), in the
style of [gimp-scripts](https://github.com/aljazmc/gimp-scripts):

| | |
| --- | --- |
| [`scripts/poster-welcome/`](template/scripts/poster-welcome) | the example: a sunset in four layers |
| `scripts/export<format>.py` | one exporter for each format |
| `project.sh` | `./project.sh {all\|<project>} {all\|<format>}` builds files into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

The formats are `jpg`, `png`, `webp`, and `xcf` for the picture with its layers.

```sh
./project.sh run ./project.sh all png                # build, without the CI
./project.sh shell                                    # or look around in the toolbox
```

A second project is a copy of the first. The script has the name of the folder's last part:

```sh
./project.sh shell
cp -r scripts/poster-welcome scripts/poster-night
mv scripts/poster-night/welcome.py scripts/poster-night/night.py
./project.sh poster-night png
```

To work on the real one instead, import it. It becomes a repository of its own here, and
the original stays as it is:

```sh
./project.sh import https://github.com/aljazmc/gimp-scripts.git real
REPO=real ./project.sh ci
```

## GIMP in a CI

**Without a window.** `gimp-console` with `-i` (no interface), `-d` and `-f` (no brushes
and no fonts, which saves seconds at every start) and `--quit`. The script comes in on
standard input: `--batch-interpreter=python-fu-eval -b -`. If you write text into your
picture, remove `-f` in `project.sh`.

**The scripts run in GIMP**, not in Python: `from gi.repository import Gimp` only works
there. That's why the tests don't import the projects, but look at the files with Pillow.

**Most of the time is the start.** GIMP needs several seconds before it does anything, for
each export. Two ways out: more jobs at once, which the matrix does, or one script that
exports several formats.

**GIMP 2 and GIMP 3 are different worlds.** Scripts for GIMP 2, and most examples on the
internet, don't run here: the procedures have other names and parameters.
[docs/gimp3-python.md](https://github.com/aljazmc/gimp-scripts/blob/main/docs/gimp3-python.md)
in gimp-scripts explains the new ones.

**What the CI builds:** all three formats for every change, as they take seconds.

### Alternatives

- **[`aljazmc/gimp-alpine`](https://hub.docker.com/r/aljazmc/gimp-alpine)** has GIMP 3.2,
  so a [comparison](../docs/recipes.md#compare-two-versions-of-the-software) tells you
  today what breaks with the next Debian.
- **[ImageMagick](https://imagemagick.org/)** to convert, scale and join pictures: it
  starts at once, and one line is enough.
- **[Pillow](https://python-pillow.github.io/)** for simple drawing without GIMP.
- **[G'MIC](https://gmic.eu/)** for filters on the command line.

## Images

| Image | Made of |
| --- | --- |
| `gimp-dev/toolbox` | [`aljazmc/gimp-debian`](https://hub.docker.com/r/aljazmc/gimp-debian) 3.0.4, git, curl and jq from Debian, and Node.js from [`aljazmc/actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian) |
| `gimp-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

In the toolbox are GIMP with its Python bindings, Python 3 with Pillow and pytest, ShellCheck and Ruff. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: you
and the CI get it at the same moment.

## License

The files here are under the [MIT license](../LICENSE). GIMP is under the
[GPL-3.0-or-later](https://www.gimp.org/about/COPYING).
