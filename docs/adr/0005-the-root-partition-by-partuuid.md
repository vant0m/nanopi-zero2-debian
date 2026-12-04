# The root partition by PARTUUID

The image boots from a microSD card or from the eMMC, and the way to put it
on the eMMC is to boot it from a card and write the same image to the eMMC
([README, step 4](../../README.md)). For a while both disks then hold the
same system. U-Boot tries the microSD first (`boot_targets=mmc1 mmc0 ...`),
so a card left in the slot, or put back later to reinstall, boots its own
kernel, and that kernel has to find its own root, not the eMMC's.

Up to J5, `root=LABEL=rootfs` named it, and every disk written from this
project's images has an ext4 file system labelled `rootfs`: with two of them,
the initramfs mounts whichever `blkid` finds first. The diagnostic image met
it first, on ZP2 with a system on its eMMC; its boot script now asks U-Boot
for the partition's PARTUUID (`part uuid`) and passes `root=PARTUUID=`. The
normal image boots through `extlinux.conf`, where U-Boot sets no such
variable, so the name has to be written in the file.

## Decisions

- **`root=` names the root partition by its PARTUUID**, the GPT partition's
  own UUID, in `/boot/extlinux/extlinux.conf`, in `/etc/default/u-boot`
  (which `u-boot-update` reads at each kernel update) and in `/etc/fstab`
  (`systemd-remount-fs` resolves it to remount `/` read-write). The ext4
  label stays `rootfs`, for people.
- **Each image draws its own PARTUUID** when it is built
  (`set_root_partuuid` in `lib/common.sh`, used by `image/mk-image.sh` and
  `image/mk-diag-image.sh`), and writes it in those three files and in the
  partition table.
- **Each copy draws another at its first boot** (`nanopi-firstboot`): two
  disks written from the same image, the card and the eMMC of step 4, would
  otherwise share the image's. The edited files are written next to the old
  ones and synced, then the partition table is changed (`sfdisk
  --part-uuid`), then the files are renamed into place and synced. It only
  happens when `extlinux.conf` names the partition's current PARTUUID, so a
  file someone changed is left alone.

## Consequences

- A card and an eMMC written from the same image no longer mix their
  systems once the copy on the card has booted once, which is how step 4
  starts. Before its first boot, a copy still has the image's PARTUUID: two
  copies of one image that have never booted, side by side, can still mix.
- A power cut in the few milliseconds between the partition table write and
  the renames leaves an `extlinux.conf` that names the old PARTUUID: the
  initramfs does not find the root and the kernel restarts after
  `panic=10`. That is at the first boot, right after writing the image: the
  fix is to write it again.
- Copying a running system's partition to another disk (rather than writing
  the image) copies its PARTUUID too; such a copy has to get a new one by
  hand (`sfdisk --part-uuid`, then the three files).
- `image/test/qemu-boot.sh` boots twice: the first boot must give the
  partition a new PARTUUID named in the three files, the second must find
  the root by it.
- Tested on ZP2 with v0.1.0's image (2026-12-04): the card's copy and the
  eMMC's each got a PARTUUID of their own at their first boot, and the
  board booted the card's system with the card in and the eMMC's without
  it ([hardware.md](../hardware.md#tested-on-a-board)).

## Ruled out

- **Keeping the label:** the problem itself.
- **Only the PARTUUID drawn at build time:** the card and the eMMC of step 4
  are written from the same image, and would share it.
- **A different label for each copy:** a label is a name for people, and
  changing it at the first boot is the same rewrite as a PARTUUID, with less
  chance of being unique.
- **Letting U-Boot pass the PARTUUID**, as the diagnostic boot script does:
  `extlinux.conf` can use U-Boot variables, but U-Boot sets none with the
  partition it read the file from; that would need a U-Boot patch to carry,
  and a boot script instead of `extlinux.conf`, which Debian's
  `u-boot-menu` keeps up to date at each kernel update.
- **`root=/dev/mmcblkNp1`:** the number depends on the disk the system was
  written to, and the same image is meant for both.
- **Closing the power-cut window** with a second, fallback `root=` that a
  script in the initramfs would try: a few milliseconds once, against code
  in every boot.
