# heaps-dev

Games written in Haxe with Heaps and built for Linux, Windows and macOS on Linux, with a dedicated forge, CI and website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Forge | http://heaps-dev.localhost:3006 |
| CI runs | http://heaps-dev.localhost:3006/dev/heaps-games/actions |
| Website, deployed from `main` | http://heaps-dev.localhost:8086 |

The user is `dev`. `start` prints the password, which is also stored in `.env`.

All commands are listed in the [main README](../README.md#commands), and [your first
change](../docs/first-change.md) walks through them step by step. [Games for Linux, Windows
and macOS](../docs/games.md) covers this page in more detail.

> [!IMPORTANT]
> This environment needs a computer with an x86-64 processor (Intel or AMD), as HashLink
> does. [`godot-dev`](../godot-dev) builds for arm64 too.

## The project

`start` creates the repository `workspace/heaps-games` from [`template/`](template):

| | |
| --- | --- |
| [`games/stars/`](template/games/stars) | the example: catch the stars, and do not miss three |
| `games/stars/src/Rules.hx` | the rules, without a screen |
| `games/stars/src/Main.hx` | draws the rules, and passes the keys on |
| `games/stars/tests/` | plays the rules, in a second |
| `games/stars/*.hxml` | what the compiler of Haxe has to know |
| `project.sh` | `./project.sh {all\|<game>} {all\|<format>\|test}` builds into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

| Format | File | Runs on |
| --- | --- | --- |
| `linux-x86_64` | `stars-linux-x86_64.sh` | Linux with glibc 2.38 or newer |
| `windows-x86_64` | `stars-windows-x86_64.zip` | 64-bit Windows |
| `macos-x86_64` | `stars-macos-x86_64.dmg` | macOS; on Apple silicon with Rosetta |

```sh
./project.sh run ./project.sh stars test             # the tests of the rules
./project.sh run ./project.sh all all                # build, without the CI
./desktop.sh ./project.sh stars play                 # play, in a window on your desktop
```

A second game starts as a copy of the first:

```sh
cp -r workspace/heaps-games/games/stars workspace/heaps-games/games/moons
./project.sh run ./project.sh moons linux-x86_64
```

## Heaps in a CI

**Bytecode runs everywhere, provided the version matches.** Haxe compiles a game to HashLink
bytecode, and each build bundles this bytecode with the HashLink runtime of one system.
Linux and Windows use HashLink 1.16. For macOS only a HashLink 2 build exists, so the game
is compiled a second time for it, with the libraries of that version. Do not mix them: the
game would stop at startup.

**The libraries are part of the image.** The Heaps images install Heaps when a container
first starts, which here would mean a download from the internet at the start of every job.
The [toolbox](images/toolbox.Dockerfile) has them preinstalled at pinned versions, so the
jobs build without network access.

**Haxe runs the tests itself.** With `--interp` there is nothing to compile and no window to
open. This works as long as the game rules do not depend on Heaps, which is good practice in
any case.

**The CI starts the game** on a virtual screen in memory and takes a screenshot. For Windows
it uses Wine, and the screenshot must match the Linux one. [How the builds are
tested](../docs/games.md#how-the-builds-are-tested) explains why it is not simpler.

**No sound yet.** The example has none, and on macOS Heaps cannot play any with this
HashLink: its OpenAL library lacks functions that Heaps calls. For that reason `game.hxml`
omits `hlopenal`. With `--library hlopenal`, the game stops at startup on macOS, and no test
here would detect it.

**What the CI builds:** `linux-x86_64`, `windows-x86_64` and `macos-x86_64` for every change.

### Alternatives

- **[Native code](../docs/games.md#compile-a-heaps-game-to-native-code)** instead of
  bytecode: HashLink generates C, which GCC compiles.
- **The web**, with `--js game.js` instead of `--hl` and without `hlsdl`: a game that needs
  no installation, and the website already exists.
- **[`godot-dev`](../godot-dev)**, if you prefer an editor and more ready-made components:
  [a comparison](../docs/games.md#heaps-or-godot) of the same game in both.
- **[OpenFL](https://www.openfl.org/)** or **[Kha](https://github.com/Kode/Kha)**, which are
  also Haxe frameworks.

## Images

| Image | Contents |
| --- | --- |
| `heaps-dev/toolbox` | [`aljazmc/heaps-buildforlinux`](https://hub.docker.com/r/aljazmc/heaps-buildforlinux) 2.1.0, HashLink and scripts of [`heaps-buildforwindows`](https://hub.docker.com/r/aljazmc/heaps-buildforwindows) and [`heaps-buildformac`](https://hub.docker.com/r/aljazmc/heaps-buildformac), Node.js and Ruff of [`actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian), and packages of Debian |
| `heaps-dev/wine` | [`aljazmc/wine-debian`](https://hub.docker.com/r/aljazmc/wine-debian) 11.23, Node.js of `actions-debian`, and a screen in memory from Debian |
| `heaps-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox contains Haxe 4.3, Heaps, HashLink, utest, GCC, Python 3 with Pillow, ShellCheck
and Ruff. To add a program or a library of Haxe, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: your
shell and the CI receive it at the same time.

## License

The files in this directory are released under the [MIT License](../LICENSE). So are
[Heaps](https://github.com/HeapsIO/heaps/blob/master/LICENSE) and
[HashLink](https://github.com/HaxeFoundation/hashlink/blob/master/LICENSE), which your
builds contain. The [Haxe](https://haxe.org/foundation/open-source.html) compiler is licensed
under the GPL-2.0-or-later, which does not affect your game, and Wine under the
LGPL-2.1-or-later.
