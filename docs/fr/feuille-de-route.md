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
  eMMC. Sur ZP2, notre U-Boot a démarré depuis la microSD avec le chargeur
  de FriendlyElec sur l'eMMC, et Linux lit l'eMMC ; le `mmc list` d'U-Boot
  n'y a pas été vérifié. Le BootROM essaie l'eMMC en premier : avec un
  chargeur dessus, celui de la carte ne tourne pas, mais notre U-Boot de
  l'eMMC démarre quand même d'abord le système de la carte.

**Terminé quand** la carte affiche la bannière et le prompt d'U-Boot sur la
console série, et voit la microSD, l'eMMC (`mmc list`) et le lien Ethernet.

## J2 — Noyau 7.3.y ✅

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
    et `btrtl` pour un adaptateur Bluetooth USB (le port M.2 n'a pas d'USB,
    le Bluetooth de la carte elle-même ne peut donc pas marcher).
  - **Stockage :** eMMC, SD, ext4, btrfs, zram.
  - **Une console sans UART de debug** ([ADR 0004](../adr/0004-a-console-without-a-debug-uart.md)) :
    gadget série USB sur le port USB-C (`ttyGS0`), l'UART0 comme
    `/dev/console`, netconsole, `panic=10`.
- [x] Patch : `0001` PCIe et port M.2 (~~`Upstream-Status: Pending`~~
  `Submitted` le 2026-12-05, voir J5).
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
  `7.3.7-5`).
- [x] `7.3.7-5` sur ZP1, avec C1 (image de diagnostic `sdmmc`) : SDR104
  55–68 Mo/s, SDR50 47 Mo/s, High Speed 24 Mo/s, sans erreur, chaque réglage
  sur 270°.
- [x] `7.3.7-5` sur ZP1, avec C2 : son réglage trouve une fenêtre et choisit
  sa propre phase (242–245° en SDR104, 110° en SDR50), `0005` ne change donc
  rien pour elle : SDR104 58–60 Mo/s, SDR50 42 Mo/s, High Speed 21 Mo/s,
  sans erreur.
