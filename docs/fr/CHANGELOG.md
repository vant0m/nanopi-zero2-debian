# Journal des modifications

Les changements notables du projet sont consignés ici. Le format suit
[Keep a Changelog](https://keepachangelog.com/fr/1.1.0/), et le projet suit le
[versionnage sémantique](https://semver.org/lang/fr/). Version anglaise :
[CHANGELOG.md](../../CHANGELOG.md).

## [Non publié]

### Modifié

- Paquets noyau `7.3.7-6` : le patch `0004` est désormais le correctif amont
  du même avertissement de `clk_put()`, [`c671660ea0af`](https://git.kernel.org/pub/scm/linux/kernel/git/ulfh/linux-pm.git/commit/?id=c671660ea0af) de
  Yao Zi (« pmdomain: rockchip: Only put clocks that have been successfully
  obtained », dans les correctifs d'Ulf Hansson pour la 7.4-rc2, marqué pour
  les branches stables) : le chemin d'erreur ne rend plus que les horloges
  obtenues. Le nôtre, qui vidait l'entrée en échec, ne sera pas envoyé. La
  série s'applique sur la 7.3.7 et le pilote compile sans avertissement
  (`W=1`) ; pas encore testé sur une carte.
- Feuille de route : le crash des domaines d'alimentation n'est toujours pas
  corrigé dans la branche `next` d'Ulf Hansson (lu dans son code le
  2026-12-05), donc `0002` et `0003` restent.
- Feuille de route : `0001` (PCIe) et `0005` (la phase d'échantillonnage
  de la microSD), rebasés sur la branche `for-next` de Heiko Stuebner, où
  les parties communes des NanoPi ont désormais leur propre `.dtsi`,
  passent `checkpatch.pl --strict` et la vérification des bindings, pour
  être envoyés en une série. Depuis la 7.4-rc1, le noyau ne demande plus
  `Assisted-by:` ; la série dit dans sa lettre de présentation comment les
  patches ont été faits. Nos patches gardent la balise.
- `0001` et `0005` [envoyés en amont](https://lore.kernel.org/linux-rockchip/20261205-zero2-dts-v1-0-eb08c4eb5ab3@protonmail.ch/) le 2026-12-05, en une série de
  deux sur la branche `for-next` de Heiko Stuebner : leur
  `Upstream-Status:` est désormais `Submitted`.
- Paquets noyau `7.3.7-7` : `0001` configure PERST# en GPIO, comme le fait
  la NanoPi R28S, plutôt qu'avec `pciem1_pins`, qui la donnait au
  contrôleur PCIe jusqu'à ce que le pilote la prenne en GPIO ; CLKREQ# et
  WAKE#, que le pilote n'utilise pas, sont laissées telles quelles. Le
  message de `0005` dit que la phase par défaut s'applique aussi au High
  Speed, testé à 270°. Les deux après la relecture par IA de Sashiko de
  la v1. La vérification des bindings passe ; pas encore testé sur une
  carte.
- Paquets noyau `7.3.7-8` : Heiko Stuebner a appliqué `0001` et `0005`
  tels qu'envoyés, pour Linux 7.5 ([`dcd7267d63f2`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=dcd7267d63f2), [`263af02de48b`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=263af02de48b)). Ce sont désormais ces
  commits (`Backport`) : `0001` utilise de nouveau `pciem1_pins`, comme en
  amont, et le changement de PERST# de `7.3.7-7` est retiré.

## [0.1.1] — 2026-12-04

Corrige l'image de la v0.1.0, dont tous les fichiers appartenaient à root, dossier personnel de l'utilisateur compris ; le PARTUUID propre à chaque copie, les boutons et l'ordre de démarrage testés sur les cartes.

### Ajouté

- Testé sur ZP2 : le BootROM essaie l'eMMC avant la microSD
  (`diag_bootsource`, avec notre chargeur sur les deux disques). Avec un
  chargeur sur l'eMMC, celui de la carte ne tourne jamais ; notre U-Boot de
  l'eMMC démarre quand même d'abord le système de la carte. La feuille de
  route n'a plus de question ouverte.
- Testé sur ZP1 avec une deuxième carte, C2 : son réglage trouve une
  fenêtre et choisit sa propre phase, le patch 0005 ne change donc rien
  pour elle (SDR104 58–60 Mo/s, sans erreur). Sur ZP1 et ZP2, le premier
  démarrage de l'image de diagnostic a donné un nouveau PARTUUID à sa
  partition racine, et les démarrages suivants l'ont trouvée.
- Testé sur ZP2 avec l'image de la v0.1.0 : la copie de la carte et celle
  de l'eMMC reçoivent chacune leur propre PARTUUID à leur premier démarrage
  et démarrent sur leur propre racine, carte en place ou non. Les boutons
  envoient `KEY_SETUP` (MASK) et `KEY_VENDOR` (RECOVERY). Chaque ligne de
  la page matériel que les cartes permettent de tester l'a été : J2 est
  terminé.

### Modifié

- README : l'image vient de la page Releases, vérifiée avec `SHA256SUMS`.
- Les patches du noyau ont pour auteur celui du projet et portent
  `Assisted-by: LLM`, la balise que le noyau demande aux patches écrits avec
  un assistant de code à IA ; l'expéditeur ajoute son propre
  `Signed-off-by:`.

### Retiré

- `docs/upstream.md` et son miroir français, la liste des étapes pour
  envoyer les patches en amont : c'était la liste de tâches du mainteneur,
  qui n'a pas sa place dans le dépôt. L'état de chaque patch reste dans sa
  ligne `Upstream-Status:` et dans la [feuille de route](feuille-de-route.md).

### Corrigé

- L'image construite par la CI, celle de la v0.1.0, avait tous ses
  fichiers à root : le dossier personnel de l'utilisateur (« Could not
  chdir to home directory /home/zero2: Permission denied » à la connexion),
  `/etc/shadow`, `/var/mail`, les groupes des programmes setgid. Le
  `sync-in` de mmdebstrap copiait `rootfs/overlay/` avec le propriétaire du
  dépôt cloné, qui n'est pas root sur un runner de CI, jusqu'au dossier
  racine du chroot, et mmdebstrap emballait alors chaque fichier comme
  appartenant à root. L'overlay entre maintenant par une archive dont
  toutes les entrées sont à root, et `rootfs/build.sh` et
  `image/test/qemu-boot.sh` vérifient les propriétaires. Les images
  construites en root depuis un dépôt appartenant à root n'étaient pas
  touchées. Sur une carte en 0.1.0, `sudo chown -R zero2: /home/zero2` rend
  son dossier à l'utilisateur ; le reste demande l'image de la version
  suivante.

- L'image de diagnostic, une fois ses quatre variantes faites, pouvait
  démarrer un autre système : sans ordinateur sur le port USB-C, `ums`
  rendait la main et le script se terminait, si bien qu'U-Boot démarrait le
  système suivant qu'il trouvait. Sur ZP2, c'était celui de l'eMMC, dont le
  `root=LABEL=rootfs` a monté le système de fichiers racine de la carte.
  U-Boot reste maintenant sur l'état final (rouge allumée, verte éteinte)
  jusqu'à la coupure du courant.

- CI : un tag `v*` lançait `build.yml` deux fois, seul et par
  `release.yml`, dans le même groupe de concurrence, si bien que l'un
  annulait l'autre : la release de v0.1.0 a perdu son build. `build.yml` ne
  tourne plus que sur les pushes de branches, et son groupe porte le nom du
  workflow appelant.

## [0.1.0] — 2026-12-03

Première version : Debian 13 avec Linux 7.3.7 pour la NanoPi Zero2, qui démarre depuis la microSD et l'eMMC, testée sur deux cartes.

### Ajouté

- Squelette du dépôt (jalon J0) : README avec miroir français, feuille de
  route J0–J5, inventaire du matériel comparant les device trees de Linux 7.3
  (officiel) et 6.1 (constructeur), vocabulaire, notes pour les
  contributeurs.
- Décisions : noyau officiel plutôt que le BSP constructeur
  ([ADR 0001](../adr/0001-mainline-kernel-over-vendor-bsp.md)), noyau de
  kernel.org en paquets Debian
  ([ADR 0002](../adr/0002-kernel-from-kernel-org-as-debian-packages.md)),
  binaires Rockchip pour l'initialisation de la RAM et BL31
  ([ADR 0003](../adr/0003-rockchip-binaries-for-ddr-init-and-bl31.md)).
- `versions.env` : Linux 7.3.7, U-Boot v2026.10, BL31 v1.21 et init RAM v1.14
  de rkbin à un commit fixe, Debian 13 « trixie ».
- Workflow de lint avec ShellCheck.
- `u-boot/build.sh` (jalon J1) : compile U-Boot v2026.10 pour la NanoPi Zero2
  avec l'init RAM et BL31 de rkbin, après avoir vérifié le commit du tag
  U-Boot et le SHA-256 des binaires (`UBOOT_COMMIT`, `RKBIN_*_SHA256` dans
  `versions.env`). Produit `u-boot-rockchip.bin` et une image de test de
  16 Mio pour microSD ; deux builds donnent les mêmes octets.
- [mise-au-point.md](mise-au-point.md) : comment tester U-Boot sur la carte,
  avec ou sans console série.
- `u-boot/test-image.sh` : image de test J1 pour les cartes sans UART de
  debug. Un script U-Boot (`u-boot/test/j1-boot.cmd`) vérifie l'eMMC, la
  microSD, l'USB et l'Ethernet, écrit `j1-result.txt` sur la carte et la
  présente par l'USB-C.
- Inventaire du matériel : les cartes du projet (pas de connecteur UART de
  debug ; l'une avec 2 Go, sans eMMC et un port M.2 vide, l'autre avec un
  module eMMC et une carte Wi-Fi RTL8822CE) ; le pilote amont et le
  firmware de la RTL8822CE.

- `kernel/build.sh` (jalon J2) : Linux 7.3.7 en paquets Debian
  (`linux-image-7.3.7-zero2`, `linux-headers-7.3.7-zero2`, version `7.3.7-1`),
  configuré depuis `defconfig` en coupant toutes les autres plateformes de
  SoC, plus `kernel/zero2.config` (carte, Docker, routeur, Wi-Fi RTL8822CE,
  stockage, console sans UART) ; chaque ligne du fragment est vérifiée.
- Patch du noyau : PCIe pour le port M.2.
- `kernel/test/smoke.sh` : vérifie les paquets et le device tree, et démarre
  le noyau dans QEMU.
- [ADR 0004](../adr/0004-a-console-without-a-debug-uart.md) : une console
  sans UART de debug (gadget série USB sur l'USB-C, netconsole, panic=10).
- `rootfs/build.sh` et `image/mk-image.sh` (jalon J3) : Debian 13 arm64 avec
  mmdebstrap, notre noyau, `systemd-networkd`, le firmware de la RTL8822CE,
  un swap zram, un service de premier démarrage qui agrandit le système de
  fichiers racine et crée les clés SSH, et un utilisateur `zero2` dont le mot
  de passe doit être changé au premier login ; le tout écrit dans une image
  GPT avec U-Boot.
- `image/test/qemu-boot.sh` : démarre la Debian de l'image dans QEMU et
  vérifie le premier démarrage, l'invite de connexion et SSH.
- `nanopi-report`, dans l'image : rassemble les résultats du test sur la
  carte dans un fichier.
- `lib/common.sh` : fonctions communes aux scripts de build.
- GitHub Actions (jalon J4) : `build.yml` compile et teste tout sur des
  machines arm64 natives, à chaque push sur n'importe quelle branche et à
  chaque pull request, en trois jobs (U-Boot et noyau en parallèle, puis
  l'image), avec un ccache du noyau conservé entre les passages et un résumé
  des fichiers ; `release.yml` publie une GitHub Release avec l'image et les
  paquets du noyau sur un tag `v*`, avec ses notes tirées du CHANGELOG
  (`scripts/release-notes.sh`).
- Lint : actionlint sur les workflows et `scripts/check-links.py` sur la
  documentation, en plus de ShellCheck.
- Dependabot pour les GitHub Actions, épinglées sur un commit.
- Le logo redessiné suit la vraie carte.
- `kernel/build.sh` : `CCACHE=ccache` compile à travers ccache. Les tests
  QEMU utilisent KVM quand la machine est arm64 et le permet.

- `kernel/test/dtbs-check.sh`, lancé aussi par la CI : le device tree de la
  carte confronté aux bindings du noyau.
- `docs/fr/amont.md` : comment envoyer nos patches en amont (retiré dans la
  0.1.1).
- `KERNEL_PATCHES_ALT` pour `kernel/build.sh` : construire avec les patches
  d'un autre répertoire à la place de ceux de même numéro, pour comparer des
  correctifs ; `kernel/patches-alt/no-stay-on/` contient l'autre correctif
  des domaines d'alimentation, proposé en amont par le mainteneur du RK3528.
- `image/mk-diag-image.sh` : une image de diagnostic pour une carte qui ne
  démarre pas, sans console série. Chaque démarrage lance la variante
  suivante du noyau sur quatre ; U-Boot note jusqu'où il est allé et, après
  un reset, copie depuis la RAM le log du noyau bloqué ; l'initramfs et le
  système écrivent leurs journaux sur une partition FAT `DIAG`.
  `image/test/qemu-diag.sh` vérifie la partie Linux dans QEMU.
- Des jeux de variantes pour l'image de diagnostic (`DIAG_SET`) : `boot`,
  les quatre variantes du noyau ci-dessus ; `sdmmc`, qui compare les
  modes du bus de la microSD (SDR104, SDR50, High Speed) en modifiant le
  device tree dans U-Boot ; et `sdphase`, qui compare les phases
  d'échantillonnage par défaut du SDR104. Chaque démarrage de diagnostic
  lit aussi 1 Gio de la carte, et de l'eMMC si la carte en a une, et compte
  les réajustements, les réinitialisations de la carte et les lectures en
  échec. `vN.started` note les `fdtfile` et `boot_targets` d'U-Boot, qui
  distinguent notre U-Boot d'un autre resté sur l'eMMC.
- `nanopi-report` indique quel U-Boot a lancé le noyau
  (`/chosen/u-boot,version` dans le device tree), la vitesse du lien PCIe
  (`LnkCap`, `LnkSta`), et fait un scan Wi-Fi dont il ne garde que le nombre
  de réseaux et leurs fréquences.
- `vN.started` note aussi `diag_bootsource`, le disque d'où le BootROM a
  chargé le premier étage, tel que notre SPL l'écrit dans le device tree
  d'U-Boot : avec notre chargeur sur les deux disques, il dit lequel le
  BootROM essaie en premier.

### Modifié

- L'adaptateur série devient optionnel : les cartes n'ont pas de connecteur
  UART de debug.
- README : l'image est livrée sans les listes de paquets d'apt, donc
  `sudo apt update` avant le premier `apt install`.
- Patch PCIe : il configure les broches PCIe du mux 1 (CLKREQ#, WAKE#,
  PERST#), comme la Radxa E20C et l'arbre de FriendlyElec, au lieu de
  PERST# seul. Testé avec une RTL8822CE sur ZP2 : le lien monte en Gen 1 x1
  et `rtw88_8822ce` charge son firmware.

### Corrigé

- Les lectures de la microSD échouaient en SDR104 avec certaines cartes
  (une SanDisk Extreme 32 Go) : quand le réglage trouvait que toutes les
  phases d'échantillonnage marchent, le pilote prenait la phase par défaut
  de `rk3528.dtsi`, 90°, qui ne convient pas à cette carte mère, et la carte
  était sans cesse réajustée et réinitialisée. `kernel/patches/0005` fixe
  270°, dans toutes les fenêtres trouvées par le réglage avec deux cartes.
  Trouvé avec les jeux de diagnostic `sdmmc` et `sdphase` : la même carte
  lit 1 Gio sans erreur de 180° à 315° (56–69 Mo/s). Paquets du noyau
  `7.3.7-5` ; sur les deux cartes, C1 lit alors à 55–68 Mo/s en SDR104
  sans erreur.
- L'image de diagnostic pouvait démarrer le système de fichiers racine d'un
  autre système : elle passait `root=LABEL=rootfs`, et l'image de
  FriendlyElec sur l'eMMC de ZP2 a aussi une partition étiquetée `rootfs`,
  que le noyau a montée dans une variante. U-Boot lit maintenant l'UUID de
  la partition racine de la carte (`part uuid`) et passe `root=PARTUUID=` ;
  `image/test/qemu-diag.sh` démarre ainsi et vérifie que le script le fait.
- L'image normale pouvait faire de même avec deux disques écrits à partir
  d'elle, comme la microSD et l'eMMC de l'installation (README, étape 4) :
  elle passait aussi `root=LABEL=rootfs`. Sa partition racine est
  maintenant désignée par un PARTUUID tiré pour chaque image
  (`image/mk-image.sh`, et `image/mk-diag-image.sh` pour `/etc/fstab`), dans
  `extlinux.conf`, `/etc/default/u-boot` et `/etc/fstab`, et le premier
  démarrage en donne un nouveau à chaque copie
  ([ADR 0005](../adr/0005-the-root-partition-by-partuuid.md)).
  `image/test/qemu-boot.sh` démarre maintenant deux fois : le premier
  démarrage doit changer le PARTUUID et les trois fichiers, le second doit
  trouver la racine par lui. Pas encore testé sur une carte.
- `ping` échouait pour les utilisateurs autres que root (« missing
  cap_net_raw ») : le `ping` de Debian 13 compte sur
  `net.ipv4.ping_group_range`, que règle `linux-sysctl-defaults`, et se
  contente de recommander ce paquet, que mmdebstrap n'installe pas. Il est
  maintenant dans `rootfs/packages.list`.
- Le swap zram demandait zstd, absent du noyau
  (`CONFIG_ZRAM_BACKEND_ZSTD`). Paquets du noyau `7.3.7-4`.
  `systemd-networkd` n'essaie plus de prendre le nom d'hôte du serveur DHCP.
- La Debian de l'image ne dépassait jamais l'initramfs sur une carte
  alimentée par un chargeur : `/dev/console` était le gadget série USB
  (`console=ttyGS0`), dont les écritures bloquent tant qu'un ordinateur n'a
  pas ouvert le port ; init restait donc bloqué à son premier message, sans
  réseau. L'UART0 est maintenant la dernière console
  (`console=ttyGS0,115200 console=ttyS0,1500000n8`) ; les messages du noyau
  vont toujours aux deux. Trouvé avec l'image de diagnostic : seule la
  variante sans le gadget a monté le système de fichiers racine. Les tests
  QEMU vérifient maintenant la ligne de commande de la carte, puisque QEMU
  n'a pas de port USB périphérique pour montrer le blocage.
- Un `OUT_DIR` relatif faisait échouer `rootfs/build.sh` : mmdebstrap lisait
  le chemin du paquet noyau comme un nom de paquet. `OUT_DIR` et `BUILD_DIR`
  sont maintenant rendus absolus.
- Le noyau mourait au démarrage sur la carte, dans le pilote des domaines
  d'alimentation Rockchip : genpd mettait au repos des domaines du RK3528
  sans interrupteur, et l'accès suivant au PMU échouait. Trouvé grâce à la
  capture du log de l'image de diagnostic. `kernel/patches/0002`–`0004` : ces
  domaines ne sont plus mis au repos, un domaine qui doit attendre ne fait
  plus démonter les autres, et une horloge jamais obtenue n'est plus rendue.
  Paquets du noyau `7.3.7-3`. Les deux correctifs proposés en amont
  (images A et B) passent le plantage sur la carte.
- Le device tree réservait une zone ramoops à 0x110000, dans la mémoire
  que U-Boot garde pour BL31 : retirée (paquets du noyau `7.3.7-2`). Elle
  était soupçonnée quand la première image s'arrêtait avant le pilote des
  LEDs, mais le test suivant s'est arrêté de la même façon : la cause était
  le pilote des domaines d'alimentation (plus haut, `7.3.7-3`). Le noyau
  redémarre maintenant 10 s après un plantage.
- CI : `actions/checkout` 4 ne pouvait pas récupérer ce dépôt, dont les
  identifiants d'objets sont en SHA-256 ; les workflows utilisent la
  version 7.
- Tests : `qemu-diag.sh` pouvait signaler absent un log bien présent, et
  `dtbs-check.sh` manquer un avertissement dans une longue sortie : avec
  `pipefail`, un `grep -q` en bout de tube fait échouer le tube quand il
  arrête de lire avant la fin.
- CI : l'installation des paquets réessaie pendant la mise à jour du miroir
  Ubuntu (`scripts/ci-apt-install.sh`), au lieu d'échouer sur ses 404.

[Non publié]: https://github.com/vant0m/nanopi-zero2-debian/compare/v0.1.1...HEAD
[0.1.1]: https://github.com/vant0m/nanopi-zero2-debian/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.0
