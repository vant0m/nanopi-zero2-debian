# Sending patches upstream

French: [docs/fr/amont.md](fr/amont.md).

Every patch in `kernel/patches/` is meant for the upstream kernel, unless its
`Upstream-Status` says otherwise. This page is the checklist for sending one.

## Step by step, on your computer

Signing a patch off and sending it is the sender's to do. The patches were
written with an AI coding assistant: the kernel asks for an `Assisted-by:`
tag (already in each patch), for the sender's own `Signed-off-by:` only
(an assistant must not add one), and for transparency about what the tool
did and how the patch was tested (`Documentation/process/coding-assistants.rst`
and `generated-content.rst`; read them in the tree you send against, the
tag's format may have changed since 7.3's `Assisted-by: LLM`).

### Once

1. The Rockchip tree, for the device-tree patches (0001, 0005):

   ```sh
   git clone https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git
   ```

   and Ulf Hansson's, for the power-domain patch (0004):

   ```sh
   git clone https://git.kernel.org/pub/scm/linux/kernel/git/ulfh/linux-pm.git
   ```

2. In each, your name and address as the lists will see them (not GitHub's
   noreply address):

   ```sh
   git config user.name "Firstname Lastname"
   git config user.email "you@example.org"
   ```

3. A way to send: `git send-email` with your provider's SMTP server (Gmail
   needs an app password), or [b4](https://b4.docs.kernel.org/) (`b4 send`
   can go through kernel.org's web endpoint, without SMTP). Send the first
   one to yourself (`--to=you@example.org`, no `--cc`) to see how it looks.
4. For the device-tree check: `pip install dtschema yamllint`, and an arm64
   cross-compiler (`aarch64-linux-gnu-gcc`).

### Patches 0001 and 0005: one series of two

In `linux-rockchip`, with `$REPO` this repository's checkout:

```sh
git fetch origin && git checkout -b zero2-dts origin/for-next
git am -3 "$REPO"/kernel/patches/0001-*.patch "$REPO"/kernel/patches/0005-*.patch
```

If `git am` stops, the context moved (in 7.4 the NanoPi boards' common
parts went to `rk3528-nanopi.dtsi`): put the change back in
`rk3528-nanopi-zero2.dts`, then `git add` and `git am --continue`.

Then, in one go: you as the author, our `Upstream-Status:` line out, your
`Signed-off-by:` under `Assisted-by:`:

```sh
git rebase -x 'git log -1 --format=%B | sed "/^Upstream-Status:/d" | git commit --amend --reset-author -s -F -' HEAD~2
```

Check, build and check against the bindings:

```sh
./scripts/checkpatch.pl --strict -g origin/for-next..HEAD
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CHECK_DTBS=y rockchip/rk3528-nanopi-zero2.dtb
```

Write the series with a cover letter, from
[`kernel/upstream/dts-cover-letter.txt`](../kernel/upstream/dts-cover-letter.txt):

```sh
git format-patch --cover-letter -o ../zero2-dts origin/for-next..HEAD
```

Edit `../zero2-dts/0000-cover-letter.patch` (subject and text), then find
the recipients and send, adding the MMC maintainers for the question in
the cover letter:

```sh
./scripts/get_maintainer.pl ../zero2-dts/000[12]-*.patch
./scripts/get_maintainer.pl -f drivers/mmc/host/dw_mmc-rockchip.c
git send-email --dry-run --to=heiko@sntech.de --cc=... ../zero2-dts/*.patch
```

Without `--dry-run` once the list of recipients is right.

### Patches 0002–0004: a report, then 0004 alone

1. On [lore.kernel.org](https://lore.kernel.org/linux-rockchip/), search
   for "skip QoS operations for idle-only domains": check whether the
   series was merged or has a newer version, and reply to the latest.
2. Reply-all, in plain text, with
   [`kernel/upstream/pmdomain-tested-by-reply.txt`](../kernel/upstream/pmdomain-tested-by-reply.txt),
   your name and address in it. From a mail client, or with
   `git send-email --in-reply-to=<Message-ID>` (the Message-ID is on the
   lore page, `b4 mbox <Message-ID>` downloads the thread).
3. Send 0004 on its own, in `linux-pm`:

   ```sh
   git fetch origin && git checkout -b rockchip-pd-clk origin/next
   git am -3 "$REPO"/kernel/patches/0004-*.patch
   git log -1 --format=%B | sed '/^Upstream-Status:/d' | git commit --amend --reset-author -s -F -
   ./scripts/checkpatch.pl --strict -g HEAD
   git format-patch -1 -o ../rockchip-pd-clk
   ./scripts/get_maintainer.pl ../rockchip-pd-clk/*.patch
   ```

   Under the `---` of the patch file, add a line linking the thread of
   step 2 and one for transparency, e.g. "Prepared with an AI coding
   assistant; tested on two NanoPi Zero2 boards." Then `git send-email`
   to Ulf Hansson, Heiko Stübner and the lists `get_maintainer.pl` gives.

### After sending

Send the lore.kernel.org links: each patch's `Upstream-Status:` becomes
`Submitted <link>`, then `Backport <commit>` once merged, and the patch is
dropped when `LINUX_VERSION` contains it.

## Patch 0001: PCIe for the M.2 slot

**Status:** `Pending`. It passes `checkpatch.pl --strict` (apart from the
missing `Signed-off-by`, see below) and the DT binding check
(`kernel/test/dtbs-check.sh`, also run by the CI).

**Before sending:**

1. **Tested on ZP2**, with an RTL8822CE in the M.2 slot, in six boots: the
   link comes up (Gen 1 x1), `lspci` shows the card (`[10ec:c822]`), and
   `rtw88_8822ce` loads its firmware and creates `wlp1s0`, and a scan finds
   17 networks on 2.4 and 5 GHz. Gen 1 is the card's own limit (`LnkCap`
   2.5 GT/s). Maintainers ask what a patch was tested on: say so in a
   `Tested-by:` line or under the `---`.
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
[ADR 0004](adr/0004-a-console-without-a-debug-uart.md)). With it, A and B
both boot Debian to the network in all four diagnostic variants: the report
can go out.

