"""Puts the files of build/ on the website and writes its page:
python3 ci/gallery.py <build> <site>

The CI builds only what changed, so the files of the other projects stay."""
import html
import pathlib
import shutil
import subprocess
import sys
from urllib.parse import quote

IMAGES = {".avif", ".gif", ".jpg", ".png", ".svg", ".webp"}
AUDIO = {".flac", ".mp3", ".ogg", ".opus", ".wav"}
VIDEO = {".mp4", ".webm"}

STYLE = """
body { font: 16px/1.5 system-ui, sans-serif; margin: 2rem auto; max-width: 70rem;
       padding: 0 1rem; color-scheme: light dark; }
main { display: grid; gap: 2rem; grid-template-columns: repeat(auto-fit, minmax(20rem, 1fr)); }
img, video { max-width: 100%; background: white; } audio { width: 100%; }
h2 { font-size: 1rem; overflow-wrap: anywhere; } footer { margin-top: 3rem; opacity: .7; }
"""


def projects():
    """The names of the outputs: the folder of every project, or its path with
    hyphens if it is in a subfolder, as some repositories write it."""
    scripts = pathlib.Path("scripts")
    folders = [path.parent for path in scripts.glob("**/*.py")
               if path.stem == path.parent.name.rsplit("-", 1)[-1]]
    return ({folder.name for folder in folders}
            | {"-".join(folder.relative_to(scripts).parts) for folder in folders})


def preview(files):
    """The files a browser can show, the smaller formats first."""
    for kinds, tag in ((VIDEO, '<video src="{0}" controls loop muted></video>'),
                       (IMAGES, '<img src="{0}" alt="">'),
                       (AUDIO, '<audio src="{0}" controls></audio>')):
        shown = [file for file in files if file.suffix in kinds]
        if shown:
            smallest = min(shown, key=lambda file: file.stat().st_size)
            return tag.format(quote(f"files/{smallest.name}"))
    return ""


def page(files, commit):
    sections = []
    for name in sorted({file.stem for file in files}):
        mine = sorted(file for file in files if file.stem == name)
        links = " · ".join(f'<a href="{quote(f"files/{file.name}")}">'
                           f"{html.escape(file.suffix[1:])}</a>" for file in mine)
        sections.append(f"<section>{preview(mine)}<h2>{html.escape(name)}</h2>"
                        f"<p>{links}</p></section>")
    return (f'<!doctype html><html lang="en"><meta charset="utf-8">'
            f'<meta name="viewport" content="width=device-width">'
            f"<title>Gallery</title><style>{STYLE}</style><h1>Gallery</h1>"
            f"<main>{''.join(sections)}</main>"
            f"<footer>Deployed from {html.escape(commit)}</footer></html>\n")


def main(build, site):
    folder = site / "files"
    folder.mkdir(parents=True, exist_ok=True)
    for file in build.rglob("*"):
        if file.is_file():
            shutil.copy(file, folder / file.name)

    known = projects()
    for file in folder.iterdir():
        if file.stem not in known:  # the project is gone
            file.unlink()

    commit = subprocess.run(["git", "log", "-1", "--format=%h %s"], check=True,
                            capture_output=True, text=True).stdout.strip()
    # the page is replaced at once, so no visitor gets half of it
    new = site / "index.html.new"
    new.write_text(page(list(folder.iterdir()), commit), encoding="utf-8")
    new.replace(site / "index.html")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: python3 ci/gallery.py <build> <site>")
    main(pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]))
