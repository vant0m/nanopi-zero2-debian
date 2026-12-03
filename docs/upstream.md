# Sending patches upstream

French: [docs/fr/amont.md](fr/amont.md).

Every patch in `kernel/patches/` is meant for the upstream kernel, unless its
`Upstream-Status` says otherwise. This page is the checklist for sending one.

## Patch 0001: PCIe for the M.2 slot

**Status:** `Pending`. It passes `checkpatch.pl --strict` (apart from the
missing `Signed-off-by`, see below) and the DT binding check
(`kernel/test/dtbs-check.sh`, also run by the CI).

**Before sending:**

1. **Test it on a board**, with a card in the M.2 slot: `lspci` shows it,
   its driver loads (`rtw88_8822ce` for the RTL8822CE), and it works (a Wi-Fi
   scan). Upstream maintainers ask what a patch was tested on.
2. **Rebase it on the Rockchip tree**, not on 7.3: in Linux 7.4 the NanoPi
   boards' common parts moved to `rk3528-nanopi.dtsi`. The PCIe node stays in
   `rk3528-nanopi-zero2.dts` (the NanoPi NEO3 Plus and R28S use PCIe for
   other things). Tree:
   `git://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git`,
   branch `for-next`.
3. **Sign it off yourself.** `Signed-off-by: Your Name <you@example.org>`
   certifies the [Developer's Certificate of Origin][dco]; only the person
   sending the patch can add it. Add `Tested-by:` lines for whoever tested it.
   Remove our `Upstream-Status:` line, which is this repository's
   bookkeeping, not upstream's.

**Sending:**

```sh
./scripts/checkpatch.pl --strict 0001-*.patch
./scripts/get_maintainer.pl 0001-*.patch
git send-email --to=heiko@sntech.de \
  --cc=linux-rockchip@lists.infradead.org \
  --cc=devicetree@vger.kernel.org \
  --cc=linux-arm-kernel@lists.infradead.org \
  --cc=linux-kernel@vger.kernel.org \
  --cc=robh@kernel.org --cc=krzk+dt@kernel.org --cc=conor+dt@kernel.org \
  0001-*.patch
```

`b4 prep` / `b4 send` does the same with less typing. The list as of Linux
7.3, from `get_maintainer.pl`: Heiko Stübner (Rockchip), Rob Herring,
Krzysztof Kozlowski and Conor Dooley (device tree), and the lists above.

## Patches 0002–0004: Rockchip power domains

**Status:** `Pending`. 0002 and 0003 follow the fix proposed on
linux-rockchip in March 2026 for the same NanoPi Zero2 crash (series
"pmdomain/rockchip: skip QoS ...", two patches, not merged as of Linux
7.4-rc5); 0004 fixes the `clk_put` warning seen in the same log. Once the
fixed image boots on the board, the useful thing upstream is a `Tested-by:`
reply on that thread, with the board and kernel version, rather than a
second series; 0004 can go as a patch of its own to the same recipients
plus Ulf Hansson (`get_maintainer.pl` lists the pmdomain maintainers).

### Two candidate fixes, compared on the board

The upstream thread ([linux-rockchip, April 2026][thread]) has two ways to
stop the crash, both needing "skip domains that defer" (our 0003):

| Image | Patch 0002                                              | Proposed by     |
| ----- | ------------------------------------------------------- | --------------- |
| A     | `rockchip_pd_power()` leaves idle-only domains alone    | Daniel Bozeman  |
| B     | `GENPD_FLAG_NO_STAY_ON` only on domains with a power switch or status bit, undoing the behaviour change of commit `2bc12a8199a0` | Jonas Karlman |

A is built from `kernel/patches/`; B swaps in
`kernel/patches-alt/no-stay-on/`:

```sh
mkdir -p out-b && cp -r out/u-boot out-b/
KERNEL_PATCHES_ALT=kernel/patches-alt/no-stay-on OUT_DIR=out-b ./kernel/build.sh
OUT_DIR=out-b ./rootfs/build.sh && sudo OUT_DIR=out-b ./image/mk-image.sh
```

Whichever boots (or both) goes into the report on the thread: the board,
the kernel version, the crash without the fix, and the result of each.

**On the board (2026-12-03):** both get past the crash. With either, the
kernel runs on into the initramfs and the red LED's heartbeat starts, where
`7.3.7-2` died in the power-domain driver. The rest of the boot (network,
PCIe, Wi-Fi) waited on an unrelated fix of our own (the console,
[ADR 0004](adr/0004-a-console-without-a-debug-uart.md)). With it, A boots
Debian to the network in all four diagnostic variants; B's full boot is
next, then the report goes out.

Worth telling the thread: with "skip domains that defer", PD_GPU is never
registered. It defers because the CRU, a `builtin_platform_driver`,
probes after the power-domain driver, and fw_devlink cannot order the
two ("Failed to create device link ... for .../power-domain@4": the
clock consumer is a child node, not a device). Nothing retries it, so
`lima ff700000.gpu` fails with -110 after the deferred-probe timeout and
`sync_state()` stays pending. Harmless on a headless board, but the
domain should come back once the CRU is there.

[thread]: https://ratatoskr.run/linux-rockchip/2026/04/3492434/t

**After sending:** set the patch's `Upstream-Status:` to
`Submitted <link to the lore.kernel.org thread>`; once merged, to
`Backport <commit>`, and drop it when `LINUX_VERSION` contains it.

[dco]: https://docs.kernel.org/process/submitting-patches.html#sign-your-work-the-developer-s-certificate-of-origin
