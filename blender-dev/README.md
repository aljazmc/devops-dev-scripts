# blender-dev

3D scenes made by Python scripts, rendered to pictures and videos and exported as glTF, with a forge, a CI and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Forge | http://blender-dev.localhost:3001 |
| Runs of the CI | http://blender-dev.localhost:3001/dev/blender-scripts/actions |
| Website, deployed from `main` | http://blender-dev.localhost:8081 |

The user is `dev`. `start` prints the password, and it is in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.

## The project

`start` makes the repository `workspace/blender-scripts` of [`template/`](template), in the
style of [blender-scripts](https://github.com/aljazmc/blender-scripts):

| | |
| --- | --- |
| [`scripts/cube-welcome/`](template/scripts/cube-welcome) | the example: a cube on a floor, which turns and loops |
| `scripts/export<format>.py` | one exporter for each format |
| `project.sh` | `./project.sh {all\|<project>} {all\|<format>}` builds files into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

The formats are `glb`, `mp4`, `png`, `webp`, and `blend` for the scene itself.

```sh
./project.sh run ./project.sh all png                # build, without the CI
./project.sh shell                                    # or look around in the toolbox
```

A second project is a copy of the first. The script has the name of the folder's last part:

```sh
./project.sh shell
cp -r scripts/cube-welcome scripts/sphere-blue
mv scripts/sphere-blue/welcome.py scripts/sphere-blue/blue.py
./project.sh sphere-blue png
```

To work on the real one instead, import it. It becomes a repository of its own here, and
the original stays as it is:

```sh
./project.sh import https://github.com/aljazmc/blender-scripts.git real
REPO=real ./project.sh ci
```

## Blender in a CI

**The renderer decides how long you wait.** The containers have no graphics card, so the
processor does all the work. One picture of the cube in 1920×1080, with 2 CPUs:

| Renderer | Samples | Seconds |
| --- | --- | --- |
| EEVEE | 16 | 162 |
| EEVEE | 4 | 44 |
| Cycles | 8 | 12 |
| Cycles, with the denoiser | 4 | 7 |

EEVEE is the fast one on a graphics card and the slow one without. So the example uses
Cycles with few samples and the denoiser. If your scene needs EEVEE, give the jobs more
CPUs in `.env`, and let the CI make pictures, not videos.

**Preview while you work.** `PREVIEW=1` renders at half resolution and every fourth frame,
into `build/preview/`:

```sh
./project.sh run env PREVIEW=1 ./project.sh cube-welcome mp4
```

**An error in a script isn't an error of Blender**, unless you say so: without
`--python-exit-code 1`, it prints the error and exits with 0, and the CI stays green.
`project.sh` of the template has the option.

**A black picture is a success too**, for Blender. A scene without light or with the camera
inside the cube renders without complaint, so the tests check that the pixels differ.

**What the CI builds:** `png` and `glb` for every change. The video is only made by the
workflow `full`, as it is many pictures.

### Alternatives

- **A runner with a graphics card.** Add a label for it, and pass the card on with
  `container.options: --gpus all` in the configuration of that runner. The EEVEE of big
  scenes becomes possible.
- **A render farm**, such as [Flamenco](https://flamenco.blender.org/) of the Blender
  project, for films: it splits the frames among many computers. A matrix over ranges of
  frames is the small version of it.
- **[`aljazmc/blender-alpine`](https://hub.docker.com/r/aljazmc/blender-alpine)** has
  Blender 5.1 and is good for a [comparison](../docs/recipes.md#compare-two-versions-of-the-software).
- **[bpy](https://pypi.org/project/bpy/)**, Blender as a module for Python, if you don't
  need the program around it.

## Images

| Image | Made of |
| --- | --- |
| `blender-dev/toolbox` | [`aljazmc/blender-debian`](https://hub.docker.com/r/aljazmc/blender-debian) 5.2.3, git, curl and jq from Debian, and Node.js from [`aljazmc/actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian) |
| `blender-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

In the toolbox are Blender, FFmpeg, Python 3 with NumPy and pytest, ShellCheck and Ruff. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: you
and the CI get it at the same moment.

## License

The files here are under the [MIT license](../LICENSE). Blender is under the
[GPL-3.0-or-later](https://www.blender.org/about/license/).
