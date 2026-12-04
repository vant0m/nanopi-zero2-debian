<a name="readme-top"></a>

<div align="center">

<img src="../images/logo.svg" alt="Logo de NanoPi Zero2 Debian" width="120">

# NanoPi Zero2 Debian

_Debian 13 sur un noyau Linux 7.3 officiel pour la NanoPi Zero2 de FriendlyElec (RK3528A)._

[Installer](#installer) • [Utiliser](#utiliser) • [Fonctionnement](#fonctionnement) • [Matériel](materiel.md) • [Feuille de route](feuille-de-route.md) • [Versions](CHANGELOG.md) • [English](../../README.md)

[![Build][badge-build]][ci-build]
[![Lint][badge-lint]][ci-lint]
[![Linux][badge-linux]][linux-stable]
[![U-Boot][badge-uboot]][uboot]
[![Debian][badge-debian]][debian]

[![Version][badge-version]](CHANGELOG.md)
[![Licence][badge-license]](../../LICENSE)
[![Dernier commit][badge-commit]][commits]

</div>

> [!WARNING]
> **En chantier.** Sur la carte, U-Boot fonctionne (J1), et l'image de
> diagnostic démarre notre noyau et Debian jusqu'au réseau. La microSD lit à
> pleine vitesse avec la phase d'échantillonnage corrigée dans `7.3.7-5`.
> Sur une deuxième carte, l'eMMC lit à 171 Mo/s et l'image normale démarre
> depuis la microSD et depuis l'eMMC ; une clé USB, le watchdog, une
> connexion Wi-Fi, la console par l'USB-C et les boutons fonctionnent
> ([mise au point](mise-au-point.md), [feuille de route](feuille-de-route.md)).
> **L'image de la v0.1.0 a tous ses fichiers à root**, dossier personnel de
> l'utilisateur compris : prendre la 0.1.1 ou une version plus récente
> ([CHANGELOG](CHANGELOG.md)).

<details>
<summary><kbd>Sommaire</kbd></summary>

- [✨ Ce que fait le projet](#presentation)
- [📖 Contexte](#contexte)
- [🧰 Technologies](#technologies)
- [🚀 Installer](#installer)
  - [Prérequis](#prerequis)
  - [Flasher une image](#flasher)
  - [Compiler depuis les sources](#compiler)
  - [Versions figées](#versions-figees)
- [🎮 Utiliser](#utiliser)
- [⚙️ Fonctionnement](#fonctionnement)
- [🔌 Matériel pris en charge](#materiel)
- [🗺️ Feuille de route](#feuille-de-route)
- [🗓️ Historique des versions](#versions)
- [🙏 Remerciements et licence](#remerciements)

</details>

## <a name="presentation"></a>✨ Ce que fait le projet

Il construit une image Debian 13 « trixie » démarrable pour la NanoPi Zero2,
une carte sans écran de 45 × 45 mm. L'image utilise un noyau Linux 7.3.y et un
U-Boot officiels, au lieu du noyau constructeur 6.1 de FriendlyElec. Le noyau
est livré en paquets Debian ordinaires : la carte s'entretient comme
n'importe quelle machine Debian.

**Principes**

- **Rien que l'officiel.** Linux vient de kernel.org, U-Boot du projet amont.
  Chaque patch que nous gardons est petit, expliqué et destiné à être proposé
  en amont ([ADR 0001](../adr/0001-mainline-kernel-over-vendor-bsp.md)).
- **Debian de bout en bout.** Le noyau est un `.deb`, le menu de démarrage
  est géré par les outils de Debian, le système de fichiers est une Debian
  standard ([ADR 0002](../adr/0002-kernel-from-kernel-org-as-debian-packages.md)).
- **Reproductible.** Chaque version est figée dans
  [`versions.env`](../../versions.env), chaque téléchargement est vérifié, et
  le build tourne pareil dans Docker et dans la CI.
- **Honnête sur le matériel.** Ce qui marche, ce qui ne marche pas et ce qui
  n'est pas testé est écrit dans [materiel.md](materiel.md).

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="contexte"></a>📖 Contexte

- **Le problème :** FriendlyElec prend en charge les cartes RK3528 avec un
  noyau constructeur « BSP » (6.1, branche `nanopi6-v6.1.y`) et un U-Boot
  constructeur 2017.09, assemblés par [sd-fuse_rk3528][sd-fuse]. Ça
  fonctionne, mais ça reste en 6.1 et au rythme de FriendlyElec.
- **L'approche :** la NanoPi Zero2 est prise en charge en amont depuis 2025
  (device tree `rk3528-nanopi-zero2.dts` dans Linux, `nanopi-zero2-rk3528`
  dans U-Boot). Ce dépôt transforme cette prise en charge en un système
  Debian complet et maintenable, et comble les derniers manques avec de
  petits patches.
- **Les usages visés :** serveur sans écran et hôte Docker, routeur et
  pare-feu, Wi-Fi par le port M.2 Key-E, installation sur eMMC.

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="technologies"></a>🧰 Technologies

| Technologie       | Version                | Rôle                                            | Liens                                                                            |
| ----------------- | ---------------------- | ----------------------------------------------- | -------------------------------------------------------------------------------- |
| Linux (stable)    | 7.3.y                  | Noyau, empaqueté avec `make bindeb-pkg`         | [kernel.org](https://www.kernel.org) · [GitHub](https://github.com/gregkh/linux) |
| U-Boot            | v2026.10               | Chargeur d'amorçage (`nanopi-zero2-rk3528_defconfig`) | [docs](https://docs.u-boot.org) · [GitHub](https://github.com/u-boot/u-boot) |
| Rockchip rkbin    | BL31 v1.21 · DDR v1.14 | Initialisation de la RAM et Arm Trusted Firmware (binaires seulement) | [GitHub](https://github.com/rockchip-linux/rkbin)   |
| Debian            | 13 « trixie »          | Système de fichiers racine, arm64               | [debian.org](https://www.debian.org)                                             |

<details>
<summary>🔹 <b>Tous les outils et services</b></summary>

| Technologie          | Version        | Rôle                                                  | Liens                                                         |
| -------------------- | -------------- | ----------------------------------------------------- | ------------------------------------------------------------- |
| GCC (croisé aarch64) | Debian 13      | Compilation croisée du noyau et d'U-Boot sur x86_64   | [gcc.gnu.org](https://gcc.gnu.org)                            |
| mmdebstrap           | Debian 13      | Construction du système de fichiers racine            | [salsa](https://gitlab.mister-muffin.de/josch/mmdebstrap)     |
| u-boot-menu          | Debian 13      | Réécrit `extlinux.conf` à chaque installation de noyau | [tracker](https://tracker.debian.org/pkg/u-boot-menu)        |
| Docker               | récente        | Environnement de build reproductible                  | [docs.docker.com](https://docs.docker.com)                    |
| rkdeveloptool        | récente        | Dépannage en mode Maskrom par l'USB-C                 | [GitHub](https://github.com/rockchip-linux/rkdeveloptool)     |
| ShellCheck           | récente        | Vérification des scripts de build                     | [shellcheck.net](https://www.shellcheck.net)                  |
| GitHub Actions       | —              | Lint, build et tests sur arm64, releases              | [workflows](../../.github/workflows/)                         |

</details>

**Compatibilité**

- NanoPi Zero2, versions 1 Go et 2 Go.
- Démarre sur microSD ; s'installe sur le module eMMC.
- Sans écran : la carte n'a pas de sortie vidéo, on y accède en SSH ou par
  la console série.

> [!IMPORTANT]
> Les cartes de ce projet n'ont **pas de connecteur pour l'UART de debug** :
> chaque test est conçu pour fonctionner sans console série
> ([mise au point](mise-au-point.md)). Les cartes qui en ont un peuvent
> l'utiliser à 1 500 000 bauds, 3,3 V.

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="installer"></a>🚀 Installer

### <a name="prerequis"></a>Prérequis

**Matériel**

| Élément                     | Remarques                                                                                         |
| --------------------------- | ------------------------------------------------------------------------------------------------- |
| NanoPi Zero2                | Module eMMC en option, pour installer dessus                                                      |
| Carte microSD               | 8 Go ou plus, A1/A2                                                                               |
| Alimentation USB-C          | 5 V / 2 A                                                                                         |
| Câble USB-C de données      | Pour les tests (résultats lus par l'USB), l'installation sur eMMC, le dépannage Maskrom           |
| Adaptateur USB-série, 3,3 V _(option)_ | Seulement pour les cartes avec UART de debug ; doit tenir **1 500 000 bauds** : CP2102N, FT232R/FT232H ou CH343 |
| Carte M.2 2230 Key-E _(option)_ | Wi-Fi en PCIe 2.1 (le port n'a pas d'USB, donc pas de Bluetooth)                              |

**Machine de build** : Linux x86_64 (Debian 13 ou Ubuntu 24.04) ou Docker,
environ 30 Go de disque libre et 8 Go de RAM.

| Outil                    | Paquets Debian / Ubuntu                                                                                           | Lien                                              |
| ------------------------ | ----------------------------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| Git                      | `git`                                                                                                             | [git-scm.com](https://git-scm.com)                |
| Build du noyau           | `build-essential gcc-aarch64-linux-gnu libc6-dev-arm64-cross bc bison flex libssl-dev libelf-dev dwarves cpio kmod rsync dpkg-dev debhelper` | [docs du noyau](https://docs.kernel.org/kbuild/) |
| Build d'U-Boot           | `python3-pyelftools swig device-tree-compiler libgnutls28-dev uuid-dev`                                           | [docs U-Boot](https://docs.u-boot.org/en/latest/build/) |
| Système de fichiers      | `mmdebstrap qemu-user-static binfmt-support debian-archive-keyring`                                               | [mmdebstrap](https://manpages.debian.org/mmdebstrap) |
| Image                    | `fdisk e2fsprogs xz-utils`                                                                                        | —                                                 |
| Tests _(option)_         | `qemu-system-arm dosfstools mtools`                                                                               | [QEMU](https://www.qemu.org/docs/master/system/arm/virt.html) |
| Docker _(option)_        | `docker.io` ou Docker Engine                                                                                      | [docs.docker.com](https://docs.docker.com)        |

### <a name="flasher"></a>Flasher une image

Télécharger l'image et `SHA256SUMS` depuis la page
[Releases](https://github.com/vant0m/nanopi-zero2-debian/releases), ou la
construire avec `image/mk-image.sh` ([plus bas](#compiler)).
La vérifier, puis l'écrire, ici sur une microSD vue comme `/dev/sdX` :

```sh
sha256sum -c --ignore-missing SHA256SUMS
xzcat nanopi-zero2-debian13-linux7.3.7-AAAAMMJJ.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

### <a name="compiler"></a>Compiler depuis les sources

En root (les propriétaires des fichiers du système sont conservés), environ
45 minutes sur quatre cœurs, surtout pour le noyau :

```sh
git clone https://github.com/vant0m/nanopi-zero2-debian.git
cd nanopi-zero2-debian
./u-boot/build.sh           # → out/u-boot/   u-boot-rockchip.bin
./kernel/build.sh           # → out/kernel/   .deb linux-image et linux-headers
./rootfs/build.sh           # → out/rootfs/   rootfs.tar (Debian 13 + le noyau)
./image/mk-image.sh         # → out/image/    nanopi-zero2-debian13-linux7.3.7-*.img.xz
```

Sur une machine x86_64, les programmes arm64 du système passent par
qemu-user : l'enregistrer une fois avec
`cat /usr/lib/binfmt.d/qemu-aarch64.conf > /proc/sys/fs/binfmt_misc/register`
(ou `systemctl restart systemd-binfmt` là où systemd tourne).

<details>
<summary>🔹 <b>Tests sans carte, et options</b></summary>

```sh
./kernel/test/smoke.sh      # paquets, device tree, le noyau démarre dans QEMU
./kernel/test/dtbs-check.sh # le device tree face aux bindings DT
./image/test/qemu-boot.sh   # la Debian de l'image démarre dans QEMU : premier démarrage, login, SSH
./u-boot/test-image.sh      # → out/u-boot/j1-test-sd.img.xz, test d'U-Boot sur la carte
./image/mk-diag-image.sh    # → out/image/nanopi-zero2-diag-*.img.xz, image de diagnostic pour la carte
./image/test/qemu-diag.sh   # l'image de diagnostic écrit ses logs, puis redémarre
```

Les variantes de l'image de diagnostic vont par jeux, choisis avec
`DIAG_SET` (`boot`, `sdmmc` ou `sdphase`) :
[mise au point](mise-au-point.md#limage-de-diagnostic).

| Variable                  | Effet                                                              |
| ------------------------- | ------------------------------------------------------------------ |
| `ROOTFS_USER`             | Utilisateur créé dans l'image (par défaut `zero2`, mot de passe = nom, à changer au premier login) |
| `ROOTFS_AUTHORIZED_KEYS`  | Fichier de clés SSH publiques pour cet utilisateur                 |
| `JOBS`                    | Nombre de tâches de compilation en parallèle (par défaut : tous les cœurs) |
| `BUILD_DIR`, `OUT_DIR`    | Où vont les arbres de build et les résultats (par défaut `build/`, `out/`) |

</details>

Pour tester sur une carte : [mise-au-point.md](mise-au-point.md).

### <a name="versions-figees"></a>Versions figées

<details>
<summary>🔹 <b>Voir <code>versions.env</code></b></summary>

| Variable        | Valeur                             | Effet                                         |
| --------------- | ---------------------------------- | --------------------------------------------- |
| `LINUX_VERSION` | `7.3.7`                            | Version du noyau, branche stable 7.3.y        |
| `LINUX_COMMIT`  | `c75c928b…`                        | Commit sur lequel le tag `v7.3.7` doit pointer |
| `LINUX_PKG_REVISION` | `5`                           | Révision Debian de nos paquets noyau (`7.3.7-5`) |
| `UBOOT_VERSION` | `v2026.10`                         | Tag d'U-Boot                                  |
| `UBOOT_COMMIT`  | `55084065…`                        | Commit sur lequel le tag doit pointer         |
| `RKBIN_COMMIT`  | `3e288fe8…`                        | Commit de rkbin d'où viennent les deux binaires |
| `RKBIN_BL31`    | `rk3528_bl31_v1.21.elf`            | Arm Trusted Firmware (BL31)                   |
| `RKBIN_DDR`     | `rk3528_ddr_1056MHz_v1.14.bin`     | Initialisation de la RAM (TPL)                |
| `DEBIAN_SUITE`  | `trixie`                           | Version de Debian du système de fichiers      |

Chaque binaire rkbin a aussi son SHA-256 (`RKBIN_BL31_SHA256`,
`RKBIN_DDR_SHA256`) ; une différence arrête le build.

</details>

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="utiliser"></a>🎮 Utiliser

_La carte démarre cette image depuis la microSD et depuis l'eMMC ; les
détails peuvent changer pendant la mise au point._

1. Flasher l'image sur une microSD, brancher l'Ethernet et l'alimentation.
   Le premier démarrage prend une minute de plus : il agrandit la partition
   à toute la carte et crée les clés SSH. La LED rouge bat tant que Linux
   tourne.
2. Se connecter en SSH (`ssh zero2@<adresse>`), ou sur la console par le
   câble USB-C (`/dev/ttyACM0` sur un ordinateur Linux). Utilisateur
   `zero2`, mot de passe `zero2`, à changer au premier login.
3. Mettre à jour comme n'importe quelle Debian. L'image est livrée sans les
   listes de paquets d'apt : `sudo apt update` avant le premier
   `apt install`. Réseau : `systemd-networkd`, DHCP sur l'Ethernet
   (`/etc/systemd/network/`).
4. Pour passer sur l'eMMC, depuis le système démarré sur la microSD.
   Copier l'image sur la carte, depuis l'ordinateur :

   ```sh
   scp nanopi-zero2-debian13-*.img.xz zero2@<adresse>:
   ```

   Sur la carte, vérifier que `/dev/mmcblk0` est l'eMMC (le seul disque avec
   des partitions de démarrage, `mmcblk0boot0` ; la microSD est `mmcblk1`,
   qui porte `/`), puis y écrire l'image et éteindre. **Tout ce qui est sur
   l'eMMC est perdu.**

   ```sh
   lsblk -o NAME,SIZE,LABEL,MOUNTPOINTS
   xzcat nanopi-zero2-debian13-*.img.xz | sudo dd of=/dev/mmcblk0 bs=4M conv=fsync status=progress
   sudo poweroff
   ```

   Débrancher l'alimentation, retirer la microSD (U-Boot cherche d'abord un
   système sur la carte : tant qu'elle est là, c'est le sien qui démarre), et
   rallumer. Le premier démarrage sur l'eMMC est de nouveau un premier
   démarrage : une minute de plus, de nouvelles clés SSH d'hôte (sur
   l'ordinateur, `ssh-keygen -R <adresse>` retire l'ancienne), et le mot de
   passe `zero2` à changer de nouveau. Il donne aussi à la partition racine
   de l'eMMC son propre PARTUUID, le nom qu'utilise `root=` : les systèmes de
   la carte et de l'eMMC ne prennent jamais la racine l'un de l'autre
   ([ADR 0005](../adr/0005-the-root-partition-by-partuuid.md)).

5. Rapport matériel, pour signaler un problème ou pour la mise au point :
   `sudo nanopi-report`.

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="fonctionnement"></a>⚙️ Fonctionnement

```mermaid
flowchart LR
  subgraph host["Machine de build (x86_64, compilation croisée)"]
    kernel["kernel.org 7.3.y<br/>+ fragment de config + patches"] -->|make bindeb-pkg| debs[("linux-image<br/>linux-headers .deb")]
    uboot["U-Boot v2026.10<br/>+ init RAM et BL31 rkbin"] --> ubin["u-boot-rockchip.bin"]
    rootfs["mmdebstrap<br/>Debian 13 arm64"] --> img["Image<br/>.img.xz"]
    debs --> img
    ubin --> img
  end
  img -->|"dd, ou stockage USB"| rom
  subgraph board["NanoPi Zero2"]
    rom["BootROM"] --> spl["Init RAM + U-Boot SPL"] --> uboot2["BL31 + U-Boot"] --> ext["extlinux.conf"] --> linux["Linux 7.3.y + DTB"] --> deb["Debian 13"]
  end
```

<details>
<summary>🔹 <b>Organisation de l'image</b></summary>

| Position            | Contenu                                                                          |
| ------------------- | -------------------------------------------------------------------------------- |
| secteur 64 (32 Kio) | `u-boot-rockchip.bin` (9,4 Mo) : init RAM et U-Boot SPL, puis BL31 + U-Boot (FIT) à partir du secteur 16384 (8 Mio) |
| 16 Mio              | Partition GPT 1, ext4, étiquette `rootfs` : Debian, avec `/boot/extlinux/extlinux.conf`, dont le `root=` la désigne par son PARTUUID ; agrandie à toute la carte, et dotée de son propre PARTUUID, au premier démarrage |

</details>

- **Démarrage :** U-Boot lit `extlinux.conf`, que `u-boot-menu` réécrit à
  chaque installation ou suppression d'un paquet noyau.
- **Plus :** [matériel](materiel.md) ·
  [tester sur la carte](mise-au-point.md) ·
  [envoyer les patches en amont](amont.md) ·
  [décisions (ADR, en anglais)](../adr/README.md) ·
  [vocabulaire (en anglais)](../../CONTEXT.md)

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="materiel"></a>🔌 Matériel pris en charge

Avec le device tree officiel de Linux 7.3 et nos patches. « Testé » veut
dire sur une carte ; le reste est lu dans les sources. Détails et sources :
[materiel.md](materiel.md).

| Fonction                                                     | Linux 7.3 (officiel) | Constructeur 6.1 (BSP) |
| ------------------------------------------------------------ | :------------------: | :--------------------: |
| Ethernet Gigabit (RTL8211F), USB 2.0 Type-A, RTC, LEDs, fréquence CPU variable, watchdog | ✅ testé | ✅ |
| microSD                                                      | ✅ testé ; 🩹 phase d'échantillonnage SDR104 (`7.3.7-5`) | ✅ |
| eMMC                                                         | ✅ testé (lecture, démarrage) | ✅      |
| Boutons                                                      | ✅ testé             | ✅                     |
| USB-C en mode périphérique (console série)                   | ✅ testé             | ✅                     |
| M.2 Key-E (PCIe 2.1, Wi-Fi)                                  | 🩹 patch DTS ; testé : la RTL8822CE se connecte | ✅ |
| Sonde de température et bridage thermique                    | ❌                   | ✅                     |
| Crypto et générateur aléatoire matériels                     | ❌                   | ✅                     |

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="feuille-de-route"></a>🗺️ Feuille de route

| Jalon | Objectif                                                                   | État          |
| ----- | -------------------------------------------------------------------------- | ------------- |
| J0    | Squelette du dépôt, décisions, inventaire du matériel                      | ✅ terminé    |
| J1    | U-Boot démarre sur microSD ; vérifications sur la carte                    | ✅ testé sur la carte |
| J2    | Noyau 7.3.y en `.deb`, démarrage jusqu'au login Debian, matériel de base   | ✅ testé sur deux cartes |
| J3    | Image flashable, installation sur eMMC, premier démarrage                  | ✅ démarre depuis la microSD et depuis l'eMMC sur la carte |
| J4    | Builds en CI et GitHub Releases                                            | ✅ v0.1.1 publiée |
| J5    | Patches en amont, thermique, suivi de 7.3.y et des noyaux suivants         | 🚧 patches testés sur les cartes, à envoyer |

Détails, critères de fin et questions ouvertes :
[feuille-de-route.md](feuille-de-route.md).

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="versions"></a>🗓️ Historique des versions

Les versions suivent le [versionnage sémantique](https://semver.org/lang/fr/) ;
chaque changement est dans [CHANGELOG.md](CHANGELOG.md)
([Keep a Changelog](https://keepachangelog.com/fr/)).

| Version | Date | Résumé |
| ------- | ---- | ------ |
| [0.1.1](https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.1) | 2026-12-04 | Corrige l'image de la v0.1.0, dont tous les fichiers appartenaient à root, dossier personnel de l'utilisateur compris ; le PARTUUID propre à chaque copie, les boutons et l'ordre de démarrage testés sur les cartes. |
| [0.1.0](https://github.com/vant0m/nanopi-zero2-debian/releases/tag/v0.1.0) | 2026-12-03 | Première version : Debian 13 avec Linux 7.3.7 pour la NanoPi Zero2, qui démarre depuis la microSD et l'eMMC, testée sur deux cartes. |

<div align="right">

[![][back-to-top]](#readme-top)

</div>

## <a name="remerciements"></a>🙏 Remerciements et licence

- **FriendlyElec** pour la carte, et pour le noyau constructeur
  ([kernel-rockchip][kernel-rockchip]) et [sd-fuse_rk3528][sd-fuse], utilisés
  ici comme références.
- **Les développeurs de Linux et d'U-Boot**, dont Jonas Karlman, qui ont
  ajouté le device tree et la prise en charge de la NanoPi Zero2.
- **Rockchip** pour les binaires d'initialisation de la RAM et BL31
  ([rkbin](https://github.com/rockchip-linux/rkbin)), redistribués sous la
  licence de Rockchip.
- **Licence :** GPL-2.0 — voir [LICENSE](../../LICENSE) et
  [NOTICE](../../NOTICE).

**Contribuer** — avant de committer : `shellcheck` sur chaque script. Les
commits suivent les [Conventional Commits](https://www.conventionalcommits.org/fr/) ;
notes du projet dans [AGENTS.md](../../AGENTS.md).

<div align="right">

[![][back-to-top]](#readme-top)

</div>

[badge-build]: https://img.shields.io/github/actions/workflow/status/vant0m/nanopi-zero2-debian/build.yml?branch=main&label=build&style=flat-square
[badge-lint]: https://img.shields.io/github/actions/workflow/status/vant0m/nanopi-zero2-debian/lint.yml?branch=main&label=lint&style=flat-square
[badge-linux]: https://img.shields.io/badge/Linux-7.3.7-FCC624?style=flat-square&logo=linux&logoColor=black
[badge-uboot]: https://img.shields.io/badge/U--Boot-v2026.10-0A7BBB?style=flat-square
[badge-debian]: https://img.shields.io/badge/Debian-13_trixie-A81D33?style=flat-square&logo=debian&logoColor=white
[badge-version]: https://img.shields.io/github/v/tag/vant0m/nanopi-zero2-debian?label=version&sort=semver&style=flat-square
[badge-license]: https://img.shields.io/github/license/vant0m/nanopi-zero2-debian?label=licence&style=flat-square
[badge-commit]: https://img.shields.io/github/last-commit/vant0m/nanopi-zero2-debian?label=dernier%20commit&style=flat-square
[ci-build]: https://github.com/vant0m/nanopi-zero2-debian/actions/workflows/build.yml
[ci-lint]: https://github.com/vant0m/nanopi-zero2-debian/actions/workflows/lint.yml
[linux-stable]: https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/log/?h=linux-7.3.y
[uboot]: https://github.com/u-boot/u-boot/tree/v2026.10
[debian]: https://www.debian.org/releases/trixie/
[sd-fuse]: https://github.com/friendlyarm/sd-fuse_rk3528
[kernel-rockchip]: https://github.com/friendlyarm/kernel-rockchip/tree/nanopi6-v6.1.y
[commits]: https://github.com/vant0m/nanopi-zero2-debian/commits
[back-to-top]: https://img.shields.io/badge/-RETOUR_EN_HAUT-151515?style=flat-square
