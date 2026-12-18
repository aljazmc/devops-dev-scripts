# lamp-dev

A website in plain PHP with Apache and MariaDB, with a dedicated forge, CI, development site and production website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://lamp-dev.localhost:8088 |
| Dev site, with your files | http://dev.lamp-dev.localhost:8188 |
| phpMyAdmin, for the database | http://admin.lamp-dev.localhost:8288 |
| Forge | http://lamp-dev.localhost:3008 |
| CI runs | http://lamp-dev.localhost:3008/dev/lamp-site/actions |

`start` prints the passwords, and they are in `.env`.

All commands are listed in the [main README](../README.md#commands), and [your first
change](../docs/first-change.md) walks through them step by step.
[Websites](../docs/websites.md) covers this page in more detail: deployments, migrations,
rollbacks and backups.

## The project

`start` creates the repository `workspace/lamp-site` from [`template/`](template), a guestbook:

| | |
| --- | --- |
| `public/` | what Apache serves: `index.php` and the style, and nothing else |
| `src/` | the rules, the database and the page |
| `migrations/` | the tables, as SQL |
| `tests/` | the rules alone, and with a database |
| `ci/app.sh` | the only script that knows this website: how to install, check, build and run it |
| `ci/e2e.py` | exercises the finished website as a visitor would; identical in all website environments |
| `ci/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

```sh
./project.sh run composer require monolog/monolog   # a package
./site.sh run ci/app.sh setup                       # run new migrations on the dev site
./project.sh run vendor/bin/phpcbf                  # repair the style
```

## PHP in a CI

**No framework, so everything is visible.** A token against cross-site form submissions,
prepared statements against SQL injection, `htmlspecialchars` against injected HTML: a
framework handles these for you, and here each is a single line.

**Only `public/` is served.** Everything else, such as `composer.json`, is out of a
browser's reach. Many older websites keep all files in one directory, `.git` included.

**An error returns 500 only in production.** The dev site shows the error in the page and
responds with 200, so a check that inspects only the status code must run with
`APP_ENV=production`, as `ci/e2e.sh` does.

**PHP 8.5, not 8.6.** Alpine 3.25 ships PHP 8.5; PHP 8.6 is available only in Alpine's
testing repository. Once a stable Alpine release includes it, replace `php85` in
`images/toolbox.Dockerfile` and `images/apache.sh`. phpMyAdmin runs with PHP 8.3, which it
requires there.


### Alternatives

- **[`laravel-dev`](../laravel-dev)**, once logins, emails or a queue are needed.
- **[Slim](https://www.slimframework.com/)** or parts of
  [Symfony](https://symfony.com/components), for a middle ground.
- **[PHPStan](https://phpstan.org/)** finds type errors without running the code. A good
  next step: `./project.sh run composer require --dev phpstan/phpstan`.
- **[Doctrine Migrations](https://www.doctrine-project.org/projects/migrations.html)** or
  [Phinx](https://phinx.org/) instead of the 20 lines in `src/Database.php`.

## Images

| Image | Contents |
| --- | --- |
| `lamp-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `lamp-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox serves your work, the CI and the website, so all three use the same PHP, Apache
and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files in this directory are released under the [MIT License](../LICENSE).
