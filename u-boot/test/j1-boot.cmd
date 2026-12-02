# J1 test for boards without a serial console.
#
# U-Boot's standard boot finds this script (as boot.scr) on the microSD
# card's FAT partition and runs it. It checks the storage, USB and Ethernet,
# writes what it found to j1-result.txt next to itself, then shows the card
# to the computer on the USB-C cable as a USB drive (ums).
#
# LEDs: red on = U-Boot started; green on, red off = this script is running;
# both on = j1-result.txt written; red blinking for 20 s = the write failed.
#
# Standard boot sets devtype, devnum and distro_bootpart to where this script
# was found.

echo "== nanopi-zero2-debian: J1 test"
led led-0 off
led led-1 on

setenv j1_script ran
setenv j1_from "${devtype} ${devnum}:${distro_bootpart}"

if mmc dev 0; then setenv j1_mmc0_emmc found; else setenv j1_mmc0_emmc missing; fi
if mmc dev 1; then setenv j1_mmc1_sd found; else setenv j1_mmc1_sd missing; fi

if usb start; then setenv j1_usb_start ok; else setenv j1_usb_start failed; fi
if usb dev 0; then setenv j1_usb_storage found; else setenv j1_usb_storage none; fi

setenv autoload no
setenv netretry no
if dhcp; then setenv j1_dhcp ok; else setenv j1_dhcp failed; fi

env export -t ${kernel_addr_r} j1_script j1_from j1_mmc0_emmc j1_mmc1_sd j1_usb_start j1_usb_storage j1_dhcp ipaddr netmask gatewayip ethaddr serial# board board_name soc vendor fdtfile
if fatwrite ${devtype} ${devnum}:${distro_bootpart} ${kernel_addr_r} j1-result.txt ${filesize}; then
	echo "== results written to j1-result.txt"
	led led-0 on
else
	echo "== could not write j1-result.txt"
	for i in 1 2 3 4 5 6 7 8 9 10; do led led-0 on; sleep 1; led led-0 off; sleep 1; done
fi

echo "== showing ${devtype} ${devnum} as a USB drive on the USB-C port (Ctrl-C stops)"
ums 0 ${devtype} ${devnum}
