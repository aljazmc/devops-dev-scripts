"""Puts the files of build/ on the website and writes its page:
python3 ci/gallery.py <build> <site>

The CI builds only what changed, so the files of the other games stay."""
import html
import pathlib
import shutil
import subprocess
import sys
from urllib.parse import quote

SYSTEMS = {"linux": "Linux", "windows": "Windows", "macos": "macOS"}

STYLE = """
body { font: 16px/1.5 system-ui, sans-serif; margin: 2rem auto; max-width: 70rem;
       padding: 0 1rem; color-scheme: light dark; }
figure { display: inline-block; margin: 0 1rem 1rem 0; width: min(100%, 30rem); }
img { max-width: 100%; } footer { margin-top: 3rem; opacity: .7; }
"""


def split(file, games):
    """The game, the system and the processor in <game>-<system>[-<processor>].<ext>;
    nothing if it is none of ours, such as a file of a game that is gone."""
    for game in games:
        system, _, processor = file.stem.removeprefix(f"{game}-").partition("-")
        if file.stem.startswith(f"{game}-") and system in SYSTEMS:
            return game, system, processor
    return None


def section(game, files):
    pictures, downloads = [], []
    for file, system, processor in files:
        address = quote(f"files/{file.name}")
        if file.suffix == ".png":
            pictures.append(f'<figure><img src="{address}" alt=""><figcaption>as it runs on '
                            f"{SYSTEMS[system]}</figcaption></figure>")
        else:
            size = file.stat().st_size / 1e6
            downloads.append(f'<li><a href="{address}">{SYSTEMS[system]}, {processor}</a> '
                             f"({file.suffix[1:]}, {size:.0f} MB)</li>")
    return (f"<section><h2>{html.escape(game)}</h2>{''.join(pictures)}"
            f"<ul>{''.join(downloads)}</ul></section>")


def page(files, games, commit):
    sections = []
    for game in games:
        mine = [(file, *split(file, games)[1:]) for file in sorted(files)
                if split(file, games)[0] == game]
        if mine:
            sections.append(section(game, mine))
    return (f'<!doctype html><html lang="en"><meta charset="utf-8">'
            f'<meta name="viewport" content="width=device-width">'
            f"<title>Games</title><style>{STYLE}</style><h1>Games</h1>"
            f"<main>{''.join(sections)}</main>"
            f"<footer>Deployed from {html.escape(commit)}</footer></html>\n")


def main(build, site):
    folder = site / "files"
    folder.mkdir(parents=True, exist_ok=True)
    # the longest names first: "stars-two" is not a build of "stars"
    games = sorted((path.name for path in pathlib.Path("games").iterdir() if path.is_dir()),
                   key=lambda name: (-len(name), name))
    for file in build.rglob("*"):
        if file.is_file() and split(file, games):
            shutil.copy(file, folder / file.name)
    for file in folder.iterdir():
        if not split(file, games):
            file.unlink()

    commit = subprocess.run(["git", "log", "-1", "--format=%h %s"], check=True,
                            capture_output=True, text=True).stdout.strip()
    # the page is replaced at once, so no visitor gets half of it
    new = site / "index.html.new"
    new.write_text(page(list(folder.iterdir()), games, commit), encoding="utf-8")
    new.replace(site / "index.html")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: python3 ci/gallery.py <build> <site>")
    main(pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]))
