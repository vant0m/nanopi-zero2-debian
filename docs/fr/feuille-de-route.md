# Feuille de route

Version anglaise : [docs/roadmap.md](../roadmap.md).

Chaque jalon se termine par quelque chose de vérifiable sur la carte, ou dans
le dépôt pour J0 et J4.

## J0 — Squelette du dépôt ✅

- [x] README (anglais, miroir français), CHANGELOG, AGENTS.md, CONTEXT.md
- [x] Décisions : [ADR 0001–0003](../adr/README.md)
- [x] Inventaire du matériel : [materiel.md](materiel.md)
- [x] Versions figées : [`versions.env`](../../versions.env)
- [x] Workflow de lint (ShellCheck)
- [x] Dépôt créé sur GitHub, premier push

## J1 — U-Boot 🚧

- [x] `u-boot/build.sh` : récupère U-Boot `v2026.10` (vérifié contre
  `UBOOT_COMMIT`) et les deux binaires rkbin à `RKBIN_COMMIT` (vérifiés par
  SHA-256), compile `nanopi-zero2-rk3528_defconfig`. Reproductible : deux
  builds donnent le même SHA-256.
- [x] `out/u-boot/u-boot-sd.img.xz` : image de test pour microSD, U-Boot au
  secteur 64.
- [x] Procédure de test : [mise-au-point.md](mise-au-point.md)
- [ ] Testé sur une carte

**Terminé quand** la carte affiche la bannière et le prompt d'U-Boot sur la
console série, et voit la microSD, l'eMMC (`mmc list`) et le lien Ethernet.

## J2 — Noyau 7.3.y

- `kernel/build.sh` : récupère Linux `LINUX_VERSION`, applique
  `kernel/patches/`, compile avec `defconfig` plus notre fragment
  `kernel/zero2.config`, produit `linux-image-*` et `linux-headers-*` avec
  `make bindeb-pkg`.
- Le fragment couvre les usages choisis pour les cartes :
  - **Docker :** cgroups v2, namespaces, overlayfs, veth, bridge, seccomp.
  - **Routeur / pare-feu :** nftables, conntrack, NAT, VLAN 802.1Q, filtrage
    sur bridge, WireGuard, contrôle de trafic.
  - **Wi-Fi/Bluetooth :** PCIe, cfg80211/mac80211, le pilote de la carte M.2
    choisie, firmwares des paquets Debian `firmware-*`.
  - **Stockage :** eMMC, SD, ext4, btrfs.
- Premier patch : activer le PCIe et le port M.2 dans
  `rk3528-nanopi-zero2.dts`.

**Terminé quand** une microSD préparée à la main démarre jusqu'au login
Debian et que chaque ligne de [materiel.md](materiel.md) a été testée.

## J3 — Image et installation

- `rootfs/` : recette mmdebstrap pour Debian 13 arm64 (SSH, `u-boot-menu`,
  `systemd-networkd` ou `ifupdown`, firmwares), avec les paquets noyau de J2.
- `image/mk-image.sh` : image GPT, U-Boot au secteur 64, racine ext4 à
  16 Mio, compressée en `.img.xz`.
- Premier démarrage : agrandir la partition racine, générer les clés SSH de
  la machine, créer l'utilisateur.
- Installation sur eMMC : depuis U-Boot avec `ums 0 mmc 0`, ou depuis le
  système démarré sur microSD ; le mode Maskrom avec `rkdeveloptool` est
  documenté pour le dépannage.

**Terminé quand** une image de type release démarre sur microSD et sur eMMC
sans étape manuelle.

## J4 — CI et releases

- Environnement de build Docker (`docker/`).
- Workflows : noyau, U-Boot, image, un par vérification avec son badge dans
  le README, comme dans Shy Safari.
- Sur un tag `v*` : GitHub Release avec l'image, les paquets noyau et les
  notes de CHANGELOG.md.

## J5 — Manques et entretien

- Proposer le patch M.2/PCIe en amont.
- Thermique : suivre le travail amont sur le `tsadc` du RK3528, ou garder un
  patch.
- Suivre les versions stables 7.3.y, puis passer au noyau suivant une fois
  testé.
- Peut-être : un dépôt apt pour que les cartes reçoivent les mises à jour du
  noyau avec `apt upgrade`.

## Questions ouvertes

- Quelle carte Wi-Fi/Bluetooth M.2 sera utilisée ? Elle décide du pilote et
  du firmware.
- Où sont les broches de l'UART de debug ? (À lire sur la carte ou sur le
  wiki FriendlyElec.)
- Combien de RAM ont les cartes, et ont-elles un module eMMC ?
- `systemd-networkd` ou `ifupdown` pour le réseau, vu l'usage routeur ?
