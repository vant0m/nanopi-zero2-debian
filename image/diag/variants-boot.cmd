# Variant set "boot" (image/mk-diag-image.sh, the default): for a kernel that
# does not get to userspace. All with the upstream device tree except 1:
#
#   1  the image as it is: our device tree (PCIe patch)
#   2  nokaslr: no kernel address randomisation
#   3  nokaslr nosmp: one CPU, no PSCI calls to start the others
#   4  everything: nokaslr nosmp mitigations=off mem=1G, no USB gadget, no
#      CPU frequency scaling, unused clocks and power domains kept on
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
