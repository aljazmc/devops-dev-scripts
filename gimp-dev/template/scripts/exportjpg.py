import os
import runpy
import sys

import gi

gi.require_version("Gimp", "3.0")

from gi.repository import Gimp, Gio, GObject


def project_script():
    """The script of the project named by the PROJECT environment variable,
    which builds its image: scripts/<theme>-<name>/<name>.py, from the root of
    the repository, where project.sh runs GIMP."""
    project = os.environ.get("PROJECT")
    if not project:
        sys.exit("usage: PROJECT=<project> gimp-console-3.0 -i "
                 "--batch-interpreter=python-fu-eval -b - --quit < <script>")
    script = os.path.join(os.path.abspath("scripts"), project,
                          project.rsplit("-", 1)[-1] + ".py")
    if not os.path.isfile(script):
        sys.exit(f"project not found: {os.path.dirname(script)}")
    return script


def int32_array(values):
    value = GObject.Value(Gimp.Int32Array)
    Gimp.value_set_int32_array(value, values)
    return value.get_boxed()


def export(procedure, image, filepath, **settings):
    """Run a file export (or save) procedure non-interactively.

    Keyword arguments are procedure settings, with "_" standing for "-",
    e.g. include_exif=True sets "include-exif". Lists become int32 arrays.
    """
    proc = Gimp.get_pdb().lookup_procedure(procedure)
    config = proc.create_config()
    config.set_property("run-mode", Gimp.RunMode.NONINTERACTIVE)
    config.set_property("image", image)
    config.set_property("file", Gio.File.new_for_path(filepath))
    for key, value in settings.items():
        if isinstance(value, list):
            value = int32_array(value)
        config.set_property(key.replace("_", "-"), value)

    result = proc.run(config)
    if result.index(0) != Gimp.PDBStatusType.SUCCESS:
        sys.exit(f"{procedure} failed for {filepath}: {result.index(0)}")

    image.delete()


image, output = runpy.run_path(project_script())["load_project"]("build")

export("file-jpeg-export", image, output + ".jpg",
       quality=0.9,
       optimize=True,
       progressive=True)
