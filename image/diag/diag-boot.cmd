# Diagnostic boot for boards without a serial console (docs/bring-up.md).
#
# Partition 1 (FAT, label DIAG) holds this script (as boot.scr), the device
# trees and the logs; partition 2 is the image's root file system. Each
# power-on boots the next of four variants. What they change comes from one
# of image/diag/variants-*.cmd, chosen when the image is built, in place of
# @VARIANTS@ below: a device tree (diag_fdt), kernel arguments (diag_args)
# and U-Boot fdt commands that edit the device tree (diag_fdt_edit).
#
# For each one this script writes vN.started (how far U-Boot got; fdtfile
# and boot_targets tell ours from a boot loader left on the eMMC, and
# bootsource says which disk the BootROM loaded the first stage from), and Linux
# writes vN-initramfs.txt (its log, as soon as the initramfs runs) and
# vN-system.txt (log, journal, nanopi-report), then reboots.
#
# The kernel keeps its log in RAM (__log_buf) from its first messages. After
# a board stops, press RESET (not the power): the RAM keeps most of its
# content, and the next boot copies the log of the previous attempt to
# v<previous>-logbuf.bin before loading anything. After the four variants,
# the card shows up on the computer at the other end of the USB-C cable.
#
# LEDs: green on, red off = U-Boot started the kernel (if the board stops
# like this, the kernel stopped before its LED driver); red beating = Linux
# runs; red on, green off = finished, the card is on the USB-C cable, and
# U-Boot stays there until the power is cut.
#
# The image build replaces @RELEASE@, @LOGBUF_ADDR@ and @LOGBUF_SIZE@ (the
# log buffer's physical address, with the kernel at 0x02000000), and the
# line @VARIANTS@.

setenv diag "${devtype} ${devnum}:${distro_bootpart}"
setenv rootpart "${devtype} ${devnum}:2"
setenv log_addr ${pxefile_addr_r}

# The variant to boot: the first one without its vN.started file.
if fatsize ${diag} v1.started; then
	if fatsize ${diag} v2.started; then
		if fatsize ${diag} v3.started; then
			if fatsize ${diag} v4.started; then
				setenv variant done
			else
				setenv variant 4
			fi
		else
			setenv variant 3
		fi
	else
		setenv variant 2
	fi
else
	setenv variant 1
fi

# Save the previous attempt's kernel log, before anything is loaded over it.
setenv previous none
if itest.s "${variant}" == "2"; then setenv previous 1; fi
if itest.s "${variant}" == "3"; then setenv previous 2; fi
if itest.s "${variant}" == "4"; then setenv previous 3; fi
if itest.s "${variant}" == "done"; then setenv previous 4; fi
if itest.s "${previous}" != "none"; then
	fatwrite ${diag} @LOGBUF_ADDR@ v${previous}-logbuf.bin @LOGBUF_SIZE@
fi

if itest.s "${variant}" == "done"; then
	echo "== diagnostic boot: all variants done, showing the card on USB-C"
	led led-1 off
	led led-0 on
	# Stay here until the power is cut. Without a computer on the USB-C
	# port, ums returns, and an exit would let U-Boot boot the next system
	# it finds: on ZP2, the eMMC's, whose root=LABEL=rootfs then mounted the
	# card's root file system.
	while itest 1 -eq 1; do
		ums 0 ${devtype} ${devnum}
		sleep 2
	done
fi

setenv diag_fdt zero2-full.dtb
setenv diag_args ""
setenv diag_fdt_edit ""
@VARIANTS@
echo "== diagnostic boot: variant ${variant} (${diag_fdt} ${diag_args} ${diag_fdt_edit})"

# Where the boot loader came from. Our SPL writes both into U-Boot's own
# device tree: bootsource, the disk the BootROM loaded the first stage from,
# and u-boot,spl-boot-device, the one SPL loaded U-Boot from. They stay
# "none" if another boot loader's first stage started this U-Boot.
setenv diag_bootsource none
setenv diag_spl_boot_device none
fdt addr ${fdtcontroladdr}
fdt get value diag_bootsource /chosen bootsource
fdt get value diag_spl_boot_device /chosen u-boot,spl-boot-device

# The root file system: partition 2 of the disk this script came from, by its
# partition UUID. root=LABEL=rootfs also matches a system on the other disk
# (FriendlyElec's eMMC image has a partition labelled rootfs too), and the
# kernel then mounts whichever it finds first.
setenv diag_root none
setenv diag_rootarg root=LABEL=rootfs
if part uuid ${rootpart} diag_root; then
	setenv diag_rootarg root=PARTUUID=${diag_root}
fi

# Record each step, so a board that stops says where.
setenv diag_stage started
setenv kernel_size none
setenv initrd_size none
setenv fdt_size none
env export -t ${log_addr} fdtfile boot_targets diag_bootsource diag_spl_boot_device diag_root variant diag_stage diag_fdt diag_args diag_fdt_edit kernel_size initrd_size fdt_size
fatwrite ${diag} ${log_addr} v${variant}.started ${filesize}

if load ${rootpart} ${kernel_addr_r} /boot/vmlinuz-@RELEASE@; then
	setenv kernel_size ${filesize}
else
	setenv kernel_size failed
fi
if load ${rootpart} ${ramdisk_addr_r} /boot/initrd.img-@RELEASE@; then
	setenv initrd_size ${filesize}
else
	setenv initrd_size failed
fi
if load ${diag} ${fdt_addr_r} ${diag_fdt}; then
	setenv fdt_size ${filesize}
else
	setenv fdt_size failed
fi
setenv fdt_edit none
if test -n "${diag_fdt_edit}"; then
	fdt addr ${fdt_addr_r}
	fdt resize 4096
	if run diag_fdt_edit; then
		setenv fdt_edit done
	else
		setenv fdt_edit failed
	fi
fi

# The same consoles as the image (rootfs/overlay/etc/default/u-boot): UART0
# last, so that /dev/console is not the USB serial gadget.
setenv bootargs "${diag_rootarg} rootwait panic=10 console=ttyGS0,115200 console=ttyS0,1500000n8 diag.variant=${variant} ${diag_args}"
setenv diag_stage booti
env export -t ${log_addr} fdtfile boot_targets diag_bootsource diag_spl_boot_device diag_root variant diag_stage diag_fdt diag_args diag_fdt_edit kernel_size initrd_size fdt_size fdt_edit bootargs ethaddr ipaddr
fatwrite ${diag} ${log_addr} v${variant}.started ${filesize}

led led-0 off
led led-1 on
booti ${kernel_addr_r} ${ramdisk_addr_r}:${initrd_size} ${fdt_addr_r}

# Only reached if booti failed.
setenv diag_stage booti-returned
env export -t ${log_addr} fdtfile boot_targets diag_bootsource diag_spl_boot_device diag_root variant diag_stage diag_fdt diag_args diag_fdt_edit kernel_size initrd_size fdt_size fdt_edit bootargs
fatwrite ${diag} ${log_addr} v${variant}.started ${filesize}
led led-1 off
led led-0 on
ums 0 ${devtype} ${devnum}
