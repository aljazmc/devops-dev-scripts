# Alternatives

Every part of this setup could be another one. Here is what was chosen, what else there
is, and when to take that instead. "Here" also means one rule that narrows the choice:
only images of [hub.docker.com/u/aljazmc](https://hub.docker.com/u/aljazmc).

- [Forge](#forge) · [CI](#ci) · [Where jobs run](#where-jobs-run) · [Images for jobs](#images-for-jobs) ·
  [Orchestration](#orchestration) · [Artifacts and packages](#artifacts-and-packages) ·
  [Deployment](#deployment) · [Tests](#tests) · [Updates](#updates) · [Monitoring](#monitoring)

There are more for [games](games.md#alternatives) and for [websites](websites.md#alternatives).

## Forge

**Chosen: Forgejo.** One program of about 100 MB with everything built in: git, reviews,
CI, releases, packages. It starts in seconds, needs about 200 MB of memory, and is a
package of Alpine.

| Alternative | Take it if | Mind that |
| --- | --- | --- |
| [Gitea](https://about.gitea.com/) | you know it already; Forgejo began as a copy of it, and they are still alike | a company leads it, and the two drift apart. It is in Alpine too, but has its own runner, which is not. |
| [GitLab](https://docs.gitlab.com/install/docker/) | your work uses it, or you need boards, security scans and more in one place | it wants 4 GB of memory and more |
| [GitHub](https://github.com/) | others should find your project and take part | it isn't yours. You can [bring your own runner](https://docs.github.com/en/actions/concepts/runners/self-hosted-runners). |
| [Soft Serve](https://github.com/charmbracelet/soft-serve), or a bare repository over SSH | you work alone and need a git server, nothing else | no pull requests, no CI |

## CI

**Chosen: Forgejo Actions.** The workflows are written nearly as those of GitHub, so what
you learn is of use there, and most actions work in both.

| Alternative | Take it if | Mind that |
| --- | --- | --- |
| [Woodpecker](https://woodpecker-ci.org/) | you like it simple: every step is a container, and plugins are images | another syntax, and a second server next to the forge. Alpine has packages of it. |
| [GitLab CI](https://docs.gitlab.com/ci/) | you use GitLab; its pipelines with dependencies, child pipelines and environments are more mature | it needs GitLab |
| [Jenkins](https://www.jenkins.io/) | you have to connect old and unusual systems | many plugins, which all need care; the configuration tends to live in the server. Alpine has a package of it. |
| [act](https://github.com/nektos/act) | you want GitHub's workflows on your computer, without a server | no pull requests, no history; see the [recipe](recipes.md#run-a-workflow-without-the-forge) |
| git hooks and `./project.sh check` only | you work alone on something small | nobody notices if you skip them |
| [Dagger](https://dagger.io/) | you want to write pipelines as programs, the same for every CI | one more layer to understand |

The same job in two of them, to compare. Woodpecker:

```yaml
when: { event: pull_request }
steps:
  build:
    image: aljazmc/libreoffice-debian:26.8.3.1-20261218
    commands:
      - ci/build.sh pdf
```

GitLab CI:

```yaml
build:
  image: aljazmc/libreoffice-debian:26.8.3.1-20261218
  rules: [{ if: $CI_PIPELINE_SOURCE == "merge_request_event" }]
  script:
    - ci/build.sh pdf
  artifacts: { paths: [build] }
```

They are sketches, not tested here, and `ci/build.sh` would need git in the image. What
they show: if the logic is in scripts, the rest is a few lines.

## Where jobs run

**Chosen: containers on the Docker of your computer**, started by a runner that holds its
socket.

| Alternative | Take it if | Mind that |
| --- | --- | --- |
| [Docker in Docker](security.md#more-isolation-docker-in-docker) | jobs should not see your Docker | a privileged container, and images twice. Ready to use here. |
| Directly in the runner (label `toolbox:host`) | you want the least machinery, and the runner image has all tools | jobs share a system, and what one leaves behind the next one finds |
| [Podman](https://podman.io/) instead of Docker | you want containers without a daemon and without root | it imitates the socket of Docker, mostly |
| Virtual machines ([Firecracker](https://firecracker-microvm.github.io/), [libvirt](https://libvirt.org/), [Lima](https://lima-vm.io/)) | strangers may run code | slower to start, more to set up |
| Kubernetes, with a runner that scales | you have many users, and a cluster already | a cluster is work of its own; see [k8s-dev-scripts](https://github.com/aljazmc/k8s-dev-scripts) to learn it |

## Images for jobs

**Chosen: one image, built here**, with the software, git and Node.js. It is the same for
you and for the CI.

| Alternative | Take it if | Mind that |
| --- | --- | --- |
| The software image as it is | the job needs no actions; see [compare two versions](recipes.md#compare-two-versions-of-the-software) | you fetch the code yourself |
| A general image, and the software installed in a step | you change it daily | every job downloads it again: minutes instead of seconds |
| An image for each kind of job (lint, build, deploy) | jobs should have only what they need; the safest way | more images to keep up to date. The label `ubuntu-latest` already gives you `aljazmc/actions-debian` for jobs without the software. |
| [Nix](https://nixos.org/) or [Guix](https://guix.gnu.org/) | results must be the same to the last bit, for years | a steep way in |

### Debian or Alpine

Most of the software has both variants. The toolboxes use **Debian**, but for websites with PHP: the official builds of
Node.js need its C library, glibc. **Alpine** is smaller, and often has newer programs. Its
other C library, musl, is the usual suspect if something behaves strangely there. The websites
with PHP use it, as Alpine 3.25 has PHP 8.5 and Debian 13 has 8.4. It brings its own build of Node.js.

## Orchestration

**Chosen: Docker Compose and a Bash script.** The file describes what should run, the
script does what has an order.

| Alternative | Take it if |
| --- | --- |
| [Make](https://www.gnu.org/software/make/), [just](https://just.systems/) or [Task](https://taskfile.dev/) instead of `project.sh` | you want a list of commands rather than a program |
| [Ansible](https://docs.ansible.com/) | the same should be set up on a server, and stay that way |
| [Terraform](https://developer.hashicorp.com/terraform) or [OpenTofu](https://opentofu.org/) | repositories, branch rules and secrets should be code as well; there are providers for Forgejo |
| [Development containers](https://containers.dev/) | everyone uses an editor that knows them; see the [recipe](recipes.md#work-in-vs-code-or-another-editor) |

## Artifacts and packages

**Chosen: a volume, `/ci`,** to pass files on and to cache them, and **releases** to hand
them out. The actions for artifacts and caches would do the same, but have to be
downloaded, and need the forge and the runner to serve them.

- The forge also has a [package registry](https://forgejo.org/docs/latest/user/packages/),
  for containers, Python, npm, Debian and plain files. Take it for things that other
  projects depend on.
- [MinIO](https://min.io/) or another S3 storage is for files too big or too many for one
  disk.
- **[Git LFS](https://git-lfs.com/)** is for big *sources*, such as textures and samples.
  The forge supports it. Results don't belong in git at all: they can be built again.

## Deployment

**Chosen: push to a volume.** The job writes the files where the web server reads them.
Nothing could be simpler, and it works on one computer only.

| Alternative | Take it if |
| --- | --- |
| [rsync](https://rsync.samba.org/) over SSH, with a key in the secrets | you have a server for web pages |
| An image with the website, and the server pulls it | you want to go back to an older version with one command |
| GitOps: the server watches a repository and follows it ([Argo CD](https://argo-cd.readthedocs.io/), [Flux](https://fluxcd.io/)) | you have a cluster, and the CI shouldn't have its password |
| [GitHub Pages](https://pages.github.com/), [Codeberg Pages](https://codeberg.page/) | the website is public |

**Deploy or deliver?** `main` is *deployed* without a question, as a broken gallery hurts
nobody. Releases are only *delivered*: they wait for a person to set a tag. Choose for each
thing by what a mistake costs.

## Tests

**Chosen: look at the properties of the files**, with `unittest` of Python: sizes, pages,
fonts, colours, loudness. The tests are fast and rarely wrong, but they don't see an ugly
picture.

- **Compare with a saved picture** (*golden* or *snapshot* tests): finds every change, the
  wanted ones too. Renderers differ a bit between versions and processors, so compare with a
  tolerance, such as `compare -metric SSIM` of ImageMagick.
- **Let a person look**: the gallery is for that. Comments in a pull request cost little.
- **[pytest](https://docs.pytest.org/)** instead of `unittest`: nicer to write, and it runs
  these tests as they are. Not every image has it, so the template doesn't need it.

## Updates

**Chosen: by hand**, with the [recipe](recipes.md#update-the-images).

- [Renovate](https://docs.renovatebot.com/) reads Dockerfiles and workflows, works with
  Forgejo, and opens a pull request for each update. The CI then says if it is safe.
- Dependabot does the same on GitHub only.
- Not pinning at all, with `latest`, is an option as well: the updates come by themselves,
  at a time they choose, and without a commit to blame.

## Monitoring

**Chosen: health checks of Docker, and `./project.sh logs`.** For a server you would want
more:

- Forgejo has numbers for [Prometheus](https://prometheus.io/) at `/metrics`, with
  `[metrics] ENABLED = true` in `app.ini`, which
  [`forge.sh`](../libreoffice-dev/images/forge.sh) writes.
- [Uptime Kuma](https://github.com/louislam/uptime-kuma) tells you when the website is down.
- For the CI itself, watch two numbers: how long people wait for a result, and how often a
  run is red without a reason. If the second one isn't near zero, people stop looking.
