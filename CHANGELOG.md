# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/). French version:
[docs/fr/CHANGELOG.md](docs/fr/CHANGELOG.md).

## [Unreleased]

### Changed

- Kernel packages `7.3.7-6`: patch `0004` is now the upstream fix for the
  same `clk_put()` warning, Yao Zi's [`c671660ea0af`](https://git.kernel.org/pub/scm/linux/kernel/git/ulfh/linux-pm.git/commit/?id=c671660ea0af)
  ("pmdomain: rockchip: Only put clocks that have been successfully
  obtained", in Ulf Hansson's fixes for 7.4-rc2, marked for the stable
  branches): the error path now puts only the clocks it got. Ours, which
  cleared the failed entry instead, will not be sent. The series applies
  to 7.3.7 and the driver builds without a warning (`W=1`); not yet tested
  on a board.
- Roadmap: the power-domain crash is still unfixed in Ulf Hansson's `next`
  branch (read in its code on 2026-12-05), so `0002` and `0003` stay.
- Roadmap: `0001` (PCIe) and `0005` (the microSD's sample phase), rebased
  onto Heiko Stuebner's `for-next`, where the common NanoPi parts now have
  their own `.dtsi`, pass `checkpatch.pl --strict` and the DT binding
  check, to be sent as one series. Since 7.4-rc1 the kernel no longer asks
  for `Assisted-by:`; the series says in its cover letter how the patches
  were made. Our patches keep the tag.
- `0001` and `0005` [sent upstream](https://lore.kernel.org/linux-rockchip/20261205-zero2-dts-v1-0-eb08c4eb5ab3@protonmail.ch/) on 2026-12-05, as one series of
  two to Heiko Stuebner's `for-next`: their `Upstream-Status:` is now
  `Submitted`.
- Kernel packages `7.3.7-7`: `0001` muxes PERST# as a GPIO, as the
  NanoPi R28S does, rather than with `pciem1_pins`, which gave it to the
  PCIe controller until the driver took it as a GPIO; CLKREQ# and WAKE#,
  which the driver does not use, are left alone. `0005`'s message says
  that the default phase also applies to High Speed, tested at 270°.
  Both after Sashiko's AI review of v1. The DT binding check passes; not
  yet tested on a board.
- Kernel packages `7.3.7-8`: Heiko Stuebner applied `0001` and `0005` as
  they were sent, for Linux 7.5 ([`dcd7267d63f2`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=dcd7267d63f2), [`263af02de48b`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=263af02de48b)). They are now those commits
  (`Backport`), so `0001` uses `pciem1_pins` again, as upstream does: the
  PERST# change of `7.3.7-7` is dropped.

## [0.1.1] — 2026-12-04

Fixes v0.1.0's image, whose files were all root's, the user's home included; each copy's own PARTUUID, the buttons and the boot order tested on the boards.

### Added

- Tested on ZP2: the BootROM tries the eMMC before the microSD
  (`diag_bootsource`, with our boot loader on both disks). With a boot
  loader on the eMMC, the card's never runs; our U-Boot from the eMMC still
  boots the card's system first. The roadmap has no open question left.
- Tested on ZP1 with a second card, C2: its tuning finds a window and picks
  its own phase, so patch 0005 changes nothing for it (SDR104 58–60 MB/s,
  no error). On ZP1 and ZP2, the diagnostic image's first boot gave its
  root partition a new PARTUUID, and the next boots found it.
- Tested on ZP2 with v0.1.0's image: the card's copy and the eMMC's each
  get a PARTUUID of their own at their first boot and boot on their own
  root, card in or out. The buttons send `KEY_SETUP` (MASK) and
  `KEY_VENDOR` (RECOVERY). Every line of the hardware page the boards can
  test has now been: J2 is done.

### Changed

- README: the image comes from the Releases page, checked with
  `SHA256SUMS`.
- The kernel patches name the project's author as theirs and carry
  `Assisted-by: LLM`, the tag the kernel asks of patches written with an AI
  coding assistant; the sender adds their own `Signed-off-by:`.

### Removed

- `docs/upstream.md` and its French mirror, the checklist for sending the
  patches upstream: it was the maintainer's own to-do list, which does not
  belong in the repository. Each patch's status stays in its
  `Upstream-Status:` line and in the [roadmap](docs/roadmap.md).

### Fixed

- The image built by the CI, v0.1.0's, had every file owned by root: the
  user's home ("Could not chdir to home directory /home/zero2: Permission
  denied" at login), `/etc/shadow`, `/var/mail`, the groups of setgid
  programs. mmdebstrap's `sync-in` copied `rootfs/overlay/` with the
  checkout's owner, not root on a CI runner, down to the chroot's top
  directory, and mmdebstrap then packed every file as root's. The overlay
  now goes in as a tarball of root-owned entries, and `rootfs/build.sh` and
  `image/test/qemu-boot.sh` check the owners. Images built as root from a
  root-owned checkout were not affected. On a board running 0.1.0,
  `sudo chown -R zero2: /home/zero2` gives the user their home back; the
  rest needs the next release's image.

- The diagnostic image, once its four variants were done, could go on to
  boot another system: without a computer on the USB-C port, `ums`
  returned and the script ended, so U-Boot booted the next system it found.
  On ZP2 that was the eMMC's, whose `root=LABEL=rootfs` mounted the card's
  root file system. U-Boot now stays on the finished state (red on, green
  off) until the power is cut.

- CI: a `v*` tag started `build.yml` twice, on its own and through
  `release.yml`, in the same concurrency group, so one cancelled the other:
  v0.1.0's release lost its build. `build.yml` now runs on branch pushes
  only, and its group carries the calling workflow's name.

## [0.1.0] — 2026-12-03

First release: Debian 13 with Linux 7.3.7 for the NanoPi Zero2, booting from microSD and from eMMC, tested on two boards.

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
- Hardware survey: the project's boards (no debug UART header; one with
  2 GB, no eMMC and an empty M.2 slot, one with an eMMC module and an
  RTL8822CE Wi-Fi card); the RTL8822CE's upstream driver and firmware.

- `kernel/build.sh` (milestone J2): Linux 7.3.7 as Debian packages
  (`linux-image-7.3.7-zero2`, `linux-headers-7.3.7-zero2`, version `7.3.7-1`),
  configured from `defconfig` with every other SoC platform turned off and
  `kernel/zero2.config` (board, Docker, router, RTL8822CE Wi-Fi, storage, a
  console without a UART); every line of the fragment is checked.
- Kernel patch: PCIe for the M.2 slot.
- `kernel/test/smoke.sh`: checks the packages and the device tree, and boots
  the kernel in QEMU.
- [ADR 0004](docs/adr/0004-a-console-without-a-debug-uart.md): a console
  without a debug UART (USB serial gadget on USB-C, netconsole, panic=10).
- `rootfs/build.sh` and `image/mk-image.sh` (milestone J3): Debian 13 arm64
  with mmdebstrap, our kernel, `systemd-networkd`, the RTL8822CE firmware,
  zram swap, a first-boot service that grows the root file system and creates
  the SSH host keys, and a user `zero2` whose password must be changed at the
  first login; written to a GPT image with U-Boot.
- `image/test/qemu-boot.sh`: boots the image's Debian in QEMU and checks the
  first boot, the login prompt and SSH.
- `nanopi-report`, on the image: gathers the board test's results in one
  file.
- `lib/common.sh`: helpers shared by the build scripts.
- GitHub Actions (milestone J4): `build.yml` builds and tests everything on
  native arm64 runners, for every push to any branch and every pull request,
  in three jobs (U-Boot and kernel in parallel, then the image), with a
  kernel ccache kept between runs and a summary of the files; `release.yml`
  publishes a GitHub Release with the image and the kernel packages on a
  `v*` tag, with its notes from this file (`scripts/release-notes.sh`).
- Lint: actionlint on the workflows and `scripts/check-links.py` on the
  documentation, besides ShellCheck.
- Dependabot for the GitHub Actions, which are pinned to a commit.
- The redrawn logo follows the real board.
- `kernel/build.sh`: `CCACHE=ccache` compiles through ccache. The QEMU tests
  use KVM when the host is arm64 and allows it.

- `kernel/test/dtbs-check.sh`, also run by the CI: the board's device tree
  against the kernel's DT bindings.
- `docs/upstream.md`: how to send our patches upstream (removed in 0.1.1).
- `KERNEL_PATCHES_ALT` for `kernel/build.sh`: build with patches of another
  directory in place of the same-numbered ones, to compare fixes;
  `kernel/patches-alt/no-stay-on/` holds the alternative power-domain fix
  proposed upstream by the RK3528 maintainer.
- `image/mk-diag-image.sh`: a diagnostic image for a board that does not
  boot without a serial console. Each boot starts the next of four kernel
  variants; U-Boot records how far it got, and after a reset copies the
  stuck kernel's log buffer from RAM; the initramfs and the system write
  their logs to a FAT partition `DIAG`. `image/test/qemu-diag.sh` checks the
  Linux side in QEMU.
- Variant sets for the diagnostic image (`DIAG_SET`): `boot`, the four
  kernel variants above; `sdmmc`, which compares the microSD's bus modes
  (SDR104, SDR50, High Speed) by editing the device tree in U-Boot; and
  `sdphase`, which compares the default sample phases of SDR104.
  Every diagnostic boot now also reads 1 GiB of the card, and of the eMMC
  if the board has one, and counts the re-tunings, card re-initialisations
  and failed reads. `vN.started` records U-Boot's `fdtfile` and
  `boot_targets`, which tell our U-Boot from one left on the eMMC.
- `nanopi-report` shows which U-Boot started the kernel
  (`/chosen/u-boot,version` in the device tree), the PCIe link's speed
  (`LnkCap`, `LnkSta`), and runs a Wi-Fi scan, keeping only the number of
  networks and their frequencies.
- `vN.started` also records `diag_bootsource`, the disk the BootROM loaded
  the first stage from, as our SPL writes it in U-Boot's device tree: with
  our boot loader on both disks, it tells which one the BootROM tries first.

### Changed

- The serial adapter is optional: the boards have no debug UART header.
- README: the image comes without apt's package lists, so `sudo apt update`
  comes before the first `apt install`.
- PCIe patch: it muxes the PCIe pins of mux 1 (CLKREQ#, WAKE#, PERST#), as
  the Radxa E20C and FriendlyElec's tree do, instead of PERST# alone.
  Tested with an RTL8822CE on ZP2: the link comes up at Gen 1 x1 and
  `rtw88_8822ce` loads its firmware.

### Fixed

- microSD reads failed in SDR104 with some cards (a SanDisk Extreme 32 GB):
  when the tuning found that every sample phase works, the driver used the
  default phase of `rk3528.dtsi`, 90°, which does not suit this board, and
  the card kept being re-tuned and re-initialised. `kernel/patches/0005`
  sets 270°, inside every window the tuning found with two cards. Found
  with the `sdmmc` and `sdphase` diagnostic sets: the same card reads
  1 GiB without an error at 180° to 315° (56–69 MB/s). Kernel packages
  `7.3.7-5`; on both boards, C1 then reads 55–68 MB/s in SDR104 without an
  error.
- The diagnostic image could boot another system's root file system: it
  passed `root=LABEL=rootfs`, and FriendlyElec's image on ZP2's eMMC has a
  partition labelled `rootfs` too, which the kernel mounted in one variant.
  U-Boot now reads the card's root partition UUID (`part uuid`) and passes
  `root=PARTUUID=`; `image/test/qemu-diag.sh` boots that way and checks the
  script does.
- The normal image could do the same with two disks written from it, such
  as the microSD and the eMMC of the install (README, step 4): it passed
  `root=LABEL=rootfs` too. Its root partition is now named by a PARTUUID
  drawn for each image (`image/mk-image.sh`, and `image/mk-diag-image.sh`
  for `/etc/fstab`), in `extlinux.conf`, `/etc/default/u-boot` and
  `/etc/fstab`, and the first boot gives each copy a new one
  ([ADR 0005](docs/adr/0005-the-root-partition-by-partuuid.md)).
  `image/test/qemu-boot.sh` now boots twice: the first boot must change the
  PARTUUID and the three files, the second must find the root by it. Not
  yet tested on a board.
- `ping` failed for users other than root ("missing cap_net_raw"): Debian
  13's `ping` relies on `net.ipv4.ping_group_range`, which
  `linux-sysctl-defaults` sets, and only recommends that package, which
  mmdebstrap does not install. It is now in `rootfs/packages.list`.
- The zram swap asked for zstd, which the kernel lacked
  (`CONFIG_ZRAM_BACKEND_ZSTD`). Kernel packages `7.3.7-4`.
  `systemd-networkd` no longer tries to take the DHCP server's host name.
- The image's Debian never got past the initramfs on a board powered by a
  charger: `/dev/console` was the USB serial gadget (`console=ttyGS0`),
  whose writes block until a computer opens the port, so init hung at its
  first message, with no network. UART0 is now the last console
  (`console=ttyGS0,115200 console=ttyS0,1500000n8`); kernel messages still
  go to both. Found with the diagnostic image: only the variant without the
  gadget mounted the root file system. The QEMU tests now check the board's
  command line, since QEMU has no USB device port to show the hang.
- A relative `OUT_DIR` made `rootfs/build.sh` fail: mmdebstrap read the
  kernel package's path as a package name. `OUT_DIR` and `BUILD_DIR` are now
  made absolute.
- The kernel died at boot on the board, in the Rockchip power-domain
  driver: genpd idled RK3528 domains that have no power switch, and the
  next PMU access faulted. Found with the diagnostic image's log capture.
  `kernel/patches/0002`–`0004`: such domains are no longer idled, a domain
  that must wait no longer tears the others down, and a clock that was never
  got is no longer put. Kernel packages `7.3.7-3`. Both fixes proposed
  upstream (images A and B) get past the crash on the board.
- The device tree reserved a ramoops region at 0x110000, inside the memory
  U-Boot keeps for BL31: removed (kernel packages `7.3.7-2`). It was
  suspected when the first image stopped before the LED driver, but the
  next test stopped the same way: the cause was the power-domain driver
  (above, `7.3.7-3`). The kernel now reboots 10 s after a panic.
- CI: `actions/checkout` 4 could not check out this repository, whose
  object IDs are SHA-256; the workflows use version 7.
- Tests: `qemu-diag.sh` could report a missing log that was there, and
  `dtbs-check.sh` could miss a warning in a long output: under `pipefail`,
  `grep -q` at the end of a pipe fails the pipe when it stops reading early.
- CI: package installs retry while the Ubuntu mirror is being updated
  (`scripts/ci-apt-install.sh`), instead of failing on its 404s.

[Unreleased]: https://github.com/vant0m/nanopi-zero2-debian/compare/v0.1.1...HEAD
[0.1.1]: https://github.com/vant0m/nanopi-zero2-debian/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.0
