# A console without a debug UART

The boards this project runs on have no header for the debug UART, the
usual way to watch a Rockchip board boot. Without it, a kernel that stops
before the network comes up leaves nothing to look at.

## Decisions

- **U-Boot tests write their results to the microSD card** and show the card
  over USB-C (J1, [bring-up](../bring-up.md)), rather than printing them.
- **The USB-C port is a USB serial device from the kernel's start.** The
  legacy serial gadget is built in (`CONFIG_USB_G_SERIAL=y`) with its console
  support (`CONFIG_U_SERIAL_CONSOLE=y`): with `console=ttyGS0` on the command
  line, kernel messages and a login prompt reach the computer at the other
  end of the cable as `/dev/ttyACM0` (Linux), `/dev/tty.usbmodem*` (macOS) or
  a COM port (Windows). Built in rather than a module, so it works before
  any file system is mounted.
- **netconsole is built in**, for messages over Ethernet
  (`netconsole=` on the command line) when the board is not on a computer.
- **The last kernel log should survive a reboot**, with pstore and a RAM
  backend (ramoops): to be added back in a region of the RAM Linux owns (J5).
  The first version reserved 0x110000, the address FriendlyElec's kernel
  uses, through a device tree patch. The first image tried on a board never
  got as far as the LED driver (the red LED did not start its heartbeat),
  and that address is inside the first 2 MiB that U-Boot keeps for BL31
  (TF-A): Linux touching memory the secure firmware owns is the most likely
  cause, as pstore starts before the LED driver. The patch was removed.
- **The kernel reboots 10 seconds after a panic** (`panic=10`), so a crash
  shows as a board that restarts, rather than one that stays frozen.

## Consequences

- The USB-C port cannot be used for another USB gadget (network, storage)
  while the serial gadget holds it. Revisit if one is ever wanted.
- Messages printed before the USB controller starts only reach the
  computer once the port is opened, if at all.
- Until pstore is back, a kernel that crashes before the network or the
  USB console come up leaves no log; the LEDs are the only sign.

## Ruled out

- **Soldering to test pads:** not reproducible for someone using the image.
- **An early console on the USB port (`earlycon`):** there is no such
  driver for a USB gadget.
