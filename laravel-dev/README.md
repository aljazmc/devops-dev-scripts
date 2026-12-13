# laravel-dev

A website made with Laravel, with Vite and MariaDB, with a forge, a CI, a dev site and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://laravel-dev.localhost:8092 |
| Dev site, with your files | http://dev.laravel-dev.localhost:8192 |
| phpMyAdmin, for the database | http://admin.laravel-dev.localhost:8292 |
| Forge | http://laravel-dev.localhost:3012 |
| Runs of the CI | http://laravel-dev.localhost:3012/dev/laravel-site/actions |

`start` prints the passwords, and they are in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.
[Websites](../docs/websites.md) is the long version of this page: deployments, migrations,
going back and backups.

## The project

`start` makes the repository `workspace/laravel-site` of [`template/`](template), a guestbook:

| | |
| --- | --- |
| `routes/web.php`, `app/` | the address, the controller with the rules, and the model |
| `resources/` | the page, as a Blade template, and the style |
| `database/migrations/` | the tables |
| `composer.lock`, `package-lock.json` | all packages of PHP and of Node.js, with hashes |
| `tests/` | the rules and the page |
| `ci/app.sh` | the only script that knows Laravel: how to install, check, build and run it |
| `ci/e2e.py` | uses the finished website like a visitor; the same in all environments for websites |
| `ci/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

```sh
./site.sh run ci/app.sh artisan make:migration add_city_to_messages_table --table=messages
./site.sh run ci/app.sh artisan migrate
./project.sh run composer outdated --direct
./project.sh run vendor/bin/pint                # repair the style
```

Call `artisan` through `ci/app.sh`, as above: the script translates the settings into the
names that Laravel knows. There is no file `.env` in the repository to lose.

## Laravel in a CI

**The caches of production hide mistakes in development.** `php artisan optimize` reads
settings and routes once, and after that `env()` returns nothing outside of `config/`. So
use `config()` in your code. The CI starts the website with these caches and would find it.

**Node.js builds, and isn't deployed.** Vite writes `public/build/`, and `node_modules/` stays
behind. `npm ci --ignore-scripts` doesn't let packages run programs while they install.

**A small skeleton.** `config/` has one file: Laravel takes its own defaults for the rest. To
change more, run `./site.sh run ci/app.sh artisan config:publish`.

**A deployment logs visitors out.** The sessions are files in the release. For logins, set
`SESSION_DRIVER=database` in `ci/app.sh`, and add the table with `artisan make:session-table`.

**PHP 8.5, not 8.6.** Alpine 3.25 has 8.5. PHP 8.6 is only in the packages that Alpine is still
testing. When a stable Alpine has it, replace `php85` in `images/toolbox.Dockerfile` and
`images/apache.sh`. phpMyAdmin runs with the PHP 8.3 that it needs there.


### Alternatives

- **[Sail](https://laravel.com/docs/sail)** is Laravel's own environment in Docker, for
  development only.
- **[Pest](https://pestphp.com/)** instead of PHPUnit, for shorter tests.
- **[Larastan](https://github.com/larastan/larastan)** finds wrong types without running the
  code.
- **[Symfony](https://symfony.com/)**, if you like to choose the parts yourself.

## Images

| Image | Made of |
| --- | --- |
| `laravel-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `laravel-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox is for your work, for the CI and for the website, so all three have the same
PHP, Apache and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files here are under the [MIT license](../LICENSE). So is
[Laravel](https://laravel.com/).
