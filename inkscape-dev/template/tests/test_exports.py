"""The files in build/ are what their names promise. Inkscape exits with 0
even if an export fails, so the tests open every one of them."""
import pathlib
import re
import unittest

from PIL import Image

BUILD = pathlib.Path(__file__).resolve().parent.parent / "build"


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
        for pattern in ("*.png", "*.webp"):
            self.each(pattern, self.check_picture)

    def check_picture(self, file):
        with Image.open(file) as image:
            image.load()  # a truncated file opens, but doesn't load
            self.assertEqual(image.size, (1920, 1080))
            colors = image.convert("RGB").getcolors(2 ** 24)
        self.assertGreater(len(colors), 1, "one colour only")

    def test_pdf(self):
        self.each("*.pdf", self.check_pdf)

    def check_pdf(self, file):
        data = file.read_bytes()
        self.assertTrue(data.startswith(b"%PDF-"))
        self.assertIn(b"%%EOF", data[-32:], "truncated")
        self.assertTrue(re.search(rb"/MediaBox|/ObjStm", data), "no page")


if __name__ == "__main__":
    unittest.main()
