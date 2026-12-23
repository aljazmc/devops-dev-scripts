# Websites

Seven environments make websites: [`lamp-dev`](../lamp-dev) with plain PHP,
[`django-dev`](../django-dev), [`drupal-dev`](../drupal-dev),
[`joomla-dev`](../joomla-dev), [`laravel-dev`](../laravel-dev), [`moodle-dev`](../moodle-dev) and [`wordpress-dev`](../wordpress-dev). Each begins with the
same small guestbook, so you can compare how they do one thing.

A website is harder to deploy than a picture or a game: it runs while you replace it, and
it has a database that has to change together with the code. This page is about that.

- [The parts](#the-parts) · [A change with a database](#a-change-with-a-database) ·
  [How a deployment works](#how-a-deployment-works) · [Migrations](#migrations) ·
  [Going back](#going-back) · [Backups](#backups) · [Tests](#how-it-is-tested) ·
  [Your own website](#your-own-website) · [Which one](#which-one) ·
  [On a server](#on-a-real-server) · [Alternatives](#alternatives)

## The parts

```mermaid
flowchart LR
    you([You]) -- edit --> workspace[(workspace/)]
    workspace --- dev[dev site]
    you -- git push --> forge
    forge --- jobs[jobs of the CI]
    jobs -- site.tar.gz --> site[website]
    subgraph data [network data]
        database[(database)]
    end
    dev --- database
    site --- database
    admin --- database
```

Beyond the [forge and the runner](how-it-works.md#the-parts), there are:

| Container | What it does | Address, with `lamp-dev` |
| --- | --- | --- |
| `site` | the website, *production*: runs what the CI has built, never your files | http://lamp-dev.localhost:8088 |
| `dev` | the dev site: your files in `workspace/`, as they are this moment | http://dev.lamp-dev.localhost:8188 |
| `admin` | phpMyAdmin, or Adminer for Django, to look into the database | http://admin.lamp-dev.localhost:8288 |
| `database` | MariaDB, or PostgreSQL for Django, with the databases `production` and `dev` | none: only the three above reach it |

`start` prints the passwords, and they are in `.env`. Log in to `admin` as `dev` with
`DEV_PASSWORD`, or as `production` with `PRODUCTION_PASSWORD`.

One more script, `./site.sh`, is for the website:

| Command | What it does |
| --- | --- |
| `./site.sh run <command>…` | runs a command on the dev site, with its database |
| `./site.sh releases` | lists the releases, with a `*` at the live one |
| `./site.sh rollback [release]` | goes back to the release before, or to the one you name |
| `./site.sh backup > <file>` | saves the database of the website |
| `./site.sh restore < <file>` | replaces it by a saved one |
| `./site.sh copy` | copies the database of the website to the dev site |

`./project.sh run` starts a toolbox *without* a database, which is right for `composer`, `npm`
and git. What needs the database goes through `./site.sh run`.

## A change with a database

This takes ten minutes. The guestbook shall ask for the city. First, see [your first
change](first-change.md) for the way without a database.

```sh
cd lamp-dev
./project.sh start
./project.sh ci
./project.sh git switch -c feat/city
```

Write a *migration*, a file with the change of the database:

```sh
echo "ALTER TABLE messages ADD city VARCHAR(50) NOT NULL DEFAULT '';" \
    > workspace/lamp-site/migrations/002_city.sql
```

Then the code. Type it yourself, or take it from [`city.patch`](examples/city.patch):

```sh
./project.sh git apply - < ../docs/examples/city.patch
./site.sh run ci/app.sh setup
```

```
Migrated 002_city.sql
```

`setup` brings the database of the dev site up to date. Reload
http://dev.lamp-dev.localhost:8188, and the new field is there. Now the usual way:

```sh
./project.sh check
./project.sh git add --all
./project.sh git commit -m "feat: ask for the city"
./project.sh pr
./project.sh ci
```

Merge the pull request on the forge, and the website has the field too. Nobody ran a
command on the server, and the messages are all there.

### Now one that goes wrong

Go to the website, http://lamp-dev.localhost:8088, and write the same message *twice*. Then
forbid that:

```sh
./project.sh git switch main
./project.sh git pull
echo "ALTER TABLE messages ADD UNIQUE (message);" > workspace/lamp-site/migrations/003_unique.sql
./project.sh check
```

All green. The tests have no message twice, but your website does. Push it:

```sh
./project.sh git add --all
./project.sh git commit -m "feat: refuse the same message twice"
./project.sh git push
./project.sh ci
```

```
16:07:52 Backing up the database
16:07:52 Preparing the database, and trying the new release
PHP Fatal error:  Uncaught PDOException: … Duplicate entry 'Hello' for key 'message' …
16:07:52 Putting the database back
16:07:52 The release doesn't work. 20261213T160612-8cc0a36 stays live.
```

The job `deploy` is red, and the website still works, with the release before. This is
what all the machinery is for: **tests find mistakes in code, but only real data finds
mistakes about data.** You could have known earlier:

```sh
./site.sh copy     # gives the dev site the data of the website, and migrates it
```

It fails in the same way, where it hurts nobody. Delete the file, commit and push, and `main` is green again.

## How a deployment works

1. The job `release` packs the website with all its packages into **one archive**, and tests
   *that*. The job `deploy` gets the same file, so what runs is what was tested.
2. `deploy` puts the archive into a volume, the drop box, and waits. That is all it can do: it is not in
   the network of the database and knows no password.
3. The container `site` finds the archive, and from here on does the work itself, in
   [`serve.sh`](../lamp-dev/images/serve.sh):

| Step | If it fails |
| --- | --- |
| unpack into `releases/<time>-<commit>/` | the website didn't notice |
| show a page "Back in a moment", with the status 503 | |
| back up the database | the old release goes on |
| `ci/app.sh setup`: the migrations | the backup is restored, the old release goes on |
| start the new release on another port, and ask for its start page | the same |
| point `current` to it, and start it | |

The last five releases and backups stay.

**Why a pause?** The website is away for some seconds, so that nobody writes a message
between the backup and the switch, which a restore would lose. Websites without a pause
need migrations that fit the old *and* the new code, see below.

**Secrets** come from the environment of the container: `DB_PASSWORD`, `APP_SECRET` and
others. The repository and the archive have none, so you can publish both.

**Files of visitors**, such as pictures, live in `/data/shared`, and the releases have a link to
it. Everything else in a release is replaced by the next one.

## Migrations

| | Where | Make one |
| --- | --- | --- |
| lamp | `migrations/*.sql`, run by name, once | write it |
| django | `guestbook/migrations/` | `./site.sh run .venv/bin/python manage.py makemigrations` |
| laravel | `database/migrations/` | `./site.sh run ci/app.sh artisan make:migration <name>` |
| drupal | `guestbook_update_…()` in `guestbook.install`, and settings in `config/sync/` | write it; `./site.sh run vendor/bin/dr config:export` |
| joomla | `component/admin/sql/updates/mysql/<version>.sql` | write it, and the same in `install.sql` |
| moodle | a step in `guestbook/db/upgrade.php`, and the table in `install.xml` | the XMLDB editor of the dev site; raise `version.php` |
| wordpress | `migrate()` in the plugin, with `dbDelta()` | change the table there |

Three rules save most of the trouble:

- **Never change one that is deployed.** It ran already and won't run again. Write the next.
- **Add first, remove later.** One release adds the new column and stops using the old one,
  and a later one removes it. Then you can [go back](#going-back) by one release at any time.
- **Try it with real data**: `./site.sh copy`.

MariaDB can't undo `ALTER TABLE` within a transaction, so a migration that stops halfway
leaves half of it. That's why a deployment restores the whole backup. PostgreSQL can, and
Django uses it.

## Going back

```sh
./site.sh releases
./site.sh rollback
```

```
Done: 20261213T160612-8cc0a36 is live. The database is as it was.
```

A rollback takes a second and changes **only the code**. The database keeps its newer
tables, because an older copy of it would throw away what visitors wrote since. If the old
code can't live with the new tables, you need a backup as well, and lose those messages.

It is first aid. `main` still has the mistake, and the next deployment brings it back. So
repair it there: `./project.sh git revert <commit>`.

## Backups

```sh
./site.sh backup > ~/backups/guestbook.sql.gz
./site.sh restore < ~/backups/guestbook.sql.gz
```

`restore` replaces everything in the database. It refuses a file that isn't complete.

The file has all data of your visitors and the hashes of passwords, so `chmod 600` it. It doesn't have the uploaded
files; for those:

```sh
docker compose exec -T site tar -cz -C /data shared > ~/backups/uploads.tar.gz
```

The backups of the deployments are on the same disk as the database. They help against a bad migration,
and not against a broken disk.

`./site.sh copy` brings real data to the dev site. On your own computer that's
handy. With data of real people, think first: remove names and addresses, or use
invented data. Drupal has `dr sql:sanitize` for it.

## How it is tested

| Check | What it finds |
| --- | --- |
| `lint` | style, typing errors, and settings that are unsafe in production (Django) |
| `test` | mistakes in the rules, with an empty database of the same kind as the real one |
| `release` | what only shows in the finished website |
| `audit`, every Monday | known holes in the packages |
| the deployment | what only shows with the real data |

`release` is the interesting one. [`ci/e2e.sh`](../lamp-dev/template/ci/e2e.sh) unpacks the
archive, installs it twice in two directories, as two deployments do, starts it as in
production, and [`ci/e2e.py`](../lamp-dev/template/ci/e2e.py) uses it like a visitor:
it writes messages, tries HTML and SQL in them, sends a form as another website would, and
asks for files that should stay private. It is **the same test in all six**, as it only
knows the page and not what is behind it.

Two mistakes it found, or should have, while this was made:

- WordPress answered every message with 404. `name` is the name of a page there, so a form
  can't have a field called that.
- The second deployment of Drupal failed, though the test was green. Drupal remembers the
  paths of its files in the database, and those were the paths of the release before. The test
  had installed the website twice in the *same* directory. A test is worth as much as it is like the real
  thing. Now it has two directories, and a visitor in between.

It doesn't run JavaScript. For that, take [Playwright](https://playwright.dev/), and a
browser in the toolbox.

## Your own website

**A new one**: change the template. It is yours, and `main` is deployed from the first day.

**One that exists**:

```sh
./project.sh import ~/Projects/my-site
```

opens a pull request with the workflows and `ci/`. Nothing is green at first, as `ci/` knows
only the guestbook. Change two files:

- **`ci/app.sh`**: the only script that knows what the website is made of. Its commands are
  `install`, `lint`, `test`, `audit`, `build`, `setup`, `refresh`, `serve <port>` and
  `dev <port>`. The comment at the top tells what each has to do.
- **`ci/e2e.py`**: keep the class `Visitor`, and write tests for your pages. At the least:
  the start page answers, and says `Deployed from …` with `APP_VERSION`.

The settings have to come from the environment, as in the templates. Then set `DEV_REPO=my-site` in `.env`
and run `./project.sh start`, and the dev site shows it. This way is not tested here with a
website of any size.

## Which one

The same guestbook, measured on one computer:

| | lamp | django | laravel | drupal | joomla | wordpress | moodle |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Language | PHP 8.5 | Python 3.13 | PHP 8.5 | PHP 8.5 | PHP 8.5 | PHP 8.5 | PHP 8.5 |
| Database | MariaDB | PostgreSQL | MariaDB | MariaDB | MariaDB | MariaDB | MariaDB |
| Your code, in lines | 220 | 250 | 220 | 260 | 380 | 280 | 410 |
| Packages in production | 0 | 7 | 74 | 67 | Joomla itself | 46 | 59, in Moodle's own lock |
| The archive | 28 KB | 15 MB | 4.7 MB | 19 MB | 28 MB | 27 MB | 100 MB |
| Pages made with the mouse | no | no | no | yes | yes | yes | yes |
| An area for administrators | no | yes | no | yes | yes | yes | yes |
| The hard part of its DevOps | you write what others bring | few surprises | many settings with defaults that you have to know | settings live in the database, so they have to be exported | Joomla is no package, and nor are its extensions | settings live in the database, with no tool to export them | a big package with packages that you can't upgrade yourself; settings live in the database |

- **lamp**: to learn what the others do for you. Few people should write their login themselves.
- **django**, **laravel**: for an application of your own, with logins, forms and rules.
- **drupal**, **joomla**, **wordpress**: for people who write texts and not code. Drupal keeps
  settings as files that go through review; WordPress has more themes and plugins, and more
  people know it.
- **moodle**: for courses, with logins of students and teachers, quizzes and grades. A guestbook
  is the smallest plugin it has, and the most of it stays unused here.

## On a real server

This repository is for your own computer. What changes for a server:

1. **HTTPS.** Put a proxy with certificates in front, such as [Caddy](https://caddyserver.com/)
   or [Traefik](https://traefik.io/), and write the address with `https://` in `APP_URL`. Teach the framework which
   proxy to trust.
2. **The forge stays elsewhere.** A runner on the server would give every workflow a way
   into it. Let the job copy the archive over SSH, with a key that can do nothing else.
3. **Backups on another computer**, every night, and a test of one every month.
4. **Emails, cron and a queue.** The guestbook needs none, so they aren't here.
5. **Somebody has to know when it's down**, see [monitoring](alternatives.md#monitoring).

## Alternatives

| Instead of | Take | If |
| --- | --- | --- |
| an archive in a volume | an image for each release, and `docker compose pull` on the server | you have a registry. Also the system below the code is then the one that was tested. The forge [has one](https://forgejo.org/docs/latest/user/packages/container/). |
| `serve.sh` | [Deployer](https://deployer.org/), [Capistrano](https://capistranorb.com/) or [Kamal](https://kamal-deploy.org/) | you deploy to a server over SSH; they work with releases and a link too |
| | [Coolify](https://coolify.io/) or [Dokku](https://dokku.com/) | you want your own small Heroku |
| | Kubernetes | you need several copies of the website, see [k8s-dev-scripts](https://github.com/aljazmc/k8s-dev-scripts) |
| a short pause | two versions side by side (*blue-green*), or a few visitors first (*canary*) | a pause costs money. Every migration has to fit both versions. |
| Apache with mod_php | nginx or Caddy with PHP-FPM, or [FrankenPHP](https://frankenphp.dev/) | you have many visitors. Apache reads the `.htaccess` of WordPress and Drupal as it is. |
| Composer for plugins | the mouse, in the administration of WordPress | you work alone and without a CI. A plugin is in no commit then. |
| `./project.sh`, without a CI | [docker-dev-scripts](https://github.com/aljazmc/docker-dev-scripts) | you want the website only, and no forge |
