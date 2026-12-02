# Mainline kernel over the vendor BSP

The goal is a Linux 7.3 kernel under Debian 13 on the NanoPi Zero2.
FriendlyElec's own tooling cannot get there: its kernel
([kernel-rockchip, `nanopi6-v6.1.y`][bsp]) is a vendor "BSP" tree at 6.1.141,
booted by a vendor U-Boot 2017.09, and [sd-fuse_rk3528][sd-fuse] packs both
into Rockchip-specific partitions (`parameter.txt`, `boot.img`, `resource.img`).
sd-fuse can already build a `debian-trixie-core-arm64` image, but with that
6.1 kernel.

## Decisions

- **Upstream Linux and upstream U-Boot.** Linux 7.3 has
  `rk3528-nanopi-zero2.dts` (added in 2025), and U-Boot v2026.10 has
  `nanopi-zero2-rk3528_defconfig`. That covers the serial console, Ethernet,
  eMMC, microSD, USB host, RTC, buttons, LEDs and CPU frequency scaling
  ([docs/hardware.md](../hardware.md)).
- **Gaps are filled with small patches, upstream first.** Each patch in
  `kernel/patches/` says where it comes from and whether it was sent upstream.
  The first one enables the M.2 slot's PCIe, which already works on other
  RK3528 boards upstream.
- **The vendor tree stays a reference, not a source.** We read its device
  tree to learn the board (GPIOs, delays, regulators); we do not copy its
  drivers.
- **Standard boot.** U-Boot's standard boot reads
  `/boot/extlinux/extlinux.conf` from an ordinary partition: no
  Rockchip-specific partition table, no `boot.img`.

## Consequences

- No temperature sensor or thermal throttling until RK3528's `tsadc` reaches
  upstream (still missing in 7.4-rc5), and no hardware crypto or RNG. On a
  headless board these are acceptable to start with; thermal is tracked in
  J5.
- Kernel updates follow kernel.org stable releases, not FriendlyElec's.

## Ruled out

- **The vendor 6.1 kernel with sd-fuse:** every peripheral works, but it is
  not a 7.3 kernel and keeps the boards on FriendlyElec's schedule.
- **Building both kernels:** twice the build and CI work for a fallback the
  boards should not need. The vendor images remain available from
  FriendlyElec if a comparison is ever needed.

[bsp]: https://github.com/friendlyarm/kernel-rockchip/tree/nanopi6-v6.1.y
[sd-fuse]: https://github.com/friendlyarm/sd-fuse_rk3528
