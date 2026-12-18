# laravel-dev

A website built with Laravel, Vite and MariaDB, with a dedicated forge, CI, development site and production website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://laravel-dev.localhost:8092 |
| Dev site, with your files | http://dev.laravel-dev.localhost:8192 |
| phpMyAdmin, for the database | http://admin.laravel-dev.localhost:8292 |
| Forge | http://laravel-dev.localhost:3012 |
| CI runs | http://laravel-dev.localhost:3012/dev/laravel-site/actions |

`start` prints the passwords, and they are in `.env`.

All commands are listed in the [main README](../README.md#commands), and [your first
change](../docs/first-change.md) walks through them step by step.
[Websites](../docs/websites.md) covers this page in more detail: deployments, migrations,
rollbacks and backups.

## The project

`start` creates the repository `workspace/laravel-site` from [`template/`](template), a guestbook:

| | |
| --- | --- |
| `routes/web.php`, `app/` | the address, the controller with the rules, and the model |
| `resources/` | the page, as a Blade template, and the style |
| `database/migrations/` | the tables |
| `composer.lock`, `package-lock.json` | all packages of PHP and of Node.js, with hashes |
| `tests/` | the rules and the page |
| `ci/app.sh` | the only script that knows Laravel: how to install, check, build and run it |
| `ci/e2e.py` | exercises the finished website as a visitor would; identical in all website environments |
| `ci/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

```sh
./site.sh run ci/app.sh artisan make:migration add_city_to_messages_table --table=messages
./site.sh run ci/app.sh artisan migrate
./project.sh run composer outdated --direct
./project.sh run vendor/bin/pint                # repair the style
```

Call `artisan` through `ci/app.sh`, as shown above: the script translates the settings into
the names that Laravel expects. There is no `.env` file in the repository that could be
lost.

## Laravel in a CI

**Production caches expose mistakes that development hides.** `php artisan optimize` reads
settings and routes once, after which `env()` returns nothing outside `config/`. Use
`config()` in your code; the CI starts the website with these caches and would detect the
mistake.

**Node.js builds the assets but is not deployed.** Vite writes `public/build/`, and
`node_modules/` is left behind. `npm ci --ignore-scripts` prevents packages from running
programs during installation.

**A minimal skeleton.** `config/` contains a single file, and Laravel uses its own defaults
for the rest. To change more, run `./site.sh run ci/app.sh artisan config:publish`.

**A deployment logs visitors out**, because the sessions are files inside the release. For
logins, set `SESSION_DRIVER=database` in `ci/app.sh`, and add the table with
`artisan make:session-table`.

**PHP 8.5, not 8.6.** Alpine 3.25 ships PHP 8.5; PHP 8.6 is available only in Alpine's
testing repository. Once a stable Alpine release includes it, replace `php85` in
`images/toolbox.Dockerfile` and `images/apache.sh`. phpMyAdmin runs with PHP 8.3, which it
requires there.


### Alternatives

- **[Sail](https://laravel.com/docs/sail)** is Laravel's own Docker environment, intended
  for development only.
- **[Pest](https://pestphp.com/)** instead of PHPUnit, for shorter tests.
- **[Larastan](https://github.com/larastan/larastan)** finds type errors without running the
  code.
- **[Symfony](https://symfony.com/)**, if you prefer to choose the components yourself.

## Images

| Image | Contents |
| --- | --- |
| `laravel-dev/toolbox` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine) 3.25, with Apache, PHP 8.5, Composer, MariaDB and phpMyAdmin from Alpine |
| `laravel-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox serves your work, the CI and the website, so all three use the same PHP, Apache
and MariaDB. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files in this directory are released under the [MIT License](../LICENSE). So is
[Laravel](https://laravel.com/).
