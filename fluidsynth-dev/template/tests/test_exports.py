"""The files in build/ are what their names promise. A missing instrument is
silence and not an error, so the tests listen too."""
import json
import pathlib
import subprocess
import unittest

import numpy as np

BUILD = pathlib.Path(__file__).resolve().parent.parent / "build"
FORMATS = ("*.flac", "*.mp3", "*.opus", "*.wav")


def probe(file):
    """The first stream of a file and its duration, as FFmpeg reads them."""
    result = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries",
         "stream=codec_type,width,height,sample_rate,channels:format=duration",
         "-of", "json", file], check=True, capture_output=True, text=True)
    data = json.loads(result.stdout)
    return data["streams"][0], float(data["format"].get("duration", 0))


def samples(file):
    """The audio of a file, decoded to float32."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", file, "-f", "f32le", "pipe:1"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.float32)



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

    def test_audio(self):
        for pattern in FORMATS:
            self.each(pattern, self.check_audio)

    def test_every_format_lasts_as_long(self):
        for name in {file.stem for file in BUILD.glob("*.*")}:
            files = [file for pattern in FORMATS for file in BUILD.glob(pattern)
                     if file.stem == name]
            lengths = [probe(file)[1] for file in files]
            if lengths:
                self.assertLess(max(lengths) - min(lengths), 0.2, name)

    def check_audio(self, file):
        stream, duration = probe(file)
        self.assertEqual(stream["codec_type"], "audio")
        self.assertEqual((stream["sample_rate"], stream["channels"]), ("48000", 2))
        self.assertGreater(duration, 1, "shorter than a second")
        peak = float(np.max(np.abs(samples(file))))
        self.assertGreater(peak, 0.05, "silence")
        self.assertLessEqual(peak, 1.0, "clipped")


if __name__ == "__main__":
    unittest.main()
