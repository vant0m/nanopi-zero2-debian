# Bring-up on the board

French: [docs/fr/mise-au-point.md](fr/mise-au-point.md).

How to test each milestone on a NanoPi Zero2, and what to send back. Every
test needs the serial console: without it, a board that does not boot shows
nothing.

## Serial console

- **Adapter:** 3.3 V, able to do **1,500,000 baud** (CP2102N, FT232R/FT232H,
  CH343). Settings: 1500000 8N1, no flow control.
- **Wiring:** GND to GND, adapter TX to the board's UART0 RX, adapter RX to
  the board's UART0 TX. Leave the adapter's VCC unconnected: the board is
  powered by its USB-C port.
- **Where:** _to be filled in_ — the debug UART's position on the board is
  not known to this project yet (see [hardware.md](hardware.md)).
- **Terminal:**

  ```sh
  tio -b 1500000 /dev/ttyUSB0          # Linux; macOS: /dev/tty.usbserial-*
  picocom -b 1500000 /dev/ttyUSB0      # alternative
  ```

  On Windows: PuTTY, connection type Serial, speed 1500000.

Start the terminal **before** powering the board, so the first lines are
captured.

## J1 — U-Boot

### 1. Build or get the test image

```sh
./u-boot/build.sh          # → out/u-boot/u-boot-sd.img.xz and SHA256SUMS
```

The build prints a warning about a missing `tee-os` blob: OP-TEE is not
used, U-Boot works without it.

### 2. Write it to a microSD card

This erases the card. The image is 16 MiB: U-Boot at sector 64, nothing else.

```sh
xzcat out/u-boot/u-boot-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

On macOS use `/dev/rdiskN` and `bs=4m`; on Windows, balenaEtcher or Raspberry
Pi Imager take the `.img.xz` as it is.

> [!NOTE]
> If an eMMC module holding a system is fitted, the board may start from it
> instead of the card. For this test, take the eMMC module out, or check the
> banner: this build says `U-Boot SPL 2026.10-g5508406582f6`.

### 3. Boot

Card in, terminal open, then power. Expected, in this order:

```text
U-Boot SPL 2026.10-g5508406582f6 (Oct 05 2026 - 21:35:33 +0000)
...
U-Boot 2026.10-g5508406582f6 (Oct 05 2026 - 21:35:33 +0000)
...
Model: FriendlyElec NanoPi Zero2
DRAM:  ...
...
Hit any key to stop autoboot:  2
```

Press a key to get the `=>` prompt. If nothing is pressed, U-Boot looks for a
system, finds none on this card, and stops at the prompt anyway.

### 4. Run these commands

With a USB stick in the Type-A port and the Ethernet cable on a network with
DHCP:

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

`mmc dev 1` is the microSD card, `mmc dev 0` the eMMC (it fails if no eMMC
module is fitted).

### 5. Send back

The **whole log**, from power-on to the last command, and the board's RAM
size and whether an eMMC module is fitted.

**J1 is done when** the banner and prompt appear, `mmc list` shows the cards
that are fitted, and `dhcp` gets an address.
