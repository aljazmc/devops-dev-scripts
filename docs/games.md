# Games for Linux, Windows and macOS

[`heaps-dev`](../heaps-dev) and [`godot-dev`](../godot-dev) build games for three systems
on a single Linux computer. This page explains how that works, what is tested and what
can't be, and what is left to do before strangers play your game.

Both have the same example, a little game called *stars*, with the same rules and the same
numbers. So you can compare the engines by reading two short folders side by side.

- [What is built](#what-is-built) · [How one Linux computer builds for all](#how-one-linux-computer-builds-for-all) ·
  [How the builds are tested](#how-the-builds-are-tested) · [On your desktop](#on-your-desktop) ·
  [A game of your own](#a-game-of-your-own) · [Recipes](#recipes) ·
  [Signing](#signing) · [Heaps or Godot](#heaps-or-godot) · [Alternatives](#alternatives)

## What is built

| Format | `heaps-dev` | `godot-dev` | What the player does |
| --- | --- | --- | --- |
| `linux-x86_64` | yes | yes | starts the `.sh` file, which unpacks itself |
| `linux-arm64` | no | yes | the same |
| `windows-x86_64` | yes | yes | unpacks the `.zip` and starts the `.exe` |
| `windows-arm64` | no | yes | the same |
| `macos-x86_64` | yes | in `universal` | opens the `.dmg` and drags the game to *Applications* |
| `macos-universal` | no | yes | the same; runs on Intel and Apple silicon without a translator |

Heaps runs on HashLink, whose compiler for running programs knows x86-64 only. On a Mac
with Apple silicon, Rosetta translates it. On arm64 with Windows, Windows does. For Linux
on arm64 there is no such help.

The player of the Linux build needs a C library that is new enough: glibc 2.38 for Heaps
(Debian 13, Ubuntu 24.04, Fedora 39), and 2.28 for Godot, whose makers build on an old
system on purpose.

```sh
./project.sh run ./project.sh stars all              # every system
./project.sh run ./project.sh stars windows-x86_64   # or one
ls workspace/*/build
```

## How one Linux computer builds for all

Nothing is compiled for Windows or macOS here. Both engines split a game in two:

```mermaid
flowchart LR
    source[your code and pictures] --> data[game data, the same for all]
    data --> linux[+ engine for Linux]
    data --> windows[+ engine for Windows]
    data --> macos[+ engine for macOS]
```

The engine is a finished program that somebody built on the real system. Putting your data
next to it is only copying files, and any system can do that. Heaps calls the data
*bytecode* (`.hl`) and the engine *HashLink*; Godot calls them *pack* (`.pck`) and *export
template*.

The images of [hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc) have the
engines, one image for each system. A toolbox begins with the image for Linux, which can
also run games, and copies from the other two what they have on top:

| | From `…-buildforlinux` | From `…-buildforwindows` | From `…-buildformac` |
| --- | --- | --- | --- |
| [Heaps](../heaps-dev/images/toolbox.Dockerfile) | Haxe, HashLink 1.16, `bundle.sh`, `makesh.sh` | HashLink 1.16 for Windows, its `bundle.sh` | HashLink 2 for macOS, **its libraries**, its `bundle.sh`, `makedmg.sh` |
| [Godot](../godot-dev/images/toolbox.Dockerfile) | Godot, the templates for Linux, `makesh.sh` | the templates for Windows | the template for macOS, `makedmg.sh` |

Two things have to fit, or the game doesn't start:

- **The version of the data and of the engine.** The toolbox of Godot takes all images with
  the same version, so update the three lines together. In Heaps, macOS has another
  HashLink than the others, as there is no HashLink 1 for macOS to download. So
  `project.sh` compiles the game twice, and for macOS with the libraries in
  `/usr/local/haxelib-macos`.
- **The processor.** The tests look into every program and library of a build, and compare
  it with the name of the file.

What can't be done like this: code in C or C++ of your own, such as a GDExtension. It needs
a compiler for each system, and for macOS the one of Apple. See
[alternatives](#alternatives).

## How the builds are tested

A build that exists isn't a game that works. These checks go from fast to slow, and each
finds what the one before can't:

| Check | Finds | Where |
| --- | --- | --- |
| The rules, without a screen | a star that falls through the basket | `./project.sh <game> test`, in `ci/lint.sh` |
| The files | a library for the wrong processor, a missing signature, a game without its data | `tests/test_exports.py` |
| The game, from its source | errors in scripts while it starts | `ci/play.py linux` |
| The build for Linux | a file that was left out of the build | `ci/play.py linux` |
| The build for Windows, in Wine | the same for Windows, and a picture that differs | `ci/play.py windows` |

`ci/play.py` starts a game on a screen that only exists in memory (Xvfb), drawn by the
processor (Mesa), takes a picture, and saves it as `build/<game>-linux.png`. You see these
pictures on the website, as proof.

### Rules and drawing are two files

`Rules.hx` and `rules.gd` know nothing of a screen, a keyboard or a clock. Time and chance
come from outside: `step(seconds, direction)`. That is why a test can play ten seconds in a
millisecond, and decide where the stars fall. If you take one idea from the example, take
this one.

### Things that went wrong while this was made

Each of them was green at first, and each is the reason for a line in the code:

- **Godot exports broken games, and says it went well.** With a syntax error in a script, it
  prints the error, writes the file and exits with 0. `engine` in
  [`project.sh`](../godot-dev/template/project.sh) reads what it printed.
- **The exported game is silent about errors.** The templates for players leave out the
  errors of scripts. A game with a wrong name of a node ran on, half finished, and passed.
  So `ci/play.py` runs it from its source first, where Godot does tell.
- **"The screen isn't black" proves nothing.** The first picture of a Windows build showed
  a question of Wine, the second one its message to wait. Now the picture has to be the one
  of Linux.
- **"95 % of the picture is right" proves little.** Most of a game is background. What
  differs is compared with what the game draws *on* it.
- **A screen as big as the game is too small.** Godot for Windows shrinks its window, so that
  the frame fits too.

### What is not tested

- **macOS, beyond its files.** Nobody can run a Mac program on Linux, and macOS may only run
  on computers by Apple. The tests check the processor, the description, the permissions and,
  for Godot, that there is a signature. Before a release, ask someone with a Mac.
- **arm64**, for Linux and Windows: the files only.
- **Real graphics cards, sound and controllers.** Mesa draws correctly and slowly. A
  driver may do neither.
- **Wine is not Windows.** What fails in Wine may work in Windows, and the other way round.
- **Only the first picture is looked at**, not a whole game. An [exercise](exercises.md#games)
  goes further.

## On your desktop

The CI needs no screen, but you want to play. `desktop.sh` runs a command of the toolbox
with windows on your desktop, with your graphics card and sound:

```sh
./desktop.sh ./project.sh stars play                 # from the source, without a build
./desktop.sh godot --editor --path games/stars       # godot-dev only: the editor
```

It needs X11, or Wayland with XWayland, which is what most desktops have. Graphics cards
with Mesa (AMD, Intel) work at once. With the driver of NVIDIA, the container has no access
to the card without its [container
toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/), and
the processor draws: fine for *stars*, not for a big scene.

The builds for Linux need none of this: start `workspace/…/build/stars-linux-x86_64.sh`
like any program.

> [!NOTE]
> A program with access to your screen can read your keys and see your windows. That is how
> X11 works, in a container or not. `desktop.sh` gives this to your own game and editor;
> jobs of the CI never get it.

## A game of your own

### A new one

```sh
./project.sh git switch -c feat/moons
cp -r workspace/godot-games/games/stars workspace/godot-games/games/moons
./project.sh run ./project.sh moons test
./project.sh check
```

A game is a folder in `games/`. Its name is the name of the files, and everything else is
found by itself: the CI builds the games whose folders changed. In `heaps-dev`, it is
`workspace/heaps-games`, and the same commands.

| | `heaps-dev` | `godot-dev` |
| --- | --- | --- |
| The folder needs | `game.hxml`, with the class of `--main` | `project.godot`, and `export_presets.cfg` with a preset for each format |
| Tests, if you have some | `test.hxml` | `tests/test_*.gd`, which end with `quit(1)` after a failure |
| Title and size of the window | `--define windowTitle`, `windowSize` | *Project Settings → Display* |
| Name for macOS | `com.example.<game>`, in `bundle-macos.sh` | `application/bundle_identifier` in the preset |

In Godot, add the files `.uid` to git, and not the folder `.godot/`.

### One that you have already

Put it into a folder of `games/`, rather than using `./project.sh import`: that command
expects a repository with the layout of this one.

```sh
cp -r ~/Projects/my-game workspace/godot-games/games/my-game
cp workspace/godot-games/games/stars/export_presets.cfg workspace/godot-games/games/my-game/
./project.sh run ./project.sh my-game linux-x86_64
```

The second command replaces your presets, so compare first if you have some. Godot also
needs *Import ETC2 ASTC* for macOS, in *Project Settings → Rendering → Textures*.

If the window is bigger than 1280 × 720, raise `SCREEN` in `ci/play.py`. If your first
picture moves or depends on chance, the one of Windows will never be the one of Linux: give
the game a quiet title screen, as *stars* has one.

## Recipes

### Build one system only, while you work

```sh
./project.sh check linux-x86_64        # skips Windows, and with it Wine
```

### Compile a Heaps game to native code

HashLink can also write C code, which GCC turns into a program. It starts faster, and is
harder to take apart. For Linux, with what is in the toolbox:

```sh
./project.sh run bash -euc '
    out=$(mktemp -d)
    haxe --cwd games/stars game.hxml --hl "$out/c/main.c"
    cd "$out"
    gcc -O2 -fno-strict-aliasing -std=c11 -I c c/main.c -o stars \
        -lhl -L/usr/local/lib -l:fmt.hdll -l:heaps.hdll -l:openal.hdll \
        -l:sdl.hdll -l:ui.hdll -l:uv.hdll -luv -lm
    bundle.sh stars
    mkdir -p /workspace/heaps-games/build
    makesh.sh dist/stars stars /workspace/heaps-games/build/stars-linux-x86_64.sh'
./project.sh run python3 ci/play.py linux
```

Don't leave out `-fno-strict-aliasing`. Without it, GCC makes assumptions that the
generated code doesn't keep, and the game shows its background and nothing else.

For Windows, the image `heaps-buildforwindows` has a compiler (mingw-w64), and [its
page](https://hub.docker.com/r/aljazmc/heaps-buildforwindows) the command. For macOS there
is no way without a Mac.

### Publish on itch.io

[butler](https://itch.io/docs/butler/) uploads only what changed since the last version.
Add its key as a [secret](recipes.md#use-a-secret), install butler in the toolbox, and add
to `release.yml`:

```yaml
      - run: |
          for file in build/stars-*.{sh,zip,dmg}; do
              channel=${file##*/stars-}
              butler push "$file" "you/stars:${channel%.*}" --userversion "$GITHUB_REF_NAME"
          done
        env:
          BUTLER_API_KEY: ${{ secrets.BUTLER_API_KEY }}
```

This one isn't tested here, as it needs an account.

## Signing

Nothing here is signed with a name, so the systems warn your players:

| System | What the player sees | What they can do | What you can do |
| --- | --- | --- | --- |
| Linux | nothing | | publish the `SHA256SUMS` of the release |
| Windows | SmartScreen: *Windows protected your PC* | *More info → Run anyway* | a certificate for code signing, and [osslsigncode](https://github.com/mtrojnar/osslsigncode), which runs on Linux |
| macOS | the game can't be opened | *System Settings → Privacy & Security → Open Anyway* | an [Apple Developer](https://developer.apple.com/programs/) account, and [rcodesign](https://gregoryszorc.com/docs/apple-codesign/stable/), which signs and notarizes on Linux |

The Godot build has an *ad-hoc* signature: it names nobody, but a Mac with Apple silicon
starts nothing without one. The Heaps build has none of its own.

A key for signing is the most valuable thing a CI can hold: whoever has it can publish in
your name. Keep it as a secret, use it in the workflow `release` only, and read [what is
not protected](security.md#what-is-not-protected) before you add one here.

## Heaps or Godot

Numbers of *stars*, from the files built here:

| | Heaps 2.1.0 | Godot 4.8 |
| --- | --- | --- |
| You write | Haxe, in any editor | GDScript, C# or C++, and scenes in its editor |
| Errors are found | by the compiler | partly while the game runs |
| Build for Linux, Windows | 4 MB, 4 MB | 30 MB, 37 MB |
| Build for macOS | 10 MB | 150 MB, for two processors |
| Processors | x86-64 | x86-64 and arm64 |
| Toolbox | 2 GB | 3 GB |
| Comes with | a library for drawing, sound and input | also physics, animation, user interfaces, and an editor for all of it |
| Take it if | you like to program everything yourself, and small, fast 2D games | you want to see and arrange your game, work with artists, or make 3D |

For a CI, both are pleasant: they run without a screen, and the sources are text.
(`.tscn` and `.tres` are too, so a pull request shows what changed in a scene.)

Godot can also export C# projects, but not with these images: it takes another edition of
Godot, and .NET.

## Alternatives

| Instead | Take it if | Mind that |
| --- | --- | --- |
| Runners with Windows and macOS, such as [the ones of GitHub](https://docs.github.com/en/actions/concepts/runners/github-hosted-runners), or your own computers with `forgejo-runner` | you have code in C++, or want to test on the real system | minutes for macOS cost more, and three systems have to be kept alike |
| [godot-ci](https://github.com/abarichello/godot-ci) | you want Godot for GitHub or GitLab in one image, with examples for itch.io | not an image of this profile |
| [osxcross](https://github.com/tpoechtrager/osxcross) | C++ for macOS has to be compiled on Linux | the license of the SDK allows it on computers by Apple only |
| [QEMU](https://www.qemu.org/) user emulation | the build for Linux on arm64 should run in the CI too | slow, above all with Mesa |
| A build for the web | nobody should have to install anything | Heaps can do it with `--js`, without more tools. Godot needs its web templates, which these images leave out. |
| [Bevy](https://bevyengine.org/), [LÖVE](https://love2d.org/), [Defold](https://defold.com/) | you like Rust or Lua | the same idea for the CI: finished engines, and your data next to them |
