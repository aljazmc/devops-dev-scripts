# drupal-dev

A website made with Drupal 12, with MariaDB, with a forge, a CI, a dev site and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://drupal-dev.localhost:8090 |
| Dev site, with your files | http://dev.drupal-dev.localhost:8190 |
| phpMyAdmin, for the database | http://admin.drupal-dev.localhost:8290 |
| Forge | http://drupal-dev.localhost:3010 |
| Runs of the CI | http://drupal-dev.localhost:3010/dev/drupal-site/actions |

The administrator `dev` logs in at `/user/login`. `start` prints the passwords, and they are in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.
[Websites](../docs/websites.md) is the long version of this page: deployments, migrations,
going back and backups.

## The project

`start` makes the repository `workspace/drupal-site` of [`template/`](template), a guestbook:

| | |
| --- | --- |
| `web/modules/custom/guestbook/` | the module with the form and its table |
| `config/sync/` | all settings of the website, as files |
| `web/sites/default/settings.php` | the database and secrets, from the environment |
| `bin/install.php` | installs Drupal into an empty database |
| `composer.json`, `composer.lock` | Drupal itself and all modules |
| `tests/` | the form, with a whole Drupal |
| `ci/app.sh` | the only script that knows Drupal: how to install, check, build and run it |
| `ci/e2e.py` | uses the finished website like a visitor; the same in all environments for websites |
| `ci/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

A module of others goes through the CI like your own code:

```sh
./project.sh run composer require drupal/pathauto
./site.sh run vendor/bin/dr ex:install pathauto
./site.sh run vendor/bin/dr config:export
./project.sh git add --all
./project.sh git commit -m "feat: give pages readable addresses"
```

Change settings on the **dev site**, with the mouse or with `dr`, then export and commit them.
What you change on the website itself, the next deployment replaces by `config/sync/`. Texts
and pictures stay: they are content and no settings.

## Drupal in a CI

**The command is `dr`, not `drush`.** Drupal 12 has a command of its own, and Drush 15 adds
`deploy`, `config:export`, `sql:dump` and many more to it. Most of what you find on the internet
says `drush`; try the same with `vendor/bin/dr`.

**Drush 15 is a release candidate.** It is the first one for Drupal 12, and one of its packages has
only a development version. `composer.json` allows both. Remove `@RC` and `@dev` when they are
released.

**Not every module is ready for Drupal 12.** Composer says so: `Your requirements could not be
resolved`.

**Installing without a browser.** `dr install` knows SQLite only, and `site:install` of Drush is gone. So
`bin/install.php` calls the installer of Drupal, with the settings of `config/sync/`.

**Every release needs a memory of its own.** Drupal keeps the paths of its files in the database.
Without `deployment_identifier` in `settings.php`, a new release loads files of the old one
and fails.

**The tests use a whole website.** The package of Drupal 12 comes without `KernelTestBase`.

**PHP 8.5, not 8.6.** Alpine 3.25 has 8.5. PHP 8.6 is only in the packages that Alpine is still
testing. When a stable Alpine has it, replace `php85` in `images/toolbox.Dockerfile` and
`images/apache.sh`. phpMyAdmin runs with the PHP 8.3 that it needs there.


### Alternatives

- **Drupal 11**, if a module you need isn't ready for 12.
- **[DDEV](https://ddev.com/)** is popular for Drupal on your own computer. It has no forge and no CI.
- **[Recipes](https://www.drupal.org/docs/extending-drupal/drupal-recipes)** add a set of modules
  and settings in one step.
- **[`wordpress-dev`](../wordpress-dev)**, for a blog or a small website.

## Images

| Image | Made of |
| --- | --- |
| `drupal-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `drupal-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox is for your work, for the CI and for the website, so all three have the same
PHP, Apache and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files here are under the [MIT license](../LICENSE). [Drupal](https://www.drupal.org/about/licensing) is
under the GPL-2.0-or-later, and so is a website as a whole, if you hand it to others.
