# Variant set "sdmmc" (DIAG_SET=sdmmc image/mk-diag-image.sh): the microSD's
# bus mode, set by editing our device tree's &sdmmc node before booting. The
# system then reads 1 GiB of the card (nanopi-diag) and counts re-tunings,
# card re-initialisations and failed reads, so the modes can be compared:
#
#   1  SDR104, 150 MHz, 1.8 V, tuned: the image as it is
#   2  SDR50, 100 MHz, 1.8 V, tuned
#   3  High Speed, 50 MHz, 3.3 V, no tuning
#   4  SDR104 again, to see how much two boots in the same mode differ
if itest.s "${variant}" == "2"; then
	setenv diag_fdt_edit "fdt rm /soc/mmc@ffc30000 sd-uhs-sdr104; fdt set /soc/mmc@ffc30000 sd-uhs-sdr50"
fi
if itest.s "${variant}" == "3"; then
	setenv diag_fdt_edit "fdt rm /soc/mmc@ffc30000 sd-uhs-sdr104"
fi
