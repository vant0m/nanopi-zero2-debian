# Bring-up on the board

French: [docs/fr/mise-au-point.md](fr/mise-au-point.md).

How to test each milestone on a NanoPi Zero2, and what to send back. The
boards this project uses have **no debug UART header**, so every test works
without a serial console; the serial-console way is kept for boards that
have one.

## J1 — U-Boot, without a serial console

A test image runs the checks on its own and leaves the results on the card.

### 1. Build or get the test image

```sh
./u-boot/build.sh && ./u-boot/test-image.sh   # → out/u-boot/j1-test-sd.img.xz
```

The image holds U-Boot and a small FAT partition, `J1TEST`, with `boot.scr`
(the script: [u-boot/test/j1-boot.cmd](../u-boot/test/j1-boot.cmd)). U-Boot
finds the script, checks the eMMC, the microSD, USB and Ethernet, writes
`j1-result.txt` to that partition, then shows the microSD to the computer on
the USB-C cable as a USB drive.

### 2. Write it to a microSD card

This erases the card.

```sh
xzcat out/u-boot/j1-test-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

On macOS use `/dev/rdiskN` and `bs=4m`; on Windows, balenaEtcher or Raspberry
Pi Imager take the `.img.xz` as it is.

### 3. Boot

- Ethernet cable on a network with DHCP; a USB stick in the Type-A port if
  you have one.
- Power the board **from a computer**, with a USB-C data cable: that is the
  cable the card shows up on at the end.

| LEDs                       | Meaning                                         |
| -------------------------- | ----------------------------------------------- |
| green on, red off          | the test script is running (up to a minute)     |
| green and red on           | finished, `j1-result.txt` written               |
| red blinking for 20 s      | the script ran but could not write the file     |

At the end the computer sees a drive named `J1TEST` with `j1-result.txt`. If
it does not (a charger instead of a computer, for instance), power off and
read the microSD in the computer.

**With the eMMC module fitted**, two things can happen, and both are worth
knowing:

- the LEDs above, and `j1_mmc0_emmc=found` in the file: the board tries the
  microSD before the eMMC;
- FriendlyElec's system starts as usual: the board tries the eMMC first.
  Take the eMMC module out and boot again.

No green LED and no drive after two minutes means U-Boot did not start: send
what the LEDs did.

### 4. Send back

The content of `j1-result.txt`, and whether the eMMC was fitted. A good run
looks like this:

```text
j1_dhcp=ok
j1_from=mmc 1:1
j1_mmc0_emmc=found        (missing if the eMMC module is out)
j1_mmc1_sd=found
j1_script=ran
j1_usb_start=ok
j1_usb_storage=found      (none without a USB stick)
ipaddr=192.168.x.y
...
```

**J1 is done when** the script runs, `j1_mmc1_sd=found` and `j1_dhcp=ok`;
the eMMC is checked as well if the board starts from the microSD with the
module in.

## J1 — U-Boot, with a serial console

For boards with a debug UART.

- **Adapter:** 3.3 V, able to do **1,500,000 baud** (CP2102N, FT232R/FT232H,
  CH343). Settings: 1500000 8N1, no flow control. GND to GND, adapter TX to
  the board's UART0 RX, adapter RX to UART0 TX; leave VCC unconnected.
- **Terminal:** `tio -b 1500000 /dev/ttyUSB0` (or `picocom`; PuTTY on
  Windows), started before powering the board.
- **Image:** `out/u-boot/u-boot-sd.img.xz` (U-Boot only), written like the
  test image above.

Expected banner, then the prompt after pressing a key:

```text
U-Boot SPL 2026.10-g5508406582f6 (Oct 05 2026 - 21:35:33 +0000)
...
U-Boot 2026.10-g5508406582f6 (Oct 05 2026 - 21:35:33 +0000)
Model: FriendlyElec NanoPi Zero2
...
Hit any key to stop autoboot:  2
```

Commands to run, and send back the whole log:

```text
version
meminfo
mmc list
mmc dev 1
mmc info
mmc dev 0
mmc info
usb start
usb tree
net list
dhcp
led list
button list
```

`mmc dev 1` is the microSD card, `mmc dev 0` the eMMC.

## J2 and J3 — the Debian image

The kernel (J2) is tested on the board with the image (J3): a kernel alone
has nothing to run.

### 1. Write the image to a microSD card

```sh
xzcat nanopi-zero2-debian13-linux7.3.7-YYYYMMDD.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

