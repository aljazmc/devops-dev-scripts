"""Starts the games of build/ on a screen in memory and looks at what they draw:
python3 ci/play.py {linux|windows}

Linux runs in the toolbox and Windows in the image with Wine. The picture of
Linux, build/<game>-linux.png, is what the one of Windows is compared with. "The
screen isn't black" would not do: Wine shows windows of its own, with questions
and with errors, and they aren't black either.

Linux runs twice, from the source first: the game that Godot exports for players
says nothing about most errors in scripts."""
import os
import pathlib
import signal
import subprocess
import sys
import tempfile
import time
import zipfile

from PIL import Image, ImageChops, ImageGrab

BUILD = pathlib.Path("build").resolve()
DISPLAY = ":99"
# bigger than the windows of the games: on a screen just as big, Godot for Windows makes its
# window smaller, so that the frame fits too
SCREEN = (1280, 720)
PATIENCE = 60  # seconds until the first picture

# engines go on after an error in a script, so it is only in what they print
ERRORS = ("SCRIPT ERROR", "Uncaught exception", "Failed to load")


def colours(picture):
    return picture.getcolors(2 ** 24)


def drawn(picture):
    """Whether a game fills a good part of the screen, which is black behind it."""
    black = sum(count for count, colour in colours(picture) if colour == (0, 0, 0))
    return len(colours(picture)) > 3 and black < SCREEN[0] * SCREEN[1] * 3 / 4


def middle(picture, size):
    """The window of a game, which opens in the middle of the screen."""
    left, top = ((whole - part) // 2 for whole, part in zip(SCREEN, size))
    return picture.crop((left, top, left + size[0], top + size[1]))


def different(picture, other):
    """How many pixels differ, but for the small differences of fonts and edges
    that every driver draws in its own way."""
    channels = ImageChops.difference(picture, other).split()
    most = ImageChops.lighter(ImageChops.lighter(channels[0], channels[1]), channels[2])
    return sum(most.histogram()[64:])


def alike(picture, expected):
    """Whether the difference is small next to what the game draws on its
    background. Next to the whole screen, a screen with nothing but the
    background would be nearly right."""
    background = max(colours(expected))[1]
    shown = different(expected, Image.new("RGB", expected.size, background))
    return different(picture, expected) <= shown / 5


def watch(game, command, folder, good):
    """Runs the game until its picture is good and stays so, and returns the last
    picture and what went wrong, if anything did."""
    with tempfile.TemporaryFile("w+", errors="replace") as log:
        process = subprocess.Popen(command, cwd=folder, stdin=subprocess.DEVNULL,
                                   stdout=log, stderr=subprocess.STDOUT,
                                   start_new_session=True)
        picture, quiet, problem = None, 0, f"no picture of the game in {PATIENCE} seconds"
        end = time.monotonic() + PATIENCE
        while time.monotonic() < end:
            time.sleep(1)
            picture = ImageGrab.grab(xdisplay=DISPLAY).convert("RGB")
            if process.poll() is not None:
                problem = f"it ended by itself, with {process.returncode}"
                break
            quiet = quiet + 1 if good(picture) else 0
            if quiet == 3:  # an error right after the start would show by now
                problem = ""
                break
        # the whole group, as the archive for Linux is a script that waits for the game
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        process.wait()

        log.seek(0)
        output = log.read()
    if not problem and any(error in output for error in ERRORS):
        problem = "it printed an error"
    if problem:
        print(f"What {game} printed:\n{output[-3000:]}", file=sys.stderr)
    return picture, problem


def linux(archive):
    game = archive.name.removesuffix("-linux-x86_64.sh")
    picture, problem = watch(game, ["./project.sh", game, "play"], None, drawn)
    if not problem:
        picture, problem = watch(game, [archive], None, drawn)
    # without the black around it, unless there is nothing but black
    return game, picture.crop(picture.getbbox()), problem


def windows(archive):
    game = archive.name.removesuffix("-windows-x86_64.zip")
    reference = BUILD / f"{game}-linux.png"
    if not reference.exists():
        return game, None, f"no {reference.name} to compare with: build linux-x86_64 too"
    expected = Image.open(reference).convert("RGB")
    with tempfile.TemporaryDirectory() as folder:
        with zipfile.ZipFile(archive) as files:
            files.extractall(folder)
        program = next(pathlib.Path(folder).rglob(f"{game}.exe"))
        picture, problem = watch(
            game, ["wine", program.name], program.parent,
            lambda picture: alike(middle(picture, expected.size), expected))
    return game, picture if problem else middle(picture, expected.size), problem


def main(system):
    play, pattern = {"linux": (linux, "*-linux-x86_64.sh"),
                     "windows": (windows, "*-windows-x86_64.zip")}[system]
    archives = sorted(BUILD.glob(pattern))
    if not archives:
        print(f"Nothing to play: no {pattern} in build/")
        return 0

    # Wine keeps its Windows there, and only in a folder that belongs to the user
    home = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
    os.environ.update(DISPLAY=DISPLAY, SDL_AUDIODRIVER="dummy",
                      WINEPREFIX=f"{home.name}/prefix")
    screen = subprocess.Popen(
        ["Xvfb", DISPLAY, "-screen", "0", "{}x{}x24".format(*SCREEN), "-nolisten", "tcp"],
        stderr=subprocess.DEVNULL)
    failed = 0
    try:
        time.sleep(1)
        if system == "windows":
            # the first start of Wine takes a while, and shows a window that says so
            subprocess.run(["wineboot", "--init"], check=True, stderr=subprocess.DEVNULL)
            subprocess.run(["wineserver", "--wait"], check=True)
        for archive in archives:
            game, picture, problem = play(archive)
            if picture:
                picture.save(BUILD / f"{game}-{system}.png")
            print(f"{archive.name}: {problem or 'plays'}", flush=True)
            failed += bool(problem)
            if system == "windows":
                subprocess.run(["wineserver", "--kill"], check=False)
    finally:
        screen.terminate()
        screen.wait()
        home.cleanup()
    return min(failed, 1)


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("linux", "windows"):
        sys.exit("usage: python3 ci/play.py {linux|windows}")
    sys.exit(main(sys.argv[1]))
