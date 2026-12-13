# heaps-dev

Games in Haxe with Heaps, built for Linux, Windows and macOS on Linux, with a forge, a CI and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Forge | http://heaps-dev.localhost:3006 |
| Runs of the CI | http://heaps-dev.localhost:3006/dev/heaps-games/actions |
| Website, deployed from `main` | http://heaps-dev.localhost:8086 |

The user is `dev`. `start` prints the password, and it is in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.
[Games for Linux, Windows and macOS](../docs/games.md) is the long version of this page.

> [!IMPORTANT]
> This environment needs a computer with an x86-64 processor (Intel or AMD), as HashLink
> does. [`godot-dev`](../godot-dev) builds for arm64 too.

## The project

`start` makes the repository `workspace/heaps-games` of [`template/`](template):

| | |
| --- | --- |
| [`games/stars/`](template/games/stars) | the example: catch the stars, and don't miss three |
| `games/stars/src/Rules.hx` | the rules, without a screen |
| `games/stars/src/Main.hx` | draws the rules, and passes the keys on |
| `games/stars/tests/` | plays the rules, in a second |
| `games/stars/*.hxml` | what the compiler of Haxe has to know |
| `project.sh` | `./project.sh {all\|<game>} {all\|<format>\|test}` builds into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, for you and for the CI |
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

A second game is a copy of the first:

```sh
cp -r workspace/heaps-games/games/stars workspace/heaps-games/games/moons
./project.sh run ./project.sh moons linux-x86_64
```

## Heaps in a CI

**Bytecode runs everywhere, if the version is right.** Haxe compiles a game to bytecode for
HashLink, and each build is this bytecode next to the HashLink of one system. Linux and
Windows have HashLink 1.16. For macOS there is only a build of HashLink 2, so the game is
compiled once more for it, with the libraries of that version. Don't mix them: the game
would stop at its start.

**The libraries are part of the image.** The images install Heaps when a container starts
for the first time. Here that would be at the start of every job, from the internet. The
[toolbox](images/toolbox.Dockerfile) has them installed, each with its version, so the jobs
build without a network.

**Haxe runs the tests itself.** With `--interp` there is nothing to compile and no window to
open. That works as long as the rules don't use Heaps, which is a good rule for rules.

**The CI starts the game**, on a screen in memory, and takes a picture. For Windows it uses
Wine, and the picture has to be the one of Linux. [How the builds are
tested](../docs/games.md#how-the-builds-are-tested) tells why it isn't simpler.

**No sound yet.** The example has none, and on macOS Heaps can't have any with this
HashLink: its OpenAL library lacks functions that Heaps calls. `game.hxml` leaves out
`hlopenal` for that reason. With `--library hlopenal`, the game stops at its start on
macOS, and no test here would notice.

**What the CI builds:** `linux-x86_64`, `windows-x86_64` and `macos-x86_64` for every change.

### Alternatives

- **[Native code](../docs/games.md#compile-a-heaps-game-to-native-code)** instead of
  bytecode: HashLink writes C, and GCC compiles it.
- **The web**, with `--js game.js` instead of `--hl` and without `hlsdl`: a game without an
  installation, and the website is here already.
- **[`godot-dev`](../godot-dev)**, if you want an editor and more ready-made parts:
  [a comparison](../docs/games.md#heaps-or-godot) with the same game.
- **[OpenFL](https://www.openfl.org/)** or **[Kha](https://github.com/Kode/Kha)**, which
  are for Haxe as well.

## Images

| Image | Made of |
| --- | --- |
| `heaps-dev/toolbox` | [`aljazmc/heaps-buildforlinux`](https://hub.docker.com/r/aljazmc/heaps-buildforlinux) 2.1.0, HashLink and scripts of [`heaps-buildforwindows`](https://hub.docker.com/r/aljazmc/heaps-buildforwindows) and [`heaps-buildformac`](https://hub.docker.com/r/aljazmc/heaps-buildformac), Node.js and Ruff of [`actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian), and packages of Debian |
| `heaps-dev/wine` | [`aljazmc/wine-debian`](https://hub.docker.com/r/aljazmc/wine-debian) 11.23, Node.js of `actions-debian`, and a screen in memory from Debian |
| `heaps-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

In the toolbox are Haxe 4.3, Heaps, HashLink, utest, GCC, Python 3 with Pillow, ShellCheck and Ruff. To add a program or a library of Haxe, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: you
and the CI get it at the same moment.

## License

The files here are under the [MIT license](../LICENSE). So are
[Heaps](https://github.com/HeapsIO/heaps/blob/master/LICENSE) and
[HashLink](https://github.com/HaxeFoundation/hashlink/blob/master/LICENSE), which your
builds contain. The compiler of [Haxe](https://haxe.org/foundation/open-source.html) is
under the GPL-2.0-or-later, which doesn't concern your game, and Wine under the
LGPL-2.1-or-later.
