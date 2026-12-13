# joomla-dev

A website made with Joomla, with MariaDB, with a forge, a CI, a dev site and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://joomla-dev.localhost:8091 |
| Dev site, with your files | http://dev.joomla-dev.localhost:8191 |
| phpMyAdmin, for the database | http://admin.joomla-dev.localhost:8291 |
| Forge | http://joomla-dev.localhost:3011 |
| Runs of the CI | http://joomla-dev.localhost:3011/dev/joomla-site/actions |

The administrator `dev` logs in at `/administrator/`. `start` prints the passwords, and they are in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.
[Websites](../docs/websites.md) is the long version of this page: deployments, migrations,
going back and backups.

## The project

`start` makes the repository `workspace/joomla-site` of [`template/`](template), a guestbook:

| | |
| --- | --- |
| `component/` | the component `com_guestbook`: form, table and style |
| `configuration.php` | all settings of Joomla; the database and secrets come from the environment |
| `bin/` | finds out if Joomla is installed, and makes the guestbook the start page |
| `joomla/` | Joomla itself, with links to the files above. Not in git |
| `tests/` | the rules, with a database |
| `ci/app.sh` | the only script that knows Joomla: how to install, check, build and run it |
| `ci/e2e.py` | uses the finished website like a visitor; the same in all environments for websites |
| `ci/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

To change a table, add a file to `component/admin/sql/updates/mysql/`, write the same into
`install.sql`, and raise `<version>` in `component/admin/guestbook.xml` to the name of the
file. Then, on the dev site:

```sh
./site.sh run ci/app.sh setup
./site.sh run php joomla/cli/joomla.php list       # what else Joomla can do
```

## Joomla in a CI

**Joomla is no package of Composer.** `ci/app.sh` downloads one version and compares its checksum.
For a newer one, change both lines there, and let the CI try it. `composer audit` knows nothing of
it, so watch the [announcements](https://developer.joomla.org/security-centre.html) yourself.
An update of Joomla was not tried here yet.

**The repository holds only your code.** Links put it into Joomla, so a change is on the dev
site at once.

**The installer waits outside.** Joomla sends every visitor to `installation/` if it exists. So it
is in another directory, and goes in only while `setup` needs it.

**Only changes of tables.** `maintenance:database --fix` compares the tables with the files in
`sql/updates/` and repairs them. It understands `ALTER TABLE` and its like, and skips an `UPDATE`.

**Extensions of others** can't come with the mouse: the next deployment removes their files.
Put them into the repository like the component, with a link in `ci/app.sh`. That is more work than
in the other environments, and wasn't tried here.

**Settings**: what you save in *Global Configuration* on the dev site is written into
`configuration.php`, with the password of the dev database. Look at `./project.sh git diff`
before you commit.

**A form loses its HTML silently.** `getString()` removes everything that looks like a tag, so
`1 <b` is cut off. The guestbook takes the text as it is, and makes it harmless in the page.

**PHP 8.5, not 8.6.** Alpine 3.25 has 8.5. PHP 8.6 is only in the packages that Alpine is still
testing. When a stable Alpine has it, replace `php85` in `images/toolbox.Dockerfile` and
`images/apache.sh`. phpMyAdmin runs with the PHP 8.3 that it needs there.


### Alternatives

- **[`wordpress-dev`](../wordpress-dev)** or **[`drupal-dev`](../drupal-dev)**: both come with
  Composer, with everything that others wrote for them.
- **The mouse and [Akeeba Backup](https://www.akeeba.com/products/akeeba-backup.html)**: the usual
  way to look after one small Joomla website, without a CI.
- **[PostgreSQL](https://www.postgresql.org/)** instead of MariaDB: Joomla knows it too.

## Images

| Image | Made of |
| --- | --- |
| `joomla-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `joomla-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox is for your work, for the CI and for the website, so all three have the same
PHP, Apache and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files here are under the [MIT license](../LICENSE). [Joomla](https://tm.joomla.org/joomla-license-faq.html) is
under the GPL-2.0-or-later, and so is a website as a whole, if you hand it to others.
