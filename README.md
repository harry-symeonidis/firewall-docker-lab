<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/banner-dark.svg">
    <img alt="firewall-docker-lab: a firewall VM and a desktop behind it, in Docker" src="assets/banner-light.svg" width="100%">
  </picture>
</p>

<p align="center">
  <a href="https://github.com/harry-symeonidis/firewall-docker-lab/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/harry-symeonidis/firewall-docker-lab?style=flat-square&color=0284c7"></a>
  <a href="https://github.com/harry-symeonidis/firewall-docker-lab/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/harry-symeonidis/firewall-docker-lab/ci.yml?branch=main&style=flat-square&label=CI"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-4f46e5?style=flat-square"></a>
  <img alt="FortiOS 7.2.0" src="https://img.shields.io/badge/FortiOS-7.2.0-e11d48?style=flat-square&logo=fortinet&logoColor=white">
  <img alt="Docker 28+" src="https://img.shields.io/badge/Docker-28%2B-0284c7?style=flat-square&logo=docker&logoColor=white">
  <img alt="QEMU with KVM" src="https://img.shields.io/badge/QEMU-KVM-7c3aed?style=flat-square&logo=qemu&logoColor=white">
  <img alt="Linux and Windows 11" src="https://img.shields.io/badge/Linux-Windows%2011-475569?style=flat-square&logo=linux&logoColor=white">
  <img alt="Runs locally" src="https://img.shields.io/badge/runs-locally-16a34a?style=flat-square">
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#try-it">Try it</a> ·
  <a href="#commands">Commands</a> ·
  <a href="#settings">Settings</a> ·
  <a href="#troubleshooting">Troubleshooting</a> ·
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

A firewall and a Linux desktop behind it, running in Docker on one computer. The desktop
reaches the Internet only through the firewall, a FortiGate-VM. It starts out with web and
DNS filtering, application control, antivirus, IPS and traffic shaping, so you can try each
of them from your browser.

## How it fits together

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/diagram-dark.svg">
    <img alt="Network diagram. Your browser opens the desktop on localhost:6080, and the FortiGate's GUI on localhost:8080. The desktop, 10.99.0.10 on the LAN, reaches the Internet only through the FortiGate-VM: in on port2, 10.99.0.1, and out on port1, 172.31.254.2. The WAN network holds a test site, 172.31.254.3, and Docker's NAT, which leads to the Internet." src="assets/diagram-light.svg" width="100%">
  </picture>
</p>

## What's here

