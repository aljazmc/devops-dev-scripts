import os
import runpy
import subprocess
import sys

RATE = 48000
CHANNELS = 2
SOUNDFONT = os.environ.get("SOUNDFONT", "/usr/share/sounds/sf2/FluidR3_GM.sf2")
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


def provenance():
    """What made the audio, to rebuild it: the soundfont, and the project and
    seed of run_project(), e.g. "fluidsynth-scripts simplified/beethoven-fur-elise,
    seed 1810, soundfont FluidR3_GM.sf2"."""
    parts = ["fluidsynth-scripts"]
    if MADE_BY.get("project"):
        parts[0] += " " + MADE_BY["project"]
    if MADE_BY.get("seed") is not None:
        parts.append(f"seed {MADE_BY['seed']}")
    parts.append(f"soundfont {os.path.basename(SOUNDFONT)}")
    return ", ".join(parts)


def ffmpeg_export(audio, path, *args):
    """Encode float32 stereo audio with ffmpeg; args select codec/options. The
    comment of the file says what made it (see provenance()), in the formats
    whose container has one."""
    subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
         "-f", "f32le", "-ar", str(RATE), "-ac", str(CHANNELS), "-i", "pipe:0",
         *args, "-metadata", f"comment={provenance()}", path],
        input=audio.astype("<f4").tobytes(), check=True
    )


audio, output = run_project("build")

ffmpeg_export(audio, output + ".flac", "-c:a", "flac", "-sample_fmt", "s32", "-bits_per_raw_sample", "24")
