# fluidsynth-dev

Music written as Python scripts and played by FluidSynth, with a dedicated forge, CI and website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Forge | http://fluidsynth-dev.localhost:3004 |
| CI runs | http://fluidsynth-dev.localhost:3004/dev/fluidsynth-scripts/actions |
| Website, deployed from `main` | http://fluidsynth-dev.localhost:8084 |

The user is `dev`. `start` prints the password, which is also stored in `.env`.

All commands are listed in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) walks through them step by step.

## The project

`start` creates the repository `workspace/fluidsynth-scripts` from [`template/`](template), following
the structure of [fluidsynth-scripts](https://github.com/aljazmc/fluidsynth-scripts):

| | |
| --- | --- |
| [`scripts/scale-welcome/`](template/scripts/scale-welcome) | the example: a C major scale on the piano |
| `scripts/export<format>.py` | one exporter for each format |
| `project.sh` | `./project.sh {all\|<project>} {all\|<format>}` builds files into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

The formats are `flac`, `mp3`, `opus`, `wav`, and `npy` for the samples.

```sh
./project.sh run ./project.sh all mp3                # build, without the CI
./project.sh shell                                    # or open a shell in the toolbox
```

A second project starts as a copy of the first. The script is named after the last part of the folder name:

```sh
./project.sh shell
cp -r scripts/scale-welcome scripts/scale-minor
mv scripts/scale-minor/welcome.py scripts/scale-minor/minor.py
./project.sh scale-minor mp3
```

To work on the original repository instead, import it. It becomes a separate repository
here, and the original is left unchanged:

```sh
./project.sh import https://github.com/aljazmc/fluidsynth-scripts.git real
REPO=real ./project.sh ci
```

## FluidSynth in a CI

**No sound card is needed.** With `-F <file>`, FluidSynth writes the samples as fast as
possible instead of playing them. `-n` and `-i` stop it from looking for a MIDI keyboard and
from waiting for commands.

**The soundfont is half of the instrument.** The same notes sound different with another
soundfont. The Debian image ships FluidR3, the Alpine image the much smaller TimGM6mb. The
soundfont is therefore part of a piece's version, like a library: the exporters record its
name in the comment of every file.

**Silence is also a success.** A wrong channel or a missing instrument produces a file of
the correct length with nothing in it. The tests measure the loudest sample, so they detect
silence as well as clipping.

**A pull request cannot be heard in its diff**, so listen to it: the *build* job provides
the files as artifacts, and the website plays what has been merged.

**What the CI builds:** `mp3`, `opus` and `flac` for every change. `wav` is produced only by
the `full` workflow, as it is large and its content is identical to the FLAC file.

### Alternatives

- **[`aljazmc/fluidsynth-alpine`](https://hub.docker.com/r/aljazmc/fluidsynth-alpine)** for
  a [comparison](../docs/recipes.md#compare-two-versions-of-the-software) with a different
  soundfont.
- **[TiMidity++](https://timidity.sourceforge.net/)** also renders MIDI files to WAV.
- **[Csound](https://csound.com/)** or **[SuperCollider](https://supercollider.github.io/)**
  to synthesize the sounds themselves in code.
- **[LilyPond](https://lilypond.org/)** if a printed score is also needed. It writes MIDI
  for FluidSynth.

## Images

| Image | Contents |
| --- | --- |
| `fluidsynth-dev/toolbox` | [`aljazmc/fluidsynth-debian`](https://hub.docker.com/r/aljazmc/fluidsynth-debian) 2.4.4, git, curl and jq from Debian, and Node.js from [`aljazmc/actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian) |
| `fluidsynth-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox contains FluidSynth with the soundfont FluidR3, FFmpeg, Python 3 with NumPy,
mido and pytest, ShellCheck and Ruff. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: your
shell and the CI receive it at the same time.

## License

The files in this directory are released under the [MIT License](../LICENSE). FluidSynth is
licensed under the
[LGPL-2.1-or-later](https://github.com/FluidSynth/fluidsynth/blob/master/LICENSE), and the
FluidR3 soundfont under the MIT License.
