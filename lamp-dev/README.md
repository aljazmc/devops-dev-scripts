# lamp-dev

A website in plain PHP, with Apache and MariaDB, with a forge, a CI, a dev site and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://lamp-dev.localhost:8088 |
| Dev site, with your files | http://dev.lamp-dev.localhost:8188 |
| phpMyAdmin, for the database | http://admin.lamp-dev.localhost:8288 |
| Forge | http://lamp-dev.localhost:3008 |
| Runs of the CI | http://lamp-dev.localhost:3008/dev/lamp-site/actions |

`start` prints the passwords, and they are in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.
[Websites](../docs/websites.md) is the long version of this page: deployments, migrations,
going back and backups.

## The project

`start` makes the repository `workspace/lamp-site` of [`template/`](template), a guestbook:

| | |
| --- | --- |
| `public/` | what Apache serves: `index.php` and the style, and nothing else |
| `src/` | the rules, the database and the page |
| `migrations/` | the tables, as SQL |
| `tests/` | the rules alone, and with a database |
| `ci/app.sh` | the only script that knows this website: how to install, check, build and run it |
| `ci/e2e.py` | uses the finished website like a visitor; the same in all environments for websites |
| `ci/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

```sh
./project.sh run composer require monolog/monolog   # a package
./site.sh run ci/app.sh setup                       # run new migrations on the dev site
./project.sh run vendor/bin/phpcbf                  # repair the style
```

## PHP in a CI

**No framework, so you see all of it.** A token against forms of other websites, prepared
statements against SQL in a message, `htmlspecialchars` against HTML in it: a framework does
these for you, and here they are one line each.

**Only `public/` is served.** Everything else, such as `composer.json`, is out of reach of a
browser. Many old websites have all files in one directory, with `.git` among them.

**An error is a 500 in production only.** The dev site shows the error in the page, and
answers with 200. So a check that looks at the status alone has to run with
`APP_ENV=production`, as `ci/e2e.sh` does.

**PHP 8.5, not 8.6.** Alpine 3.25 has 8.5. PHP 8.6 is only in the packages that Alpine is still
testing. When a stable Alpine has it, replace `php85` in `images/toolbox.Dockerfile` and
`images/apache.sh`. phpMyAdmin runs with the PHP 8.3 that it needs there.


### Alternatives

- **[`laravel-dev`](../laravel-dev)**, as soon as you need logins, emails or a queue.
- **[Slim](https://www.slimframework.com/)** or parts of
  [Symfony](https://symfony.com/components), for something in between.
- **[PHPStan](https://phpstan.org/)** finds wrong types without running the code. A good next
  step: `./project.sh run composer require --dev phpstan/phpstan`.
- **[Doctrine Migrations](https://www.doctrine-project.org/projects/migrations.html)** or
  [Phinx](https://phinx.org/) instead of the 20 lines in `src/Database.php`.

## Images

| Image | Made of |
| --- | --- |
| `lamp-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `lamp-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox is for your work, for the CI and for the website, so all three have the same
PHP, Apache and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files here are under the [MIT license](../LICENSE).
