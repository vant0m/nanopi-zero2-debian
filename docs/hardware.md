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
| M.2             | 1 × Key-E 2230, PCIe 2.1 x1, for Wi-Fi/Bluetooth cards                                   |
| Expansion       | 30-pin FPC: GPIO, PWM, UART, SPI, I2C, I2S, SPDIF, power                                 |
| Other           | HYM8563 RTC, two buttons on the ADC (MASK and RECOVERY), red and green LEDs              |
| Video           | None (headless)                                                                          |
| Debug console   | UART0, 1,500,000 baud 8N1, 3.3 V                                                         |
| Size            | 45 × 45 mm                                                                               |

Sources: [CNX Software][cnx], the device trees above.

**The boards this project runs on:** 2 GB of RAM, a 64 GB eMMC module, a
Realtek RTL8822CE Wi-Fi card in the M.2 slot (PCIe ID seen as
`01:00.0 Network controller: Realtek RTL8822CE`), and no debug UART header.
The board used for the tests so far has neither the eMMC module nor a card
in the M.2 slot.

## Support by kernel

| Function                     | Linux 7.3 (mainline)                                                                            | Vendor 6.1 (BSP) |
| ---------------------------- | ----------------------------------------------------------------------------------------------- | :--------------: |
| Serial console (UART0)       | ✅ `stdout-path = "serial0:1500000n8"`                                                           | ✅               |
| Gigabit Ethernet             | ✅ `&gmac1`, `rgmii-id`, RTL8211F on `&mdio1`. **Tested:** DHCP, 1000 Mb/s full duplex             | ✅               |
| eMMC                         | ✅ `&sdhci`, 8-bit, HS200                                                                        | ✅               |
| microSD                      | ✅ `&sdmmc`, 4-bit, up to SDR104, 1.8/3.3 V switching. **Tested** with two cards, C1 (SanDisk Extreme 32 GB) and C2 (Samsung EVO Plus 32 GB), 1 GiB read in each mode: SDR50 (40 MB/s) and High Speed (20 MB/s) without an error on both. In SDR104, when tuning finds that every phase works, the driver falls back to the default phase of `rk3528.dtsi`, 90°, and C1 then fails reads; with a default of 180°, 225°, 270° or 315° it reads 56–69 MB/s without an error, and C2 reads 55–58 MB/s at the phases tuning picks (241–281°). Patch 0005 sets 270°: with `7.3.7-5`, C1 reads 55–68 MB/s in SDR104 and 47 MB/s in SDR50, without an error. FriendlyElec's tree tunes this controller its own way (`rockchip,use-v2-tuning`), which mainline lacks | ✅               |
| USB 2.0 Type-A host          | ✅ `&usb_host0_ehci`, `&usb_host0_ohci`, `&usb2phy_host`. Controllers start; no device tried yet   | ✅               |
| USB-C device mode            | ❔ the DWC3 controller is enabled with `dr_mode = "otg"`; gadget mode untested                   | ✅               |
| RTC                          | ✅ HYM8563 on `&i2c1`. **Tested:** keeps the time across reboots                                  | ✅               |
| Buttons                      | ✅ `adc-keys` on SARADC channels 0 and 1. Found at boot; presses not tried yet                     | ✅               |
| LEDs                         | ✅ `gpio-leds`: red heartbeat, green status. **Tested:** the heartbeat beats                       | ✅               |
| CPU frequency scaling        | ✅ OPP table, `vdd_arm` PWM regulator. **Tested:** `cpufreq-dt`, 1.2 to 2.016 GHz                  | ✅               |
| Watchdog                     | ✅ in `rk3528.dtsi`                                                                              | ✅               |
| M.2 Key-E (PCIe)             | 🩹 the SoC's PCIe controller works upstream (ArmSoM Sige1, Radxa E20C, ROCK 2) but is not enabled for the Zero2; we carry a DTS patch (the PCIe pins of mux 1, as on the Radxa E20C and in the vendor tree). **Tested** without a card: the controller starts and reports "Device not found", as it should with an empty slot. Not tested with a card | ✅ |
| Wi-Fi RTL8822CE (M.2)        | Upstream driver `rtw88_8822ce`, firmware `rtw88/rtw8822c_fw.bin` from Debian's `firmware-realtek`; needs the PCIe patch above | ✅ |
| Bluetooth of the RTL8822CE   | ❔ goes over USB on M.2 cards; whether the Zero2's slot wires USB is not known | ❔ |
| Temperature sensor, throttling | ❌ no `tsadc` node or thermal zones upstream, still missing in 7.4-rc5                        | ✅               |
| Hardware crypto, RNG         | ❌ not upstream                                                                                  | ✅               |
| GPU, video decoder           | Not relevant: no video output                                                                    | ✅               |

## Tested on a board

Two boards: **ZP1**, 2 GB of RAM, no eMMC module, an empty M.2 slot, where
every row below was tested; and **ZP2**, with an eMMC module (whose content
can be erased) and an RTL8822CE card in the M.2 slot, next: the eMMC, PCIe
and Wi-Fi rows wait for it.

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

## Bootloader

| Part        | Upstream status                                                                                               |
| ----------- | ------------------------------------------------------------------------------------------------------------- |
| U-Boot      | `nanopi-zero2-rk3528_defconfig` in v2026.10: eMMC, SD, Ethernet, USB, buttons, LEDs, `ums`, `rockusb`          |
| DDR init    | Rockchip binary only: `rk3528_ddr_1056MHz_v1.14.bin` from rkbin                                               |
| BL31 (TF-A) | Rockchip binary only: `rk3528_bl31_v1.21.elf` from rkbin; upstream TF-A v2.14 has no RK3528 port              |

See [ADR 0003](adr/0003-rockchip-binaries-for-ddr-init-and-bl31.md).

## Not known yet

- The debug UART: photos of the board show a 2 × 4 pin header marked
  `CON28`, next to the USB-C port, which matches the "8-pin debug UART" of
  spec summaries; its pinout is not known here. The boards in hand were
  reported without debug pins, so tests run without a console
  ([bring-up.md](bring-up.md)).
- Which the BootROM tries first, eMMC or microSD. The J1 board had no eMMC,
  and Rockchip does not publish the RK3528's order; on its other SoCs the
  eMMC comes first. ZP2 tells. Our U-Boot itself looks on the
  microSD first (`boot_targets=mmc1 mmc0 ...`, `mmc1` being `&sdmmc`).
- Whether the M.2 slot carries USB, for the RTL8822CE's Bluetooth.
- Whether 270° suits other cards and other Zero2 boards: the right phase
  depends on the board's wiring and on the card. Tested with C1 on ZP1;
  C2 and ZP2 are next. Why C1 read at 20 MB/s at a tuned 281° (`sdmmc` set
  with `7.3.7-4`, variant 4) but at 68 MB/s at 270° is not known.
- Why variant 1 reads slower than the others: 55–56 MB/s against 67–69, in
  the `sdphase` set (at 180°) and with `7.3.7-5` (at 270°). Likely the first
  boot: it grows the root file system, and ext4 then initialises the new
  inode tables in the background while the card is read. Not checked.
- Whether the RTC can keep the time while the board is unpowered: ZP1's
  had lost it (2026-12-03).
- How hot the board runs under load without throttling.

[cnx]: https://www.cnx-software.com/2024/09/13/nanopi-zero2-tiny-headless-arm-linux-computer-with-gigabit-ethernet-usb-port-and-m-2-key-e-socket/
