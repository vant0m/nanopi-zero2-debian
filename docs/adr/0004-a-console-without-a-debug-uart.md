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
- **The last kernel log survives a reboot.** pstore with a RAM backend
  (ramoops), in a region the device tree reserves at 0x110000
  (`kernel/patches/0002`, not meant for upstream). After a crash and a
  reboot, the log is in `/sys/fs/pstore`.

## Consequences

- The USB-C port cannot be used for another USB gadget (network, storage)
  while the serial gadget holds it. Revisit if one is ever wanted.
- Messages printed before the USB controller starts only reach the
  computer once the port is opened, if at all; the ramoops copy is the
  fallback.
- Whether the ramoops region keeps its content across a reboot depends on
  U-Boot and BL31 leaving it alone. It is outside every area the U-Boot
  build uses, but this is to be confirmed on the board.

## Ruled out

- **Soldering to test pads:** not reproducible for someone using the image.
- **An early console on the USB port (`earlycon`):** there is no such
  driver for a USB gadget.
