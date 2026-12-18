# joomla-dev

A website built with Joomla and MariaDB, with a dedicated forge, CI, development site and production website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://joomla-dev.localhost:8091 |
| Dev site, with your files | http://dev.joomla-dev.localhost:8191 |
| phpMyAdmin, for the database | http://admin.joomla-dev.localhost:8291 |
| Forge | http://joomla-dev.localhost:3011 |
| CI runs | http://joomla-dev.localhost:3011/dev/joomla-site/actions |

The administrator `dev` logs in at `/administrator/`. `start` prints the passwords, and they are in `.env`.

All commands are listed in the [main README](../README.md#commands), and [your first
change](../docs/first-change.md) walks through them step by step.
[Websites](../docs/websites.md) covers this page in more detail: deployments, migrations,
rollbacks and backups.

## The project

`start` creates the repository `workspace/joomla-site` from [`template/`](template), a guestbook:

| | |
| --- | --- |
| `component/` | the component `com_guestbook`: form, table and style |
| `configuration.php` | all settings of Joomla; the database and secrets come from the environment |
| `bin/` | finds out if Joomla is installed, and makes the guestbook the start page |
| `joomla/` | Joomla itself, with links to the files above. Not in git |
| `tests/` | the rules, with a database |
| `ci/app.sh` | the only script that knows Joomla: how to install, check, build and run it |
| `ci/e2e.py` | exercises the finished website as a visitor would; identical in all website environments |
| `ci/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

To change a table, add a file to `component/admin/sql/updates/mysql/`, apply the same change
to `install.sql`, and raise `<version>` in `component/admin/guestbook.xml` to the file's
name. Then, on the dev site:

```sh
./site.sh run ci/app.sh setup
./site.sh run php joomla/cli/joomla.php list       # what else Joomla can do
```

## Joomla in a CI

**Joomla is not a Composer package.** `ci/app.sh` downloads one version and verifies its
checksum. To upgrade, change both lines there and let the CI test the result.
`composer audit` does not cover Joomla, so follow the [security
announcements](https://developer.joomla.org/security-centre.html) yourself. A Joomla upgrade
has not yet been tested here.

**The repository contains only your code.** Symbolic links place it inside Joomla, so a
change appears on the dev site immediately.

**The installer is kept outside.** Joomla redirects every visitor to `installation/` if that
directory exists, so the installer is kept elsewhere and moved in only while `setup` needs
it.

**Only table changes are applied.** `maintenance:database --fix` compares the tables with
the files in `sql/updates/` and repairs them. It understands `ALTER TABLE` and similar
statements, but skips `UPDATE`.

**Third-party extensions** cannot be installed through the browser, as the next deployment
removes their files. Add them to the repository like the component, with a link in
`ci/app.sh`. This requires more work than in the other environments and has not been tested
here.

**Settings**: whatever you save in *Global Configuration* on the dev site is written to
`configuration.php`, together with the dev database password. Review `./project.sh git diff`
before committing.

**A form silently loses its HTML.** `getString()` removes everything that resembles a tag,
so `1 <b` is truncated. The guestbook accepts the text unchanged and escapes it in the page.

**PHP 8.5, not 8.6.** Alpine 3.25 ships PHP 8.5; PHP 8.6 is available only in Alpine's
testing repository. Once a stable Alpine release includes it, replace `php85` in
`images/toolbox.Dockerfile` and `images/apache.sh`. phpMyAdmin runs with PHP 8.3, which it
requires there.


### Alternatives

- **[`wordpress-dev`](../wordpress-dev)** or **[`drupal-dev`](../drupal-dev)**: both use
  Composer, with access to their entire ecosystem of extensions.
- **The mouse and [Akeeba Backup](https://www.akeeba.com/products/akeeba-backup.html)**: the
  usual way to maintain a single small Joomla website without a CI.
- **[PostgreSQL](https://www.postgresql.org/)** instead of MariaDB, which Joomla also
  supports.

## Images

| Image | Contents |
| --- | --- |
| `joomla-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `joomla-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox serves your work, the CI and the website, so all three use the same PHP, Apache
and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files in this directory are released under the [MIT License](../LICENSE). [Joomla](https://tm.joomla.org/joomla-license-faq.html) is
under the GPL-2.0-or-later, and so is a website as a whole, if you hand it to others.
