# Changelog

All notable changes are listed here. Versions follow [Semantic Versioning](https://semver.org).

## [1.0.1] - 2026-12-26

### Added

- README: how to give your user permission to use Docker on Linux and in WSL, or use `sudo` instead.

## [1.0.0] - 2026-12-24

First release.

### Added

- **The firewall**: FortiGate-VM 7.2.0 under QEMU/KVM in a container, on its 15-day evaluation
  licence. On its first start it is set up with web and DNS filtering, application control,
  antivirus, IPS and traffic shaping.
- **The desktop**: XFCE and Firefox in your browser, with the firewall as the only way out, and a
  start page with a link for each feature.
- **The test site**: a web server on the firewall's WAN side, with the EICAR antivirus test file
  and a 20 MB download.
- **`lab-check`**, which checks each feature from the desktop.
- **`lab.sh`, `lab.ps1` and `lab.cmd`**, which build, start, test and remove the lab on Linux, in
  WSL and on Windows 11.

[1.0.1]: https://github.com/harry-symeonidis/firewall-docker-lab/releases/tag/v1.0.1
[1.0.0]: https://github.com/harry-symeonidis/firewall-docker-lab/releases/tag/v1.0.0
