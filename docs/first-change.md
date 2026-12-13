# Your first change

One change, all the way: from an idea to a release. It takes about a quarter of an hour.
The example is `libreoffice-dev`; in the others only the names differ. In those for games, a
project is a folder in `games/` instead of `scripts/`. For websites, read
[their example](websites.md#a-change-with-a-database) instead of steps 2 to 6.

```sh
cd libreoffice-dev
./project.sh start
```

## 1. Look at what is there

`start` made a repository of [`template/`](../libreoffice-dev/template) in
`workspace/libreoffice-scripts`, and pushed it to the forge. That push started the first
run. Wait for it:

```sh
./project.sh ci
```

```
success  ci / build (docx) (push)  Successful in 8s
success  ci / build (pdf) (push)   Successful in 8s
success  ci / build (png) (push)   Successful in 5s
success  ci / deploy (push)        Successful in 4s
success  ci / lint (push)          Successful in 4s
```

The same is on the forge, with the logs. `start` printed its address and your password.

## 2. Make a branch, and a change

```sh
./project.sh git switch -c feat/invoice
cd workspace/libreoffice-scripts/scripts
cp -r letter-welcome-onepage invoice-bakery-onepage
cd ../../..
```

Now open `workspace/libreoffice-scripts/scripts/invoice-bakery-onepage/onepage.py` in your
editor, and change the `TITLE` to `Invoice`.

## 3. Check it before anyone sees it

```sh
./project.sh check
```

This runs the linters, builds the projects you changed, and tests the files, in the same
image as the CI. It is the cheapest place to find a mistake. Look at the result too, as no
test knows if it is beautiful: `build/` is in your repository.

## 4. Commit

```sh
./project.sh git add --all
./project.sh git commit -m "Added invoice"
```

That fails, on purpose:

```
Not a Conventional Commit, such as "feat: add an invoice": Added invoice
```

A hook of git checks the messages, because the release notes are made of them.

```sh
./project.sh git commit -m "feat: add an invoice of a bakery"
```

## 5. Open a pull request

```sh
./project.sh pr
./project.sh ci
```

The run builds your project only, not the letter: see [how it
decides](how-it-works.md#only-what-changed). `deploy` is skipped, as this isn't `main`.

## 6. Break it

Seeing a red run once, on purpose, takes the fear out of the next one. Put a mistake in
your script that the linters don't see, such as an `&` in front of `<text:p` in the
function `paragraph`:

```python
    return f'&<text:p text:style-name="{style}">{escape(text)}</text:p>'
```

```sh
./project.sh git commit -am "fix: break the document"
./project.sh git push
./project.sh ci
```

`ci` shows the end of the log of each job that failed, and exits with 1. Here the exporter
can't read the document, as it isn't valid XML. Remove the `&`, commit with `fix: repair
the document`, push, and the pull request is green again.

## 7. Merge

Open the pull request on the forge, look at the tab *Files changed* as a reviewer would,
and choose *Squash commit*: `main` gets one commit, without your detours.

```sh
./project.sh git switch main
./project.sh git pull
./project.sh ci
```

Now `deploy` runs too. Reload the website: the invoice is there, next to the letter.

## 8. Release

```sh
./project.sh git tag v1.0.0
./project.sh git push origin v1.0.0
```

The workflow `release` builds every document again, and after a moment there is a release
on the forge with the PDF files, their checksums, and notes made of the commits.

That's all of it. The [exercises](exercises.md) go on from here, and [how it
works](how-it-works.md) explains what happened behind the commands.
