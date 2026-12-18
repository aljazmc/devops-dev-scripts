# wordpress-dev

A website built with WordPress and MariaDB, with a dedicated forge, CI, development site and production website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://wordpress-dev.localhost:8093 |
| Dev site, with your files | http://dev.wordpress-dev.localhost:8193 |
| phpMyAdmin, for the database | http://admin.wordpress-dev.localhost:8293 |
| Forge | http://wordpress-dev.localhost:3013 |
| CI runs | http://wordpress-dev.localhost:3013/dev/wordpress-site/actions |

The administrator `dev` logs in at `/wp/wp-admin/`. `start` prints the passwords, and they are in `.env`.

All commands are listed in the [main README](../README.md#commands), and [your first
change](../docs/first-change.md) walks through them step by step.
[Websites](../docs/websites.md) covers this page in more detail: deployments, migrations,
rollbacks and backups.

## The project

`start` creates the repository `workspace/wordpress-site` from [`template/`](template), a guestbook:

| | |
| --- | --- |
| `web/content/plugins/guestbook/` | the plugin with the form and its table |
| `web/content/themes/guestbook/` | the theme, made of blocks |
| `web/wp-config.php` | the database and secrets, from the environment |
| `composer.json`, `composer.lock` | WordPress itself, WP-CLI and all plugins |
| `tests/` | the rules and the page, with a whole WordPress |
| `ci/app.sh` | the only script that knows WordPress: how to install, check, build and run it |
| `ci/e2e.py` | exercises the finished website as a visitor would; identical in all website environments |
| `ci/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

Third-party plugins are installed with Composer from [WP
Packages](https://wp-packages.org/), which mirrors the free plugins and themes of
wordpress.org:

```sh
./project.sh run composer require wp-plugin/classic-editor
```

Add its name to `wp plugin activate` in `ci/app.sh`, so that the deployment activates it,
and test it on the dev site:

```sh
./site.sh run ci/app.sh setup
./site.sh run vendor/bin/wp --path=web/wp plugin list
```

## WordPress in a CI

**Nothing is installed through the browser.** `DISALLOW_FILE_MODS` removes those buttons:
the next deployment would remove whatever they installed, and nobody would know which
version it was. The trade-off is that updates are not automatic. Run
`./project.sh run composer update` and let the CI verify the result. The `full` workflow
reports known vulnerabilities every Monday.

**WordPress is also a package.** It resides in `web/wp/` and is not tracked by git. Your
code resides in `web/content/`.

**Settings are stored in the database**, and there is no export as in Drupal. Settings the
website depends on belong in the `setup` function of `ci/app.sh`, as WP-CLI commands.

**Some names are reserved.** A form with a field named `name`, `year` or `page` returns a
404, as WordPress interprets them as query variables. Prefix them with your own name, e.g.
`author_name`.

**PHP 8.5, not 8.6.** Alpine 3.25 ships PHP 8.5; PHP 8.6 is available only in Alpine's
testing repository. Once a stable Alpine release includes it, replace `php85` in
`images/toolbox.Dockerfile` and `images/apache.sh`. phpMyAdmin runs with PHP 8.3, which it
requires there.


### Alternatives

- **[Bedrock](https://roots.io/bedrock/)** uses the same file layout, with more settings.
  The template here is a reduced version of the same idea.
-
  **[wp-env](https://developer.wordpress.org/block-editor/reference-guides/packages/packages-env/)**
  starts WordPress in Docker for testing a single plugin.
- **[WPackagist](https://wpackagist.org/)** is the older Composer source for plugins.
- **[`drupal-dev`](../drupal-dev)**, if settings changes should go through review.

## Images

| Image | Contents |
| --- | --- |
| `wordpress-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `wordpress-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox serves your work, the CI and the website, so all three use the same PHP, Apache
and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files in this directory are released under the [MIT License](../LICENSE). [WordPress](https://wordpress.org/about/license/) is
under the GPL-2.0-or-later, and so is a website as a whole, if you hand it to others.
