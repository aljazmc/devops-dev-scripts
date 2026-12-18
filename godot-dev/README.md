# godot-dev

Games made with Godot and built for Linux, Windows and macOS on Linux, with a dedicated forge, CI and website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Forge | http://godot-dev.localhost:3007 |
| CI runs | http://godot-dev.localhost:3007/dev/godot-games/actions |
| Website, deployed from `main` | http://godot-dev.localhost:8087 |

The user is `dev`. `start` prints the password, which is also stored in `.env`.

All commands are listed in the [main README](../README.md#commands), and [your first
change](../docs/first-change.md) walks through them step by step. [Games for Linux, Windows
and macOS](../docs/games.md) covers this page in more detail.

## The project

`start` creates the repository `workspace/godot-games` from [`template/`](template):

| | |
| --- | --- |
| [`games/stars/`](template/games/stars) | the example: catch the stars, and do not miss three |
| `games/stars/rules.gd` | the rules, without a screen |
| `games/stars/main.gd`, `main.tscn` | draws the rules, and passes the keys on |
| `games/stars/tests/` | plays the rules, in a second |
| `games/stars/export_presets.cfg` | one preset for each format, with the same name |
| `project.sh` | `./project.sh {all\|<game>} {all\|<format>\|test}` builds into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, run both locally and by the CI |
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

A second game starts as a copy of the first:

```sh
cp -r workspace/godot-games/games/stars workspace/godot-games/games/moons
./project.sh run ./project.sh moons linux-x86_64
```

## Godot in a CI

**Exit code 0 means little.** When a script contains a syntax error, Godot prints it,
exports the game regardless, and exits with 0. The `engine` function in
[`project.sh`](template/project.sh) reads Godot's output and fails if it reports an error.

**The release build stays silent.** Export templates for a *release* omit most script
errors, so `ci/play.py` starts a game twice: first from its source, where Godot reports
everything, and then the build itself.

**Import first.** Images, sounds and class names (`class_name`) are imported into `.godot/`.
This folder is not tracked by git, so a fresh checkout does not yet know the `Rules` class.
`project.sh` therefore runs `godot --import` before anything else.

**The `.uid` files belong in git.** Godot generates them, and scenes use them to locate
their scripts. Without them, every computer generates different ones.

**`assert()` is not a test.** Godot removes it from release builds and continues after a
failed assertion elsewhere. The tests here count their failures and end with `quit(1)`.

**OpenGL, for now.** The example uses the *Compatibility* renderer, which Mesa can draw
without a graphics card. *Forward+* requires Vulkan, which Mesa also provides (lavapipe),
but at a far lower speed.

**What the CI builds:** all five formats for every change, about 280 MB. The forge keeps
them for 3 days, which `retention-days` in [`ci.yml`](template/.forgejo/workflows/ci.yml)
controls. Releases are kept permanently.

### Alternatives

- **[GUT](https://github.com/bitwes/Gut)** or
  **[GdUnit4](https://github.com/MikeSchulze/gdUnit4)** for larger test suites: they provide
  reports, mocks and an editor panel. They must be copied into the project, which is why the
  example does without them.
- **[gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit)** formats and checks
  GDScript. It is a Python package, so add it to the toolbox if needed.
- **The web**: Godot supports it, but the web export templates are not included in these
  images.
- **[`heaps-dev`](../heaps-dev)**, if you prefer code to an editor, and small files: [a
  comparison](../docs/games.md#heaps-or-godot) of the same game in both.

## Images

| Image | Contents |
| --- | --- |
| `godot-dev/toolbox` | [`aljazmc/godot-buildforlinux`](https://hub.docker.com/r/aljazmc/godot-buildforlinux) 4.8, the templates of [`godot-buildforwindows`](https://hub.docker.com/r/aljazmc/godot-buildforwindows) and [`godot-buildformac`](https://hub.docker.com/r/aljazmc/godot-buildformac), Node.js and Ruff of [`actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian), and packages of Debian |
| `godot-dev/wine` | [`aljazmc/wine-debian`](https://hub.docker.com/r/aljazmc/wine-debian) 11.23, Node.js of `actions-debian`, and a screen in memory from Debian |
| `godot-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox contains Godot with its export templates, Python 3 with Pillow, ShellCheck and
Ruff. To add a program, add it to [`images/toolbox.Dockerfile`](images/toolbox.Dockerfile)
and run `./project.sh start`: your shell and the CI receive it at the same time.

## License

The files in this directory are released under the [MIT License](../LICENSE). So is
[Godot](https://godotengine.org/license/), which your builds contain; its license requires
[crediting it](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html) in
your game. Wine is licensed under the LGPL-2.1-or-later.