### 2. Boot

Ethernet cable on the network; power over USB-C, from a computer to get the
console, or from a charger. Without a debug UART, the board shows how it is
doing in three ways:

| What                                   | Meaning                                                         |
| -------------------------------------- | --------------------------------------------------------------- |
| Red LED beating twice, pause, repeat   | Linux is running (heartbeat)                                    |
| A new serial port on the computer      | `/dev/ttyACM0` (Linux), `/dev/tty.usbmodem*` (macOS), a COM port (Windows): kernel messages and a login prompt, at any speed |
| `nanopi-zero2` in the router's DHCP list | the network is up; SSH works                                  |

The first boot takes a minute longer: it grows the partition to the whole
card and creates the SSH host keys.

```sh
tio /dev/ttyACM0                  # the console over USB-C
ssh zero2@<the board's address>   # or over the network
```

Login `zero2`, password `zero2`: it must be changed at once.

### 3. Send back

```sh
sudo nanopi-report > report.txt
```

`nanopi-report` gathers what [hardware.md](hardware.md) asks to test
(storage, Ethernet, USB, PCIe and Wi-Fi, RTC, LEDs, buttons, CPU frequency,
USB console, pstore, kernel errors). Send `report.txt` back, and say
whether the red LED beats and whether the USB-C console appeared.

The report also scans for Wi-Fi networks when the board has a card (their
number and frequencies, not their names).

### 4. What the report cannot test

These need a hand on the board, or something at the other end. The image
comes without apt's package lists: `sudo apt update` before installing
anything.

**A USB device on the Type-A port** (tested on ZP2): plug in a USB stick,
then `lsusb; lsblk`: it shows as `sda`.

**The watchdog** (tested on ZP2): `sudo wdctl` shows its timeout, 44 s.
Then hold `/dev/watchdog0` open without feeding it; the board restarts
when the timeout runs out:

```sh
sudo sh -c 'exec 3>/dev/watchdog0; sleep 120'
```

**A Wi-Fi connection**, to a phone's hotspot for instance. The image has
`wpa_supplicant` but no network file for Wi-Fi: create one for DHCP, write
the network's name and password, then start `wpa_supplicant` on the
interface (`wlp1s0` for the card in the M.2 slot; the name is in the
report, under `iw dev`). `country=` is the country the board is in: some
5 GHz channels need it.

```sh
printf '[Match]\nName=wl*\n\n[Network]\nDHCP=yes\n' | sudo tee /etc/systemd/network/25-wireless.network
{ echo 'country=FR'; wpa_passphrase '<network name>' '<password>'; } | sudo tee /etc/wpa_supplicant/wpa_supplicant-wlp1s0.conf >/dev/null
sudo chmod 600 /etc/wpa_supplicant/wpa_supplicant-wlp1s0.conf
sudo systemctl restart systemd-networkd
sudo systemctl start wpa_supplicant@wlp1s0
```

After ten seconds or so, `sudo iw dev wlp1s0 link` shows the connection
(SSID, frequency, bit rate; `iw` is in `/usr/sbin`), `ip -br address show
wlp1s0` an address, and `ping -c 3 -I wlp1s0 debian.org` answers (tested on
ZP2 with a phone's hotspot; images before `linux-sysctl-defaults` was added
need `sudo ping`). Send these three outputs back,
without the SSID if you prefer. `sudo systemctl stop wpa_supplicant@wlp1s0`
ends it; `sudo systemctl enable wpa_supplicant@wlp1s0` keeps it at each
boot.

**USB-C device mode** (tested on ZP2): power the board from a computer through the USB-C
cable, with no other power supply. On the board (over SSH),
`cat /sys/class/udc/*/state` says `configured` once the computer has taken
the board as a USB device. On the computer, the board is a serial port:
`lsusb` lists a `Gadget Serial` (`0525:a4a7`) and `dmesg` a `ttyACM0` on
Linux, `/dev/tty.usbmodem*` on macOS, a COM port in the Device Manager on
Windows. Open it at 115200 baud (`tio /dev/ttyACM0`, or
`screen /dev/ttyACM0 115200`, or PuTTY), press Enter: a login prompt should
answer ([ADR 0004](adr/0004-a-console-without-a-debug-uart.md)). Send back
the `state`, what the computer saw, and whether the prompt came.

