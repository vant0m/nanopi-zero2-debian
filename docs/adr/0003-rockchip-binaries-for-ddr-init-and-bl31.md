# Rockchip binaries for DDR init and BL31

U-Boot needs two pieces it cannot build for the RK3528: the code that
trains the DDR memory (TPL), and BL31, the Arm Trusted Firmware that runs
at EL3. Upstream TF-A v2.14 has no RK3528 port, and no open DDR init exists
for this SoC. U-Boot's own documentation builds RK3528 boards with Rockchip's
binaries.

## Decisions

- **Both come from [rkbin][rkbin]**, pinned to one commit (`RKBIN_COMMIT` in
  `versions.env`):
  - `bin/rk35/rk3528_ddr_1056MHz_v1.14.bin` → `ROCKCHIP_TPL`
  - `bin/rk35/rk3528_bl31_v1.21.elf` → `BL31`
- **Checked by SHA-256** before every build; a changed file stops the build.
- **Redistributed in release images.** Rockchip's license allows using,
  copying and distributing the binaries; it forbids reverse-engineering them.
  [NOTICE](../../NOTICE) says which files are Rockchip's and under what terms.
- **To be replaced when open versions exist.** If TF-A gains an RK3528 port,
  BL31 moves to it.

## Ruled out

- **FriendlyElec's prebuilt `idbloader.img` and `uboot.img`** from sd-fuse:
  they pair the same kind of blobs with the vendor U-Boot 2017.09, which does
  not use standard boot.
- **The DDR "eyescan" variants:** they are for memory testing, not for
  everyday boot.

[rkbin]: https://github.com/rockchip-linux/rkbin
