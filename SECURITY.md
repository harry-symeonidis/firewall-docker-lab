# Security

Please don't report security problems in public issues.

Use GitHub's private vulnerability reporting instead: open the repository's
**Security** tab and choose **Report a vulnerability**
([direct link](../../security/advisories/new)). Only the maintainers can see the report.

Useful details include the affected script or container, the host (Linux, WSL 2 or Docker
Desktop), steps to reproduce, and what an attacker could achieve (for example, reaching the
lab from the network, or reaching the host from the desktop).

The lab is meant for a single computer: every port it opens is bound to `127.0.0.1`, and the
FortiGate runs an evaluation licence with low encryption only. Do not expose it to a network or
use it to protect real traffic.

Problems in FortiOS, Docker, QEMU or the packages in the images belong with those projects. If
the issue comes from how this repository sets them up, report it here.