**The buttons**: the two buttons, MASK (`KEY_SETUP`) and
RECOVERY (`KEY_VENDOR`), are read through the ADC, each as its own input
device. With `evtest` (`sudo apt update && sudo apt install -y evtest`):
`sudo evtest`, pick the first `adc-keys` device, press MASK; then again
with the second one and RECOVERY. Each press should print a `value 1` and a
`value 0` line. Without `evtest`, `sudo timeout 20 cat /dev/input/event0 |
od -An -tx1 | head` prints bytes while a button is pressed (then
`event1`). Tested on ZP2 (2026-12-04).

**The root partition's name** (from the image that names it by PARTUUID,
[ADR 0005](adr/0005-the-root-partition-by-partuuid.md)): `cat /proc/cmdline`
shows `root=PARTUUID=…`, and after the first boot it is the root
partition's own (`lsblk -o NAME,PARTUUID,MOUNTPOINTS`), also in
`/etc/fstab`. Installed to the eMMC (README, step 4) and powered on with the
card left in, the board starts the card's system, on the card's root
(`findmnt /` says `/dev/mmcblk1p1`); without the card, the eMMC's, which
gets a PARTUUID of its own at its first boot. Tested on ZP2 with v0.1.0's
image (2026-12-04).

### If nothing happens

No heartbeat, no serial port and no network after three minutes:

1. Test U-Boot alone with the J1 test image, above.
2. If U-Boot works, the kernel stopped early: note what the LEDs do (a
   board that restarts every few seconds means a kernel panic, as the image
   boots with `panic=10`) and whether the computer saw a USB device appear.

## The diagnostic image

When the image does not boot and there is no serial console, the
diagnostic image finds out how far it gets:

```sh
sudo ./image/mk-diag-image.sh   # → out/image/nanopi-zero2-diag-linux7.3.7-*.img.xz
./image/test/qemu-diag.sh       # its Linux side, checked in QEMU
```

It holds the normal root file system, plus a FAT partition `DIAG` with a
U-Boot script ([image/diag/diag-boot.cmd](../image/diag/diag-boot.cmd)).
Each power-on boots the next of four variants, from the set chosen with
`DIAG_SET` ([image/diag/variants-*.cmd](../image/diag/)). The default set,
`boot`, is for a kernel that does not get to userspace:

| Variant | Device tree            | Extra kernel arguments                                       |
| ------- | ---------------------- | ------------------------------------------------------------ |
| 1       | ours (PCIe patch)      | —                                                            |
| 2       | upstream, no patch     | `nokaslr`                                                    |
| 3       | upstream, no patch     | `nokaslr nosmp`                                              |
| 4       | upstream, no patch     | `nokaslr nosmp mitigations=off mem=1G`, no USB gadget, no CPU frequency scaling, unused clocks and power domains kept on |

For each, U-Boot writes `vN.started`: what it loaded, whether it started the
kernel, its `fdtfile` and `boot_targets`, which tell our U-Boot from another
one, `diag_bootsource`, the disk the BootROM loaded the first stage from
(`/soc/mmc@ffbf0000` the eMMC, `/soc/mmc@ffc30000` the microSD, `none` if
another boot loader's first stage started our U-Boot), and `diag_root`, the
card's root partition, passed to the kernel as `root=PARTUUID=`. Linux writes `vN-initramfs.txt` (its log, as soon as the initramfs
runs) and `vN-system.txt` (log, journal, `nanopi-report`), then reboots.
Before writing `vN-system.txt`, the system reads 1 GiB of the card, then
of the eMMC if the board has one, and counts the re-tunings, card
re-initialisations and failed reads each read caused.

The set `sdmmc` (`sudo DIAG_SET=sdmmc ./image/mk-diag-image.sh`, image
`nanopi-zero2-diag-sdmmc-linux*.img.xz`) compares the microSD's bus modes,
removing or adding `sd-uhs-*` properties of our device tree in U-Boot:

