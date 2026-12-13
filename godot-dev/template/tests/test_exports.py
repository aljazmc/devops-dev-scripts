"""The files in build/ are what their names promise. Whether a game works is for
ci/play.py to find out, for Linux and Windows. Nothing here can start the build
for macOS, so these tests are all it gets."""
import pathlib
import plistlib
import struct
import subprocess
import tempfile
import unittest
import zipfile

BUILD = pathlib.Path(__file__).resolve().parent.parent / "build"

# the numbers of the processors in the formats of programs
ELF = {62: "x86_64", 183: "arm64"}
PE = {0x8664: "x86_64", 0xaa64: "arm64", 0x14c: "x86"}
MACH = {0x01000007: "x86_64", 0x0100000c: "arm64"}


def processors(file):
    """The system and the processors a program or a library is made for."""
    data = file.read_bytes()[:4096]
    if data[:4] == b"\x7fELF":
        return "linux", {ELF.get(struct.unpack_from("<H", data, 18)[0])}
    if data[:2] == b"MZ":
        start = struct.unpack_from("<I", data, 60)[0]
        return "windows", {PE.get(struct.unpack_from("<H", data, start + 4)[0])}
    if data[:4] == b"\xcf\xfa\xed\xfe":
        return "macos", {MACH.get(struct.unpack_from("<I", data, 4)[0])}
    if data[:4] == b"\xca\xfe\xba\xbe":  # one file for several processors
        count = struct.unpack_from(">I", data, 4)[0]
        return "macos", {MACH.get(struct.unpack_from(">I", data, 8 + 20 * i)[0])
                         for i in range(count)}
    return None, set()


class Exports(unittest.TestCase):

    def each(self, pattern, test):
        for file in sorted(BUILD.glob(pattern)):
            with self.subTest(file=file.name), tempfile.TemporaryDirectory() as folder:
                # <game>-<system>-<processor>
                game, _, processor = file.stem.rsplit("-", 2)
                test(file, pathlib.Path(folder), game, processor)

    def check_programs(self, folder, system, processor):
        """All programs in the folder are for the system and the processor."""
        programs = {file.name: processors(file) for file in folder.rglob("*")
                    if file.is_file() and not file.is_symlink() and processors(file)[0]}
        self.assertTrue(programs, "no program")
        expected = {"x86_64", "arm64"} if processor == "universal" else {processor}
        for name, found in programs.items():
            self.assertEqual(found, (system, expected), name)

    def test_there_are_files(self):
        files = [file for file in BUILD.glob("*") if file.is_file()]
        self.assertTrue(files, "build/ is empty")
        for file in files:
            self.assertGreater(file.stat().st_size, 0, file.name)

    def test_linux(self):
        self.each("*-linux-*.sh", self.check_linux)

    def test_windows(self):
        self.each("*-windows-*.zip", self.check_windows)

    def test_macos(self):
        self.each("*-macos-*.dmg", self.check_macos)

    def check_linux(self, file, folder, game, processor):
        # a script with an archive behind its last line
        script, archive = file.read_bytes().split(b"\n__ARCHIVE__\n", 1)
        self.assertTrue(script.startswith(b"#!/bin/sh"))
        self.assertTrue(file.stat().st_mode & 0o100, "not executable")
        subprocess.run(["tar", "-xz", "-C", folder], input=archive, check=True)
        self.assertTrue((folder / game).stat().st_mode & 0o100, "the game is not executable")
        self.check_programs(folder, "linux", processor)
        self.check_game(folder, game)

    def check_windows(self, file, folder, game, processor):
        with zipfile.ZipFile(file) as archive:
            self.assertIsNone(archive.testzip())
            archive.extractall(folder)
        self.assertEqual(len(list(folder.rglob(f"{game}.exe"))), 1)
        self.check_programs(folder, "windows", processor)
        self.check_game(folder, game)

    def check_macos(self, file, folder, game, processor):
        subprocess.run(["xorriso", "-osirrox", "on", "-indev", file, "-extract", "/", folder],
                       check=True, capture_output=True)
        self.assertEqual((folder / "Applications").readlink(), pathlib.Path("/Applications"))
        app = next(folder.glob("*.app"))
        with open(app / "Contents/Info.plist", "rb") as source:
            info = plistlib.load(source)
        self.assertTrue(info["CFBundleIdentifier"])
        program = app / "Contents/MacOS" / info["CFBundleExecutable"]
        self.assertTrue(program.stat().st_mode & 0o100, "the game is not executable")
        self.check_programs(app, "macos", processor)
        self.check_game(app, game)
        # xorriso keeps the permissions of folders, which may forbid to remove the copy
        subprocess.run(["chmod", "-R", "u+rwX", folder], check=True)

    def check_game(self, folder, game):
        """The data of the game is there: in a file of its own for macOS, and at the
        end of the program for the others. Both have the letters GDPC."""
        packs = list(folder.rglob("*.pck"))
        if packs:
            self.assertEqual(packs[0].read_bytes()[:4], b"GDPC")
            # without a signature, nothing starts on a Mac with Apple silicon
            self.assertEqual(len(list(folder.rglob("_CodeSignature/CodeResources"))), 1)
        else:
            program = next(file for file in folder.rglob(f"{game}*") if file.is_file())
            self.assertEqual(program.read_bytes()[-4:], b"GDPC")


if __name__ == "__main__":
    unittest.main()
