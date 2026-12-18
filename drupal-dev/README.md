# drupal-dev

A website built with Drupal 12 and MariaDB, with a dedicated forge, CI, development site and production website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://drupal-dev.localhost:8090 |
| Dev site, with your files | http://dev.drupal-dev.localhost:8190 |
| phpMyAdmin, for the database | http://admin.drupal-dev.localhost:8290 |
| Forge | http://drupal-dev.localhost:3010 |
| CI runs | http://drupal-dev.localhost:3010/dev/drupal-site/actions |

The administrator `dev` logs in at `/user/login`. `start` prints the passwords, and they are in `.env`.

All commands are listed in the [main README](../README.md#commands), and [your first
change](../docs/first-change.md) walks through them step by step.
[Websites](../docs/websites.md) covers this page in more detail: deployments, migrations,
rollbacks and backups.

## The project

`start` creates the repository `workspace/drupal-site` from [`template/`](template), a guestbook:

| | |
| --- | --- |
| `web/modules/custom/guestbook/` | the module with the form and its table |
| `config/sync/` | all settings of the website, as files |
| `web/sites/default/settings.php` | the database and secrets, from the environment |
| `bin/install.php` | installs Drupal into an empty database |
| `composer.json`, `composer.lock` | Drupal itself and all modules |
| `tests/` | the form, with a whole Drupal |
| `ci/app.sh` | the only script that knows Drupal: how to install, check, build and run it |
| `ci/e2e.py` | exercises the finished website as a visitor would; identical in all website environments |
| `ci/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

A third-party module passes through the CI like your own code:

```sh
./project.sh run composer require drupal/pathauto
./site.sh run vendor/bin/dr ex:install pathauto
./site.sh run vendor/bin/dr config:export
./project.sh git add --all
./project.sh git commit -m "feat: give pages readable addresses"
```

Change settings on the **dev site**, in the browser or with `dr`, then export and commit
them. Any change made on the live website itself is replaced with `config/sync/` by the next
deployment. Text and images remain, as they are content rather than settings.

## Drupal in a CI

**The command is `dr`, not `drush`.** Drupal 12 has its own command, and Drush 15 extends it
with `deploy`, `config:export`, `sql:dump` and many more. Most resources on the internet use
`drush`; try the same with `vendor/bin/dr`.

**Drush 15 is a release candidate.** It is the first version for Drupal 12, and one of its
packages exists only as a development version. `composer.json` allows both; remove `@RC` and
`@dev` once they are released.

**Not every module supports Drupal 12 yet.** Composer reports this as
`Your requirements could not be resolved`.

**Installing without a browser.** `dr install` supports only SQLite, and Drush's
`site:install` has been removed, so `bin/install.php` calls Drupal's installer with the
settings from `config/sync/`.

**Every release needs its own cache.** Drupal stores the paths of its files in the database.
Without `deployment_identifier` in `settings.php`, a new release loads files from the
previous one and fails.

**The tests use a complete website**, because the Drupal 12 package ships without
`KernelTestBase`.

**PHP 8.5, not 8.6.** Alpine 3.25 ships PHP 8.5; PHP 8.6 is available only in Alpine's
testing repository. Once a stable Alpine release includes it, replace `php85` in
`images/toolbox.Dockerfile` and `images/apache.sh`. phpMyAdmin runs with PHP 8.3, which it
requires there.


### Alternatives

- **Drupal 11**, if a required module does not yet support Drupal 12.
- **[DDEV](https://ddev.com/)** is a popular local environment for Drupal. It includes no
  forge and no CI.
- **[Recipes](https://www.drupal.org/docs/extending-drupal/drupal-recipes)** add a set of
  modules and settings in a single step.
- **[`wordpress-dev`](../wordpress-dev)**, for a blog or a small website.

## Images

| Image | Contents |
| --- | --- |
| `drupal-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `drupal-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox serves your work, the CI and the website, so all three use the same PHP, Apache
and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files in this directory are released under the [MIT License](../LICENSE). [Drupal](https://www.drupal.org/about/licensing) is
under the GPL-2.0-or-later, and so is a website as a whole, if you hand it to others.
