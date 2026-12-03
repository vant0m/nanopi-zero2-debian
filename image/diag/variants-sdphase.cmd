# Variant set "sdphase" (DIAG_SET=sdphase image/mk-diag-image.sh): the
# microSD in SDR104, with the sample phase the kernel falls back to when its
# tuning finds that every phase works ("All phases work, using default phase
# N"). rk3528.dtsi sets 90, and some cards then fail their reads; the phases
# tuning picks when it does find a window lie around 240-280. Each variant
# sets another rockchip,default-sample-phase in our device tree; the system
# then reads 1 GiB of the card (nanopi-diag):
#
#   1  180
#   2  225
#   3  270
#   4  315
if itest.s "${variant}" == "1"; then
	setenv diag_fdt_edit "fdt set /soc/mmc@ffc30000 rockchip,default-sample-phase <180>"
fi
if itest.s "${variant}" == "2"; then
	setenv diag_fdt_edit "fdt set /soc/mmc@ffc30000 rockchip,default-sample-phase <225>"
fi
if itest.s "${variant}" == "3"; then
	setenv diag_fdt_edit "fdt set /soc/mmc@ffc30000 rockchip,default-sample-phase <270>"
fi
if itest.s "${variant}" == "4"; then
	setenv diag_fdt_edit "fdt set /soc/mmc@ffc30000 rockchip,default-sample-phase <315>"
fi