| Path | What it is |
|---|---|
| [`fortigate/`](fortigate) | **The firewall**: FortiGate-VM 7.2.0 under QEMU/KVM, and the [configuration](fortigate/day0.conf) it gets on its first start |
| [`desktop/`](desktop) | **The desktop**: XFCE and Firefox, shown in your browser by noVNC, and [`lab-check`](desktop/lab-check), which checks every feature |
| [`testsite/`](testsite) | **The test site**: a small web server on the firewall's WAN side, so the antivirus and IPS checks never send test traffic to real websites |
| [`compose.yaml`](compose.yaml) | The containers, networks and ports |
| [`lab.sh`](lab.sh), [`lab.ps1`](lab.ps1), [`lab.cmd`](lab.cmd) | The [commands](#commands), for Linux and WSL, PowerShell and the Windows command prompt |
| [`images/`](images) | The place for the firewall image you download |

## Requirements

- **Docker 28 or later, with Compose v2.** That means one of:
  - Docker Engine on Linux, or inside WSL 2.
  - Docker Desktop on Windows 11, with the WSL 2 backend.
- **Permission to use Docker.** With Docker Engine, on Linux or inside WSL, your user must be in
  the `docker` group. Add it once:
  ```sh
  sudo usermod -aG docker $USER
  ```
  Then open a new WSL terminal or, on Linux, sign out and back in. Members of this group
  effectively have root access. If you don't want that, use `sudo` with every command instead, for
  example `sudo ./lab.sh up`. `lab.ps1` and `lab.cmd` need the group.
- **KVM.** On Linux, `/dev/kvm` must exist. On Windows 11, WSL 2 provides KVM.
  macOS and Windows 10 are not supported.
- **Resources:** 4 GB of free memory and 5 GB of free disk.
- **The FortiGate-VM image.** [Get the FortiGate image](#get-the-fortigate-image) says how to
  download it. This repository does not include it.

## Quick start

1. **Clone the repository**:
   ```sh
   git clone https://github.com/harry-symeonidis/firewall-docker-lab.git && cd firewall-docker-lab
   ```
2. **Download the FortiGate image** into [`images/`](images), as described
   [below](#get-the-fortigate-image).
3. **Start the lab.** The first start takes a few minutes: it creates `.env` with random
   passwords, builds the images and waits until the FortiGate has booted.

   | Linux or WSL | PowerShell | Command prompt |
   |---|---|---|
   | `./lab.sh up` | `.\lab.ps1 up` | `lab up` |

4. **Open the desktop** at <http://localhost:6080>. `up` prints the addresses and passwords:

   | What | Where | Sign in |
   |---|---|---|
   | Desktop | <http://localhost:6080> | `DESKTOP_PASSWORD` |
   | FortiGate GUI | <http://localhost:8080>, or <http://10.99.0.1> from the desktop | `admin` / `FGT_ADMIN_PASSWORD` |
   | FortiGate CLI | `ssh -p 2222 admin@localhost`, or `./lab.sh console` | the same |

On Windows, `lab.ps1` uses Docker Desktop if `docker` works there. If it doesn't, it runs
`lab.sh` in WSL.

### Get the FortiGate image

1. Sign in at [support.fortinet.com](https://support.fortinet.com). A free account is enough.
2. Go to **Support > Firmware Download**, select **FortiGate**, open the **Download** tab and go
   to `v7.00 / 7.2 / 7.2.0`.
3. Download `FGT_VM64_KVM-v7.2.0.F-build1157-FORTINET.out.kvm.zip`. This is the KVM build;
   other hypervisors' builds will not work here.
4. Put the zip, unextracted, in [`images/`](images).

**Why 7.2.0 exactly:** it is the last release with the 15-day evaluation licence. That licence
works offline, with no account. From 7.2.1 on, FortiGate-VM uses a permanent trial instead, which
needs a FortiCloud sign-in and caps interfaces, policies and routes at three.

## Try it

The desktop opens a start page with a link for each feature.

| | Feature | Try | Expect |
|---|---|---|---|
| 🌐 | Web filter | <http://example.com> | The FortiGate's block page |
| 🔎 | DNS filter | `dig ad.doubleclick.net` | The address of the FortiGate's block portal |
| 📱 | Application control | <https://www.facebook.com> | Connection cut off: social media, P2P and proxies are blocked |
| 🦠 | Antivirus | The EICAR test file, from the test site | Cut off the first time, then a virus block page |
| 🛡️ | IPS | A Shellshock request to the test site | Connection cut off |
| 🚦 | Traffic shaping | A 20 MB download from the test site | Limited to 25 Mbps |

QUIC is blocked too: FortiOS 7.2.0 cannot see the site inside it, so browsers must use TLS. The
results appear in the FortiGate GUI under **Log & Report**.

To run every check at once, use `./lab.sh test`, or run `lab-check` in the desktop's terminal:

```text
PASS  Route                default route through the FortiGate (10.99.0.1)
PASS  Internet             https://deb.debian.org/ loads through the FortiGate
PASS  DNS filter           ad.doubleclick.net -> 208.91.112.55 (the FortiGate's block portal)
PASS  Web filter           http://example.com/ shows the FortiGate's block page
PASS  Application control  https://www.facebook.com/ and https://facebook.com/ are cut off (Social.Media), over HTTP/3 too
PASS  Antivirus            the EICAR test file from http://172.31.254.3/ is replaced by a block page
PASS  IPS                  a Shellshock attempt on http://172.31.254.3/ is cut off; a normal request is not
PASS  Traffic shaping      a download from http://172.31.254.3/ ran at 25 Mbps (limit 25)

8 passed, 0 failed
```

## Commands

| Command | Does |
|---|---|
| `up` | Builds and starts the lab, and waits for the FortiGate |
| `down` | Stops and removes the containers. The FortiGate keeps its disk, configuration and licence |
| `clean` | Removes everything the lab created, including the FortiGate's disk. `.env` is kept |
| `status` | Shows the containers |
| `test` | Runs the feature checks from the desktop |
| `logs` | Follows the FortiGate's console output |
| `console` | Opens the FortiGate's serial console. `Ctrl-]` leaves it |

## Settings

`.env` holds the passwords, the ports (all bound to `127.0.0.1`), the image folder and the
addressing. [`.env.example`](.env.example) lists them all.

The FortiGate reads its configuration only on its first start, from
[`fortigate/day0.conf`](fortigate/day0.conf). After changing that file or the addressing, run
`clean` and then `up`.

## The evaluation licence

- It lasts **15 days from the FortiGate's first start**. `clean` and then `up` starts a new one.
- It allows 1 vCPU and 2 GB of memory, which is what the lab gives the FortiGate.
- The GUI and API work over HTTP only, and encryption is low only: IPsec offers DES and nothing stronger.
- There is no FortiGuard. Web filter categories and DNS ratings are unavailable, so the lab
  uses local lists. IPS, antivirus and application control use the signatures built into 7.2.0,
  which are never updated. The application signatures miss some of Facebook's current names, so
  the first configuration adds custom ones for `facebook.com` and `fbcdn.net`.
- **Do not upgrade the firmware.** An upgrade locks the GUI until a full licence is loaded.

## Troubleshooting

- **"Docker is not running", but it is.** On Linux or inside WSL, your user may not have permission
  to use Docker. See [Requirements](#requirements).
- **"Docker cannot use KVM".**
  - On Linux, enable virtualisation in the firmware settings and check that `/dev/kvm` exists.
  - On Windows 11, run `wsl --update`. If you set `nestedVirtualization=false` in `.wslconfig`,
    remove it.
- **PowerShell says that running scripts is disabled.** Use `.\lab.cmd` in place of `.\lab.ps1`;
  it takes the same commands.
- **A network or port clashes with yours.** Change it in `.env`, then run `clean` and `up`.
- **Running behind a VPN.** VPNs often lower the MTU, which can stall container downloads. The
  lab already allows for this: image builds use the host's network, and the FortiGate limits TCP
  segments (MSS) to 1300 bytes.
- **The FortiGate refuses the password on its first start.** It did not read its first
  configuration. Check `logs`. To set it up by hand, open `console`, sign in as `admin` with an
  empty password, and paste in `fortigate/day0.conf` with its `@@` values filled in.
- **`up` timed out.** `logs` shows where the boot stopped.

## Contributing

Questions go in [Discussions](../../discussions), and bugs and requests in
[Issues](../../issues). Pull requests are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md).
Report security problems privately ([SECURITY.md](SECURITY.md)). Everyone taking part
is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Disclaimer

- **Not Fortinet's.** This project is not affiliated with or endorsed by Fortinet, Inc. Fortinet,
  FortiGate, FortiOS and FortiGuard are trademarks of Fortinet, Inc.
- **No Fortinet software included.** You download the FortiGate-VM yourself. You are responsible
  for following Fortinet's licence terms, including those of the evaluation licence.
- **For labs and learning only.** It is not for production use or for protecting real traffic.
- **About the test traffic.** The EICAR file is the industry's harmless antivirus test string.
  The IPS check sends a harmless Shellshock-style request, and only to the lab's own test site.

## License

[MIT](LICENSE). Use, fork, modify and redistribute freely. The software is provided as is, with
no warranty. The FortiGate-VM and the packages in the images have their own licences.
