# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/). French version:
[docs/fr/CHANGELOG.md](docs/fr/CHANGELOG.md).

## [Unreleased]

### Added

- Repository skeleton (milestone J0): README with a French mirror, roadmap
  J0–J5, hardware survey comparing the mainline Linux 7.3 and vendor 6.1
  device trees, vocabulary, contributor notes.
- Decisions: mainline kernel over the vendor BSP
  ([ADR 0001](docs/adr/0001-mainline-kernel-over-vendor-bsp.md)), the kernel
  from kernel.org as Debian packages
  ([ADR 0002](docs/adr/0002-kernel-from-kernel-org-as-debian-packages.md)),
  Rockchip binaries for DDR init and BL31
  ([ADR 0003](docs/adr/0003-rockchip-binaries-for-ddr-init-and-bl31.md)).
- `versions.env`: Linux 7.3.7, U-Boot v2026.10, rkbin BL31 v1.21 and DDR init
  v1.14 at a fixed commit, Debian 13 "trixie".
- Lint workflow running ShellCheck.
- `u-boot/build.sh` (milestone J1): builds U-Boot v2026.10 for the NanoPi
  Zero2 with the rkbin DDR init and BL31, after checking the U-Boot tag's
  commit and the binaries' SHA-256 (`UBOOT_COMMIT`, `RKBIN_*_SHA256` in
  `versions.env`). Produces `u-boot-rockchip.bin` and a 16 MiB microSD test
  image; two builds give the same bytes.
- [docs/bring-up.md](docs/bring-up.md): how to test U-Boot on the board,
  with or without a serial console.
- `u-boot/test-image.sh`: J1 test image for boards without a debug UART. A
  U-Boot script (`u-boot/test/j1-boot.cmd`) checks the eMMC, microSD, USB and
  Ethernet, writes `j1-result.txt` to the card and shows the card over USB-C.
- Hardware survey: the project's boards (2 GB, 64 GB eMMC, RTL8822CE Wi-Fi
  card, no debug UART header); the RTL8822CE's upstream driver and firmware.

### Changed

- The serial adapter is optional: the boards have no debug UART header.

[Unreleased]: https://github.com/vant0m/nanopi-zero2-debian/commits/main
