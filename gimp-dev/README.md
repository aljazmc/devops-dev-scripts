# gimp-dev

Images created by Python scripts in GIMP, layer by layer, with a dedicated forge, CI and website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Forge | http://gimp-dev.localhost:3002 |
| CI runs | http://gimp-dev.localhost:3002/dev/gimp-scripts/actions |
| Website, deployed from `main` | http://gimp-dev.localhost:8082 |

The user is `dev`. `start` prints the password, which is also stored in `.env`.

All commands are listed in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) walks through them step by step.

## The project

`start` creates the repository `workspace/gimp-scripts` from [`template/`](template), following
the structure of [gimp-scripts](https://github.com/aljazmc/gimp-scripts):

| | |
| --- | --- |
| [`scripts/poster-welcome/`](template/scripts/poster-welcome) | the example: a sunset in four layers |
| `scripts/export<format>.py` | one exporter for each format |
| `project.sh` | `./project.sh {all\|<project>} {all\|<format>}` builds files into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

The formats are `jpg`, `png`, `webp`, and `xcf` for the picture with its layers.

```sh
./project.sh run ./project.sh all png                # build without the CI
./project.sh shell                                    # or open a shell in the toolbox
```

A second project starts as a copy of the first. The script is named after the last part of the folder name:

```sh
./project.sh shell
cp -r scripts/poster-welcome scripts/poster-night
mv scripts/poster-night/welcome.py scripts/poster-night/night.py
./project.sh poster-night png
```

To work on the original repository instead, import it. It becomes a separate repository
here, and the original is left unchanged:

```sh
./project.sh import https://github.com/aljazmc/gimp-scripts.git real
REPO=real ./project.sh ci
```

## GIMP in a CI

**Without a window.** The exporters run `gimp-console` with `-i` (no interface), `-d` and
`-f` (no brushes and no fonts, which saves seconds at every start) and `--quit`. The script
is read from standard input: `--batch-interpreter=python-fu-eval -b -`. If your image
contains text, remove `-f` in `project.sh`.

**The scripts run inside GIMP**, not in plain Python: `from gi.repository import Gimp` works
only there. For this reason the tests do not import the projects, but inspect the files with
Pillow.

**Most of the time is spent starting up.** GIMP needs several seconds before it does
anything, for each export. There are two remedies: more jobs in parallel, which the matrix
provides, or one script that exports several formats.

**GIMP 2 and GIMP 3 differ fundamentally.** Scripts for GIMP 2, and most examples on the
internet, do not run here: the procedures have different names and parameters.
[docs/gimp3-python.md](https://github.com/aljazmc/gimp-scripts/blob/main/docs/gimp3-python.md)
in gimp-scripts explains the new ones.

**What the CI builds:** all three formats for every change, as they take only seconds.

### Alternatives

- **[`aljazmc/gimp-alpine`](https://hub.docker.com/r/aljazmc/gimp-alpine)** provides GIMP
  3.2, so a [comparison](../docs/recipes.md#compare-two-versions-of-the-software) shows in
  advance what the next Debian release will break.
- **[ImageMagick](https://imagemagick.org/)** to convert, scale and combine images: it
  starts instantly, and a single command is sufficient.
- **[Pillow](https://python-pillow.github.io/)** for simple drawing without GIMP.
- **[G'MIC](https://gmic.eu/)** for filters on the command line.

## Images

| Image | Contents |
| --- | --- |
| `gimp-dev/toolbox` | [`aljazmc/gimp-debian`](https://hub.docker.com/r/aljazmc/gimp-debian) 3.0.4, git, curl and jq from Debian, and Node.js from [`aljazmc/actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian) |
| `gimp-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox contains GIMP with its Python bindings, Python 3 with Pillow and pytest,
ShellCheck and Ruff. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: your
shell and the CI receive it at the same time.

## License

The files in this directory are released under the [MIT License](../LICENSE). GIMP is
licensed under the [GPL-3.0-or-later](https://www.gimp.org/about/COPYING).
