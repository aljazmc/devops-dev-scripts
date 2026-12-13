# godot-dev

Games made with Godot, built for Linux, Windows and macOS on Linux, with a forge, a CI and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Forge | http://godot-dev.localhost:3007 |
| Runs of the CI | http://godot-dev.localhost:3007/dev/godot-games/actions |
| Website, deployed from `main` | http://godot-dev.localhost:8087 |

The user is `dev`. `start` prints the password, and it is in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.
[Games for Linux, Windows and macOS](../docs/games.md) is the long version of this page.

## The project

`start` makes the repository `workspace/godot-games` of [`template/`](template):

| | |
| --- | --- |
| [`games/stars/`](template/games/stars) | the example: catch the stars, and don't miss three |
| `games/stars/rules.gd` | the rules, without a screen |
| `games/stars/main.gd`, `main.tscn` | draws the rules, and passes the keys on |
| `games/stars/tests/` | plays the rules, in a second |
| `games/stars/export_presets.cfg` | one preset for each format, with the same name |
| `project.sh` | `./project.sh {all\|<game>} {all\|<format>\|test}` builds into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

| Format | File | Runs on |
| --- | --- | --- |
| `linux-x86_64` | `stars-linux-x86_64.sh` | Linux with glibc 2.28 or newer |
| `linux-arm64` | `stars-linux-arm64.sh` | the same, such as a Raspberry Pi with a 64-bit system |
| `windows-x86_64` | `stars-windows-x86_64.zip` | 64-bit Windows |
| `windows-arm64` | `stars-windows-arm64.zip` | Windows on arm64 |
| `macos-universal` | `stars-macos-universal.dmg` | macOS, on Intel and Apple silicon |

```sh
./project.sh run ./project.sh stars test             # the tests of the rules
./project.sh run ./project.sh all all                # build, without the CI
./desktop.sh ./project.sh stars play                 # play, in a window on your desktop
./desktop.sh godot --editor --path games/stars       # the editor
```

A second game is a copy of the first:

```sh
cp -r workspace/godot-games/games/stars workspace/godot-games/games/moons
./project.sh run ./project.sh moons linux-x86_64
```

## Godot in a CI

**Exit code 0 means little.** With a syntax error in a script, Godot prints it, exports the
game all the same, and exits with 0. The function `engine` in
[`project.sh`](template/project.sh) reads what Godot printed, and fails if there is an
error.

**The game for players keeps quiet.** Export templates for a *release* leave out most errors
of scripts. So `ci/play.py` starts a game twice: from its source, where Godot reports
everything, and then the build itself.

**Import first.** Pictures, sounds and the names of classes (`class_name`) go through an
import into `.godot/`. This folder isn't in git, so a fresh checkout doesn't know the class
`Rules` yet. `project.sh` runs `godot --import` before everything else.

**The files `.uid` belong in git.** Godot makes them, and scenes find their scripts with
them. Without them, every computer makes others.

**`assert()` is no test.** Godot leaves it out of releases, and goes on after it elsewhere.
The tests here count their failures and end with `quit(1)`.

**OpenGL, for now.** The example uses the renderer *Compatibility*, which Mesa can draw
without a graphics card. *Forward+* needs Vulkan, which Mesa has too (lavapipe), but far
slower.

**What the CI builds:** all five formats for every change, about 280 MB. The forge keeps
them for 3 days; `retention-days` in
[`ci.yml`](template/.forgejo/workflows/ci.yml) changes that. Releases stay.

### Alternatives

- **[GUT](https://github.com/bitwes/Gut)** or
  **[GdUnit4](https://github.com/MikeSchulze/gdUnit4)** for more tests than a few: they have
  reports, mocks and a panel in the editor. They are copied into the project, which is why
  the example does without.
- **[gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit)** formats and checks
  GDScript. It is a package of Python, so add it to the toolbox if you want it.
- **The web**: Godot can do it, but its templates for it aren't in these images.
- **[`heaps-dev`](../heaps-dev)**, if you prefer code to an editor, and small files:
  [a comparison](../docs/games.md#heaps-or-godot) with the same game.

## Images

| Image | Made of |
| --- | --- |
| `godot-dev/toolbox` | [`aljazmc/godot-buildforlinux`](https://hub.docker.com/r/aljazmc/godot-buildforlinux) 4.8, the templates of [`godot-buildforwindows`](https://hub.docker.com/r/aljazmc/godot-buildforwindows) and [`godot-buildformac`](https://hub.docker.com/r/aljazmc/godot-buildformac), Node.js and Ruff of [`actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian), and packages of Debian |
| `godot-dev/wine` | [`aljazmc/wine-debian`](https://hub.docker.com/r/aljazmc/wine-debian) 11.23, Node.js of `actions-debian`, and a screen in memory from Debian |
| `godot-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

In the toolbox are Godot with its export templates, Python 3 with Pillow, ShellCheck and Ruff. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: you
and the CI get it at the same moment.

## License

The files here are under the [MIT license](../LICENSE). So is
[Godot](https://godotengine.org/license/), which your builds contain: it asks you to
[mention it](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html) in
your game. Wine is under the LGPL-2.1-or-later.
