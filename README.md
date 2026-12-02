<a name="readme-top"></a>

<div align="center">

<img src="docs/images/logo.svg" alt="NanoPi Zero2 Debian logo" width="120">

# NanoPi Zero2 Debian

_Debian 13 on a mainline Linux 7.3 kernel for the FriendlyElec NanoPi Zero2 (RK3528A)._

[Install](#install) • [Usage](#usage) • [How it works](#how-it-works) • [Hardware](docs/hardware.md) • [Roadmap](docs/roadmap.md) • [Changelog](CHANGELOG.md) • [Français](docs/fr/README.md)

[![Lint][badge-lint]][ci-lint]
[![Linux][badge-linux]][linux-stable]
[![U-Boot][badge-uboot]][uboot]
[![Debian][badge-debian]][debian]

[![Version][badge-version]](CHANGELOG.md)
[![License][badge-license]](LICENSE)
[![Last commit][badge-commit]][commits]

</div>

> [!WARNING]
> **Work in progress — milestone J1.** U-Boot builds and waits for its first
> test on a board ([bring-up](docs/bring-up.md)); there is no system to flash
> yet. Follow the [roadmap](docs/roadmap.md).

<details>
<summary><kbd>Table of contents</kbd></summary>

- [✨ What it does](#what-it-does)
- [📖 Background](#background)
- [🧰 Tech stack](#tech-stack)
- [🚀 Install](#install)
  - [Prerequisites](#prerequisites)
  - [Flash an image](#flash-an-image)
  - [Build from source](#build-from-source)
  - [Pinned versions](#pinned-versions)
- [🎮 Usage](#usage)
- [⚙️ How it works](#how-it-works)
- [🔌 Hardware support](#hardware-support)
- [🗺️ Roadmap](#roadmap)
- [🗓️ Version history](#version-history)
- [🙏 Credits & license](#credits)

</details>

## <a name="what-it-does"></a>✨ What it does

Builds a bootable Debian 13 "trixie" image for the NanoPi Zero2, a 45 × 45 mm
headless board, with an upstream Linux 7.3.y kernel and an upstream U-Boot
instead of FriendlyElec's 6.1 vendor kernel. The kernel ships as ordinary
Debian packages, so the board is maintained like any other Debian machine.

**Principles**

- **Mainline only.** Linux from kernel.org, U-Boot from upstream; any patch we
  carry is small, explained and meant to go upstream
  ([ADR 0001](docs/adr/0001-mainline-kernel-over-vendor-bsp.md)).
- **Debian all the way.** The kernel is a `.deb`, the boot menu is managed by
  Debian's own tools, the root filesystem is plain Debian
  ([ADR 0002](docs/adr/0002-kernel-from-kernel-org-as-debian-packages.md)).
- **Reproducible.** Every version is pinned in [`versions.env`](versions.env),
  every download is checked, the build runs the same in Docker and in CI.
- **Honest about the hardware.** What works, what does not and what is
  untested is written down in [docs/hardware.md](docs/hardware.md).

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="background"></a>📖 Background

- **The problem:** FriendlyElec supports the RK3528 boards with a vendor
  "BSP" kernel (6.1, branch `nanopi6-v6.1.y`) and a vendor U-Boot 2017.09,
  built by [sd-fuse_rk3528][sd-fuse]. It works, but it stays on 6.1 and on
  FriendlyElec's schedule.
- **The approach:** the NanoPi Zero2 has been supported upstream since 2025
  (device tree `rk3528-nanopi-zero2.dts` in Linux, `nanopi-zero2-rk3528` in
  U-Boot). This repository turns that upstream support into a complete,
  updatable Debian system, and fills the remaining gaps with small patches.
- **Uses it is built for:** headless server and Docker host, router and
  firewall, Wi-Fi/Bluetooth through the M.2 Key-E slot, installed on eMMC.

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="tech-stack"></a>🧰 Tech stack

| Technology          | Version         | Role                                       | Links                                                                                        |
| ------------------- | --------------- | ------------------------------------------ | -------------------------------------------------------------------------------------------- |
| Linux (stable)      | 7.3.y           | Kernel, packaged with `make bindeb-pkg`    | [kernel.org](https://www.kernel.org) · [GitHub](https://github.com/gregkh/linux)             |
| U-Boot              | v2026.10        | Bootloader (`nanopi-zero2-rk3528_defconfig`) | [docs](https://docs.u-boot.org) · [GitHub](https://github.com/u-boot/u-boot)               |
| Rockchip rkbin      | BL31 v1.21 · DDR v1.14 | DDR init and Arm Trusted Firmware (binary only) | [GitHub](https://github.com/rockchip-linux/rkbin)                                    |
| Debian              | 13 "trixie"     | Root filesystem, arm64                     | [debian.org](https://www.debian.org)                                                         |

<details>
<summary>🔹 <b>All tools and services</b></summary>

| Technology              | Version    | Role                                         | Links                                                                    |
| ----------------------- | ---------- | -------------------------------------------- | ------------------------------------------------------------------------ |
| GCC (aarch64 cross)     | Debian 13  | Cross-compiling kernel and U-Boot on x86_64  | [gcc.gnu.org](https://gcc.gnu.org)                                       |
| mmdebstrap              | Debian 13  | Building the root filesystem                 | [salsa](https://gitlab.mister-muffin.de/josch/mmdebstrap)                |
| u-boot-menu             | Debian 13  | Writes `extlinux.conf` when a kernel is installed | [tracker](https://tracker.debian.org/pkg/u-boot-menu)               |
| Docker                  | any recent | Reproducible build environment               | [docs.docker.com](https://docs.docker.com)                               |
| rkdeveloptool           | any recent | Maskrom recovery over USB-C                  | [GitHub](https://github.com/rockchip-linux/rkdeveloptool)                |
| ShellCheck              | any recent | Lint for the build scripts                   | [shellcheck.net](https://www.shellcheck.net)                             |
| GitHub Actions          | —          | Lint now; kernel, image and releases later   | [workflows](.github/workflows/)                                          |

</details>

**Compatibility**

- NanoPi Zero2, 1 GB and 2 GB versions.
- Boots from microSD; installs to the eMMC module.
- Headless: the board has no video output; you reach it over SSH or the
  serial console.

> [!IMPORTANT]
> The boards this project uses have **no debug UART header**: every test is
> designed to work without a serial console
> ([bring-up](docs/bring-up.md)). Boards that have one can use it at
> 1,500,000 baud, 3.3 V.

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="install"></a>🚀 Install

### <a name="prerequisites"></a>Prerequisites

**Hardware**

| Item                     | Notes                                                                                     |
| ------------------------ | ----------------------------------------------------------------------------------------- |
| NanoPi Zero2             | Optional eMMC module to install on                                                        |
| microSD card             | 8 GB or more, A1/A2                                                                       |
| USB-C power supply       | 5 V / 2 A                                                                                 |
| USB-C data cable         | For the tests (results read over USB), to install on eMMC, for Maskrom recovery          |
| USB-serial adapter, 3.3 V _(optional)_ | Only for boards with a debug UART; must do **1,500,000 baud**: CP2102N, FT232R/FT232H or CH343 |
| M.2 2230 Key-E card _(optional)_ | Wi-Fi/Bluetooth over PCIe 2.1                                                    |

**Build host** — Linux x86_64 (Debian 13 or Ubuntu 24.04) or Docker, about
30 GB of free disk and 8 GB of RAM.

| Tool                 | Debian / Ubuntu packages                                                                                          | Link                                              |
| -------------------- | ----------------------------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| Git                  | `git`                                                                                                             | [git-scm.com](https://git-scm.com)                |
| Kernel build         | `build-essential gcc-aarch64-linux-gnu bc bison flex libssl-dev libelf-dev dwarves cpio kmod rsync dpkg-dev debhelper` | [kernel docs](https://docs.kernel.org/kbuild/) |
| U-Boot build         | `python3-pyelftools swig device-tree-compiler libgnutls28-dev uuid-dev`                                           | [U-Boot docs](https://docs.u-boot.org/en/latest/build/) |
| Root filesystem      | `mmdebstrap qemu-user-static binfmt-support debian-archive-keyring`                                               | [mmdebstrap](https://manpages.debian.org/mmdebstrap) |
| Image                | `parted e2fsprogs xz-utils`                                                                                       | —                                                 |
| Docker _(optional)_  | `docker.io` or Docker Engine                                                                                      | [docs.docker.com](https://docs.docker.com)        |

### <a name="flash-an-image"></a>Flash an image

_Release images arrive with milestone J3._ The image will be flashed like any
other, here to a microSD card seen as `/dev/sdX`:

```sh
xzcat nanopi-zero2-debian13-linux7.3.7-YYYYMMDD.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

### <a name="build-from-source"></a>Build from source

```sh
git clone https://github.com/vant0m/nanopi-zero2-debian.git
cd nanopi-zero2-debian
./u-boot/build.sh       # → out/u-boot/: u-boot-rockchip.bin, u-boot-sd.img.xz
./u-boot/test-image.sh  # → out/u-boot/j1-test-sd.img.xz (test without serial console)
```

The kernel (J2), then the root filesystem and the image (J3) come next. To
test U-Boot on a board: [docs/bring-up.md](docs/bring-up.md).

### <a name="pinned-versions"></a>Pinned versions

<details>
<summary>🔹 <b>Show <code>versions.env</code></b></summary>

| Variable        | Value                              | Effect                                     |
| --------------- | ---------------------------------- | ------------------------------------------ |
| `LINUX_VERSION` | `7.3.7`                            | Kernel release from the 7.3.y stable branch |
| `UBOOT_VERSION` | `v2026.10`                         | U-Boot tag                                 |
| `UBOOT_COMMIT`  | `55084065…`                        | Commit the tag must point to               |
| `RKBIN_COMMIT`  | `3e288fe8…`                        | rkbin commit the two blobs come from       |
| `RKBIN_BL31`    | `rk3528_bl31_v1.21.elf`            | Arm Trusted Firmware (BL31)                |
| `RKBIN_DDR`     | `rk3528_ddr_1056MHz_v1.14.bin`     | DDR init (TPL)                             |
| `DEBIAN_SUITE`  | `trixie`                           | Debian release of the root filesystem      |

Each rkbin binary also has its SHA-256 (`RKBIN_BL31_SHA256`,
`RKBIN_DDR_SHA256`); a mismatch stops the build.

</details>

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="usage"></a>🎮 Usage

_Planned for J3; the details may change while the board is brought up._

1. Flash the image to a microSD card, plug in Ethernet and power.
2. Log in over SSH, or on the serial console at 1,500,000 baud.
3. Update like any Debian machine: kernel packages included.
4. To move to eMMC: boot from microSD, stop in U-Boot and run `ums 0 mmc 0`.
   The eMMC then shows up as a USB drive on the computer at the other end of
   the USB-C cable, and the image is written to it with `dd`.

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="how-it-works"></a>⚙️ How it works

```mermaid
flowchart LR
  subgraph host["Build host (x86_64, cross-compiling)"]
    kernel["kernel.org 7.3.y<br/>+ config fragment + patches"] -->|make bindeb-pkg| debs[("linux-image<br/>linux-headers .deb")]
    uboot["U-Boot v2026.10<br/>+ rkbin DDR init and BL31"] --> ubin["u-boot-rockchip.bin"]
    rootfs["mmdebstrap<br/>Debian 13 arm64"] --> img["Image<br/>.img.xz"]
    debs --> img
    ubin --> img
  end
  img -->|"dd, or USB mass storage"| rom
  subgraph board["NanoPi Zero2"]
    rom["BootROM"] --> spl["DDR init + U-Boot SPL"] --> uboot2["BL31 + U-Boot"] --> ext["extlinux.conf"] --> linux["Linux 7.3.y + DTB"] --> deb["Debian 13"]
  end
```

<details>
<summary>🔹 <b>Image layout (planned)</b></summary>

| Offset            | Content                                                                 |
| ----------------- | ----------------------------------------------------------------------- |
| sector 64 (32 KiB) | `u-boot-rockchip.bin` (9.4 MB): DDR init and U-Boot SPL, then BL31 + U-Boot (FIT) from sector 16384 (8 MiB) |
| 16 MiB            | Partition 1, ext4, label `rootfs`: Debian, with `/boot/extlinux/extlinux.conf` |

</details>

- **Boot:** U-Boot reads `extlinux.conf`, which `u-boot-menu` rewrites
  every time a kernel package is installed or removed.
- **More:** [hardware support](docs/hardware.md) ·
  [testing on the board](docs/bring-up.md) ·
  [decisions (ADR)](docs/adr/README.md) · [vocabulary](CONTEXT.md)

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="hardware-support"></a>🔌 Hardware support

With the upstream Linux 7.3 device tree, as read from the sources; nothing is
tested on a board yet. Details and sources: [docs/hardware.md](docs/hardware.md).

| Function                                              | Linux 7.3 (mainline) | Vendor 6.1 (BSP) |
| ----------------------------------------------------- | :------------------: | :--------------: |
| Gigabit Ethernet (RTL8211F), eMMC, microSD            | ✅                   | ✅               |
| USB 2.0 Type-A, RTC, LEDs, buttons, CPU frequency scaling | ✅               | ✅               |
| USB-C device mode                                     | ❔ to test           | ✅               |
| M.2 Key-E (PCIe 2.1, Wi-Fi)                           | 🩹 needs a DTS patch | ✅               |
| Temperature sensor and thermal throttling             | ❌                   | ✅               |
| Hardware crypto and RNG                               | ❌                   | ✅               |

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="roadmap"></a>🗺️ Roadmap

| Milestone | Goal                                                                 | Status         |
| --------- | -------------------------------------------------------------------- | -------------- |
| J0        | Repository skeleton, decisions, hardware survey                      | ✅ done        |
| J1        | U-Boot boots from microSD to its prompt on the serial console        | 🚧 in progress |
| J2        | Kernel 7.3.y as `.deb`, boots to a Debian login, core hardware works | ⏳             |
| J3        | Flashable image, eMMC install, first-boot setup                      | ⏳             |
| J4        | CI builds and GitHub Releases                                        | ⏳             |
| J5        | M.2/PCIe patch, thermal, following 7.3.y and the next kernels        | ⏳             |

Details, acceptance criteria and open questions: [docs/roadmap.md](docs/roadmap.md).

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="version-history"></a>🗓️ Version history

Versions follow [Semantic Versioning](https://semver.org/); every change is in
[CHANGELOG.md](CHANGELOG.md) ([Keep a Changelog](https://keepachangelog.com/)).
No release yet.

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="credits"></a>🙏 Credits & license

- **FriendlyElec** for the board, and for the vendor kernel
  ([kernel-rockchip][kernel-rockchip]) and [sd-fuse_rk3528][sd-fuse] used here
  as references.
- **The upstream Linux and U-Boot developers**, Jonas Karlman among them, who
  added the NanoPi Zero2 device tree and board support.
- **Rockchip** for the DDR init and BL31 binaries
  ([rkbin](https://github.com/rockchip-linux/rkbin)), redistributed under
  Rockchip's license.
- **License:** GPL-2.0 — see [LICENSE](LICENSE) and [NOTICE](NOTICE).

**Contributing** — before committing: `shellcheck` on every script. Commits
follow [Conventional Commits](https://www.conventionalcommits.org/); project
notes in [AGENTS.md](AGENTS.md).

<div align="right">

[![][back-to-top]](#readme-top)

</div>

[badge-lint]: https://img.shields.io/github/actions/workflow/status/vant0m/nanopi-zero2-debian/lint.yml?branch=main&label=lint&style=flat-square
[badge-linux]: https://img.shields.io/badge/Linux-7.3.7-FCC624?style=flat-square&logo=linux&logoColor=black
[badge-uboot]: https://img.shields.io/badge/U--Boot-v2026.10-0A7BBB?style=flat-square
[badge-debian]: https://img.shields.io/badge/Debian-13_trixie-A81D33?style=flat-square&logo=debian&logoColor=white
[badge-version]: https://img.shields.io/github/v/tag/vant0m/nanopi-zero2-debian?label=version&sort=semver&style=flat-square
[badge-license]: https://img.shields.io/github/license/vant0m/nanopi-zero2-debian?style=flat-square
[badge-commit]: https://img.shields.io/github/last-commit/vant0m/nanopi-zero2-debian?style=flat-square
[ci-lint]: https://github.com/vant0m/nanopi-zero2-debian/actions/workflows/lint.yml
[linux-stable]: https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/log/?h=linux-7.3.y
[uboot]: https://github.com/u-boot/u-boot/tree/v2026.10
[debian]: https://www.debian.org/releases/trixie/
[sd-fuse]: https://github.com/friendlyarm/sd-fuse_rk3528
[kernel-rockchip]: https://github.com/friendlyarm/kernel-rockchip/tree/nanopi6-v6.1.y
[commits]: https://github.com/vant0m/nanopi-zero2-debian/commits
[back-to-top]: https://img.shields.io/badge/-BACK_TO_TOP-151515?style=flat-square
