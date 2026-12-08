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
  (`j1_dhcp=ok`, `j1_mmc1_sd=found`). That board (ZP1) has no eMMC module.
  On ZP2, our U-Boot started from the microSD with FriendlyElec's boot
  loader on the eMMC, and Linux reads the eMMC; U-Boot's own `mmc list` was
  not checked there. The BootROM tries the eMMC first: with a boot loader
  there, the card's does not run, but our U-Boot from the eMMC still boots
  the card's system first.

**Done when** the board prints the U-Boot banner and prompt on the serial
console, sees the microSD, the eMMC (`mmc list`) and the Ethernet link.

## J2 — Kernel 7.3.y ✅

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
    `btrtl` for a USB Bluetooth adapter (the M.2 slot carries no USB, so the
    card's own Bluetooth cannot work).
  - **Storage:** eMMC, SD, ext4, btrfs, zram.
  - **A console without a debug UART** ([ADR 0004](adr/0004-a-console-without-a-debug-uart.md)):
    USB serial gadget on the USB-C port (`ttyGS0`), UART0 as `/dev/console`,
    netconsole, `panic=10`.
- [x] Patch: `0001` PCIe and the M.2 slot (~~`Upstream-Status: Pending`~~
  `Submitted` on 2026-12-05, see J5).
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
  270° and 315° (56–69 MB/s). Patch `0005` sets 270° (packages `7.3.7-5`).
- [x] `7.3.7-5` on ZP1, with C1 (diagnostic image `sdmmc`): SDR104
  55–68 MB/s, SDR50 47 MB/s, High Speed 24 MB/s, no error, every tuning on
  270°.
- [x] `7.3.7-5` on ZP1, with C2: its tuning finds a window and picks its own
  phase (242–245° in SDR104, 110° in SDR50), so `0005` changes nothing for
  it: SDR104 58–60 MB/s, SDR50 42 MB/s, High Speed 21 MB/s, no error.
- [x] ZP2 (an eMMC module, an RTL8822CE in the M.2 slot), diagnostic image
  `sdmmc` with C1: the eMMC reads 171 MB/s in HS200; the PCIe link comes
  up, the card is seen and `rtw88_8822ce` loads its firmware; the microSD
  as on ZP1. One variant mounted FriendlyElec's root file system from the
  eMMC, labelled `rootfs` like ours: the diagnostic image now passes
  `root=PARTUUID=` ([hardware.md](hardware.md#tested-on-a-board)).
- [x] ZP2 again, its eMMC erased: all four variants reach Debian; microSD
  SDR104 68 MB/s, SDR50 46 MB/s, High Speed 15 MB/s, the eMMC 170–172 MB/s,
  no error; the Wi-Fi driver loads in all four.
- [x] ZP2, normal image: a Wi-Fi scan finds 17 networks (2.4 and 5 GHz);
  the PCIe link's Gen 1 is the card's limit (`LnkCap` 2.5 GT/s).
- [x] ZP2: which disk the BootROM tries first: the eMMC (`diag_bootsource`
  is the eMMC's controller in all four boots, with our boot loader on both
  disks, [hardware.md](hardware.md#bootloader)).
- [x] `kernel/test/smoke.sh`: package contents, device tree, boot to
  userspace in QEMU on a Cortex-A53.
- [x] Tested on a board with the J3 image: ZP2 boots it from microSD and
  from eMMC.
- [x] ZP2, normal image on the eMMC: a USB stick on the Type-A port is seen
  (`sda`); the watchdog restarts the board 44 s after it stops being fed;
  connected to a phone's hotspot, the Wi-Fi gets a DHCP address; powered
  by a computer over USB-C, the board is a serial port that gives a login.
- [x] The buttons, on ZP2: MASK sends `KEY_SETUP`, RECOVERY `KEY_VENDOR`
  (`evtest`). Every line of [hardware.md](hardware.md) the boards can test
  has now been; UART0 cannot be: the boards have no header for it.

**Done when** the image boots to a Debian login on the board and every line
of [docs/hardware.md](hardware.md) the boards can test has been tested.

## J3 — Image and installation ✅

- [x] `rootfs/build.sh`: mmdebstrap, Debian 13 arm64, the packages in
  `rootfs/packages.list`, the files in `rootfs/overlay/`, our kernel package
  (initramfs and `extlinux.conf` written by Debian's own hooks), a user
  `zero2` whose password must be changed at the first login.
- [x] Network: `systemd-networkd` with DHCP on Ethernet, `systemd-resolved`.
- [x] First boot (`nanopi-firstboot`): grow the root partition and file
  system, give it a PARTUUID of its own (J5), create the SSH host keys.
- [x] `image/mk-image.sh`: GPT image, U-Boot at sector 64, ext4 root at
  16 MiB labelled `rootfs` and named by PARTUUID (J5), compressed to
  `.img.xz`.
- [x] `image/test/qemu-boot.sh`: the image's Debian boots in QEMU, the first
  boot does its work, the login prompt appears, SSH answers.
- [x] `nanopi-report`: one command that gathers the board test's results.
- [x] eMMC install documented: `dd` from the system running on microSD.
- [x] Tested on a board from microSD (ZP2, card C1): U-Boot boots it
  through `extlinux.conf`, the first boot does its work, SSH login.
- [x] Tested on a board from eMMC (ZP2), installed as in
  [README, Usage](../README.md#usage): written with `dd` from the
  microSD's system, it boots on its own.

**Done when** a release-style image boots from microSD and from eMMC with no
manual step.

## J4 — CI and releases ✅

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
- [x] First release, [`v0.1.0`](https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.0): the image, the
  kernel packages and U-Boot, built and published by `release.yml`.

## J5 — Gaps and upkeep 🚧

- [x] The M.2/PCIe patch passes `checkpatch.pl --strict` and the DT binding
  check (`kernel/test/dtbs-check.sh`, run by the CI).
- [x] Send it, with `0005`, as one series of two to Heiko Stuebner's
  `for-next`: [sent on 2026-12-05](https://lore.kernel.org/linux-rockchip/20261205-zero2-dts-v1-0-eb08c4eb5ab3@protonmail.ch/), applied on 2026-12-07 (below).
  Before that: tested on ZP2 (the link comes up, the card's driver loads,
  a scan finds 17 networks). Read in `for-next` on 2026-12-05: neither
  change is there. Since [`fdb087806e`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=fdb087806e)
  (7.4-rc1), what the Zero2 shares with other NanoPi boards is in
  `rk3528-nanopi.dtsi`; both nodes stay in `rk3528-nanopi-zero2.dts`, the
  slot and the phase being the Zero2's own. Rebased there, the series
  passes `checkpatch.pl --strict` and the DT binding check. The kernel
  dropped the `Assisted-by:` tag in 7.4-rc1
  ([`1e035297ff`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=1e035297ff)): the series says in its cover letter
  how the patches were made.
- [x] Power domains (`0002`, `0003`): a `Tested-by:` on the
  [upstream thread](https://lore.kernel.org/linux-rockchip/?q=s%3A%22skip+QoS+operations+for+idle-only+domains%22). Read in
  Ulf Hansson's `next` branch on 2026-12-05: neither fix proposed there is
  in (`rockchip_pd_power()` still sends the idle request for domains
  without a power switch, every domain still gets `GENPD_FLAG_NO_STAY_ON`,
  and a domain that defers still fails the whole probe), and the thread
  has had no message since 2026-04-28. On 2026-11-22 Alexis Lothoré
  reported an [SError on usb2phy defer](https://lore.kernel.org/linux-rockchip/?q=s%3A%22SError+on+usb2phy+defer%22) on the same list. Read
  on 2026-12-05: the same crash, on a NanoPi Zero2 with 7.3.5. The USB 2.0
  PHY's probe defers, genpd then idles `PD_VO`, a domain without a power
  switch, and the next access faults; ours faulted when genpd idled the
  unused domains at boot. His workaround keeps `PD_VO` always on; `0002`
  never idles any domain without a power switch, as the March thread
  proposes. No reply after two weeks. Read again on 2026-12-08, in Linus
  Torvalds's tree (7.4-rc6) and in linux-next (`next-20261208`): still
  neither fix. The same day,
  [we replied](https://lore.kernel.org/linux-pm/G8-TLDaldDaTO-Pj_cGftoKbL9bUhh-e__rNgwAlmWy84F9ns8v3MogyunVsnY5_wiv1O-9SuMzX8dUjJbZM6fuvhrNhClKBcxgygxM0w9o=@protonmail.ch/)
  to Daniel Bozeman's last message, with Alexis Lothoré in Cc: since
  7.2-rc1 the upstream Zero2 device tree enables the USB 2.0 host with
  its PHY supply on GPIO4
  ([`ff660109f412`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=ff660109f412)),
  the setup the March series is for, and 7.3.7 with that device tree
  crashes at boot; both fixes boot our boards (each with `0003`); with
  either, `PD_GPU` is never registered and the GPU driver fails to probe;
  and a `Tested-by:` for Daniel's two patches as rebased on 7.3.7. Sent
  from Proton, which cannot set `In-Reply-To`: lore lists it under the
  thread's "loose matches on Subject". The copy for linux-rockchip waits
  for the list's moderator ("suspicious header"); linux-pm has it.
- [ ] Power domains: follow the thread, carry whichever fix is merged in
  place of `0002` and `0003`, and drop it once our kernel has it.
- [x] ~~`0004` on its own~~: the same `clk_put()` warning was fixed upstream
  by Yao Zi in [`c671660ea0af`](https://git.kernel.org/pub/scm/linux/kernel/git/ulfh/linux-pm.git/commit/?id=c671660ea0af)
  ("pmdomain: rockchip: Only put clocks that have been successfully
  obtained", in Ulf Hansson's fixes for 7.4-rc2, marked for the stable
  branches). Our `0004` is now that commit (`Backport`, packages
  `7.3.7-6`), so ours is not sent. Built; not yet tested on a board.
  Alexis Lothoré hit the same warning on a NanoPi Zero2 and sent a fix on
  2026-11-22; Ulf Hansson [answered](https://lore.kernel.org/linux-rockchip/CAPx+jO8+WAK+W8BVOSJVHoLEvQUUr0-d7gEEK+yNwhJH5skYUw@mail.gmail.com/) that `c671660ea0af` covers it.
- [x] The microSD's sample phase (`0005`): tested on ZP1 and ZP2 with C1,
  which uses it, and on ZP1 with C2, which tunes its own phase; sent
  with `0001` (above), with a `Fixes:` tag naming
  [`b944112abef4`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=b944112abef4), the commit that added the Zero2 with
  SDR104.
- [x] The series' review: Heiko Stuebner applied v1 as it was on
  2026-12-07, in `v7.5-armsoc/dts64`, so for Linux 7.5: [`dcd7267d63f2`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=dcd7267d63f2) and
  [`263af02de48b`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=263af02de48b). Our `0001` and `0005` are now those commits (`Backport`, packages
  `7.3.7-8`). Sashiko's AI review of v1 had raised one point on each
  patch, neither a bug seen on the boards:
  - `0001`: `pciem1_pins` muxes PERST# to the controller's own function,
    while the driver drives it as a GPIO; it works because requesting the
    GPIO switches the pin to GPIO, and the Radxa E20C does the same.
    ~~Muxed as a GPIO in `7.3.7-7`~~: dropped in `7.3.7-8`, to carry what
    upstream has. Not sent as a follow-up.
  - `0005`: the default phase is also used in the modes that are not
    tuned, up to High Speed; tested there at 90° and at 270°.

  ~~v2 waits a week after v1~~: no v2 was needed.
- [ ] Drop `0001` and `0005` once our kernel has them (Linux 7.5, or a
  stable branch that takes `0005` for its `Fixes:` tag).
- [x] The root partition by PARTUUID rather than by label
  ([ADR 0005](adr/0005-the-root-partition-by-partuuid.md)): each image draws
  one, each copy another at its first boot, so the microSD and the eMMC
  never take each other's root. Tested in QEMU (`image/test/qemu-boot.sh`
  boots twice).
- [x] The same on a board: ZP2 with v0.1.0's image, on the card and then
  on the eMMC, booted with the card left in and with it out. Each copy gets
  a PARTUUID of its own at its first boot and boots on its own root
  ([hardware.md](hardware.md#tested-on-a-board)).
- [x] The image built by the CI kept no owners (v0.1.0: the user's home was
  root's). The overlay now goes in with root as its owner, and
  `rootfs/build.sh` and `image/test/qemu-boot.sh` check the owners.
- [x] [`v0.1.1`](https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.1), with that fix.
- Thermal: follow upstream `tsadc` work for RK3528, or carry a patch.
- pstore/ramoops back, in a region of the RAM Linux owns (ADR 0004).
- Follow 7.3.y stable releases, then move to the next kernel once it is
  tested.
- Maybe: an apt repository so the boards get kernel updates with
  `apt upgrade`.

## Open questions

None at the moment.

Answered: the BootROM tries the eMMC before the microSD (seen on ZP2, with
our boot loader on both disks: [hardware.md](hardware.md#bootloader)); our
U-Boot, from either, boots a system on the microSD first. The M.2 slot
carries no USB, so an M.2 card's Bluetooth cannot work: the SoC's two USB
2.0 ports go to the Type-A and USB-C connectors.
`root=LABEL=rootfs` could mount another disk's root, as a diagnostic boot
did on ZP2 with FriendlyElec's system on the eMMC: both images now name
the root partition by its PARTUUID, unique to each copy once it has booted
([ADR 0005](adr/0005-the-root-partition-by-partuuid.md)). The image comes
without apt's package lists (`apt update` first), which is why `evtest`
was not found. `ping` failed without root because the image lacked
`linux-sysctl-defaults`, which Debian 13's `ping` only recommends: added.
ZP1 and ZP2 have 2 GB of RAM; ZP1 has no eMMC module and an
empty M.2 slot; ZP2 has a 64 GB eMMC module and the Wi-Fi card, a Realtek
RTL8822CE; neither has debug UART pins fitted. Networking uses
`systemd-networkd` (chosen by default; `ifupdown` can be installed instead).
