# wordpress-dev

A website made with WordPress, with MariaDB, with a forge, a CI, a dev site and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://wordpress-dev.localhost:8093 |
| Dev site, with your files | http://dev.wordpress-dev.localhost:8193 |
| phpMyAdmin, for the database | http://admin.wordpress-dev.localhost:8293 |
| Forge | http://wordpress-dev.localhost:3013 |
| Runs of the CI | http://wordpress-dev.localhost:3013/dev/wordpress-site/actions |

The administrator `dev` logs in at `/wp/wp-admin/`. `start` prints the passwords, and they are in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.
[Websites](../docs/websites.md) is the long version of this page: deployments, migrations,
going back and backups.

## The project

`start` makes the repository `workspace/wordpress-site` of [`template/`](template), a guestbook:

| | |
| --- | --- |
| `web/content/plugins/guestbook/` | the plugin with the form and its table |
| `web/content/themes/guestbook/` | the theme, made of blocks |
| `web/wp-config.php` | the database and secrets, from the environment |
| `composer.json`, `composer.lock` | WordPress itself, WP-CLI and all plugins |
| `tests/` | the rules and the page, with a whole WordPress |
| `ci/app.sh` | the only script that knows WordPress: how to install, check, build and run it |
| `ci/e2e.py` | uses the finished website like a visitor; the same in all environments for websites |
| `ci/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

A plugin of others comes with Composer, from [WP Packages](https://wp-packages.org/), which has
the free plugins and themes of wordpress.org:

```sh
./project.sh run composer require wp-plugin/classic-editor
```

Add its name to `wp plugin activate` in `ci/app.sh`, so that the deployment switches it on, and
try it on the dev site:

```sh
./site.sh run ci/app.sh setup
./site.sh run vendor/bin/wp --path=web/wp plugin list
```

## WordPress in a CI

**Nothing is installed with the mouse.** `DISALLOW_FILE_MODS` takes the buttons away: the next
deployment would remove what they installed, and nobody would know which version it was. The price is
that updates don't come by themselves. Run `./project.sh run composer update`, and let the CI
look at it. The workflow `full` tells you every Monday about known holes.

**WordPress is a package too.** It is in `web/wp/` and not in git. Your code is in `web/content/`.

**Settings are in the database**, and there is no export as in Drupal. What the website can't do
without belongs in `setup` of `ci/app.sh`, as a command of WP-CLI.

**Some names are taken.** A form with a field called `name`, `year` or `page` gets a 404, as
WordPress takes them for a search. Put something of yours in front: `author_name`.

**PHP 8.5, not 8.6.** Alpine 3.25 has 8.5. PHP 8.6 is only in the packages that Alpine is still
testing. When a stable Alpine has it, replace `php85` in `images/toolbox.Dockerfile` and
`images/apache.sh`. phpMyAdmin runs with the PHP 8.3 that it needs there.


### Alternatives

- **[Bedrock](https://roots.io/bedrock/)** has the same order of files, and more settings. The
  template here is a small version of the idea.
- **[wp-env](https://developer.wordpress.org/block-editor/reference-guides/packages/packages-env/)**
  starts a WordPress in Docker to try one plugin.
- **[WPackagist](https://wpackagist.org/)** is the older source of plugins for Composer.
- **[`drupal-dev`](../drupal-dev)**, if settings should go through a review.

## Images

| Image | Made of |
| --- | --- |
| `wordpress-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `wordpress-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox is for your work, for the CI and for the website, so all three have the same
PHP, Apache and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files here are under the [MIT license](../LICENSE). [WordPress](https://wordpress.org/about/license/) is
under the GPL-2.0-or-later, and so is a website as a whole, if you hand it to others.
