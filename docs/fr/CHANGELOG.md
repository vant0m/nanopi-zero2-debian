# Journal des modifications

Les changements notables du projet sont consignés ici. Le format suit
[Keep a Changelog](https://keepachangelog.com/fr/1.1.0/), et le projet suit le
[versionnage sémantique](https://semver.org/lang/fr/). Version anglaise :
[CHANGELOG.md](../../CHANGELOG.md).

## [Non publié]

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
- Inventaire du matériel : les cartes du projet (2 Go, eMMC 64 Go, carte
  Wi-Fi RTL8822CE, pas de connecteur UART de debug) ; le pilote amont et le
  firmware de la RTL8822CE.

### Modifié

- L'adaptateur série devient optionnel : les cartes n'ont pas de connecteur
  UART de debug.

[Non publié]: https://github.com/vant0m/nanopi-zero2-debian/commits/main
