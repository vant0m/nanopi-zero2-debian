# Roadmap

French: [docs/fr/feuille-de-route.md](fr/feuille-de-route.md).

Each milestone ends with something that can be checked on the board, or in
the repository for J0 and J4.

## J0 — Repository skeleton ✅

- [x] README (English, French mirror), CHANGELOG, AGENTS.md, CONTEXT.md
- [x] Decisions: [ADR 0001–0003](adr/README.md)
- [x] Hardware survey: [docs/hardware.md](hardware.md)
- [x] Pinned versions: [`versions.env`](../versions.env)
- [x] Lint workflow (ShellCheck)
- [x] Repository created on GitHub, first push

## J1 — U-Boot ✅

- [x] `u-boot/build.sh`: fetches U-Boot `v2026.10` (checked against
  `UBOOT_COMMIT`) and the two rkbin blobs at `RKBIN_COMMIT` (checked by
  SHA-256), builds `nanopi-zero2-rk3528_defconfig`. Repeatable: two builds
  give the same SHA-256.
- [x] `out/u-boot/u-boot-sd.img.xz`: microSD test image, U-Boot at sector 64.
- [x] `u-boot/test-image.sh`: test image for boards without a serial
  console; U-Boot runs the checks itself and writes `j1-result.txt` to the
  card (script checked in U-Boot's sandbox).
- [x] Test procedure: [bring-up.md](bring-up.md)
- [x] Tested on a board: U-Boot starts from microSD, runs the test, sees
  the microSD, starts USB and gets a DHCP address
  (`j1_dhcp=ok`, `j1_mmc1_sd=found`). That board (ZP1) has no eMMC module:
  the eMMC, and which of eMMC and microSD the BootROM tries first, wait for
  ZP2, which has one.

**Done when** the board prints the U-Boot banner and prompt on the serial
console, sees the microSD, the eMMC (`mmc list`) and the Ethernet link.

## J2 — Kernel 7.3.y 🚧

- [x] `kernel/build.sh`: fetches Linux 7.3.7 (checked against
  `LINUX_COMMIT`), applies `kernel/patches/`, configures `defconfig` with
  every other SoC platform off plus `kernel/zero2.config`, checks that every
  line of the fragment stuck, and builds `linux-image-7.3.7-zero2` and
  `linux-headers-7.3.7-zero2` with `make bindeb-pkg`.
- [x] The fragment covers the uses chosen for the boards:
  - **Docker:** cgroups v2, namespaces, overlayfs, veth, bridge, seccomp.
  - **Router / firewall:** nftables (with iptables-nft), conntrack, NAT,
    802.1Q VLAN, bridge filtering, WireGuard, PPPoE, traffic control.
  - **Wi-Fi/Bluetooth:** PCIe, cfg80211/mac80211, `rtw88_8822ce` for the
    RTL8822CE card, firmware from Debian's `firmware-realtek`; `btusb` and
    `btrtl` if the slot carries the card's USB Bluetooth.
  - **Storage:** eMMC, SD, ext4, btrfs, zram.
  - **A console without a debug UART** ([ADR 0004](adr/0004-a-console-without-a-debug-uart.md)):
    USB serial gadget on the USB-C port (`ttyGS0`), UART0 as `/dev/console`,
    netconsole, `panic=10`.
- [x] Patch: `0001` PCIe and the M.2 slot (`Upstream-Status: Pending`).
- [x] First board test: the kernel stopped before the LED driver. A ramoops
  region inside the memory BL31 keeps was removed (packages `7.3.7-2`), but
  the second test stopped the same way.
- [x] Diagnostic image ([bring-up.md](bring-up.md#the-diagnostic-image)):
  four variants, logs written to the card. Its U-Boot script was checked in
  U-Boot's sandbox, its Linux side in QEMU.
- [x] Diagnostic run on the board: the kernel log, copied from RAM after a
  reset, shows the crash in the Rockchip power-domain driver (idling domains
  that have no power switch). A known upstream bug on this board, with a
  fix proposed in March 2026 and not merged yet: patches `0002`–`0004`
  (packages `7.3.7-3`).
- [x] The fixed images tested on the board: both upstream fixes (images A
  and B) get past the crash, the red LED beats.
- [x] Second diagnostic run: init hung at its first message, because
  `/dev/console` was the USB serial gadget, whose writes block without a
  computer on the port. UART0 is now the last console (ADR 0004).
- [x] The console fix on the board (diagnostic image A): Debian boots in
  all four variants; Ethernet gets a DHCP lease at 1000 Mb/s; RTC, LEDs,
  CPU frequency scaling and zram work ([hardware.md](hardware.md#tested-on-a-board)).
- [x] Diagnostic image B (Jonas Karlman's power-domain fix): the same full
  boot as A, so both upstream fixes work.
- [x] microSD, the card or the kernel? Diagnostic image `sdmmc` with two
  cards: SDR50 and High Speed work on both; SDR104 works on C2 (55–58 MB/s)
  and fails on C1 whenever tuning finds that every phase works and falls
  back to the default phase, 90° ([hardware.md](hardware.md#tested-on-a-board)).
- [x] microSD in SDR104 for cards like C1: the `sdphase` diagnostic image
  with C1 read 1 GiB without an error at default phases of 180°, 225°,
  270° and 315° (56–69 MB/s). Patch `0005` sets 270° (packages `7.3.7-5`);
  the steps to send it are in [upstream.md](upstream.md).
- [x] `7.3.7-5` on ZP1, with C1 (diagnostic image `sdmmc`): SDR104
  55–68 MB/s, SDR50 47 MB/s, High Speed 24 MB/s, no error, every tuning on
  270°.
- [ ] ZP2, with an eMMC module and an RTL8822CE in the M.2 slot: which of
  eMMC and microSD the BootROM tries first, the eMMC (the
  diagnostic images read 1 GiB of it too), PCIe and the Wi-Fi card. The
  tests so far had an empty slot (the controller starts and reports "Device
  not found"); `7.3.7-4` muxes CLKREQ# and WAKE# as well, as on the Radxa
  E20C.
- [x] `kernel/test/smoke.sh`: package contents, device tree, boot to
  userspace in QEMU on a Cortex-A53.
- [ ] Tested on a board, with the J3 image.

**Done when** the image boots to a Debian login on the board and every line
of [docs/hardware.md](hardware.md) has been tested.

## J3 — Image and installation 🚧

- [x] `rootfs/build.sh`: mmdebstrap, Debian 13 arm64, the packages in
  `rootfs/packages.list`, the files in `rootfs/overlay/`, our kernel package
  (initramfs and `extlinux.conf` written by Debian's own hooks), a user
  `zero2` whose password must be changed at the first login.
- [x] Network: `systemd-networkd` with DHCP on Ethernet, `systemd-resolved`.
- [x] First boot (`nanopi-firstboot`): grow the root partition and file
  system, create the SSH host keys.
- [x] `image/mk-image.sh`: GPT image, U-Boot at sector 64, ext4 root at
  16 MiB labelled `rootfs`, compressed to `.img.xz`.
- [x] `image/test/qemu-boot.sh`: the image's Debian boots in QEMU, the first
  boot does its work, the login prompt appears, SSH answers.
- [x] `nanopi-report`: one command that gathers the board test's results.
- [x] eMMC install documented: `dd` from the system running on microSD.
- [ ] Tested on a board, from microSD and from eMMC.

**Done when** a release-style image boots from microSD and from eMMC with no
manual step.

## J4 — CI and releases 🚧

- [x] `.github/workflows/build.yml`: on every push, to any branch, and every
  pull request, on GitHub's native arm64 runners (free for public
  repositories: no cross-compiling, no emulation). Three jobs: `u-boot`
  (U-Boot and the J1 test image) and `kernel` (packages, smoke test, with a
  ccache kept between runs) in parallel, then `image` (root file system,
  image, boot test in QEMU). Each keeps its results as an artifact for 30
  days; the run's summary lists the files and their SHA-256.
- [x] `.github/workflows/lint.yml`: ShellCheck, actionlint on the workflows,
  relative links in the documentation (`scripts/check-links.py`).
- [x] Hardening: actions pinned to a commit and updated by Dependabot,
  read-only permissions except where the release writes, a time limit on
  every job. `actions/checkout` 7, which handles this repository's SHA-256
  object IDs (older versions fail to check it out).
- [x] `.github/workflows/release.yml`: on a `v*` tag, runs the build and
  publishes a GitHub Release with the image, the kernel packages, U-Boot,
  the J1 test image, the package list and their SHA-256, with the version's
  notes from CHANGELOG.md (`scripts/release-notes.sh`).
- [x] First green run on GitHub: U-Boot 1 min, kernel 28 min without cache
  (a few minutes with it), image and boot test 3 min.
- [x] The whole chain built and tested in the development container: U-Boot,
  kernel (smoke test passes), root file system (198 packages), image
  (104 MB compressed), boot test in QEMU (first boot, login, SSH).
- [ ] First release (`v0.1.0`), once the board tests pass.

## J5 — Gaps and upkeep 🚧

- [x] The M.2/PCIe patch passes `checkpatch.pl --strict` and the DT binding
  check (`kernel/test/dtbs-check.sh`, run by the CI); the steps to send it
  are in [upstream.md](upstream.md).
- [ ] Send it, once tested on a board with the Wi-Fi card.
- [ ] Power domains (`0002`–`0004`): a `Tested-by:` on the upstream thread,
  and `0004` on its own ([upstream.md](upstream.md)).
- [ ] The microSD's sample phase (`0005`): tested on ZP1 with C1; send it,
  ideally after C2 and ZP2.
- Thermal: follow upstream `tsadc` work for RK3528, or carry a patch.
- pstore/ramoops back, in a region of the RAM Linux owns (ADR 0004).
- Follow 7.3.y stable releases, then move to the next kernel once it is
  tested.
- Maybe: an apt repository so the boards get kernel updates with
  `apt upgrade`.

## Open questions

- Does the BootROM try the eMMC or the microSD first? Not tested: the board
  of the J1 test had no eMMC. Not read in the sources either: Rockchip does
  not publish the RK3528's order. On its other SoCs the BootROM tries the
  eMMC before the microSD, and NanoPi users report wiping the eMMC to boot
  from a card, so expect the eMMC first; ZP2 tells. Once our
  U-Boot runs, from either, it looks for a system on the microSD first
  (`boot_targets=mmc1 mmc0 ...`).
- Does the M.2 slot carry USB, for the RTL8822CE's Bluetooth?
- With the same image on microSD and eMMC, `root=LABEL=rootfs` may mount
  the other one: for now, take the microSD card out after installing to
  eMMC. A unique file system ID per board would fix it (J5).

Answered: ZP1 has 2 GB of RAM, no eMMC module and an empty M.2 slot; ZP2
has an eMMC module and the Wi-Fi card, a Realtek RTL8822CE; neither has
debug UART pins fitted. Networking uses `systemd-networkd` (chosen by
default; `ifupdown` can be installed instead).
