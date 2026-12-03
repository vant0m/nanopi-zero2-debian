# Diagnostic boot for boards without a serial console (docs/bring-up.md).
#
# Partition 1 (FAT, label DIAG) holds this script (as boot.scr), the device
# trees and the logs; partition 2 is the image's root file system. Each
# power-on boots the next variant, all with the upstream device tree except 1:
#
#   1  the image as it is: our device tree (PCIe patch)
#   2  nokaslr: no kernel address randomisation
#   3  nokaslr nosmp: one CPU, no PSCI calls to start the others
#   4  everything: nokaslr nosmp mitigations=off mem=1G, no USB gadget, no
#      CPU frequency scaling, unused clocks and power domains kept on
#
# For each one this script writes vN.started (how far U-Boot got), and Linux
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
# runs; red on, green off = finished, the card is on the USB-C cable.
#
# @RELEASE@, @LOGBUF_ADDR@ and @LOGBUF_SIZE@ are replaced when the image is
# built (the log buffer's physical address, with the kernel at 0x02000000).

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
	ums 0 ${devtype} ${devnum}
	exit
fi

setenv diag_fdt zero2-full.dtb
setenv diag_args ""
if itest.s "${variant}" == "2"; then
	setenv diag_fdt zero2-upstream.dtb
	setenv diag_args "nokaslr"
fi
if itest.s "${variant}" == "3"; then
	setenv diag_fdt zero2-upstream.dtb
	setenv diag_args "nokaslr nosmp"
fi
if itest.s "${variant}" == "4"; then
	setenv diag_fdt zero2-upstream.dtb
	setenv diag_args "nokaslr nosmp mitigations=off mem=1G initcall_blacklist=gserial_init cpufreq.off=1 clk_ignore_unused pd_ignore_unused"
fi
echo "== diagnostic boot: variant ${variant} (${diag_fdt} ${diag_args})"

# Record each step, so a board that stops says where.
setenv diag_stage started
setenv kernel_size none
setenv initrd_size none
setenv fdt_size none
env export -t ${log_addr} variant diag_stage diag_fdt diag_args kernel_size initrd_size fdt_size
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

# The same consoles as the image (rootfs/overlay/etc/default/u-boot): UART0
# last, so that /dev/console is not the USB serial gadget.
setenv bootargs "root=LABEL=rootfs rootwait panic=10 console=ttyGS0,115200 console=ttyS0,1500000n8 diag.variant=${variant} ${diag_args}"
setenv diag_stage booti
env export -t ${log_addr} variant diag_stage diag_fdt diag_args kernel_size initrd_size fdt_size bootargs ethaddr ipaddr
fatwrite ${diag} ${log_addr} v${variant}.started ${filesize}

led led-0 off
led led-1 on
booti ${kernel_addr_r} ${ramdisk_addr_r}:${initrd_size} ${fdt_addr_r}

# Only reached if booti failed.
setenv diag_stage booti-returned
env export -t ${log_addr} variant diag_stage diag_fdt diag_args kernel_size initrd_size fdt_size bootargs
fatwrite ${diag} ${log_addr} v${variant}.started ${filesize}
led led-1 off
led led-0 on
ums 0 ${devtype} ${devnum}
