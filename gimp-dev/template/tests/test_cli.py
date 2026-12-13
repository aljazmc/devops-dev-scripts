"""project.sh turns down what it doesn't know, without starting an export."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent


class CommandLine(unittest.TestCase):

    def test_bad_input_prints_the_usage(self):
        for args in ([], ["all"], ["all", "nosuchformat"], ["nosuchproject", "png"]):
            with self.subTest(args=args):
                result = subprocess.run(["./project.sh", *args], cwd=ROOT, text=True,
                                        capture_output=True, check=False)
                self.assertEqual(result.returncode, 1)
                self.assertIn("You should use", result.stderr)


if __name__ == "__main__":
    unittest.main()