- [x] ZP2 (un module eMMC, une RTL8822CE dans le port M.2), image de
  diagnostic `sdmmc` avec C1 : l'eMMC lit à 171 Mo/s en HS200 ; le lien
  PCIe monte, la carte est vue et `rtw88_8822ce` charge son firmware ; la
  microSD comme sur ZP1. Une variante a monté le système de fichiers racine
  de FriendlyElec depuis l'eMMC, étiqueté `rootfs` comme le nôtre : l'image
  de diagnostic passe maintenant `root=PARTUUID=`
  ([materiel.md](materiel.md#testé-sur-une-carte)).
- [x] ZP2 à nouveau, son eMMC effacé : les quatre variantes vont jusqu'à
  Debian ; microSD SDR104 68 Mo/s, SDR50 46 Mo/s, High Speed 15 Mo/s,
  l'eMMC 170–172 Mo/s, sans erreur ; le pilote Wi-Fi se charge dans les
  quatre.
- [x] ZP2, image normale : un scan Wi-Fi trouve 17 réseaux (2,4 et
  5 GHz) ; la Gen 1 du lien PCIe est la limite de la carte (`LnkCap`
  2,5 GT/s).
- [x] ZP2 : le disque que le BootROM essaie en premier : l'eMMC
  (`diag_bootsource` est le contrôleur de l'eMMC dans les quatre
  démarrages, avec notre chargeur sur les deux disques,
  [materiel.md](materiel.md#chargeur-damorçage)).
- [x] `kernel/test/smoke.sh` : contenu des paquets, device tree, démarrage
  jusqu'à l'espace utilisateur dans QEMU sur un Cortex-A53.
- [x] Testé sur une carte avec l'image de J3 : ZP2 la démarre depuis la
  microSD et depuis l'eMMC.
- [x] ZP2, image normale sur l'eMMC : une clé USB sur le port Type-A est
  vue (`sda`) ; le watchdog redémarre la carte 44 s après qu'on a cessé de
  le nourrir ; connecté au partage de connexion d'un téléphone, le Wi-Fi
  obtient une adresse DHCP ; alimentée par un ordinateur en USB-C, la carte
  est un port série qui donne une invite de connexion.
- [x] Les boutons, sur ZP2 : MASK envoie `KEY_SETUP`, RECOVERY
  `KEY_VENDOR` (`evtest`). Chaque ligne de [materiel.md](materiel.md) que
  les cartes permettent de tester l'a été ; l'UART0 ne peut pas l'être :
  les cartes n'ont pas de connecteur pour lui.

**Terminé quand** l'image démarre jusqu'au login Debian sur la carte et que
chaque ligne de [materiel.md](materiel.md) que les cartes permettent de
tester a été testée.

## J3 — Image et installation ✅

- [x] `rootfs/build.sh` : mmdebstrap, Debian 13 arm64, les paquets de
  `rootfs/packages.list`, les fichiers de `rootfs/overlay/`, notre paquet
  noyau (initramfs et `extlinux.conf` écrits par les hooks de Debian), un
  utilisateur `zero2` dont le mot de passe doit être changé au premier login.
- [x] Réseau : `systemd-networkd` en DHCP sur l'Ethernet, `systemd-resolved`.
- [x] Premier démarrage (`nanopi-firstboot`) : agrandir la partition et le
  système de fichiers racine, lui donner son propre PARTUUID (J5), créer les
  clés SSH de la machine.
- [x] `image/mk-image.sh` : image GPT, U-Boot au secteur 64, racine ext4 à
  16 Mio étiquetée `rootfs` et désignée par son PARTUUID (J5), compressée en
  `.img.xz`.
- [x] `image/test/qemu-boot.sh` : la Debian de l'image démarre dans QEMU, le
  premier démarrage fait son travail, l'invite de connexion apparaît, SSH
  répond.
- [x] `nanopi-report` : une commande qui rassemble les résultats du test sur
  la carte.
- [x] Installation sur eMMC documentée : `dd` depuis le système démarré sur
  la microSD.
- [x] Testé sur une carte depuis la microSD (ZP2, carte C1) : U-Boot la
  démarre par `extlinux.conf`, le premier démarrage fait son travail,
  connexion SSH.
- [x] Testé sur une carte depuis l'eMMC (ZP2), installée comme dans
  [README, Utiliser](README.md#utiliser) : écrite avec `dd` depuis le
  système de la microSD, elle démarre seule.

**Terminé quand** une image de type release démarre sur microSD et sur eMMC
sans étape manuelle.

## J4 — CI et releases ✅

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
- [x] Première version publiée, [`v0.1.0`](https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.0) :
  l'image, les paquets du noyau et U-Boot, construits et publiés par
  `release.yml`.

## J5 — Manques et entretien 🚧

- [x] Le patch M.2/PCIe passe `checkpatch.pl --strict` et la vérification
  des bindings du device tree (`kernel/test/dtbs-check.sh`, lancée par la
  CI).
- [x] L'envoyer, avec `0005`, en une série de deux sur la branche
  `for-next` de Heiko Stuebner : [envoyée le 2026-12-05](https://lore.kernel.org/linux-rockchip/20261205-zero2-dts-v1-0-eb08c4eb5ab3@protonmail.ch/),
  appliquée le 2026-12-07 (ci-dessous). Avant cela : testé sur ZP2 (le lien monte, le pilote de
  la carte se charge, un scan trouve 17 réseaux). Lu dans `for-next` le
  2026-12-05 : aucune des deux modifications n'y est. Depuis
  [`fdb087806e`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=fdb087806e) (7.4-rc1), ce que la Zero2 partage avec
  d'autres cartes NanoPi est dans `rk3528-nanopi.dtsi` ; les deux nœuds
  restent dans `rk3528-nanopi-zero2.dts`, le connecteur et la phase étant
  propres à la Zero2. Rebasée là, la série passe `checkpatch.pl --strict`
  et la vérification des bindings. Le noyau a abandonné la balise
  `Assisted-by:` dans la 7.4-rc1 ([`1e035297ff`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=1e035297ff)) : la
  série dit dans sa lettre de présentation comment les patches ont été
  faits.
- [x] Domaines d'alimentation (`0002`, `0003`) : un `Tested-by:` sur le
  [fil amont](https://lore.kernel.org/linux-rockchip/?q=s%3A%22skip+QoS+operations+for+idle-only+domains%22). Lu dans la
  branche `next` d'Ulf Hansson le 2026-12-05 : aucun des correctifs
  proposés sur ce fil n'y est (`rockchip_pd_power()` envoie toujours la
  demande d'inactivité aux domaines sans interrupteur d'alimentation, chaque
  domaine reçoit toujours `GENPD_FLAG_NO_STAY_ON`, et un domaine qui attend
  fait toujours échouer tout le probe), et le fil n'a plus de message
  depuis le 2026-04-28. Le 2026-11-22, Alexis Lothoré a signalé une
  [SError on usb2phy defer](https://lore.kernel.org/linux-rockchip/?q=s%3A%22SError+on+usb2phy+defer%22) sur la même liste. Lu le
  2026-12-05 : le même crash, sur une NanoPi Zero2 en 7.3.5. Le probe du
  PHY USB 2.0 attend, genpd met alors `PD_VO` au repos, un domaine sans
  interrupteur d'alimentation, et l'accès suivant échoue ; le nôtre
  échouait quand genpd mettait au repos les domaines inutilisés au
  démarrage. Son contournement garde `PD_VO` toujours allumé ; `0002` ne
  met au repos aucun domaine sans interrupteur, comme le propose le fil de
  mars. Pas de réponse après deux semaines. Relu le 2026-12-08, dans
  l'arbre de Linus Torvalds (7.4-rc6) et dans linux-next
  (`next-20261208`) : toujours aucun des deux correctifs. Le même jour,
  [nous avons répondu](https://lore.kernel.org/linux-pm/G8-TLDaldDaTO-Pj_cGftoKbL9bUhh-e__rNgwAlmWy84F9ns8v3MogyunVsnY5_wiv1O-9SuMzX8dUjJbZM6fuvhrNhClKBcxgygxM0w9o=@protonmail.ch/)
  au dernier message de Daniel Bozeman, avec Alexis Lothoré en copie :
  depuis la 7.2-rc1, le device tree amont de la Zero2 active l'hôte
  USB 2.0, dont le PHY est alimenté par GPIO4
  ([`ff660109f412`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=ff660109f412)),
  le cas que vise la série de mars, et la 7.3.7 avec ce device tree
  plante au démarrage ; les deux correctifs font démarrer nos cartes
  (chacun avec `0003`) ; avec l'un comme avec l'autre, `PD_GPU` n'est
  jamais enregistré et le pilote du GPU échoue ; et un `Tested-by:` pour
  les deux patchs de Daniel, tels que portés sur la 7.3.7. Envoyé depuis
  Proton, qui ne sait pas renseigner `In-Reply-To` : lore le classe dans
  les « loose matches on Subject » du fil. La copie pour linux-rockchip
  attend le modérateur de la liste (« suspicious header ») ; linux-pm
  l'a déjà.
- [ ] Domaines d'alimentation : suivre le fil, porter le correctif qui
  sera fusionné à la place de `0002` et `0003`, puis le retirer quand
  notre noyau l'aura.
- [x] ~~`0004` seul~~ : le même avertissement de `clk_put()` a été corrigé
  en amont par Yao Zi dans [`c671660ea0af`](https://git.kernel.org/pub/scm/linux/kernel/git/ulfh/linux-pm.git/commit/?id=c671660ea0af)
  (« pmdomain: rockchip: Only put clocks that have been successfully
  obtained », dans les correctifs d'Ulf Hansson pour la 7.4-rc2, marqué pour
  les branches stables). Notre `0004` est désormais ce commit (`Backport`,
  paquets `7.3.7-6`) : le nôtre n'est pas envoyé. Compilé ; pas encore
  testé sur une carte. Alexis Lothoré a eu le même avertissement sur une
  NanoPi Zero2 et envoyé un correctif le 2026-11-22 ; Ulf Hansson a
  [répondu](https://lore.kernel.org/linux-rockchip/CAPx+jO8+WAK+W8BVOSJVHoLEvQUUr0-d7gEEK+yNwhJH5skYUw@mail.gmail.com/) que `c671660ea0af` le couvre.
- [x] La phase d'échantillonnage de la microSD (`0005`) : testée sur ZP1
  et ZP2 avec C1, qui s'en sert, et sur ZP1 avec C2, qui règle sa propre
  phase ; envoyée avec `0001` (ci-dessus), avec une balise `Fixes:` qui
  nomme [`b944112abef4`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=b944112abef4), le commit qui a ajouté la Zero2
  avec le SDR104.
- [x] La relecture de la série : Heiko Stuebner a appliqué la v1 telle
  quelle le 2026-12-07, dans `v7.5-armsoc/dts64`, donc pour Linux 7.5 :
  [`dcd7267d63f2`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=dcd7267d63f2) et [`263af02de48b`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=263af02de48b). Nos `0001` et `0005` sont désormais ces commits
  (`Backport`, paquets `7.3.7-8`). La relecture par IA de Sashiko avait
  relevé un point sur chaque patch de la v1, aucun n'étant un bug vu sur
  les cartes :
  - `0001` : `pciem1_pins` configure PERST# pour la fonction du
    contrôleur, alors que le pilote la pilote en GPIO ; ça marche parce
    que demander le GPIO repasse la broche en GPIO, et la Radxa E20C fait
    pareil. ~~Configurée en GPIO dans `7.3.7-7`~~ : retiré dans
    `7.3.7-8`, pour garder ce qu'il y a en amont. Pas envoyé en patch de
    suite.
  - `0005` : la phase par défaut sert aussi dans les modes sans réglage
    automatique, jusqu'au High Speed ; testé là à 90° et à 270°.

  ~~La v2 attend une semaine après la v1~~ : pas besoin de v2.
- [ ] Retirer `0001` et `0005` quand notre noyau les aura (Linux 7.5, ou
  une branche stable qui prend `0005` pour sa balise `Fixes:`).
- [x] La partition racine par son PARTUUID plutôt que par son étiquette
  ([ADR 0005](../adr/0005-the-root-partition-by-partuuid.md)) :
  chaque image en tire un, chaque copie un autre à son premier démarrage ;
  la microSD et l'eMMC ne prennent donc jamais la racine l'une de l'autre.
  Testé dans QEMU (`image/test/qemu-boot.sh` démarre deux fois).
- [x] La même chose sur une carte : ZP2 avec l'image de la v0.1.0, sur la
  carte puis sur l'eMMC, démarrée avec la carte laissée en place et sans
  elle. Chaque copie reçoit son propre PARTUUID à son premier démarrage et
  démarre sur sa propre racine ([materiel.md](materiel.md#testé-sur-une-carte)).
- [x] L'image construite par la CI ne gardait pas les propriétaires
  (v0.1.0 : le dossier personnel de l'utilisateur appartenait à root).
  L'overlay entre maintenant avec root pour propriétaire, et
  `rootfs/build.sh` et `image/test/qemu-boot.sh` vérifient les
  propriétaires.
- [x] [`v0.1.1`](https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.1) publiée, avec cette correction.
- Thermique : suivre le travail amont sur le `tsadc` du RK3528, ou garder un
  patch.
- Remettre pstore/ramoops, dans une zone de la RAM que possède Linux
  (ADR 0004).
- Suivre les versions stables 7.3.y, puis passer au noyau suivant une fois
  testé.
- Peut-être : un dépôt apt pour que les cartes reçoivent les mises à jour du
  noyau avec `apt upgrade`.

## Questions ouvertes

Aucune pour l'instant.

Réponses obtenues : le BootROM essaie l'eMMC avant la microSD (vu sur
ZP2, avec notre chargeur sur les deux disques :
[materiel.md](materiel.md#chargeur-damorçage)) ; notre U-Boot, depuis l'un
ou l'autre, démarre d'abord un système sur la microSD. Le port M.2 n'a pas
d'USB, le Bluetooth d'une carte M.2 ne peut donc pas marcher : les deux
ports USB 2.0 du SoC vont aux connecteurs Type-A et USB-C. `root=LABEL=rootfs` pouvait monter la racine
d'un autre disque, comme un démarrage de diagnostic l'a fait sur ZP2 avec
le système de FriendlyElec sur l'eMMC : les deux images désignent
maintenant la partition racine par son PARTUUID, propre à chaque copie une
fois démarrée ([ADR 0005](../adr/0005-the-root-partition-by-partuuid.md)).
L'image est livrée sans les listes de paquets d'apt (`apt update`
d'abord), d'où le `evtest` introuvable. `ping` échouait sans root parce
qu'il manquait à l'image `linux-sysctl-defaults`, que le `ping` de
Debian 13 se contente de recommander : ajouté. ZP1 et ZP2 ont 2 Go de RAM ; ZP1 n'a pas de module
eMMC et un port M.2 vide ; ZP2 a un module eMMC de 64 Go et la carte Wi-Fi,
une Realtek RTL8822CE ; aucune n'a de broches montées pour l'UART de
debug. Le réseau utilise `systemd-networkd` (choix par défaut ; `ifupdown`
peut être installé à la place).
