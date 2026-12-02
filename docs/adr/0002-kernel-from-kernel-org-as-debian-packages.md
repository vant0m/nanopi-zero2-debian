# The kernel from kernel.org, as Debian packages

Once the kernel is mainline ([0001](0001-mainline-kernel-over-vendor-bsp.md)),
it still has to come from somewhere. Debian unstable already packages Linux
7.3 (`linux-signed-arm64` 7.3.x), but trixie-backports was at 7.0 when this
was decided, and Debian's configuration has not been checked for every
RK3528 driver the board needs.

## Decisions

- **Sources from the [7.3.y stable branch][stable] on kernel.org**, the
  release pinned in `versions.env` (`LINUX_VERSION`). They are fetched with
  git from the stable tree's GitHub mirror (`LINUX_GIT`) and refused unless
  the tag points to `LINUX_COMMIT`.
- **Configuration = `defconfig` + one fragment**, `kernel/zero2.config`,
  merged with `scripts/kconfig/merge_config.sh`. The fragment lists only what
  the board and its uses need (Docker, router, Wi-Fi, storage), so a reviewer
  can read it in one go.
- **Every SoC platform but Rockchip is turned off** before the fragment is
  merged (generated from `arch/arm64/Kconfig.platforms`, so it follows new
  kernels by itself). The drivers of other SoCs drop out, which shortens the
  build and the module list; generic drivers (virtio, PCIe and USB devices,
  file systems) stay.
- **Every line of the fragment is checked** after the merge. A symbol that
  was renamed, or that lost a dependency in a new kernel, stops the build
  instead of disappearing silently.
- **Packaged with `make bindeb-pkg`**, which produces `linux-image-*` and
  `linux-headers-*`. Installed with `apt`/`dpkg`, they trigger Debian's hooks:
  `initramfs-tools` builds the initramfs and `u-boot-menu` rewrites
  `extlinux.conf`, pointing at the DTB the package installs under
  `/usr/lib/linux-image-<version>/`.
- **Headers are shipped**, so DKMS modules (out-of-tree Wi-Fi drivers, for
  instance) can be built on the board.

## Ruled out

- **Rebuilding Debian's own `linux` source package for trixie:** closest to
  Debian, but it builds every arm64 flavour and takes hours for one board,
  and carrying our patches inside Debian's packaging is heavier.
- **Using Debian's binary kernel as is:** the least work, but we would not
  control the configuration or the release, and the M.2 patch could not be
  applied. May be reconsidered once Debian ships a kernel with everything the
  board needs.

[stable]: https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/log/?h=linux-7.3.y
