# Contributing to devops-dev-scripts

Hello, and thank you for being here! Whether an environment doesn't start, a page of the
documentation lost you, or you know a better way, your help is welcome.

| You want to… | Do this |
| --- | --- |
| Report a bug | Look through the [issues](https://github.com/aljazmc/devops-dev-scripts/issues) first. If it is new, open one with the command you ran, the whole output, what you expected, and your versions of Docker and Docker Compose. Name the environment, and add what `./project.sh status` and `./project.sh logs` print. Leave out the password that `start` prints. |
| Suggest an idea | Open an issue before you write the code. Tell us the problem it solves, and we will find the best way together. |
| Add an environment | Open an issue first, then see [Adding an environment](#adding-an-environment). |
| Improve the docs | Send a pull request right away. Typos count too. |

## Making a change

1. Create a branch from `main`, named after the change, such as `feat/krita-dev`.
2. Make **one change**. Two fixes are two pull requests.
3. Try it:

   ```sh
   tests/run.sh                     # the files, in a minute
   tests/smoke.sh libreoffice-dev   # starts the environment from nothing, runs its CI, removes it
   ```

   `tests/smoke.sh` without a name tries all thirteen, which takes about half an hour. It
   refuses to touch an environment that you are using.

4. Commit it as described in [Commits](#commits), and open a pull request against `main`.
   Say what you changed, why, and how you tried it.

## Coding standards

- **Only images of [hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc)**, with a
  tag and a digest. What is missing comes from the packages of Alpine or Debian.
- **The shared files are the same everywhere.** Every environment stands on its own, so
  `project.sh`, `docker-compose.yml`, `images/` and `ci/` are copies. Change
  `libreoffice-dev` first, then the others: `tests/run.sh` compares them, but for names,
  ports and formats. For games, `ci/` and a few more files are others, and `heaps-dev` is
  the one to change first. For websites, it is `lamp-dev`: only `template/` with `ci/app.sh`
  differs, and the toolbox of `django-dev`.
- **What the CI runs, people can run.** Logic belongs in `ci/`, not in the YAML.
- **ShellCheck and Ruff report nothing.** Fix what they find; don't silence it. If
  ShellCheck is wrong, disable that one check on that one line, with a comment that says
  why.
- **Fail loudly.** Say on stderr what went wrong and what to do about it, and exit with 1.
- **`start` can run twice**, and never overwrites your files. `clean` asks first, and
  leaves nothing behind.
- **Jobs get as few rights as possible.** A new one needs a reason, and a line in
  [docs/security.md](docs/security.md).
- **Documentation is tested.** Run every command you write down. If you couldn't, say so
  next to it.
- **Comments say why**, not what.
- **Indent with four spaces**, and YAML of workflows with two.

## Adding an environment

1. Copy `libreoffice-dev` to `<software>-dev`, and replace the name everywhere. For a game
   engine, copy `heaps-dev`, and add the name to `GAMES` in `tests/run.sh`. For a website,
   copy `lamp-dev`, add the name to `WEB`, write `ci/app.sh`, and leave `ci/e2e.py` as it is.
2. Set the image of the software in `images/toolbox.Dockerfile`, and free ports and
   formats at the top of `project.sh`.
3. Make a small project in `template/scripts/`, with two or three exporters. Its CI should
   need a minute, not ten.
4. Write `template/tests/test_exports.py`. Ask yourself what a useless result looks like
   for this software, such as silence or a black picture, and test for that.
5. Write a `README.md` in the order of the others, and add the environment to the table and
   the badge of the main [README](README.md).

## Commits

Commit messages follow [Conventional
Commits](https://www.conventionalcommits.org/en/v1.0.0/), without exception, on one line of
at most 72 characters:

```
<type>(<optional scope>): <what the commit does>
```

| Type | For | Example |
| --- | --- | --- |
| `feat` | a new environment or ability | `feat: add krita dev environment` |
| `fix` | something that was broken | `fix: wait for the runner before the first push` |
| `docs` | only documentation | `docs: explain how to add a second runner` |
| `test` | only the tests | `test: compare the workflows too` |
| `refactor` | code that does the same as before | `refactor: write the settings in one function` |
| `chore` | versions, settings and housekeeping | `chore: update forgejo to 15.0.13` |

Write an order, in lower case, without a full stop. If you need an "and", you probably need
two commits.

Thank you for taking the time. It makes a difference!
