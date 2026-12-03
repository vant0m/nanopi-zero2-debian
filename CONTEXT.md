# Vocabulary

The words this project uses, in the sense it uses them.

| Term                    | Meaning                                                                                                  |
| ----------------------- | -------------------------------------------------------------------------------------------------------- |
| **BSP**                 | "Board support package": the vendor's kernel and U-Boot trees (here FriendlyElec's 6.1 kernel and U-Boot 2017.09). |
| **Mainline / upstream** | The official projects: Linux from kernel.org, U-Boot from u-boot.org, as opposed to a vendor tree.       |
| **Stable (7.3.y)**      | The kernel.org branch that gets fixes for 7.3 after its release; `7.3.7` is one of its releases.         |
| **DTS / DTB**           | Device tree source / blob: the description of the board's hardware the kernel reads at boot.            |
| **Config fragment**     | A short list of kernel options merged on top of `defconfig` (`kernel/zero2.config`).                     |
| **BootROM**             | Code inside the SoC that runs first and looks for a bootloader on the boot media in a fixed order (on Rockchip, typically SPI flash, eMMC, then microSD), falling back to Maskrom. The RK3528's order is not published; it tries the eMMC before the microSD (seen on ZP2, [hardware.md](docs/hardware.md#bootloader)). |
| **Maskrom**             | The BootROM's USB recovery mode, entered with the MASK button; driven with `rkdeveloptool`.             |
| **TPL / DDR init**      | The first stage loaded by the BootROM: trains the RAM. Rockchip binary only for the RK3528.             |
| **SPL**                 | U-Boot's small first stage, which loads BL31 and U-Boot proper.                                          |
| **BL31**                | Arm Trusted Firmware's EL3 runtime. Rockchip binary only for the RK3528.                                 |
| **rkbin**               | Rockchip's repository of binaries (DDR init, BL31, loaders).                                             |
| **u-boot-rockchip.bin** | The single file U-Boot builds for Rockchip: TPL + SPL + a FIT image with BL31 and U-Boot. Written at sector 64. |
| **Standard boot**       | U-Boot's generic boot flow; here it finds `/boot/extlinux/extlinux.conf`.                                |
| **u-boot-menu**         | Debian package that rewrites `extlinux.conf` each time a kernel is installed or removed.                 |
| **UMS**                 | USB mass storage: U-Boot's `ums` command shows a disk (the eMMC) as a USB drive to another computer.     |
| **bindeb-pkg**          | Kernel make target that builds `.deb` packages (`linux-image-*`, `linux-headers-*`).                    |
| **mmdebstrap**          | Tool that builds a Debian root filesystem, also for another architecture.                               |
| **USB serial gadget**   | The kernel making the USB-C port look like a serial adapter to the computer at the other end (`ttyGS0` on the board, `ttyACM0` on a Linux computer). |
| **netconsole**          | Kernel messages sent over the network as UDP packets.                                                    |
| **pstore / ramoops**    | Keeping the kernel log in a reserved piece of RAM, so it can be read in `/sys/fs/pstore` after a crash and a reboot. |
| **Smoke test**          | `kernel/test/smoke.sh`: checks the packages and the device tree, and boots the kernel in QEMU, without a board. |
| **Diagnostic image**    | `image/mk-diag-image.sh`: the image's root file system plus a FAT partition `DIAG`. Each boot starts the next of four variants, and U-Boot and Linux write their logs to `DIAG`: the way to test a board without a serial console. |
| **Variant set**         | The four variants of a diagnostic image, chosen with `DIAG_SET`: `boot` (kernel arguments, device trees), `sdmmc` (microSD bus modes), `sdphase` (default sample phases). |
| **SDR104, SDR50, High Speed** | microSD bus modes: 150 and 100 MHz at 1.8 V, tuned; 50 MHz at 3.3 V, not tuned.                  |
| **Tuning, sample phase** | In SDR104 and SDR50, the controller tries each phase at which it can sample the card's data and keeps the middle of the window that works. When every phase works, `dw_mmc-rockchip` uses the device tree's `rockchip,default-sample-phase`. |
| **ZP1, ZP2**            | The project's two boards: ZP1 (2 GB, no eMMC module, empty M.2 slot), ZP2 (an eMMC module whose content can be erased, an RTL8822CE in the M.2 slot). |
| **C1, C2**              | The test microSD cards: a SanDisk Extreme 32 GB and a Samsung EVO Plus 32 GB.                            |
| **PARTUUID**            | The ID of a partition in the GPT. `root=PARTUUID=` names one partition, where `root=LABEL=rootfs` takes the first file system with that label on any disk. Our images name their root this way, and each copy gets its own at its first boot ([ADR 0005](docs/adr/0005-the-root-partition-by-partuuid.md)). |
| **bootsource**          | The disk the BootROM loaded the first stage from, which our SPL writes in U-Boot's device tree (`/chosen/bootsource`); the diagnostic image records it as `diag_bootsource`. |
| **Upstream-Status**     | Line in each patch saying whether it was sent upstream, and where.                                       |
| **J0…J5**               | The roadmap's milestones (`docs/roadmap.md`).                                                            |
