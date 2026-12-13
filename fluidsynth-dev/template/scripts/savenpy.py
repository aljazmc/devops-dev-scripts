import os
import runpy
import sys

import numpy as np

# what made the audio of run_project(), written into every export, as results
# differ by soundfont (see provenance())
MADE_BY = {}


def run_project(target):
    """Run the script of the project passed as the first argument, e.g.
    simplified/beethoven-fur-elise, whose load_project() renders and masters
    its audio, and return the audio with the output path (without extension)
    inside the root-level target directory."""
    args = sys.argv[1:]
    if not args:
        sys.exit("usage: python3 <script> <project>")
    project = args[0]
    project_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), project)
    script = os.path.join(project_dir, project.rsplit("-", 1)[-1] + ".py")
    if not os.path.isfile(script):
        sys.exit(f"project not found: {project_dir}")
    namespace = runpy.run_path(script)
    MADE_BY.update(project=project, seed=namespace.get("SEED"))
    return namespace["load_project"](target)


audio, output = run_project("npy")

np.save(output + ".npy", audio)
