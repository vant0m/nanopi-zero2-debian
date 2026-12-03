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

## J1 — U-Boot ✅

- [x] `u-boot/build.sh` : récupère U-Boot `v2026.10` (vérifié contre
  `UBOOT_COMMIT`) et les deux binaires rkbin à `RKBIN_COMMIT` (vérifiés par
  SHA-256), compile `nanopi-zero2-rk3528_defconfig`. Reproductible : deux
  builds donnent le même SHA-256.
- [x] `out/u-boot/u-boot-sd.img.xz` : image de test pour microSD, U-Boot au
  secteur 64.
- [x] `u-boot/test-image.sh` : image de test pour les cartes sans console
  série ; U-Boot fait les vérifications lui-même et écrit `j1-result.txt`
  sur la carte (script vérifié dans le simulateur d'U-Boot).
- [x] Procédure de test : [mise-au-point.md](mise-au-point.md)
- [x] Testé sur une carte : U-Boot démarre depuis la microSD, lance le test,
  voit la microSD, démarre l'USB et obtient une adresse DHCP
  (`j1_dhcp=ok`, `j1_mmc1_sd=found`). Cette carte (ZP1) n'a pas de module
  eMMC : l'eMMC, et lequel de l'eMMC ou de la microSD le BootROM essaie en
  premier, attendent ZP2, qui en a un.

**Terminé quand** la carte affiche la bannière et le prompt d'U-Boot sur la
console série, et voit la microSD, l'eMMC (`mmc list`) et le lien Ethernet.

## J2 — Noyau 7.3.y 🚧

- [x] `kernel/build.sh` : récupère Linux 7.3.7 (vérifié contre
  `LINUX_COMMIT`), applique `kernel/patches/`, configure `defconfig` en
  coupant toutes les autres plateformes de SoC, plus `kernel/zero2.config`,
  vérifie que chaque ligne du fragment a été prise, et produit
  `linux-image-7.3.7-zero2` et `linux-headers-7.3.7-zero2` avec
  `make bindeb-pkg`.
- [x] Le fragment couvre les usages choisis pour les cartes :
  - **Docker :** cgroups v2, namespaces, overlayfs, veth, bridge, seccomp.
  - **Routeur / pare-feu :** nftables (avec iptables-nft), conntrack, NAT,
    VLAN 802.1Q, filtrage sur bridge, WireGuard, PPPoE, contrôle de trafic.
  - **Wi-Fi/Bluetooth :** PCIe, cfg80211/mac80211, `rtw88_8822ce` pour la
    carte RTL8822CE, firmware du paquet Debian `firmware-realtek` ; `btusb`
    et `btrtl` si le port câble le Bluetooth USB de la carte.
  - **Stockage :** eMMC, SD, ext4, btrfs, zram.
  - **Une console sans UART de debug** ([ADR 0004](../adr/0004-a-console-without-a-debug-uart.md)) :
    gadget série USB sur le port USB-C (`ttyGS0`), l'UART0 comme
    `/dev/console`, netconsole, `panic=10`.
- [x] Patch : `0001` PCIe et port M.2 (`Upstream-Status: Pending`).
- [x] Premier test sur la carte : le noyau s'est arrêté avant le pilote des
  LEDs. Une zone ramoops dans la mémoire que garde BL31 a été retirée
  (paquets `7.3.7-2`), mais le deuxième test s'est arrêté de la même façon.
- [x] Image de diagnostic ([mise-au-point.md](mise-au-point.md#limage-de-diagnostic)) :
  quatre variantes, journaux écrits sur la carte. Son script U-Boot a été
  vérifié dans le simulateur d'U-Boot, sa partie Linux dans QEMU.
- [x] Passage du diagnostic sur la carte : le log du noyau, copié depuis la
  RAM après un reset, montre le plantage dans le pilote des domaines
  d'alimentation Rockchip (mise au repos de domaines sans interrupteur). Un
  bogue amont connu sur cette carte, avec un correctif proposé en mars 2026
  et pas encore intégré : patches `0002`–`0004` (paquets `7.3.7-3`).
- [x] Les images corrigées testées sur la carte : les deux correctifs amont
  (images A et B) passent le plantage, la LED rouge bat.
- [x] Deuxième passage du diagnostic : init restait bloqué à son premier
  message, parce que `/dev/console` était le gadget série USB, dont les
  écritures bloquent sans ordinateur sur le port. L'UART0 est maintenant la
  dernière console (ADR 0004).
- [x] Le correctif de la console sur la carte (image de diagnostic A) :
  Debian démarre dans les quatre variantes ; l'Ethernet obtient un bail
  DHCP à 1000 Mb/s ; RTC, LEDs, fréquence CPU et zram fonctionnent
  ([materiel.md](materiel.md#testé-sur-une-carte)).
- [x] Image de diagnostic B (le correctif des domaines d'alimentation de
  Jonas Karlman) : le même démarrage complet que A, donc les deux
  correctifs en amont fonctionnent.
- [x] microSD, la carte ou le noyau ? Image de diagnostic `sdmmc` avec deux
  cartes : SDR50 et High Speed marchent sur les deux ; SDR104 marche sur C2
  (55–58 Mo/s) et échoue sur C1 dès que le réglage trouve que toutes les
  phases marchent et se rabat sur la phase par défaut, 90°
  ([materiel.md](materiel.md#testé-sur-une-carte)).
- [x] microSD en SDR104 pour les cartes comme C1 : l'image de diagnostic
  `sdphase` avec C1 a lu 1 Gio sans erreur avec les phases par défaut 180°,
  225°, 270° et 315° (56–69 Mo/s). Le patch `0005` fixe 270° (paquets
  `7.3.7-5`) ; les étapes pour l'envoyer sont dans [amont.md](amont.md).
- [x] `7.3.7-5` sur ZP1, avec C1 (image de diagnostic `sdmmc`) : SDR104
  55–68 Mo/s, SDR50 47 Mo/s, High Speed 24 Mo/s, sans erreur, chaque réglage
  sur 270°.
- [ ] ZP2, avec un module eMMC et une RTL8822CE dans le port M.2 :
  lequel de l'eMMC ou de la microSD le BootROM essaie en premier,
  l'eMMC (les images de diagnostic en lisent aussi 1 Gio), le PCIe et la
  carte Wi-Fi. Les tests jusqu'ici avaient un port vide (le contrôleur
  démarre et signale « Device not found ») ; `7.3.7-4` configure aussi
  CLKREQ# et WAKE#, comme sur la Radxa E20C.
- [x] `kernel/test/smoke.sh` : contenu des paquets, device tree, démarrage
  jusqu'à l'espace utilisateur dans QEMU sur un Cortex-A53.
- [ ] Testé sur une carte, avec l'image de J3.

**Terminé quand** l'image démarre jusqu'au login Debian sur la carte et que
chaque ligne de [materiel.md](materiel.md) a été testée.

## J3 — Image et installation 🚧

- [x] `rootfs/build.sh` : mmdebstrap, Debian 13 arm64, les paquets de
  `rootfs/packages.list`, les fichiers de `rootfs/overlay/`, notre paquet
  noyau (initramfs et `extlinux.conf` écrits par les hooks de Debian), un
  utilisateur `zero2` dont le mot de passe doit être changé au premier login.
- [x] Réseau : `systemd-networkd` en DHCP sur l'Ethernet, `systemd-resolved`.
- [x] Premier démarrage (`nanopi-firstboot`) : agrandir la partition et le
  système de fichiers racine, créer les clés SSH de la machine.
- [x] `image/mk-image.sh` : image GPT, U-Boot au secteur 64, racine ext4 à
  16 Mio étiquetée `rootfs`, compressée en `.img.xz`.
- [x] `image/test/qemu-boot.sh` : la Debian de l'image démarre dans QEMU, le
  premier démarrage fait son travail, l'invite de connexion apparaît, SSH
  répond.
- [x] `nanopi-report` : une commande qui rassemble les résultats du test sur
  la carte.
- [x] Installation sur eMMC documentée : `dd` depuis le système démarré sur
  la microSD.
- [ ] Testé sur une carte, depuis la microSD et depuis l'eMMC.

**Terminé quand** une image de type release démarre sur microSD et sur eMMC
sans étape manuelle.

## J4 — CI et releases 🚧

- [x] `.github/workflows/build.yml` : à chaque push, sur n'importe quelle
  branche, et à chaque pull request, sur les machines arm64 natives de
  GitHub (gratuites pour les dépôts publics : ni compilation croisée, ni
  émulation). Trois jobs : `u-boot` (U-Boot et l'image de test J1) et
  `kernel` (paquets, test du noyau, avec un ccache conservé entre les
  passages) en parallèle, puis `image` (système de fichiers, image, test de
  démarrage dans QEMU). Chacun garde ses résultats en artefact pendant
  30 jours ; le résumé du passage liste les fichiers et leurs SHA-256.
- [x] `.github/workflows/lint.yml` : ShellCheck, actionlint sur les
  workflows, liens relatifs de la documentation (`scripts/check-links.py`).
- [x] Durcissement : actions épinglées sur un commit et mises à jour par
  Dependabot, permissions en lecture seule sauf là où la release écrit, une
  limite de temps sur chaque job. `actions/checkout` 7, qui gère les
  identifiants SHA-256 de ce dépôt (les versions plus anciennes échouent à
  le récupérer).
- [x] `.github/workflows/release.yml` : sur un tag `v*`, lance le build et
  publie une GitHub Release avec l'image, les paquets du noyau, U-Boot,
  l'image de test J1, la liste des paquets et leurs SHA-256, avec les notes
  de la version tirées de CHANGELOG.md (`scripts/release-notes.sh`).
- [x] Premier passage au vert sur GitHub : U-Boot 1 min, noyau 28 min sans
  cache (quelques minutes avec), image et test de démarrage 3 min.
- [x] Toute la chaîne construite et testée dans le conteneur de
  développement : U-Boot, noyau (le test du noyau passe), système de
  fichiers (198 paquets), image (104 Mo compressée), test de démarrage dans
  QEMU (premier démarrage, login, SSH).
- [ ] Première version publiée (`v0.1.0`), une fois les tests sur la carte
  réussis.

## J5 — Manques et entretien 🚧

- [x] Le patch M.2/PCIe passe `checkpatch.pl --strict` et la vérification
  des bindings du device tree (`kernel/test/dtbs-check.sh`, lancée par la
  CI) ; les étapes pour l'envoyer sont dans [amont.md](amont.md).
- [ ] L'envoyer, une fois testé sur une carte avec la carte Wi-Fi.
- [ ] Domaines d'alimentation (`0002`–`0004`) : un `Tested-by:` sur le fil
  amont, et `0004` seul ([amont.md](amont.md)).
- [ ] La phase d'échantillonnage de la microSD (`0005`) : testée sur ZP1
  avec C1 ; l'envoyer, idéalement après C2 et ZP2.
- Thermique : suivre le travail amont sur le `tsadc` du RK3528, ou garder un
  patch.
- Remettre pstore/ramoops, dans une zone de la RAM que possède Linux
  (ADR 0004).
- Suivre les versions stables 7.3.y, puis passer au noyau suivant une fois
  testé.
- Peut-être : un dépôt apt pour que les cartes reçoivent les mises à jour du
  noyau avec `apt upgrade`.

## Questions ouvertes

- Le BootROM essaie-t-il l'eMMC ou la microSD en premier ? Pas testé : la
  carte du test J1 n'avait pas d'eMMC. Pas lu dans les sources non plus :
  Rockchip ne publie pas l'ordre du RK3528. Sur ses autres SoC le BootROM
  essaie l'eMMC avant la microSD, et des utilisateurs de NanoPi disent avoir
  dû effacer l'eMMC pour démarrer sur une carte : on s'attend donc à l'eMMC
  d'abord ; ZP2 le dira. Une fois notre U-Boot lancé, depuis
  l'une ou l'autre, il cherche d'abord un système sur la microSD
  (`boot_targets=mmc1 mmc0 ...`).
- Le port M.2 câble-t-il l'USB, pour le Bluetooth de la RTL8822CE ?
- Avec la même image sur la microSD et l'eMMC, `root=LABEL=rootfs` peut
  monter l'autre : pour l'instant, retirer la microSD après l'installation
  sur eMMC. Un identifiant de système de fichiers propre à chaque carte
  réglerait ça (J5).

Réponses obtenues : ZP1 a 2 Go de RAM, pas de module eMMC et un port M.2
vide ; ZP2 a un module eMMC et la carte Wi-Fi, une Realtek RTL8822CE ;
aucune n'a de broches montées pour l'UART de debug. Le réseau utilise
`systemd-networkd` (choix par défaut ; `ifupdown` peut être installé à la
place).
