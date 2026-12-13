"""The files in build/ are what their names promise. A scene without a light or
a camera renders without an error, so the tests look at the pixels too."""
import json
import pathlib
import struct
import subprocess
import unittest

import numpy as np

BUILD = pathlib.Path(__file__).resolve().parent.parent / "build"


def probe(file):
    """The first stream of a file and its duration, as FFmpeg reads them."""
    result = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries",
         "stream=codec_type,width,height,sample_rate,channels:format=duration",
         "-of", "json", file], check=True, capture_output=True, text=True)
    data = json.loads(result.stdout)
    return data["streams"][0], float(data["format"].get("duration", 0))


def pixels(file, size):
    """The first picture of a file, as an array of RGB values."""
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", file, "-frames:v", "1", "-f", "rawvideo",
         "-pix_fmt", "rgb24", "pipe:1"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(size[1], size[0], 3)



class Exports(unittest.TestCase):

    def each(self, pattern, test):
        for file in sorted(BUILD.glob(pattern)):
            with self.subTest(file=file.name):
                test(file)

    def test_there_are_files(self):
        files = [file for file in BUILD.glob("*") if file.is_file()]
        self.assertTrue(files, "build/ is empty")
        for file in files:
            self.assertGreater(file.stat().st_size, 0, file.name)

    def test_pictures(self):
        for pattern in ("*.png", "*.webp", "*.mp4"):
            self.each(pattern, self.check_picture)

    def test_mp4(self):
        self.each("*.mp4", self.check_mp4)

    def test_glb(self):
        self.each("*.glb", self.check_glb)

    def check_picture(self, file):
        stream, _ = probe(file)
        size = stream["width"], stream["height"]
        self.assertEqual(size, (1920, 1080))
        self.assertGreater(pixels(file, size).std(), 2, "one colour only")

    def check_mp4(self, file):
        self.assertGreater(probe(file)[1], 1, "shorter than a second")

    def check_glb(self, file):
        data = file.read_bytes()
        magic, version, length = struct.unpack_from("<4sII", data)
        self.assertEqual((magic, version, length), (b"glTF", 2, len(data)))
        size, kind = struct.unpack_from("<I4s", data, 12)
        self.assertEqual(kind, b"JSON")
        self.assertTrue(json.loads(data[20:20 + size]).get("meshes"), "no meshes")


if __name__ == "__main__":
    unittest.main()
