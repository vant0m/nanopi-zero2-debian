<a name="readme-top"></a>

<div align="center">

<img src="docs/images/logo.svg" alt="NanoPi Zero2 Debian logo" width="120">

# NanoPi Zero2 Debian

_Debian 13 on a mainline Linux 7.3 kernel for the FriendlyElec NanoPi Zero2 (RK3528A)._

[Install](#install) • [Usage](#usage) • [How it works](#how-it-works) • [Hardware](docs/hardware.md) • [Roadmap](docs/roadmap.md) • [Changelog](CHANGELOG.md) • [Français](docs/fr/README.md)

[![Build][badge-build]][ci-build]
[![Lint][badge-lint]][ci-lint]
[![Linux][badge-linux]][linux-stable]
[![U-Boot][badge-uboot]][uboot]
[![Debian][badge-debian]][debian]

[![Version][badge-version]](CHANGELOG.md)
[![License][badge-license]](LICENSE)
[![Last commit][badge-commit]][commits]

</div>

> [!WARNING]
> **Work in progress.** On the board, U-Boot works (J1), and the diagnostic
> image boots our kernel and Debian to the network. The microSD reads at
> full speed with the sample phase fixed in `7.3.7-5`. On a second board, the
> eMMC reads at 171 MB/s and the normal image boots from microSD and from
> the eMMC; a USB stick, the watchdog, a Wi-Fi connection and the console
> over USB-C work, and so do the buttons
> ([bring-up](docs/bring-up.md), [roadmap](docs/roadmap.md)). **v0.1.0's
> image has every file owned by root**, the user's home included: use 0.1.1
> or later ([CHANGELOG](CHANGELOG.md)).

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
  firewall, Wi-Fi through the M.2 Key-E slot, installed on eMMC.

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
| GitHub Actions          | —          | Lint, build and tests on arm64, releases     | [workflows](.github/workflows/)                                          |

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
| M.2 2230 Key-E card _(optional)_ | Wi-Fi over PCIe 2.1 (the slot has no USB, so no Bluetooth)                       |

**Build host** — Linux x86_64 (Debian 13 or Ubuntu 24.04) or Docker, about
30 GB of free disk and 8 GB of RAM.

| Tool                 | Debian / Ubuntu packages                                                                                          | Link                                              |
| -------------------- | ----------------------------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| Git                  | `git`                                                                                                             | [git-scm.com](https://git-scm.com)                |
| Kernel build         | `build-essential gcc-aarch64-linux-gnu libc6-dev-arm64-cross bc bison flex libssl-dev libelf-dev dwarves cpio kmod rsync dpkg-dev debhelper` | [kernel docs](https://docs.kernel.org/kbuild/) |
| U-Boot build         | `python3-pyelftools swig device-tree-compiler libgnutls28-dev uuid-dev`                                           | [U-Boot docs](https://docs.u-boot.org/en/latest/build/) |
| Root filesystem      | `mmdebstrap qemu-user-static binfmt-support debian-archive-keyring`                                               | [mmdebstrap](https://manpages.debian.org/mmdebstrap) |
| Image                | `fdisk e2fsprogs xz-utils`                                                                                        | —                                                 |
| Tests _(optional)_   | `qemu-system-arm dosfstools mtools`                                                                               | [QEMU](https://www.qemu.org/docs/master/system/arm/virt.html) |
| Docker _(optional)_  | `docker.io` or Docker Engine                                                                                      | [docs.docker.com](https://docs.docker.com)        |

### <a name="flash-an-image"></a>Flash an image

Download the image and `SHA256SUMS` from the
[Releases](https://github.com/vant0m/nanopi-zero2-debian/releases) page, or
build it with `image/mk-image.sh` ([below](#build-from-source)). Check it,
then write it, here to a microSD card seen as `/dev/sdX`:

```sh
sha256sum -c --ignore-missing SHA256SUMS
xzcat nanopi-zero2-debian13-linux7.3.7-YYYYMMDD.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

### <a name="build-from-source"></a>Build from source

As root (the root file system's owners are kept), about 45 minutes on four
cores, most of it the kernel:

```sh
git clone https://github.com/vant0m/nanopi-zero2-debian.git
cd nanopi-zero2-debian
./u-boot/build.sh           # → out/u-boot/   u-boot-rockchip.bin
./kernel/build.sh           # → out/kernel/   linux-image and linux-headers .deb
./rootfs/build.sh           # → out/rootfs/   rootfs.tar (Debian 13 + the kernel)
./image/mk-image.sh         # → out/image/    nanopi-zero2-debian13-linux7.3.7-*.img.xz
```

On an x86_64 host, the root file system's arm64 programs run through
qemu-user: register it once with
`cat /usr/lib/binfmt.d/qemu-aarch64.conf > /proc/sys/fs/binfmt_misc/register`
(or `systemctl restart systemd-binfmt` where systemd runs).

<details>
<summary>🔹 <b>Tests without a board, and options</b></summary>

```sh
./kernel/test/smoke.sh      # packages, device tree, kernel boots in QEMU
./kernel/test/dtbs-check.sh # the device tree against the DT bindings
./image/test/qemu-boot.sh   # the image's Debian boots in QEMU: first boot, login, SSH
./u-boot/test-image.sh      # → out/u-boot/j1-test-sd.img.xz, U-Boot test for the board
./image/mk-diag-image.sh    # → out/image/nanopi-zero2-diag-*.img.xz, diagnostic image for the board
./image/test/qemu-diag.sh   # the diagnostic image writes its logs, then reboots
```

The diagnostic image's variants come in sets, chosen with `DIAG_SET`
(`boot`, `sdmmc` or `sdphase`): [bring-up](docs/bring-up.md#the-diagnostic-image).

| Variable                  | Effect                                                             |
| ------------------------- | ------------------------------------------------------------------ |
| `ROOTFS_USER`             | User created on the image (default `zero2`, password = name, to change at first login) |
| `ROOTFS_AUTHORIZED_KEYS`  | File of SSH public keys for that user                              |
| `JOBS`                    | Parallel build jobs (default: all cores)                           |
| `BUILD_DIR`, `OUT_DIR`    | Where build trees and results go (default `build/`, `out/`)        |

</details>

To test on a board: [docs/bring-up.md](docs/bring-up.md).

### <a name="pinned-versions"></a>Pinned versions

<details>
<summary>🔹 <b>Show <code>versions.env</code></b></summary>

| Variable        | Value                              | Effect                                     |
| --------------- | ---------------------------------- | ------------------------------------------ |
| `LINUX_VERSION` | `7.3.7`                            | Kernel release from the 7.3.y stable branch |
| `LINUX_COMMIT`  | `c75c928b…`                        | Commit the tag `v7.3.7` must point to      |
| `LINUX_PKG_REVISION` | `5`                           | Debian revision of our kernel packages (`7.3.7-5`) |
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

_The board boots this image from microSD and from eMMC; the details may
change during bring-up._

1. Flash the image to a microSD card, plug in Ethernet and power. The first
   boot takes a minute longer: it grows the partition to the whole card and
   creates the SSH host keys. The red LED beats while Linux runs.
2. Log in over SSH (`ssh zero2@<address>`), or on the console over the USB-C
   cable (`/dev/ttyACM0` on a Linux computer). User `zero2`, password
   `zero2`, to be changed at the first login.
3. Update like any Debian machine. The image comes without apt's package
   lists: `sudo apt update` before the first `apt install`. Network:
   `systemd-networkd`, DHCP on Ethernet (`/etc/systemd/network/`).
4. To move to eMMC, from the system running on the microSD card. Copy the
   image to the board, from the computer:

   ```sh
   scp nanopi-zero2-debian13-*.img.xz zero2@<address>:
   ```

   On the board, check that `/dev/mmcblk0` is the eMMC (the only disk with
   boot partitions, `mmcblk0boot0`; the card is `mmcblk1`, which holds `/`),
   then write the image to it and power off. **Everything on the eMMC is
   lost.**

   ```sh
   lsblk -o NAME,SIZE,LABEL,MOUNTPOINTS
   xzcat nanopi-zero2-debian13-*.img.xz | sudo dd of=/dev/mmcblk0 bs=4M conv=fsync status=progress
   sudo poweroff
   ```

   Unplug the power, take the microSD card out (U-Boot looks for a system
   on the card first: with it in, the card's system keeps starting), and
   power on. The eMMC's first boot is a first boot again: a minute longer,
   new SSH host keys (on the computer, `ssh-keygen -R <address>` drops the
   old one), and the password `zero2` to change again. It also gives the
   eMMC's root partition a PARTUUID of its own, the name `root=` uses: the
   card's and the eMMC's systems never take each other's root
   ([ADR 0005](docs/adr/0005-the-root-partition-by-partuuid.md)).

5. Hardware report for bug reports and bring-up: `sudo nanopi-report`.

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
<summary>🔹 <b>Image layout</b></summary>

| Offset            | Content                                                                 |
| ----------------- | ----------------------------------------------------------------------- |
| sector 64 (32 KiB) | `u-boot-rockchip.bin` (9.4 MB): DDR init and U-Boot SPL, then BL31 + U-Boot (FIT) from sector 16384 (8 MiB) |
| 16 MiB            | GPT partition 1, ext4, label `rootfs`: Debian, with `/boot/extlinux/extlinux.conf`, whose `root=` names it by PARTUUID; grown to the whole card, and given a PARTUUID of its own, at the first boot |

</details>

- **Boot:** U-Boot reads `extlinux.conf`, which `u-boot-menu` rewrites
  every time a kernel package is installed or removed.
- **More:** [hardware support](docs/hardware.md) ·
  [testing on the board](docs/bring-up.md) ·
  [sending patches upstream](docs/upstream.md) ·
  [decisions (ADR)](docs/adr/README.md) · [vocabulary](CONTEXT.md)

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="hardware-support"></a>🔌 Hardware support

With the upstream Linux 7.3 device tree and our patches. "Tested" means on a
board; the rest is read in the sources. Details and sources:
[docs/hardware.md](docs/hardware.md).

| Function                                              | Linux 7.3 (mainline) | Vendor 6.1 (BSP) |
| ----------------------------------------------------- | :------------------: | :--------------: |
| Gigabit Ethernet (RTL8211F), USB 2.0 Type-A, RTC, LEDs, CPU frequency scaling, watchdog | ✅ tested | ✅ |
| microSD                                               | ✅ tested; 🩹 SDR104 sample phase (`7.3.7-5`) | ✅ |
| eMMC                                                  | ✅ tested (reads, boots) | ✅           |
| Buttons                                               | ✅ tested            | ✅               |
| USB-C device mode (serial console)                    | ✅ tested            | ✅               |
| M.2 Key-E (PCIe 2.1, Wi-Fi)                           | 🩹 needs a DTS patch; tested: the RTL8822CE connects | ✅ |
| Temperature sensor and thermal throttling             | ❌                   | ✅               |
| Hardware crypto and RNG                               | ❌                   | ✅               |

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="roadmap"></a>🗺️ Roadmap

| Milestone | Goal                                                                 | Status         |
| --------- | -------------------------------------------------------------------- | -------------- |
| J0        | Repository skeleton, decisions, hardware survey                      | ✅ done        |
| J1        | U-Boot boots from microSD; checks run on the board                   | ✅ tested on a board |
| J2        | Kernel 7.3.y as `.deb`, boots to a Debian login, core hardware works | ✅ tested on two boards |
| J3        | Flashable image, eMMC install, first-boot setup                      | ✅ boots from microSD and from eMMC on the board |
| J4        | CI builds and GitHub Releases                                        | ✅ v0.1.1 released |
| J5        | Patches upstream, thermal, following 7.3.y and the next kernels      | 🚧 patches tested on the boards, to send |

Details, acceptance criteria and open questions: [docs/roadmap.md](docs/roadmap.md).

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="version-history"></a>🗓️ Version history

Versions follow [Semantic Versioning](https://semver.org/); every change is in
[CHANGELOG.md](CHANGELOG.md) ([Keep a Changelog](https://keepachangelog.com/)).
| Version | Date | Summary |
| ------- | ---- | ------- |
| [0.1.1](https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.1) | 2026-12-04 | Fixes v0.1.0's image, whose files were all root's, the user's home included; each copy's own PARTUUID, the buttons and the boot order tested on the boards. |
| [0.1.0](https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.0) | 2026-12-03 | First release: Debian 13 with Linux 7.3.7 for the NanoPi Zero2, booting from microSD and from eMMC, tested on two boards. |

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

[badge-build]: https://img.shields.io/github/actions/workflow/status/vant0m/nanopi-zero2-debian/build.yml?branch=main&label=build&style=flat-square
[badge-lint]: https://img.shields.io/github/actions/workflow/status/vant0m/nanopi-zero2-debian/lint.yml?branch=main&label=lint&style=flat-square
[badge-linux]: https://img.shields.io/badge/Linux-7.3.7-FCC624?style=flat-square&logo=linux&logoColor=black
[badge-uboot]: https://img.shields.io/badge/U--Boot-v2026.10-0A7BBB?style=flat-square
[badge-debian]: https://img.shields.io/badge/Debian-13_trixie-A81D33?style=flat-square&logo=debian&logoColor=white
[badge-version]: https://img.shields.io/github/v/tag/vant0m/nanopi-zero2-debian?label=version&sort=semver&style=flat-square
[badge-license]: https://img.shields.io/github/license/vant0m/nanopi-zero2-debian?style=flat-square
[badge-commit]: https://img.shields.io/github/last-commit/vant0m/nanopi-zero2-debian?style=flat-square
[ci-build]: https://github.com/vant0m/nanopi-zero2-debian/actions/workflows/build.yml
[ci-lint]: https://github.com/vant0m/nanopi-zero2-debian/actions/workflows/lint.yml
[linux-stable]: https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/log/?h=linux-7.3.y
[uboot]: https://github.com/u-boot/u-boot/tree/v2026.10
[debian]: https://www.debian.org/releases/trixie/
[sd-fuse]: https://github.com/friendlyarm/sd-fuse_rk3528
[kernel-rockchip]: https://github.com/friendlyarm/kernel-rockchip/tree/nanopi6-v6.1.y
[commits]: https://github.com/vant0m/nanopi-zero2-debian/commits
[back-to-top]: https://img.shields.io/badge/-BACK_TO_TOP-151515?style=flat-square
