# inkscape-dev

Vector graphics made by Python scripts and exported by Inkscape, with a forge, a CI and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Forge | http://inkscape-dev.localhost:3003 |
| Runs of the CI | http://inkscape-dev.localhost:3003/dev/inkscape-scripts/actions |
| Website, deployed from `main` | http://inkscape-dev.localhost:8083 |

The user is `dev`. `start` prints the password, and it is in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.

## The project

`start` makes the repository `workspace/inkscape-scripts` of [`template/`](template), in the
style of [inkscape-scripts](https://github.com/aljazmc/inkscape-scripts):

| | |
| --- | --- |
| [`scripts/badge-welcome/`](template/scripts/badge-welcome) | the example: a badge with a tick |
| `scripts/export<format>.py` | one exporter for each format |
| `project.sh` | `./project.sh {all\|<project>} {all\|<format>}` builds files into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

The formats are `pdf`, `png`, `webp`, and `svg` for the drawing itself.

```sh
./project.sh run ./project.sh all png                # build, without the CI
./project.sh shell                                    # or look around in the toolbox
```

A second project is a copy of the first. The script has the name of the folder's last part:

```sh
./project.sh shell
cp -r scripts/badge-welcome scripts/badge-star
mv scripts/badge-star/welcome.py scripts/badge-star/star.py
./project.sh badge-star png
```

To work on the real one instead, import it. It becomes a repository of its own here, and
the original stays as it is:

```sh
./project.sh import https://github.com/aljazmc/inkscape-scripts.git real
REPO=real ./project.sh ci
```

## Inkscape in a CI

**Inkscape exits with 0 even if an export fails.** The exporters therefore delete the old
file first, and check that there is a new one. The tests then open it.

**Text is the trap.** An SVG names a font but doesn't contain it. If the toolbox doesn't
have the font, Inkscape takes another one and says nothing. Either install the font in
`images/toolbox.Dockerfile`, or turn text to paths. The exporter for PDF does that with
`text_to_path=True`, so the PDF looks the same everywhere, but nobody can search it.

**SVG is text**, so the review of a pull request shows what changed. Keep the script that
draws, not only the drawing: a moved point is one line there.

**It is fast**: all exports of the badge take two seconds. The jobs spend more time on
their start than on the work, so a matrix isn't a gain here. It is one for the overview:
you see at once which format is broken.

**What the CI builds:** all three formats for every change.

### Alternatives

- **[`aljazmc/inkscape-alpine`](https://hub.docker.com/r/aljazmc/inkscape-alpine)** for a
  [comparison](../docs/recipes.md#compare-two-versions-of-the-software). Its other fonts
  make a difference you can see.
- **[librsvg](https://gitlab.gnome.org/GNOME/librsvg)** (`rsvg-convert`) or
  **[resvg](https://github.com/linebender/resvg)** if you only need PNG or PDF from SVG:
  small, and they start at once.
- **[CairoSVG](https://cairosvg.org/)** for the same in Python.
- **[SVGO](https://github.com/svg/svgo)** to make SVG files small for the web. The toolbox
  has Node.js, but not npm.

## Images

| Image | Made of |
| --- | --- |
| `inkscape-dev/toolbox` | [`aljazmc/inkscape-debian`](https://hub.docker.com/r/aljazmc/inkscape-debian) 1.4, git, curl and jq from Debian, and Node.js from [`aljazmc/actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian) |
| `inkscape-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

In the toolbox are Inkscape with its extensions, ImageMagick, Python 3 with NumPy and Pillow, ShellCheck and Ruff. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: you
and the CI get it at the same moment.

## License

The files here are under the [MIT license](../LICENSE). Inkscape is under the
[GPL-2.0-or-later and others](https://inkscape.org/about/license/).
