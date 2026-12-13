# libreoffice-dev

Documents made by Python scripts and converted by LibreOffice, with a forge, a CI and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Forge | http://libreoffice-dev.localhost:3005 |
| Runs of the CI | http://libreoffice-dev.localhost:3005/dev/libreoffice-scripts/actions |
| Website, deployed from `main` | http://libreoffice-dev.localhost:8085 |

The user is `dev`. `start` prints the password, and it is in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.

## The project

`start` makes the repository `workspace/libreoffice-scripts` of [`template/`](template), in the
style of [libreoffice-scripts](https://github.com/aljazmc/libreoffice-scripts):

| | |
| --- | --- |
| [`scripts/letter-welcome-onepage/`](template/scripts/letter-welcome-onepage) | the example: a letter on one page |
| `scripts/export<format>.py` | one exporter for each format |
| `project.sh` | `./project.sh {all\|<project>} {all\|<format>}` builds files into `build/` |
| `ci/`, `tests/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

The formats are `docx`, `pdf`, `png`, and `odf` for the document itself.

```sh
./project.sh run ./project.sh all pdf                # build, without the CI
./project.sh shell                                    # or look around in the toolbox
```

A second project is a copy of the first. The script has the name of the folder's last part:

```sh
./project.sh shell
cp -r scripts/letter-welcome-onepage scripts/invoice-bakery-onepage
./project.sh invoice-bakery-onepage pdf
```

To work on the real one instead, import it. It becomes a repository of its own here, and
the original stays as it is:

```sh
./project.sh import https://github.com/aljazmc/libreoffice-scripts.git real
REPO=real ./project.sh ci
```

## LibreOffice in a CI

**One profile for each export.** Two LibreOffice with the same profile don't run side by
side: the second one hands its work to the first and exits. The exporters start each with
`-env:UserInstallation=` and a directory of its own, so they don't get in each other's way.

**LibreOffice exits with 0 even if a conversion fails**, so the exporters check that there
is a file, and the tests open it.

**Fonts decide how many pages you have.** If a font is missing, another one is taken, the
lines break elsewhere, and one page becomes two. `project.sh` warns about fonts that
`DESIGN` names and the toolbox doesn't have. The tests count the pages: `onepage`,
`twopages` and `fourpages` at the end of a name are promises. They check that the PDF
brings its fonts, too.

**The source is XML that a script writes**, not a document that somebody saved. So a pull
request shows what changed. An ODT or DOCX in git is a ZIP file, and its diff says
"binary files differ".

**What the CI builds:** `pdf`, `png` and `docx` for every change.

### Alternatives

- **[`aljazmc/libreoffice-alpine`](https://hub.docker.com/r/aljazmc/libreoffice-alpine)** for
  a [comparison](../docs/recipes.md#compare-two-versions-of-the-software).
- **[Typst](https://typst.app/)** or **[LaTeX](https://www.latex-project.org/)** if you
  only need PDF: made to be written as text, and Typst is done in a blink.
- **[Pandoc](https://pandoc.org/)** to turn Markdown into Word, PDF and more, if the design
  is not so important.
- **[`aljazmc/chromium-debian`](https://hub.docker.com/r/aljazmc/chromium-debian)** prints
  HTML and CSS to PDF, for those who think in web pages.

## Images

| Image | Made of |
| --- | --- |
| `libreoffice-dev/toolbox` | [`aljazmc/libreoffice-debian`](https://hub.docker.com/r/aljazmc/libreoffice-debian) 26.8.3.1, git, curl and jq from Debian, and Node.js from [`aljazmc/actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian) |
| `libreoffice-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

In the toolbox are LibreOffice, free fonts, Poppler (`pdfinfo`, `pdffonts`, `pdftotext`), Python 3 with Pillow and pytest, ShellCheck and Ruff. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`: you
and the CI get it at the same moment.

## License

The files here are under the [MIT license](../LICENSE). LibreOffice is under the
[MPL-2.0](https://www.libreoffice.org/about-us/licenses/).
