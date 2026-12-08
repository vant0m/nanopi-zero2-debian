# Hardware support

French: [docs/fr/materiel.md](fr/materiel.md).

What the NanoPi Zero2 has, and what each kernel supports. The mainline
column comes from reading the Linux 7.3 sources (`rk3528.dtsi`,
`rk3528-nanopi-zero2.dts`). The vendor column comes from FriendlyElec's
`rk3528-nanopi-rev01.dts` and `rk3528-nanopi-common.dtsi` (branch
`nanopi6-v6.1.y`, 6.1.141). What has been tried on a board is under
[Tested on a board](#tested-on-a-board); a line below turns into ✅ / ❌
"tested" once a report confirms it.

## The board

| Part            | Detail                                                                                   |
| --------------- | ---------------------------------------------------------------------------------------- |
| SoC             | Rockchip RK3528A, 4 × Cortex-A53 up to 2.0 GHz, Mali-450 GPU                             |
| RAM             | 1 GB or 2 GB LPDDR4/LPDDR4X                                                              |
| Storage         | microSD (UHS-I), socket for an eMMC module                                               |
| Ethernet        | 1 × Gigabit, RTL8211F PHY on the SoC's GMAC1                                             |
| USB             | 1 × USB 2.0 Type-A host; 1 × USB-C (power, and USB 2.0 device for flashing)              |
| M.2             | 1 × Key-E 2230, PCIe 2.1 x1, for Wi-Fi cards (PCIe only: no USB, so no Bluetooth)        |
| Expansion       | 30-pin FPC: GPIO, PWM, UART, SPI, I2C, I2S, SPDIF, power                                 |
| Other           | HYM8563 RTC, two buttons on the ADC (MASK and RECOVERY), red and green LEDs              |
| Video           | None (headless)                                                                          |
| Debug console   | UART0, 1,500,000 baud 8N1, 3.3 V                                                         |
| Size            | 45 × 45 mm                                                                               |

Sources: [CNX Software][cnx], the device trees above.

**The boards this project runs on:** two, both with 2 GB of RAM and no
debug UART header. ZP2 has a 64 GB eMMC module (57.6 GiB, `A3A561`) and a
Realtek RTL8822CE Wi-Fi card in the M.2 slot (PCIe ID `[10ec:c822]`); ZP1
has neither ([Tested on a board](#tested-on-a-board)).

## Support by kernel

| Function                     | Linux 7.3 (mainline)                                                                            | Vendor 6.1 (BSP) |
| ---------------------------- | ----------------------------------------------------------------------------------------------- | :--------------: |
| Serial console (UART0)       | ✅ `stdout-path = "serial0:1500000n8"`                                                           | ✅               |
| Gigabit Ethernet             | ✅ `&gmac1`, `rgmii-id`, RTL8211F on `&mdio1`. **Tested:** DHCP, 1000 Mb/s full duplex             | ✅               |
| eMMC                         | ✅ `&sdhci`, 8-bit, HS200. **Tested** on ZP2: HS200, 8-bit, 198 MHz, 1 GiB read at 170–172 MB/s without an error, in six boots. At start-up the driver prints "Can't reduce the clock below 52MHz in HS200/HS400 mode" three times, and the reads do not suffer from it. **Booting** from it tested too: the image, written with `dd` from the microSD's system, boots on its own | ✅               |
| microSD                      | ✅ `&sdmmc`, 4-bit, up to SDR104, 1.8/3.3 V switching. **Tested** with two cards, C1 (SanDisk Extreme 32 GB) and C2 (Samsung EVO Plus 32 GB), 1 GiB read in each mode: SDR50 (40 MB/s) and High Speed (20 MB/s) without an error on both. In SDR104, when tuning finds that every phase works, the driver falls back to the default phase of `rk3528.dtsi`, 90°, and C1 then fails reads; with a default of 180°, 225°, 270° or 315° it reads 56–69 MB/s without an error, and C2 reads 55–58 MB/s at the phases tuning picks (241–281°). Patch 0005 sets 270° (accepted upstream for Linux 7.5: [`263af02de48b`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=263af02de48b)): with `7.3.7-5`, C1 reads 55–68 MB/s in SDR104 and 43–47 MB/s in SDR50, without an error, on ZP1 and on ZP2; C2, whose tuning finds a window, still picks its own phase (242–245°) and reads 58–60 MB/s, on ZP1. FriendlyElec's tree tunes this controller its own way (`rockchip,use-v2-tuning`), which mainline lacks | ✅               |
| USB 2.0 Type-A host          | ✅ `&usb_host0_ehci`, `&usb_host0_ohci`, `&usb2phy_host`. **Tested** on ZP2: a USB stick (SanDisk Ultra, `0781:5581`, 57 GiB) on the EHCI bus is seen as `sda` with its partition | ✅               |
| USB-C device mode            | ✅ the DWC3 controller is enabled with `dr_mode = "otg"`. **Tested** on ZP2: powered by a computer over USB-C, the board is a USB serial device (`fe500000.usb` `configured`), and `screen /dev/ttyACM0 115200` on the computer gives a login prompt | ✅               |
| RTC                          | ✅ HYM8563 on `&i2c1`. **Tested:** keeps the time across reboots, but not while the board is unpowered: ZP2's lost it in a 10-minute power-off | ✅               |
| Buttons                      | ✅ `adc-keys` on SARADC channels 0 and 1. **Tested** on ZP2: MASK sends `KEY_SETUP` (141) on `adc-keys-0`, RECOVERY `KEY_VENDOR` (360) on `adc-keys-1`, a press and a release each (`evtest`) | ✅               |
| LEDs                         | ✅ `gpio-leds`: red heartbeat, green status. **Tested:** the heartbeat beats                       | ✅               |
| CPU frequency scaling        | ✅ OPP table, `vdd_arm` PWM regulator. **Tested:** `cpufreq-dt`, 1.2 to 2.016 GHz                  | ✅               |
| Watchdog                     | ✅ in `rk3528.dtsi`, `dw_wdt`. **Tested** on ZP2: `/dev/watchdog0`, timeout 44 s (`wdctl`); opened and no longer fed, it restarts the board after 44 s | ✅               |
| M.2 Key-E (PCIe)             | 🩹 the SoC's PCIe controller works upstream (ArmSoM Sige1, Radxa E20C, ROCK 2) but is not enabled for the Zero2; we carry a DTS patch (the PCIe pins of mux 1, as on the Radxa E20C and in the vendor tree), accepted upstream for Linux 7.5 ([`dcd7267d63f2`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=dcd7267d63f2)). **Tested** on ZP1 with an empty slot: the controller starts and reports "Device not found", as it should. On ZP2 with the RTL8822CE: the link comes up at Gen 1 x1, the card's limit (its `LnkCap` is 2.5 GT/s, the root port's 5 GT/s), the card is seen as `[10ec:c822]`, ASPM L0s and L1 | ✅ |
| Wi-Fi RTL8822CE (M.2)        | ✅ upstream driver `rtw88_8822ce`, firmware `rtw88/rtw8822c_fw.bin` from Debian's `firmware-realtek`; needs the PCIe patch above. **Tested** on ZP2: the driver loads the firmware (9.9.15, and 9.9.4 for wake-on-WLAN) and creates `wlp1s0`, not blocked by rfkill; a scan finds 17 networks, on 2.4 and 5 GHz; connected to a phone's hotspot (`wpa_supplicant@wlp1s0`), it gets a DHCP address | ✅ |
| Bluetooth of the RTL8822CE   | ❌ not available: an M.2 card's Bluetooth goes over USB, and the slot has none. The SoC's two USB 2.0 ports go to the Type-A and USB-C connectors (our device tree and FriendlyElec's), and on ZP2, with the card fitted, nothing appears on the host port (`lsusb`: only its root hubs) and there is no `/sys/class/bluetooth`. A USB Bluetooth adapter on the Type-A port would use `btusb` | ❌ |
| Temperature sensor, throttling | ❌ no `tsadc` node or thermal zones upstream, still missing in 7.4-rc5                        | ✅               |
| Hardware crypto, RNG         | ❌ not upstream                                                                                  | ✅               |
| GPU, video decoder           | Not relevant: no video output                                                                    | ✅               |

## Tested on a board

Two boards: **ZP1**, 2 GB of RAM, no eMMC module, an empty M.2 slot, where
the rows up to the `7.3.7-5` one were tested; and **ZP2**, 2 GB of RAM, with
an eMMC module (whose content can be erased) and an RTL8822CE card in the
M.2 slot, for the eMMC, PCIe and Wi-Fi rows.

| Date       | What                     | Result                                                                                       |
| ---------- | ------------------------ | -------------------------------------------------------------------------------------------- |
| 2026-12-02 | J1 test image (U-Boot)   | ✅ starts from microSD; microSD seen; USB started; Ethernet gets a DHCP address. No eMMC fitted, no USB stick |
| 2026-12-02 | Image, kernel `7.3.7-1`  | ❌ the kernel stopped before the LED driver (red LED steady, no network) |
| 2026-12-02 | Image, kernel `7.3.7-2` (no ramoops) | ❌ same |
| 2026-12-02 | Diagnostic image, first set of variants | ❌ U-Boot loaded the kernel, initramfs and device tree and started the kernel in all four (`diag_stage=booti`); no variant reached the initramfs: not our device tree patch, not the USB gadget, CPU frequency scaling, clocks or power domains |
| 2026-12-02 | Diagnostic image, kernel log captured after RESET | 🔎 the kernel boots far (4 CPUs, PSCI, memory, SCMI) and dies in the Rockchip power-domain driver: idling PD_RKVENC/VO/VPU, which have no power switch, makes the next PMU read fault (`synchronous external abort` in `rockchip_pmu_set_idle_request`). Same with every variant. Fixed by `kernel/patches/0002`–`0004` (packages `7.3.7-3`): images A and B below get past it |
| 2026-12-03 | Image A, kernel `7.3.7-3` (Daniel Bozeman's fix) | 🟡 the kernel runs past the crash: the red LED beats (heartbeat trigger). No network: init hangs, see the diagnostic row below |
| 2026-12-03 | Image B, kernel `7.3.7-3` (Jonas Karlman's fix) | 🟡 the same as A: the red LED beats, no network, for the same reason. Both fixes get past the crash |
| 2026-12-03 | Diagnostic image, kernel `7.3.7-3` | 🔎 the kernel boots through: Ethernet controller found (RGMII), microSD in SDR104 with both partitions, then `Run /init`. In variants 1–3 nothing follows, and the root file system is never mounted; variant 4, without the USB serial gadget, mounts it. Cause: `/dev/console` was the gadget (`console=ttyGS0`), and writing to it blocks until a computer opens the port, so on a charger init hung at its first message. Fixed by putting UART0 last on the command line ([ADR 0004](adr/0004-a-console-without-a-debug-uart.md)): it works, next row |
| 2026-12-03 | Diagnostic image A, kernel `7.3.7-3`, console fixed | ✅ all four variants reach Debian, write their logs and reboot on their own. Ethernet: DHCP lease, 1000 Mb/s full duplex. microSD in SDR104, with re-tuning and failed readahead reads, to watch. USB host controllers start (no device plugged). The RTC keeps the time across reboots. LEDs and ADC keys found. CPU frequency 1.2 to 2.016 GHz. zram swap works, without zstd (fixed in `7.3.7-4`). PCIe: the controller starts, "Device not found": the slot was empty. The GPU driver fails: its power domain is skipped (patch 0003), no use without a screen |
| 2026-12-03 | Diagnostic image B, kernel `7.3.7-3` (Jonas Karlman's fix), console fixed | ✅ the same as A: all four variants reach Debian, write their logs and reboot on their own; 1000 Mb/s, a DHCP lease in three of them (variant 2 from another subnet and variant 3 none within 30 s: a network device's update had dropped the board's VLAN, nothing on the board). Both power-domain fixes work. microSD: failed readahead reads in three variants (8 in the first), none in the second, and "Card stuck being busy" at boot in the fourth: it changes from one boot to the next, at the same speed. Card or kernel: see the next row |
| 2026-12-03 | Diagnostic image `sdmmc`, kernel `7.3.7-4`, two microSD cards: C1 (SanDisk Extreme 32 GB, `SE32G`) and C2 (Samsung EVO Plus 32 GB, `EB2MW`) | 🔎 1 GiB read in each mode. C2: SDR104 55–58 MB/s (tuned phases 241° and 247°), SDR50 39 MB/s, High Speed 20 MB/s, no error. C1: SDR50 40 MB/s and High Speed 20 MB/s, no error. C1 in SDR104: the read failed after 8 MiB in the first boot, where every tuning found that all phases work and used the default phase, 90°; in the fourth, tuning found a window and picked 281°, and 1 GiB read without an error (20 MB/s). C1's tuning block passes at every phase but its data does not, and the default phase does not suit this board (next row). Both `7.3.7-4` fixes work: zstd for zram, no host name from DHCP. A DHCP lease in every boot |
| 2026-12-03 | Diagnostic image `sdphase`, kernel `7.3.7-4`, card C1 | ✅ SDR104 with the default sample phase set to 180°, 225°, 270° and 315° (U-Boot edits the device tree). In all four, tuning found that every phase works and used the default; 1 GiB read without an error, re-tuning or re-initialisation: 56, 67, 69 and 68 MB/s. C1 reads well once the phase is right: 90° was the problem, not the card. Patch 0005 sets 270° in `7.3.7-5` |
| 2026-12-03 | Diagnostic image `sdmmc`, kernel `7.3.7-5` (patch 0005), ZP1, card C1 | ✅ 1 GiB read in each mode, without an error, re-tuning or re-initialisation: SDR104 55 and 68 MB/s, SDR50 47 MB/s, High Speed 24 MB/s. Every tuning found that all phases work and used 270°, in SDR50 too. `vN.started` and the report show our U-Boot (`2026.10-g5508406582f6`, `boot_targets=mmc1 mmc0 ...`). A DHCP lease in every boot. The RTC had lost the time while the board was unpowered; NTP set it again in the first boot. "mmc0: Failed to initialize a non-removable card": ZP1 has no eMMC module |
| 2026-12-03 | Diagnostic image `sdmmc`, kernel `7.3.7-5`, ZP2, card C1, FriendlyElec's system still on the eMMC | 🔎 Our U-Boot ran (`2026.10-g5508406582f6`, our `boot_targets`) although FriendlyElec's boot loader was on the eMMC; Linux's early boot ran 2.7 times slower than in every other run, a sign that FriendlyElec's first stage started our U-Boot ([Bootloader](#bootloader)). Variants 1 and 2 reach Debian. microSD: SDR104 55 MB/s and SDR50 47 MB/s at 270°, no error. eMMC: HS200, 8-bit, 198 MHz, 1 GiB read at 171 MB/s, no error, in both. PCIe: link up at Gen 1 x1, the RTL8822CE seen; `rtw88_8822ce` loads its firmware and creates `wlp1s0`. No USB device, so no Bluetooth. A DHCP lease at 1000 Mb/s; no failed unit. The RTC had lost the time. Variant 3 mounted the eMMC's root file system instead of the card's: both are labelled `rootfs`, and with `root=LABEL=rootfs` the kernel takes whichever it finds first. FriendlyElec's system then ran on our kernel, from its read-only root, and wrote no log; variant 4 never started. The diagnostic image now passes `root=PARTUUID=` of its own partition. The eMMC's first 32 MiB were then erased ([bring-up.md](bring-up.md#a-board-with-a-system-on-its-emmc)) |
| 2026-12-03 | Diagnostic image `sdmmc`, kernel `7.3.7-5`, ZP2 with its eMMC erased, card C1 again (its root file system already grown: no first boot) | ✅ All four variants reach Debian, write their logs and reboot on their own; our U-Boot. microSD, 1 GiB read in each, without an error, re-tuning or re-initialisation: SDR104 68 MB/s twice (tuning found a window and picked 280°), SDR50 46 MB/s (every phase works, 270°), High Speed 15 MB/s (20–24 on ZP1). The empty eMMC: HS200, 170–172 MB/s in all four, no error. PCIe link up and `rtw88_8822ce` loaded in all four; still no USB device. A DHCP lease at 1000 Mb/s every time; no failed unit. The RTC kept the time through the power-off after the erase. Linux's early boot as fast as on ZP1 |
| 2026-12-03 | Normal image, kernel `7.3.7-5`, ZP2, card C1, empty eMMC | ✅ U-Boot boots Debian from the microSD through `extlinux.conf`, without the diagnostic script; the first boot grows the root file system and creates the SSH host keys; login over SSH. Wi-Fi: a scan finds 17 networks, on 2.4 and 5 GHz. PCIe: the RTL8822CE's `LnkCap` is 2.5 GT/s, the root port's 5 GT/s: Gen 1 is the card's limit. A DHCP lease at 1000 Mb/s; no failed unit. The RTC had lost the time again |
| 2026-12-03 | Normal image on the eMMC, kernel `7.3.7-5`, ZP2, no microSD | ✅ The board boots from the eMMC: our U-Boot from the eMMC, Debian through `extlinux.conf`, root `/dev/mmcblk0p1`. The image was written with `dd` from the microSD's system (850 MiB in 6 s). The file system fills the 57 GiB; the SSH host keys are there; login over SSH. Wi-Fi scan: 18 networks. A DHCP lease at 1000 Mb/s; no failed unit. The journal says an earlier boot did not shut down cleanly: the power had been cut during the first boot, which ran again at the next one. The RTC had lost the time in a 10-minute power-off |
| 2026-12-03 | Normal image on the eMMC, kernel `7.3.7-5`, ZP2: USB host, watchdog | ✅ A USB stick on the Type-A port (SanDisk Ultra, `0781:5581`): seen on the EHCI bus, `sda`, 57.3 GiB, its partition read. The watchdog: `dw_wdt`, timeout 44 s; the board restarted 44 s after `/dev/watchdog0` was opened and left unfed. `evtest`, for the buttons, was not found by apt: the image comes without package lists until `apt update` |
| 2026-12-03 | Normal image on the eMMC, kernel `7.3.7-5`, ZP2: Wi-Fi connection | ✅ Connected to a phone's hotspot with `wpa_supplicant@wlp1s0` and a `systemd-networkd` file for DHCP: `wlp1s0` up, with an address from the hotspot, next to Ethernet's. `ping` failed for the user `zero2` ("missing cap_net_raw"): Debian 13's `ping` relies on `net.ipv4.ping_group_range`, set by `linux-sysctl-defaults`, which the image lacked; added to the image since. `iw` is in `/usr/sbin`: `sudo iw` |
| 2026-12-03 | Normal image on the eMMC, kernel `7.3.7-5`, ZP2: USB-C device mode | ✅ Powered by a computer over the USB-C cable alone: `/sys/class/udc/fe500000.usb/state` says `configured`, and `screen /dev/ttyACM0 115200` on the computer gives a login prompt, with which the board was logged into: the USB serial gadget and systemd's getty on `ttyGS0` work ([ADR 0004](adr/0004-a-console-without-a-debug-uart.md)) |
| 2026-12-03 | Diagnostic image `sdmmc`, kernel `7.3.7-5`, ZP2 with our normal image on the eMMC, card C1 | ✅ **The BootROM tries the eMMC first:** `bootsource` is `/soc/mmc@ffbf0000`, the eMMC's controller, in all four boots, for the first stage and for the SPL. Our U-Boot from the eMMC then ran the card's diagnostic script, and the four variants reached Debian on the card's root file system (`root=PARTUUID=`) and wrote their logs. When `ums` returned after the four, U-Boot went on to the eMMC's system, an image from before the PARTUUID change: with `root=LABEL=rootfs`, it mounted the card's root file system ([ADR 0005](adr/0005-the-root-partition-by-partuuid.md)). The diagnostic script now stays in `ums` until the power is cut. microSD (C1 written again, so variant 1 was a first boot), 1 GiB read in each, without an error, re-tuning or re-initialisation: SDR104 63 MB/s (first boot) and 68 MB/s, both on the default 270° (every phase works), SDR50 43 MB/s (270°), High Speed 24 MB/s, as on ZP1. The eMMC, with our normal image: HS200, 170–173 MB/s in all four. The first boot gave the card's root partition a new PARTUUID (`d2b0aa31…` became `f7a9090b…`) and wrote it to `extlinux.conf`; variants 2 to 4 booted with `root=PARTUUID=` the new one. PCIe link up and `rtw88_8822ce` loaded in all four; a Wi-Fi scan finds 17–18 networks. A DHCP lease at 1000 Mb/s every time; no failed unit. The RTC had lost the time |
| 2026-12-03 | Diagnostic image `sdmmc`, kernel `7.3.7-5`, ZP1, card C2 | ✅ Our U-Boot from the card (`bootsource` is the microSD's controller: ZP1 has no eMMC). All four variants reach Debian, write their logs and reboot on their own. microSD, 1 GiB read in each, without an error, re-tuning or re-initialisation: SDR104 60 MB/s (first boot) and 58 MB/s, SDR50 42 MB/s, High Speed 21 MB/s. Tuning found a window every time and picked its own phase, 242° and 245° in SDR104 and 110° in SDR50, as with `7.3.7-4` (241°, 247°, 110°): patch 0005's default is used only when every phase works, so it changes nothing for this card. The first boot gave the root partition a new PARTUUID (`d2b0aa31…` became `4bb4bb75…`); variants 2 to 4 booted with it. PCIe: the empty slot, "Device not found"; Linux's early boot waits for that link about 0.9 s longer than on ZP2, as in ZP1's earlier runs. A DHCP lease at 1000 Mb/s every time; no failed unit. The RTC had lost the time |
| 2026-12-04 | Normal image of v0.1.0 (from the Release), ZP2: a PARTUUID for each copy | ✅ Written to card C1 and booted through the U-Boot of the eMMC, which held an older image: the first boot gave the card's root partition a new PARTUUID (the image's `2db33fb2…` became `e6ac58e3…`) and wrote it to `extlinux.conf`, `/etc/default/u-boot` and `/etc/fstab`. After a reboot, U-Boot passed `root=PARTUUID=e6ac58e3…` from `extlinux.conf`, and the first-boot service did not run again. The image, written to the eMMC from the card's system (849 MiB at 104 MB/s), has the image's PARTUUID there. With the card left in, the board boots the card's system, on `/dev/mmcblk1p1`, and the eMMC's partition keeps the image's PARTUUID. Without the card, the eMMC's first boot gives it its own (`f95e296c…`), and the next boot finds the root by it. No failed unit. Logging in over SSH printed "Could not chdir to home directory /home/zero2: Permission denied": the image built by the CI had every file owned by root, fixed since ([CHANGELOG](../CHANGELOG.md)) |
| 2026-12-04 | Normal image of v0.1.0 on the eMMC, ZP2: buttons | ✅ `evtest`, after `apt update`: MASK, on `adc-keys-0`, sends `KEY_SETUP` (141), and RECOVERY, on `adc-keys-1`, `KEY_VENDOR` (360); each press gives a `value 1` and a `value 0` line, 100 to 200 ms apart (the ADC is read every 100 ms) |

## Bootloader

| Part        | Upstream status                                                                                               |
| ----------- | ------------------------------------------------------------------------------------------------------------- |
| U-Boot      | `nanopi-zero2-rk3528_defconfig` in v2026.10: eMMC, SD, Ethernet, USB, buttons, LEDs, `ums`, `rockusb`          |
| DDR init    | Rockchip binary only: `rk3528_ddr_1056MHz_v1.14.bin` from rkbin                                               |
| BL31 (TF-A) | Rockchip binary only: `rk3528_bl31_v1.21.elf` from rkbin; upstream TF-A v2.14 has no RK3528 port              |

See [ADR 0003](adr/0003-rockchip-binaries-for-ddr-init-and-bl31.md).

**Boot order** (tested on ZP2, 2026-12-03): the BootROM tries the eMMC
before the microSD. With our boot loader on both disks, the diagnostic
image recorded `bootsource` = `/soc/mmc@ffbf0000`, the eMMC's controller, in
all four boots. With a boot loader on the eMMC, ours or FriendlyElec's, the
card's never runs; earlier, FriendlyElec's first stage on ZP2's eMMC
started our U-Boot from the card, at the lower CPU clock our SPL would have
raised. Our U-Boot, from either disk, then looks for a system on the
microSD first (`boot_targets=mmc1 mmc0 ...`, `mmc1` being `&sdmmc`): a card
still boots its own system, through the eMMC's U-Boot. To try another
U-Boot from a card on a board whose eMMC has one, erase the eMMC's first
32 MiB ([bring-up.md](bring-up.md#a-board-with-a-system-on-its-emmc)).

## Not known yet

- The debug UART: photos of the board show a 2 × 4 pin header marked
  `CON28`, next to the USB-C port, which matches the "8-pin debug UART" of
  spec summaries; its pinout is not known here. The boards in hand were
  reported without debug pins, so tests run without a console
  ([bring-up.md](bring-up.md)).
- Whether 270° suits other cards and other Zero2 boards: the right phase
  depends on the board's wiring and on the card. Tested with C1 on ZP1 and
  ZP2; C2 never falls back to it, its tuning finds a window. Why C1 read at 20 MB/s at a tuned 281° on ZP1 (`sdmmc`
  set with `7.3.7-4`, variant 4), but at 68 MB/s at 270° there and at a
  tuned 280° on ZP2, is not known.
- What slows the microSD in the first boot of a freshly written card:
  variant 1 read 55–56 MB/s against 67–69 in the others, in the `sdphase`
  set (at 180°) and with `7.3.7-5` (at 270°, on ZP1 and ZP2). In ZP2's
  second run, where variant 1 was not a first boot, it read 68 MB/s; in its
  third, a first boot again, 63 MB/s. C2 shows no such gap (60 against
  58 MB/s). Likely
  ext4 initialising the new inode tables in the background after the first
  boot grows the file system; not checked.
- Why ZP2's RTC once kept the time without power: it lost it in a
  10-minute power-off, and ZP1's had lost it too (2026-12-03), and no
  battery is fitted on either board as far as we know; yet it kept the time
  through the power-off after the eMMC erase, with the power unplugged. A
  capacitor that lasts a short power-off would explain both; not checked.
- How hot the board runs under load without throttling.

[cnx]: https://www.cnx-software.com/2024/09/13/nanopi-zero2-tiny-headless-arm-linux-computer-with-gigabit-ethernet-usb-port-and-m-2-key-e-socket/