| Variant | microSD mode                                    |
| ------- | ----------------------------------------------- |
| 1       | SDR104, 150 MHz, 1.8 V, tuned (the image's)     |
| 2       | SDR50, 100 MHz, 1.8 V, tuned                    |
| 3       | High Speed, 50 MHz, 3.3 V, no tuning            |
| 4       | SDR104 again: how much two boots differ         |

The set `sdphase` keeps SDR104 and changes `rockchip,default-sample-phase`,
the sample phase the kernel uses when its tuning finds that every phase
works: 180°, 225°, 270° and 315° (`rk3528.dtsi` has 90°). It is for a card
whose tuning passes at every phase, such as card C1
([hardware.md](hardware.md#tested-on-a-board)). With C1, all four read
1 GiB without an error where 90° failed: patch `0005` sets 270°, and the
`sdmmc` set built with `7.3.7-5` confirmed it (55–68 MB/s, no error).

The kernel keeps its log in RAM from its first messages, even with no
console. After a board stops, a **reset** (the RESET button, not the power)
usually leaves the RAM's content in place, and the next boot copies the
previous attempt's log buffer to `vN-logbuf.bin` before loading anything.
`strings vN-logbuf.bin` shows the messages.

1. Write it to a microSD card (a fresh copy: a card that already holds
   `v*.started` files goes straight to the end). Ethernet plugged; power from
   a computer or a power bank.
2. Power on. If the board stays a minute with green on and red off (U-Boot
   started the kernel, which went no further), press **RESET**. A red LED
   beating means Linux runs: let it reboot by itself.
3. When red is on and green off, the four variants are done: power off, read
   the card's `DIAG` partition on a computer (or, with the USB-C cable on a
   computer, it shows up as a drive), and send back every `v*.started`,
   `v*.txt` and `v*.bin` file.

### A board with a system on its eMMC

ZP2 came with FriendlyElec's system on its eMMC. Our U-Boot still started
from the card and ran the diagnostic; the trouble came later. That system's
root file system is labelled `rootfs`, like ours, and while the image passed
`root=LABEL=rootfs`, the kernel mounted whichever it found first: in one
variant out of three, the eMMC's. FriendlyElec's system then started on our
kernel and wrote no log. The signs:

- the board stays up and does not reboot; the card's `DIAG` partition has
  `vN.started` and `vN-initramfs.txt` for that variant, but no
  `vN-system.txt`;
- the board answers SSH as `FriendlyElec` (user `root`, password `fa`), with
  a read-only root: to read the card there, mount it under `/run`
  (`mkdir /run/diag && mount /dev/mmcblk1p1 /run/diag`), not `/mnt`.

Images built since pass the card's own partition, `root=PARTUUID=`, and do
not mount the eMMC's. Another boot loader on the eMMC could still start
before ours: then the card's `DIAG` partition gets no `v1.started`, or
`v1.started` shows an `fdtfile` other than
`rockchip/rk3528-nanopi-zero2.dtb`, a `boot_targets` other than
`mmc1 mmc0 nvme scsi usb pxe dhcp spi`, or `diag_bootsource=none`. Linux's
early boot is then slower too (`Freeing initrd memory` near 2.2 s instead of
0.6 s): only our SPL raises the CPU clock, and it did not run.

To test with an empty eMMC, take the module out (the tests then skip the
eMMC), or, if what is on the eMMC can go, erase its start from the system
it runs, over SSH. **This cannot be undone:** the system on the eMMC no
longer starts.

```sh
ls /dev/mmcblk*boot0     # the eMMC is the only disk with boot partitions: /dev/mmcblkNboot0
disk=/dev/mmcblkN        # that name without "boot0"
lsblk "$disk"            # check: the eMMC's size
sudo dd if=/dev/zero of="$disk" bs=1M count=32 conv=fsync
sudo poweroff
```

The boot partitions tell the eMMC from the microSD whatever system runs
and whatever the names (the vendor kernel numbers the disks differently).

The first 32 MiB hold the boot loader (from sector 64) and the partition
table; without them the BootROM finds nothing to start on the eMMC and goes
on to the microSD. ZP2's eMMC was erased this way on 2026-12-03. Once the
board runs our system, the image can go on the eMMC
([README, Usage](../README.md#usage)).

**The BootROM tries the eMMC first** (`diag_bootsource` in `v1.started`
names the disk whose first stage ran; ZP2, with our boot loader on both
disks: [hardware.md](hardware.md#bootloader)). With a boot loader on the
eMMC, the card's U-Boot does not run: ours, from the eMMC, still boots the
card's system first, so the diagnostic image runs from a card on such a
board (seen on ZP2), but a U-Boot under test on a card does not run until
the eMMC's first 32 MiB are erased.

## Notes

- The U-Boot build warns about a missing `tee-os` blob: OP-TEE is not used,
  U-Boot works without it.
- How the console works without a UART:
  [ADR 0004](adr/0004-a-console-without-a-debug-uart.md).
