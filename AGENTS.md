# Agent and contributor notes

This repository builds Debian 13 images with a mainline Linux 7.3.y kernel
for the FriendlyElec NanoPi Zero2 (RK3528A). See `README.md` for what it
does, `docs/roadmap.md` for where it stands and `CHANGELOG.md` for what
changed.

## Stack

- Kernel: Linux 7.3.y from kernel.org, `defconfig` + `kernel/zero2.config`,
  packaged with `make bindeb-pkg`
  ([ADR 0002](docs/adr/0002-kernel-from-kernel-org-as-debian-packages.md))
- Bootloader: upstream U-Boot, `nanopi-zero2-rk3528_defconfig`, with the
  rkbin DDR init and BL31
  ([ADR 0003](docs/adr/0003-rockchip-binaries-for-ddr-init-and-bl31.md))
- Root filesystem: Debian 13 "trixie" arm64, built with `mmdebstrap`
- Scripts: Bash, sharing `lib/common.sh`; CI: GitHub Actions

## Rules

- **Mainline only.** No code copied from FriendlyElec's vendor kernel or
  U-Boot; their trees are references for board details
  ([ADR 0001](docs/adr/0001-mainline-kernel-over-vendor-bsp.md)).
- **Every version lives in `versions.env`.** Scripts read it; nothing is
  pinned anywhere else.
- **Every download is checked** (SHA-256 or a signed tag) before use.
- **Patches** go in `kernel/patches/` (or `u-boot/patches/`), numbered, in
  `git format-patch` form, each with an `Upstream-Status:` line
  (`Pending`, `Submitted <link>`, `Backport <commit>`).
- **Build scripts** start with `set -euo pipefail`; every script passes
  `shellcheck`.
- **Hardware claims are tested or say they are not.** `docs/hardware.md`
  separates "read in the sources" from "tested on a board".

## Documentation

- `README.md`, `CHANGELOG.md` and the guides in `docs/` have a French mirror
  in `docs/fr/`; change both together.
- Decisions and their reasons go in `docs/adr/` (English only); the
  vocabulary is in `CONTEXT.md`.
- Instructions and drafts meant for the maintainer alone (how to send a
  patch, an email to fill in, a step by step for their computer) are given
  to them directly, never committed to this public repository.

## Before committing

```sh
find . -name '*.sh' -not -path './.git/*' -not -path './build/*' -print0 | xargs -0 -r shellcheck -x
shellcheck versions.env rootfs/overlay/usr/local/sbin/* rootfs/overlay/etc/initramfs-tools/scripts/*/*
actionlint                  # the workflows (pip install actionlint-py)
python3 -I scripts/check-links.py
```

Tests that need no board, after the matching build:

```sh
kernel/test/smoke.sh        # packages, device tree, kernel boots in QEMU
kernel/test/dtbs-check.sh   # the device tree against the DT bindings (pip install dtschema yamllint)
image/test/qemu-boot.sh     # the image's Debian boots in QEMU, first boot, SSH
image/test/qemu-diag.sh     # the diagnostic image writes its logs, then reboots
```

Build trees go in `build/`, results in `out/`; both are ignored by git.

Commits follow [Conventional Commits](https://www.conventionalcommits.org/).
Commit messages and pull request descriptions never contain a
`Claude-Session:` line or a link to a Claude session.

## Releasing (from J4)

Versions follow SemVer. For version `X.Y.Z`:

1. In `CHANGELOG.md` and `docs/fr/CHANGELOG.md`, turn the Unreleased section
   into `## [X.Y.Z] — YYYY-MM-DD` (with a one-line summary), open a new empty
   Unreleased, and add the `[X.Y.Z]: …/compare/vPREV...vX.Y.Z` link.
2. Add the version to the Version history table in `README.md` and
   `docs/fr/README.md`.
3. Commit (`chore(release): X.Y.Z`), then tag it, signed:
   `git tag -s vX.Y.Z -m "NanoPi Zero2 Debian X.Y.Z"`.
4. Push `main` and the tag; the release workflow publishes the image and the
   kernel packages. Check that the Release is there.
