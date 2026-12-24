# Contributing

Thanks for your interest. Bug reports, ideas, docs fixes and pull requests are all welcome.
Everyone taking part is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Getting in touch

| You want to... | Use |
|---|---|
| Ask a question or share a setup | [Discussions](../../discussions) |
| Report something broken | [New issue → Bug report](../../issues/new/choose) |
| Ask for a firewall, feature or doc | [New issue → Feature request](../../issues/new/choose) |
| Report a security problem | Privately, as described in [SECURITY.md](SECURITY.md) |

For bugs, include the host (Linux, WSL 2 or Docker Desktop), the output of `docker version`, and
the output of `./lab.sh logs` if the firewall did not start.

## Pull requests

`main` is protected. Every change, including the maintainers', goes in through a pull
request that passes CI and gets an approving review.

1. Fork the repository and create a branch from `main`, named as below.
2. Make a focused change: one fix or feature per pull request.
3. Test it (see below), update the docs it affects, and add a line to the
   `Unreleased` section of [CHANGELOG.md](CHANGELOG.md) (create the section if it's missing).
4. Open the pull request and describe what changed and why.

### Branch names

CI rejects pull requests from branches that don't follow this convention:

| Prefix | Use for | Example |
|---|---|---|
| `feature/` | New firewalls, features or options | `feature/ssl-inspection` |
| `bugfix/` | Fixes for something broken | `bugfix/port-in-use` |
| `hotfix/` | Urgent fixes to a released version | `hotfix/1.0.1-boot-stall` |
| `issue/` | Work tied to an issue (start with its number) | `issue/42-second-lan` |
| `docs/` | Documentation only | `docs/docker-desktop` |
| `chore/` | CI, packaging, refactoring | `chore/bump-debian` |
| `release/` | Preparing a release (maintainers) | `release/1.1.0` |

After the prefix, use letters, digits, `.`, `_`, `-` and `/`, e.g. lowercase words
separated by hyphens.

Signed commits are welcome but not required. Contributions are accepted under the
[MIT License](LICENSE).

## Testing

CI checks the scripts with shellcheck and PSScriptAnalyzer, fills in the firewall's first
configuration, validates the Compose file and builds the images. It cannot start the firewall,
whose image is not in this repository, so test that yourself before opening a pull request:

```sh
./lab.sh clean
./lab.sh up
./lab.sh test
```

Say which host you tested on: Linux, WSL 2 or Docker Desktop.

## Releases (maintainers)

1. On a `release/<version>` branch, rename the changelog's `Unreleased` section to
   `## [<version>] - <date>` with a link at the bottom.
2. Merge the pull request.
3. Tag `main` and push the tag: `git tag -s v<version> -m "v<version>"` then
   `git push origin v<version>`.

The Release workflow publishes a GitHub release with the changelog section as notes. Only
maintainers can create `v*` tags.

## Guidelines

- **Three entry points.** Keep `lab.sh` (Linux, WSL), `lab.ps1` and `lab.cmd` (Windows) doing the
  same.
- **One folder per container.** Anything new on the FortiGate goes in `fortigate/day0.conf`, with a
  check in `desktop/lab-check`, a line on the desktop's start page and a row in the README.
- **Local only.** Bind every port to `127.0.0.1`. Test traffic goes to the lab's own test site,
  never to real websites.
- **Nothing licensed or secret.** Never commit a firewall image, a licence file, a password or a
  `.env`.
