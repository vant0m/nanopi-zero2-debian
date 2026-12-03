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
- **`/dev/console` is UART0, not the USB port** (added after the first
  board tests). The command line is
  `console=ttyGS0,115200 console=ttyS0,1500000n8`: kernel messages go to
  both, and the last one, UART0 on the debug header, is `/dev/console`,
  which init and systemd write to. The serial gadget accepts no write until
  a computer has opened the port (`gs_write_room()` reports no room without
  a host), so with `console=ttyGS0` alone, init stopped at its first message
  on a board powered by a charger: the kernel ran (the red LED beat), the
  root file system was never mounted, the network never came up. A UART
  never blocks, whether anything listens or not. systemd's getty generator
  starts a login prompt on each kernel console, so the USB-C port still
  gives one when a computer opens it (seen on ZP2: `screen /dev/ttyACM0
  115200` on the computer, then a login).
- **netconsole is built in**, for messages over Ethernet
  (`netconsole=` on the command line) when the board is not on a computer.
- **The last kernel log should survive a reboot**, with pstore and a RAM
  backend (ramoops): to be added back in a region of the RAM Linux owns (J5).
  The first version reserved 0x110000, the address FriendlyElec's kernel
  uses, through a device tree patch. That address is inside the first 2 MiB
  that U-Boot keeps for BL31 (TF-A), so the patch was removed when the
  first image tried on a board never got as far as the LED driver. It was
  not the cause: the next image, without it, stopped the same way, and the
  diagnostic image then showed the crash in the power-domain driver
  (patches `0002`–`0004`). The region stays out all the same, being the
  secure firmware's memory.
- **The kernel reboots 10 seconds after a panic** (`panic=10`), so a crash
  shows as a board that restarts, rather than one that stays frozen.

## Consequences

- The USB-C port cannot be used for another USB gadget (network, storage)
  while the serial gadget holds it. Revisit if one is ever wanted.
- Messages printed before the USB controller starts only reach the
  computer once the port is opened, if at all.
- Whatever init and systemd print goes to the debug header, which the
  boards in hand have no pins for; their messages are in the journal.
- QEMU has no USB device port, so its tests cannot show a console that
  blocks; they check the board's command line instead
  (`check_board_console` in `lib/common.sh`).
- Until pstore is back, a kernel that crashes before the network or the
  USB console come up leaves no log; the LEDs are the only sign.

## Ruled out

- **Soldering to test pads:** not reproducible for someone using the image.
- **An early console on the USB port (`earlycon`):** there is no such
  driver for a USB gadget.