Worth telling the thread: with "skip domains that defer", PD_GPU is never
registered. It defers because the CRU, a `builtin_platform_driver`,
probes after the power-domain driver, and fw_devlink cannot order the
two ("Failed to create device link ... for .../power-domain@4": the
clock consumer is a child node, not a device). Nothing retries it, so
`lima ff700000.gpu` fails with -110 after the deferred-probe timeout and
`sync_state()` stays pending. Harmless on a headless board, but the
domain should come back once the CRU is there.

[thread]: https://ratatoskr.run/linux-rockchip/2026/04/3492434/t

## Patch 0005: the microSD's default sample phase

**Status:** `Pending`, in packages `7.3.7-5`. It adds
`rockchip,default-sample-phase = <270>;` to the board's `&sdmmc` node.

**Why:** when the SDR104 tuning finds that every sample phase passes,
`dw_mmc-rockchip` prints "All phases work, using default phase" and uses the
device tree's default, 90° from `rk3528.dtsi`. With a SanDisk Extreme 32 GB
the tuning often ends there, and 90° then fails under load: a 1 GiB read
stopped after 8 MiB, with 27 re-tunings and 10 card re-initialisations. The
`sdphase` diagnostic set booted the same card with defaults of 180°, 225°,
270° and 315°: all four read 1 GiB cleanly (56 to 69 MB/s). The windows the
tuning did find, with this card and a Samsung EVO Plus 32 GB, centred
between 241° and 281°; 270° is in all of them and needs no fine delay
element. Results in [hardware.md](hardware.md#tested-on-a-board).

**Before sending:**

1. **Tested with `7.3.7-5`** on ZP1 with C1: SDR104 55 and 68 MB/s, SDR50
   47 MB/s, no error (the patch's message says so); on ZP2 with C1:
   SDR104 55–68 MB/s, SDR50 43–47 MB/s, no error, in ten boots; and on ZP1
   with C2, whose tuning finds a window and picks its own phase (242° and
   245° in SDR104, 110° in SDR50): 58–60 MB/s, no error, so the patch does
   not change it. A card whose every phase works, as C1's, is what the
   patch is for; C2 cannot reach 270° without forcing it.
2. **Rebase it on the Rockchip tree** (`for-next`, as for 0001): in 7.4 the
   NanoPi boards' common parts moved to `rk3528-nanopi.dtsi`. Keep the
   property in `rk3528-nanopi-zero2.dts` unless it is tested on the other
   boards that share the file: the right phase depends on the board's wiring.
3. **Sign it off yourself** and remove the `Upstream-Status:` line, as for
   0001.

**Sending:** the same recipients as 0001 (`get_maintainer.pl` gives the
same list for the board's `.dts`). Worth a line under the `---`: the vendor
kernel does not hit this because its `rockchip,use-v2-tuning` keeps U-Boot's
phase; and a question for the MMC maintainers (Jaehoon Chung, Shawn Lin,
Ulf Hansson), whether "All phases work" should fall back to a fixed phase
at all at 150 MHz, where a window that wide is unlikely to be real.

**After sending:** set the patch's `Upstream-Status:` to
`Submitted <link to the lore.kernel.org thread>`; once merged, to
`Backport <commit>`, and drop it when `LINUX_VERSION` contains it.

[dco]: https://docs.kernel.org/process/submitting-patches.html#sign-your-work-the-developer-s-certificate-of-origin
