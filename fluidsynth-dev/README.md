# fluidsynth-dev

Music written as Python scripts and played by FluidSynth, with a forge, a CI and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Forge | http://fluidsynth-dev.localhost:3004 |
| Runs of the CI | http://fluidsynth-dev.localhost:3004/dev/fluidsynth-scripts/actions |
| Website, deployed from `main` | http://fluidsynth-dev.localhost:8084 |

The user is `dev`. `start` prints the password, and it is in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.

## The project

`start` makes the repository `workspace/fluidsynth-scripts` of [`template/`](template), in the
style of [fluidsynth-scripts](https://github.com/aljazmc/fluidsynth-scripts):

| | |
| --- | --- |
| [`scripts/simplified/scale-welcome/`](template/scripts/simplified/scale-welcome) | the example: a C major scale on the piano |
| `scripts/export<format>.py` | one exporter for each format |
| `project.sh` | `./project.sh {all\|<project>} {all\|<format>}` builds files into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

The formats are `flac`, `mp3`, `opus`, `wav`, and `npy` for the samples.

```sh
./project.sh run ./project.sh all mp3                # build, without the CI
./project.sh shell                                    # or look around in the toolbox
```

A second project is a copy of the first. The script has the name of the folder's last part:

```sh
./project.sh shell
cp -r scripts/simplified/scale-welcome scripts/simplified/scale-minor
mv scripts/simplified/scale-minor/welcome.py scripts/simplified/scale-minor/minor.py
./project.sh simplified/scale-minor mp3
```

To work on the real one instead, import it. It becomes a repository of its own here, and
the original stays as it is:

```sh
./project.sh import https://github.com/aljazmc/fluidsynth-scripts.git real
REPO=real ./project.sh ci
```

## FluidSynth in a CI

**No sound card needed.** With `-F <file>`, FluidSynth writes the samples as fast as it
can, instead of playing them. `-n` and `-i` keep it from looking for a MIDI keyboard and
from waiting for commands.

**The soundfont is half of the instrument.** The same notes sound different with another
one. Debian's image has FluidR3, Alpine's the much smaller TimGM6mb. So the soundfont
belongs to the version of your piece, like a library: the exporters write its name into the
comment of every file.

**Silence is a success too.** A wrong channel or a missing instrument gives a file of the
right length with nothing in it. The tests measure the loudest sample, so they notice
silence, and clipping as well.

**You can't hear a pull request in its diff**, so listen: the job *build* has the files as
artifacts, and the website plays what is merged.

**Projects may be in groups**, such as `simplified/`. The files are called after the last
part: `simplified/scale-welcome` becomes `build/scale-welcome.mp3`.

**What the CI builds:** `mp3`, `opus` and `flac` for every change. `wav` is only made by
the workflow `full`: it is big, and the same as the FLAC inside.

### Alternatives

- **[`aljazmc/fluidsynth-alpine`](https://hub.docker.com/r/aljazmc/fluidsynth-alpine)** for a
  [comparison](../docs/recipes.md#compare-two-versions-of-the-software), with the other
  soundfont.
- **[TiMidity++](https://timidity.sourceforge.net/)** plays MIDI files to WAV as well.
- **[Csound](https://csound.com/)** or **[SuperCollider](https://supercollider.github.io/)**
  if you want to make the sounds themselves by code.
- **[LilyPond](https://lilypond.org/)** if you want a score on paper, too. It writes MIDI
  for FluidSynth.

## Images

| Image | Made of |
| --- | --- |
| `fluidsynth-dev/toolbox` | [`aljazmc/fluidsynth-debian`](https://hub.docker.com/r/aljazmc/fluidsynth-debian) 2.4.4, git, curl and jq from Debian, and Node.js from [`aljazmc/actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian) |
| `fluidsynth-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

In the toolbox are FluidSynth with the soundfont FluidR3, FFmpeg, Python 3 with NumPy, mido and pytest, ShellCheck and Ruff. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: you
and the CI get it at the same moment.

## License

The files here are under the [MIT license](../LICENSE). FluidSynth is under the
[LGPL-2.1-or-later](https://github.com/FluidSynth/fluidsynth/blob/master/LICENSE), the soundfont FluidR3 under the MIT license.
