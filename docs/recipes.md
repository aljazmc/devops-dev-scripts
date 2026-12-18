# Recipes

Examples to copy. They are for `libreoffice-dev`; in the others, change the names and the
formats. Run the commands in the directory of the environment, and put changes of the
repository on a branch, as in [your first change](first-change.md). The ones for games are
[on their own page](games.md#recipes), and so are those for
[websites](websites.md).

- [Protect `main`](#protect-main)
- [Use a secret](#use-a-secret)
- [Check a release](#check-a-release)
- [Add a format to the CI](#add-a-format-to-the-ci)
- [Compare two versions of the software](#compare-two-versions-of-the-software)
- [Run a workflow without the forge](#run-a-workflow-without-the-forge)
- [Run more jobs at once](#run-more-jobs-at-once)
- [Ask the API](#ask-the-api)
- [Take your work back to GitHub](#take-your-work-back-to-github)
- [Back up and restore](#back-up-and-restore)
- [Update the images](#update-the-images)
- [Work in VS Code or another editor](#work-in-vs-code-or-another-editor)

## Protect `main`

Nobody pushes to `main` any more, not even you, and a pull request can only be merged when
the CI is green:

```sh
./project.sh run bash -c 'curl --fail-with-body --user "$FORGE_USER:$FORGE_PASSWORD" \
    --header "Content-Type: application/json" \
    --data "{ \"rule_name\": \"main\", \"enable_push\": false,
              \"enable_status_check\": true, \"status_check_contexts\": [\"ci / *\"] }" \
    "$FORGE_URL/api/v1/repos/$FORGE_USER/libreoffice-scripts/branch_protections"'
```

Or with the mouse: *Settings → Branches* of the repository. A push now says `pre-receive
hook declined`, and the merge of a red pull request `Not all required status checks
successful`.

## Use a secret

A token for another service belongs neither in the repository nor in the log. Add it at
*Settings → Actions → Secrets* of the repository, as `WEBHOOK` for example, and pass it
only to the step that needs it:

```yaml
      - if: failure()
        env:
          WEBHOOK: ${{ secrets.WEBHOOK }}
        run: curl --fail --silent --data "The CI of $GITHUB_REF_NAME failed" "$WEBHOOK"
```

The log shows `***` in its place. Don't write `${{ secrets.WEBHOOK }}` into `run:` itself:
it would become part of the script, with every special character in it.

The token of the job, `${{ github.token }}`, is there without any setup. The workflow
`release` uses it, and it ends with the job.

## Check a release

`./project.sh start` makes a key once, `release.key`, and gives it to the forge as the
secret `SIGNING_KEY` of your user. The workflow `release` signs `SHA256SUMS` with it. Who
has the files of a release and your `release.pub` checks that they come from you:

```sh
openssl pkeyutl -verify -pubin -inkey release.pub -rawin -in SHA256SUMS -sigfile SHA256SUMS.sig
sha256sum --check SHA256SUMS
```

Hand `release.pub` out, keep `release.key`: a new one would make the old signatures
useless to check. `./project.sh clean` removes both. The secret reaches every workflow that
asks for it, on any branch, so see [what is not protected](security.md#what-is-not-protected).

## Add a format to the CI

The template has a few formats. To add, say, EPUB:

1. Copy the exporter from
   [libreoffice-scripts](https://github.com/aljazmc/libreoffice-scripts) to
   `scripts/exportepub.py`.
2. Add `epub` to `FORMATS` in `project.sh`, and to the `matrix` in
   `.forgejo/workflows/ci.yml`.
3. Add a test to `tests/test_exports.py`. An EPUB is a ZIP file that begins with the file
   `mimetype`:

   ```python
       def test_epub(self):
           self.each("*.epub", self.check_epub)

       def check_epub(self, file):
           with zipfile.ZipFile(file) as book:
               self.assertEqual(book.namelist()[0], "mimetype")
               self.assertEqual(book.read("mimetype"), b"application/epub+zip")
   ```

4. `./project.sh check epub`

## Compare two versions of the software

Does your project work with another version too? The profile has an Alpine variant of every
image, often with a different version of the program. Add
`.forgejo/workflows/compare.yml`:

```yaml
name: compare

on: [pull_request]

jobs:
  alpine:
    runs-on: toolbox
    container:
      image: aljazmc/libreoffice-alpine
    steps:
      ## this image has no git and no Node.js, so no actions: the forge packs the files
      - run: wget -qO- "$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/archive/$GITHUB_SHA.tar.gz" | tar -xz --strip-components 1
      - run: ./project.sh all pdf
      - run: python3 -m unittest -v tests/test_exports.py
```

It also shows what `checkout` does for you, and that a job works without git. The
image has no tag here, so it is always the newest: for a comparison that's the point, for
everything else pin it.

## Run a workflow without the forge

For work on the workflow itself, a push for every try is slow.

**With [act](https://github.com/nektos/act)**, which is made for GitHub but reads the same
files, in the repository:

```sh
cd workspace/libreoffice-scripts
act workflow_dispatch --workflows .forgejo/workflows/full.yml \
    --platform toolbox=libreoffice-dev/toolbox --pull=false --container-options --user=root
```

**With the runner of Forgejo**, from the image you have already:

```sh
docker run --rm --group-add "$(stat --format %g /var/run/docker.sock)" \
    --volume /var/run/docker.sock:/var/run/docker.sock \
    --volume "$PWD/workspace/libreoffice-scripts:/repo" --workdir /repo \
    libreoffice-dev/forge forgejo-runner exec --event workflow_dispatch \
    --workflows .forgejo/workflows/full.yml --image libreoffice-dev/toolbox \
    --container-opts --user=root
```

Both take your files as they are, uncommitted changes included: `checkout` sees the
repository and does nothing. Workflows that need the forge or the volume `/ci`, for
`ci/store.sh` or releases, can't run like this.

## Run more jobs at once

Change `.env`, then run `./project.sh start`:

```sh
RUNNER_CAPACITY=4
JOB_CPUS=2
JOB_MEMORY=3g
```

Multiply before you do: 4 jobs with 3 GB each may need 12 GB. More jobs with fewer CPUs
each help if there are many short ones, as here. A single long render wants the opposite.

## Ask the API

All that the forge shows is in its API, described at `/api/swagger` on the forge. The
toolbox has `curl`, `jq`, the address and the password:

```sh
## the last runs and how they ended
./project.sh run bash -c 'curl --silent --user "$FORGE_USER:$FORGE_PASSWORD" \
    "$FORGE_URL/api/v1/repos/$FORGE_USER/libreoffice-scripts/actions/tasks?limit=10" |
    jq --raw-output ".workflow_runs[] | [.status, .workflow_id, .name] | @tsv"'

## start the full build now
./project.sh run bash -c 'curl --fail-with-body --user "$FORGE_USER:$FORGE_PASSWORD" \
    --header "Content-Type: application/json" --data "{ \"ref\": \"main\" }" \
    "$FORGE_URL/api/v1/repos/$FORGE_USER/libreoffice-scripts/actions/workflows/full.yml/dispatches"'
```

## Take your work back to GitHub

`import` never changes the original. To get a branch from the workspace into it, fetch:

```sh
cd ~/Projects/libreoffice-scripts
git fetch ~/Projects/devops-dev-scripts/libreoffice-dev/workspace/libreoffice-scripts feat/invoice
git switch -c feat/invoice FETCH_HEAD
```

The workflows run on GitHub with few changes:

| Here | On GitHub |
| --- | --- |
| `.forgejo/workflows/` | `.github/workflows/`; Forgejo reads that too if there is no `.forgejo/workflows/` |
| `runs-on: toolbox` | `runs-on: ubuntu-latest`, and `container: aljazmc/libreoffice-debian:…`; git, curl and jq have to be installed in a step |
| `checkout` | `actions/checkout` |
| `ci/store.sh restore`, `save` | `actions/cache` |
| `ci/store.sh put`, `get` | `actions/upload-artifact`, `actions/download-artifact` |
| `ci/release.sh` | `gh release create "$GITHUB_REF_NAME" build/*`, as the API differs |
| the volume of the website | GitHub Pages, with `actions/deploy-pages` |

The scripts in `ci/` and the tests stay as they are, except for `ci/release.sh` and
`ci/store.sh`. That's
what they are for.

## Back up and restore

The forge is one volume, with the repositories, pull requests, releases and the secrets
that encrypt the rest. Your password is in `.env`, and the key of the releases in
`release.key`. Stop the forge first, so that its
database is at rest:

```sh
./project.sh stop
docker run --rm --user root --volume libreoffice-dev_forge:/data:ro \
    --volume "$PWD:/backup" --entrypoint tar libreoffice-dev/forge \
    -czf /backup/workspace/forge.tar.gz -C /data .
cp workspace/forge.tar.gz .env release.key release.pub ~/backups/     # anywhere outside this directory
./project.sh start
```

To restore it, on this computer or another, after a `clean`:

```sh
cp ~/backups/.env ~/backups/release.key ~/backups/release.pub .
docker volume create libreoffice-dev_forge
docker run --rm --user root --volume libreoffice-dev_forge:/data \
    --volume ~/backups:/backup:ro --entrypoint tar \
    aljazmc/actions-alpine:3.25.1-20261217 -xzpf /backup/forge.tar.gz -C /data
./project.sh start
```

Docker Compose warns that it didn't create the volume, which is true and harmless. `start`
clones your repository from the forge again. On another computer, correct the last three
lines of `.env`, as your user may have other numbers there.

Websites have a database as well, with [a backup of its own](websites.md#backups).

A backup that was never restored is a hope. Try it once.

## Update the images

The versions are pinned in `images/*.Dockerfile` and `docker-compose.yml`, so nothing
changes until you want it to. To move to a newer one:

1. Look up the newest tag with a date at
   [hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc), and its digest:

   ```sh
   docker buildx imagetools inspect aljazmc/libreoffice-debian:26.8.3.1-20261218
   ```

2. Change the tag **and** the digest. Docker uses the digest; the tag is for people.
3. `./project.sh start`, then start the workflow `full` on the forge: a new version of the
   software is the most likely thing to change your results.

[Renovate](alternatives.md#updates) can do the first two steps for you.

## Work in VS Code or another editor

Edit the files in `workspace/` directly, they belong to you. To give the editor the Python,
Ruff and ShellCheck of the toolbox too, VS Code can work inside the container. Put this in
`workspace/libreoffice-scripts/.devcontainer/devcontainer.json`, and choose *Reopen in
Container*:

```json
{
    "image": "libreoffice-dev/toolbox",
    "customizations": {
        "vscode": { "extensions": ["charliermarsh.ruff", "timonwong.shellcheck"] }
    }
}
```

This is the one recipe here that isn't tested, and it needs the extension *Dev
Containers*. Use `./project.sh git` outside for pushes, as that container doesn't know the
forge.
