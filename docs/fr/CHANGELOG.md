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

[Non publié]: https://github.com/vant0m/nanopi-zero2-debian/commits/main
