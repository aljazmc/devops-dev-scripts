# django-dev

A website built with Django and PostgreSQL, with a dedicated forge, CI, development site and production website.
Everything runs in Docker, in images from
[hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

```sh
./project.sh start      # the first start spends several minutes downloading
./project.sh ci         # wait for the first CI run
```

| | Address |
| --- | --- |
| Website, deployed from `main` | http://django-dev.localhost:8089 |
| Dev site, with your files | http://dev.django-dev.localhost:8189 |
| Adminer, for the database | http://admin.django-dev.localhost:8289 |
| Forge | http://django-dev.localhost:3009 |
| CI runs | http://django-dev.localhost:3009/dev/django-site/actions |

The administrator `dev` logs in at `/admin/`. `start` prints the passwords, and they are in `.env`.

All commands are listed in the [main README](../README.md#commands), and [your first
change](../docs/first-change.md) walks through them step by step.
[Websites](../docs/websites.md) covers this page in more detail: deployments, migrations,
rollbacks and backups.

## The project

`start` creates the repository `workspace/django-site` from [`template/`](template), a guestbook:

| | |
| --- | --- |
| `guestbook/` | the app: model, form, view, templates and migrations |
| `config/` | the settings, all from the environment |
| `requirements.in`, `requirements.txt` | what you want, and all that comes with it, with hashes |
| `ci/lock.sh` | makes the second of the first |
| `tests/` | the rules, the pages and the administration |
| `ci/app.sh` | the only script that knows Django: how to install, check, build and run it |
| `ci/e2e.py` | exercises the finished website as a visitor would; identical in all website environments |
| `ci/`, `.githooks/` | the checks, run both locally and by the CI |
| `.forgejo/workflows/` | `ci` for every change, `release` for tags, `full` every Monday |

```sh
./site.sh run .venv/bin/python manage.py makemigrations   # after a change of a model
./site.sh run .venv/bin/python manage.py migrate
./project.sh run ci/lock.sh                               # after a change of requirements.in
./project.sh run ci/lock.sh --upgrade                     # newer versions of everything
```

In Adminer, select the PostgreSQL system, the server `database`, the user `dev` and the
database `dev`.

## Django in a CI

**Two built-in checks are particularly valuable.** `makemigrations --check` fails if a model
was changed without a migration. `check --deploy` detects settings that are unsafe in
production. Neither requires you to write a test.

**Packages with hashes.** `pip install --require-hashes` rejects any file other than the one
you tested, even if the version is the same.

**A virtual environment cannot be relocated.** It contains absolute paths, and a release is
built in one directory but runs in another. The archive therefore keeps its packages in
`packages/`, and `PYTHONPATH` points there.

**Configure logging.** In production, Django responds with 500 and prints nothing unless
`LOGGING` specifies otherwise. See [`settings.py`](template/config/settings.py).

**Debian, not Alpine**, unlike the PHP environments: Python packages with C extensions are
built for glibc first.


### Alternatives

- **[uv](https://docs.astral.sh/uv/)** instead of pip and pip-tools: much faster, and a
  single tool for everything. Here, having one program fewer to install was considered more
  valuable.
- **[pytest-django](https://pytest-django.readthedocs.io/)** for shorter tests.
- **[Flask](https://flask.palletsprojects.com/)** or
  [FastAPI](https://fastapi.tiangolo.com/), for small projects, or for an API without pages.
- **nginx** for stylesheets and images. Here, WhiteNoise serves them from Python, which
  removes one component.

## Images

| Image | Contents |
| --- | --- |
| `django-dev/toolbox` | [`aljazmc/actions-debian`](https://hub.docker.com/r/aljazmc/actions-debian) 13.8, with Python, PostgreSQL 17 and Adminer from Debian. The PHP in it is only there for Adminer |
| `django-dev/forge` | [`aljazmc/actions-alpine`](https://hub.docker.com/r/aljazmc/actions-alpine), with Forgejo and its runner from Alpine |

The toolbox is for your work, for the CI and for the website, so all three have the same
Python and PostgreSQL. To add a program, add it to
[`images/toolbox.Dockerfile`](images/toolbox.Dockerfile) and run `./project.sh start`.

## License

The files in this directory are released under the [MIT License](../LICENSE). [Django](https://www.djangoproject.com/) is under
the BSD-3-Clause.
