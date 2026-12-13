import os
import runpy
import subprocess
import sys


def project_script():
    """The script of the project named by the PROJECT environment variable,
    which builds its SVG document: scripts/<theme>-<name>/<name>.py."""
    project = os.environ.get("PROJECT")
    if not project:
        sys.exit("usage: PROJECT=<project> python3 <script>")
    script = os.path.join(os.path.dirname(os.path.abspath(__file__)), project,
                          project.rsplit("-", 1)[-1] + ".py")
    if not os.path.isfile(script):
        sys.exit(f"project not found: {os.path.dirname(script)}")
    return script


def export(document, filepath, extension=None, **settings):
    """Run an Inkscape export non-interactively, piping the document in.

    extension is the output extension id, needed when several extensions
    write the same file type (e.g. DXF R12 and R14). Keyword arguments are
    --export-* options, with "_" standing for "-", e.g. text_to_path=True
    adds "--export-text-to-path" and dpi=300 adds "--export-dpi=300".
    """
    args = ["inkscape", "--pipe", "--export-overwrite",
            f"--export-filename={filepath}"]
    if extension:
        args.append(f"--export-extension={extension}")
    for key, value in settings.items():
        option = "--export-" + key.replace("_", "-")
        args.append(option if value is True else f"{option}={value}")

    if os.path.exists(filepath):
        os.remove(filepath)

    # Inkscape exits with 0 even when an export fails, so check the file
    result = subprocess.run(args, input=document.encode(), capture_output=True,
                            check=False)
    if result.returncode != 0 or not os.path.isfile(filepath):
        sys.exit(f"inkscape export failed for {filepath}:\n"
                 + result.stderr.decode(errors="replace"))


document, output = runpy.run_path(project_script())["load_project"]("svg")

export(document, output + ".svg",
       extension="org.inkscape.output.svg.inkscape")
