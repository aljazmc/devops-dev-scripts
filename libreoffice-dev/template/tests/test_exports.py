"""The files in build/ are what their names promise. LibreOffice may exit with 0
and leave a broken or an empty file, so the tests open every one of them."""
import pathlib
import re
import subprocess
import unittest
import zipfile

from PIL import Image

BUILD = pathlib.Path(__file__).resolve().parent.parent / "build"
PAGES = {"onepage": 1, "twopages": 2, "fourpages": 4}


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

    def test_pdf(self):
        self.each("*.pdf", self.check_pdf)

    def test_png(self):
        self.each("*.png", self.check_png)

    def test_docx(self):
        self.each("*.docx", self.check_docx)

    def check_pdf(self, file):
        info = subprocess.run(["pdfinfo", file], check=True, text=True,
                              capture_output=True).stdout
        pages = int(re.search(r"^Pages:\s+(\d+)", info, re.MULTILINE)[1])
        self.assertEqual(pages, PAGES.get(file.stem.rsplit("-", 1)[-1], pages),
                         "not the number of pages its name promises")

        fonts = subprocess.run(["pdffonts", file], check=True, text=True,
                               capture_output=True).stdout.splitlines()[2:]
        self.assertTrue(fonts, "no text")
        for font in fonts:
            # the columns from the right: object, id, unicode, subset, embedded
            self.assertEqual(font.split()[-5], "yes", f"not embedded: {font}")

    def check_png(self, file):
        with Image.open(file) as image:
            self.assertGreaterEqual(min(image.size), 1000, "too small to read")
            colors = image.convert("RGB").getcolors(2 ** 24)
        self.assertGreater(len(colors), 1, "an empty page")

    def check_docx(self, file):
        with zipfile.ZipFile(file) as document:
            self.assertIsNone(document.testzip())
            self.assertIn(b"<w:t", document.read("word/document.xml"))


if __name__ == "__main__":
    unittest.main()
