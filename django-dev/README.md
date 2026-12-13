# django-dev

A website made with Django, with PostgreSQL, with a forge, a CI, a dev site and a website of their own.
Everything runs in Docker, in images of
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first time, it downloads for some minutes
./project.sh ci         # waits for the first run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://django-dev.localhost:8089 |
| Dev site, with your files | http://dev.django-dev.localhost:8189 |
| Adminer, for the database | http://admin.django-dev.localhost:8289 |
| Forge | http://django-dev.localhost:3009 |
| Runs of the CI | http://django-dev.localhost:3009/dev/django-site/actions |

The administrator `dev` logs in at `/admin/`. `start` prints the passwords, and they are in `.env`.

All commands are in the [main README](../README.md#commands), and
[your first change](../docs/first-change.md) goes through them one by one.
[Websites](../docs/websites.md) is the long version of this page: deployments, migrations,
going back and backups.

## The project

`start` makes the repository `workspace/django-site` of [`template/`](template), a guestbook:

| | |
| --- | --- |
| `guestbook/` | the app: model, form, view, templates and migrations |
| `config/` | the settings, all from the environment |
| `requirements.in`, `requirements.txt` | what you want, and all that comes with it, with hashes |
| `ci/lock.sh` | makes the second of the first |
| `tests/` | the rules, the pages and the administration |
| `ci/app.sh` | the only script that knows Django: how to install, check, build and run it |
| `ci/e2e.py` | uses the finished website like a visitor; the same in all environments for websites |
| `ci/`, `.githooks/` | the checks, for you and for the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

```sh
./site.sh run .venv/bin/python manage.py makemigrations   # after a change of a model
./site.sh run .venv/bin/python manage.py migrate
./project.sh run ci/lock.sh                               # after a change of requirements.in
./project.sh run ci/lock.sh --upgrade                     # newer versions of everything
```

In Adminer, choose the system PostgreSQL, the server `database`, the user `dev`
and the database `dev`.

## Django in a CI

**Two checks of its own are worth a lot.** `makemigrations --check` fails if you changed a model
and forgot the migration. `check --deploy` knows settings that are unsafe in production. Both
need no test from you.

**Packages with hashes.** `pip install --require-hashes` refuses a file that isn't the one you
tested, even if the version is the same.

**A virtual environment can't move.** It has absolute paths inside, and a release is built in
one directory and runs in another. So the archive has its packages in `packages/`, and
`PYTHONPATH` points there.

**Tell it to log.** In production, Django answers with 500 and prints nothing, unless
`LOGGING` says otherwise. See [`settings.py`](template/config/settings.py).

**Debian, not Alpine**, unlike the environments with PHP: packages of Python with parts in C
are made for glibc first.


### Alternatives

- **[uv](https://docs.astral.sh/uv/)** instead of pip and pip-tools: much faster, and one tool for
  everything. Here, one program less to install was worth more.
- **[pytest-django](https://pytest-django.readthedocs.io/)** for shorter tests.
- **[Flask](https://flask.palletsprojects.com/)** or [FastAPI](https://fastapi.tiangolo.com/),
  for something small, or for an API without pages.
- **nginx** for the style and pictures. Here, WhiteNoise serves them from Python, which is one
  part less.

## Images

| Image | Made of |
| --- | --- |
| `django-dev/toolbox` | [`aljazmc/actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian) 13.8, with Python, PostgreSQL 17 and Adminer from Debian. The PHP in it is only there for Adminer |
| `django-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox is for your work, for the CI and for the website, so all three have the same
Python and PostgreSQL. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files here are under the [MIT license](../LICENSE). [Django](https://www.djangoproject.com/) is under
the BSD-3-Clause.
