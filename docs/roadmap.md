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

## J1 — U-Boot 🚧

- [x] `u-boot/build.sh`: fetches U-Boot `v2026.10` (checked against
  `UBOOT_COMMIT`) and the two rkbin blobs at `RKBIN_COMMIT` (checked by
  SHA-256), builds `nanopi-zero2-rk3528_defconfig`. Repeatable: two builds
  give the same SHA-256.
- [x] `out/u-boot/u-boot-sd.img.xz`: microSD test image, U-Boot at sector 64.
- [x] `u-boot/test-image.sh`: test image for boards without a serial
  console; U-Boot runs the checks itself and writes `j1-result.txt` to the
  card (script checked in U-Boot's sandbox).
- [x] Test procedure: [bring-up.md](bring-up.md)
- [ ] Tested on a board

**Done when** the board prints the U-Boot banner and prompt on the serial
console, sees the microSD, the eMMC (`mmc list`) and the Ethernet link.

## J2 — Kernel 7.3.y

- `kernel/build.sh`: fetches Linux `LINUX_VERSION`, applies `kernel/patches/`,
  builds with `defconfig` plus our fragment `kernel/zero2.config`, produces
  `linux-image-*` and `linux-headers-*` with `make bindeb-pkg`.
- The fragment covers the uses chosen for the boards:
  - **Docker:** cgroups v2, namespaces, overlayfs, veth, bridge, seccomp.
  - **Router / firewall:** nftables, conntrack, NAT, 802.1Q VLAN, bridge
    filtering, WireGuard, traffic control.
  - **Wi-Fi/Bluetooth:** PCIe, cfg80211/mac80211, `rtw88_8822ce` for the
    RTL8822CE card, firmware from Debian's `firmware-realtek`; `btusb` and
    `btrtl` if the slot carries the card's USB Bluetooth.
  - **Storage:** eMMC, SD, ext4, btrfs.
  - **A console without a debug UART:** USB serial gadget on the USB-C port
    (a getty on `ttyGS0`), `netconsole`, and pstore/ramoops so the last
    kernel log survives a reboot.
- First patch: enable PCIe and the M.2 slot in `rk3528-nanopi-zero2.dts`.

**Done when** a hand-made microSD boots to a Debian login and every line of
[docs/hardware.md](hardware.md) has been tested.

## J3 — Image and installation

- `rootfs/`: mmdebstrap recipe for Debian 13 arm64 (SSH, `u-boot-menu`,
  `systemd-networkd` or `ifupdown`, firmware), with the kernel packages from J2.
- `image/mk-image.sh`: GPT image, U-Boot at sector 64, ext4 root at 16 MiB,
  compressed to `.img.xz`.
- First boot: grow the root partition, generate SSH host keys, create the
  user.
- eMMC install: from U-Boot with `ums 0 mmc 0`, or from the system booted on
  microSD; Maskrom with `rkdeveloptool` documented as recovery.

**Done when** a release-style image boots from microSD and from eMMC with no
manual step.

## J4 — CI and releases

- Docker build environment (`docker/`).
- Workflows: kernel, U-Boot, image, one per check with its README badge, as
  in Shy Safari.
- On a `v*` tag: GitHub Release with the image, the kernel packages and the
  notes from CHANGELOG.md.

## J5 — Gaps and upkeep

- Send the M.2/PCIe patch upstream.
- Thermal: follow upstream `tsadc` work for RK3528, or carry a patch.
- Follow 7.3.y stable releases, then move to the next kernel once it is
  tested.
- Maybe: an apt repository so the boards get kernel updates with
  `apt upgrade`.

## Open questions

- `systemd-networkd` or `ifupdown` for networking, given the router use?
- Does the BootROM try the eMMC or the microSD first? (The J1 test tells.)
- Does the M.2 slot carry USB, for the RTL8822CE's Bluetooth?
- Is the 8-pin debug connector some spec sheets mention fitted on the board?

Answered: the boards have 2 GB of RAM and a 64 GB eMMC module; the Wi-Fi
card is a Realtek RTL8822CE; there is no debug UART header.
