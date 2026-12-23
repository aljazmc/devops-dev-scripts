# moodle-dev

A website built with Moodle and MariaDB, with a dedicated forge, CI, development site and production website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://moodle-dev.localhost:8094 |
| Dev site, with your files | http://dev.moodle-dev.localhost:8194 |
| phpMyAdmin, for the database | http://admin.moodle-dev.localhost:8294 |
| Forge | http://moodle-dev.localhost:3014 |
| CI runs | http://moodle-dev.localhost:3014/dev/moodle-site/actions |

The administrator `dev` logs in at `/login/index.php`. `start` prints the passwords, and they are in `.env`.

All commands are listed in the [main README](../README.md#commands), and [your first
change](../docs/first-change.md) walks through them step by step.
[Websites](../docs/websites.md) covers this page in more detail: deployments, migrations,
rollbacks and backups.

## The project

`start` creates the repository `workspace/moodle-site` from [`template/`](template), a guestbook:

| | |
| --- | --- |
| `guestbook/` | the plugin `local_guestbook`: form, table, texts and style |
| `config.php` | the settings of Moodle that are not in its database; the database and paths come from the environment |
| `.htaccess` | a setting of PHP that Moodle requires |
| `bin/` | finds out if Moodle is installed, and gives the administrator the password |
| `moodle/` | Moodle itself, with links to the files above. Not in git |
| `tests/` | the rules, with a database |
| `ci/app.sh` | the only script that knows Moodle: how to install, check, build and run it |
| `ci/e2e.py` | exercises the finished website as a visitor would; identical in all website environments |
| `ci/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

To change the table, use the XMLDB editor of the dev site, in *Site administration >
Development*: it writes `guestbook/db/install.xml` and the code of a step for
`guestbook/db/upgrade.php`. Then raise `$plugin->version` in `guestbook/version.php` to the
version of that step, and on the dev site:

```sh
./site.sh run ci/app.sh setup
./site.sh run php moodle/admin/cli/scheduled_task.php --list    # what else Moodle can do
```

## Moodle in a CI

**Moodle comes as a package of moodle.org.** `ci/app.sh` downloads one version, verifies its
checksum, and installs its own packages from the `composer.lock` that comes with it. To
upgrade, change both lines there and let the CI test the result. A Moodle upgrade has not yet
been tested here.

**`composer audit` covers only your packages.** Those of Moodle are pinned by its own
`composer.lock`, and that of 5.3.2 has 39 known advisories in 10 packages, among them Guzzle,
the AWS SDK and PHPMailer. Moodle decides whether they affect it, so follow its [security
announcements](https://moodle.org/security/) and upgrade Moodle, not the packages.

**The repository contains only your code.** Symbolic links place it inside Moodle, so a
change appears on the dev site immediately. As PHP sees where a file really is,
`guestbook/index.php` finds `config.php` next to the plugin. A copy of the plugin in another
Moodle needs the usual `require('../../config.php')` instead.

**The front page belongs to every visitor.** A new Moodle sends visitors to its login page.
`config.php` turns that off, and shows the guestbook in the front page through
`$CFG->customfrontpageinclude`. The settings in `config.php` appear as fixed in the
administration, so change them there.

**Only `version.php` decides an upgrade.** `setup` runs `admin/cli/upgrade.php`, which applies
the steps of `db/upgrade.php` that are newer than the version in the database, and then
empties the caches, as a change of a template or a style alone would stay invisible otherwise.

**Moodle data** lives in `/data/shared/moodledata` on the website, and in `moodledata/` on
your side: uploaded files, caches and sessions. Moodle requires that it is outside the web
root, which is `moodle/public/`.

**Third-party plugins** cannot be installed through the browser, as the next deployment
removes their files. Add them to the repository like the guestbook, with a link in
`ci/app.sh`. This has not been tested here.

**The tasks of Moodle** run every minute while the website runs: `ci/app.sh serve` starts
`admin/cli/cron.php` in a loop next to Apache. Moodle sends no emails here, as there is no mail
server: set one up and remove `$CFG->noemailever` from `config.php`.

**The plugin is under the GPL.** Moodle wants every plugin to be, and its coding standard
checks the header of each file. `ci/app.sh lint` checks the plugin with
[moodle-cs](https://github.com/moodlehq/moodle-cs), and the rest with PSR-12.

**PHP 8.5, not 8.6.** Alpine 3.25 ships PHP 8.5; PHP 8.6 is available only in Alpine's
testing repository. Once a stable Alpine release includes it, replace `php85` in
`images/toolbox.Dockerfile` and `images/apache.sh`. phpMyAdmin runs with PHP 8.3, which it
requires there.


### Alternatives

- **[`drupal-dev`](../drupal-dev)** or **[`wordpress-dev`](../wordpress-dev)**: websites for
  texts rather than courses, with Composer for their whole ecosystem of extensions.
- **[moodle-docker](https://github.com/moodlehq/moodle-docker)**: the environment of Moodle's
  own developers, for work on Moodle itself, with Behat and PHPUnit of Moodle.
- **[PostgreSQL](https://www.postgresql.org/)** instead of MariaDB, which Moodle also
  supports, and prefers.

## Images

| Image | Contents |
| --- | --- |
| `moodle-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `moodle-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox serves your work, the CI and the website, so all three use the same PHP, Apache
and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files in this directory are released under the [MIT License](../LICENSE), except the plugin
in `template/guestbook/`, which is under the GPL-3.0-or-later like
[Moodle](https://docs.moodle.org/dev/License) itself, and so is a website as a whole, if you
hand it to others.
