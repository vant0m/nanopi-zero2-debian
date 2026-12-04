# Mise au point sur la carte

Version anglaise : [docs/bring-up.md](../bring-up.md).

Comment tester chaque jalon sur une NanoPi Zero2, et quoi renvoyer. Les
cartes de ce projet n'ont **pas de connecteur pour l'UART de debug** : chaque
test fonctionne donc sans console série. La méthode avec console série est
gardée pour les cartes qui en ont une.

## J1 — U-Boot, sans console série

Une image de test lance les vérifications toute seule et laisse les
résultats sur la carte.

### 1. Compiler ou récupérer l'image de test

```sh
./u-boot/build.sh && ./u-boot/test-image.sh   # → out/u-boot/j1-test-sd.img.xz
```

L'image contient U-Boot et une petite partition FAT, `J1TEST`, avec
`boot.scr` (le script : [u-boot/test/j1-boot.cmd](../../u-boot/test/j1-boot.cmd)).
U-Boot trouve le script, vérifie l'eMMC, la microSD, l'USB et l'Ethernet,
écrit `j1-result.txt` dans cette partition, puis présente la microSD comme
une clé USB à l'ordinateur relié par le câble USB-C.

### 2. L'écrire sur une microSD

Cela efface la carte.

```sh
xzcat out/u-boot/j1-test-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

Sous macOS, utiliser `/dev/rdiskN` et `bs=4m` ; sous Windows, balenaEtcher
ou Raspberry Pi Imager prennent le `.img.xz` tel quel.

### 3. Démarrer

- Câble Ethernet sur un réseau avec DHCP ; une clé USB dans le port Type-A
  si tu en as une.
- Alimenter la carte **depuis un ordinateur**, avec un câble USB-C de
  données : c'est par ce câble que la microSD apparaîtra à la fin.

| LEDs                       | Signification                                        |
| -------------------------- | ---------------------------------------------------- |
| verte allumée, rouge éteinte | le script de test tourne (jusqu'à une minute)      |
| verte et rouge allumées    | terminé, `j1-result.txt` écrit                       |
| rouge qui clignote 20 s    | le script a tourné mais n'a pas pu écrire le fichier |

À la fin, l'ordinateur voit un lecteur nommé `J1TEST` avec `j1-result.txt`.
Sinon (chargeur au lieu d'un ordinateur, par exemple), éteindre la carte et
lire la microSD dans l'ordinateur.

**Avec le module eMMC en place**, deux choses peuvent arriver, et les deux
sont utiles à savoir :

- les LEDs ci-dessus, et `j1_mmc0_emmc=found` dans le fichier : la carte
  essaie la microSD avant l'eMMC ;
- le système de FriendlyElec démarre comme d'habitude : la carte essaie
  l'eMMC en premier. Retirer alors le module eMMC et redémarrer.

Pas de LED verte et pas de lecteur au bout de deux minutes : U-Boot n'a pas
démarré. Dans ce cas, décrire ce qu'ont fait les LEDs.

### 4. Renvoyer

Le contenu de `j1-result.txt`, et si l'eMMC était en place ou non. Un essai
réussi ressemble à ceci :

```text
j1_dhcp=ok
j1_from=mmc 1:1
j1_mmc0_emmc=found        (missing si le module eMMC est retiré)
j1_mmc1_sd=found
j1_script=ran
j1_usb_start=ok
j1_usb_storage=found      (none sans clé USB)
ipaddr=192.168.x.y
...
```

**J1 est terminé quand** le script tourne, avec `j1_mmc1_sd=found` et
`j1_dhcp=ok`. L'eMMC est aussi vérifiée si la carte démarre sur la microSD
avec le module en place.

## J1 — U-Boot, avec console série

Pour les cartes qui ont un UART de debug.

- **Adaptateur :** 3,3 V, capable de **1 500 000 bauds** (CP2102N,
  FT232R/FT232H, CH343). Réglages : 1500000 8N1, sans contrôle de flux. GND
  sur GND, TX de l'adaptateur sur le RX de l'UART0, RX de l'adaptateur sur le
  TX de l'UART0 ; ne pas brancher le VCC.
- **Terminal :** `tio -b 1500000 /dev/ttyUSB0` (ou `picocom` ; PuTTY sous
  Windows), ouvert avant d'alimenter la carte.
- **Image :** `out/u-boot/u-boot-sd.img.xz` (U-Boot seul), écrite comme
  l'image de test ci-dessus.

Bannière attendue, puis le prompt après l'appui sur une touche :

```text
U-Boot SPL 2026.10-g5508406582f6 (Oct 05 2026 - 21:35:33 +0000)
...
U-Boot 2026.10-g5508406582f6 (Oct 05 2026 - 21:35:33 +0000)
Model: FriendlyElec NanoPi Zero2
...
Hit any key to stop autoboot:  2
```

Commandes à lancer, puis renvoyer le log complet :

```text
version
meminfo
mmc list
mmc dev 1
mmc info
mmc dev 0
mmc info
usb start
usb tree
net list
dhcp
led list
button list
```

`mmc dev 1` est la microSD, `mmc dev 0` l'eMMC.

## J2 et J3 — l'image Debian

Le noyau (J2) se teste sur la carte avec l'image (J3) : un noyau seul n'a
rien à faire tourner.

### 1. Écrire l'image sur une microSD

```sh
xzcat nanopi-zero2-debian13-linux7.3.7-AAAAMMJJ.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

### 2. Démarrer

Câble Ethernet sur le réseau ; alimentation par l'USB-C, depuis un ordinateur
pour avoir la console, ou depuis un chargeur. Sans UART de debug, la carte
montre où elle en est de trois façons :

| Quoi                                        | Signification                                                    |
| ------------------------------------------- | ---------------------------------------------------------------- |
| LED rouge qui bat deux fois, pause, etc.    | Linux tourne (heartbeat)                                         |
| Un nouveau port série sur l'ordinateur      | `/dev/ttyACM0` (Linux), `/dev/tty.usbmodem*` (macOS), un port COM (Windows) : messages du noyau et invite de connexion, à n'importe quelle vitesse |
| `nanopi-zero2` dans la liste DHCP de la box | le réseau est monté ; SSH fonctionne                             |

Le premier démarrage prend une minute de plus : il agrandit la partition à
toute la carte et crée les clés SSH de la machine.

```sh
tio /dev/ttyACM0                  # la console par l'USB-C
ssh zero2@<adresse de la carte>   # ou par le réseau
```

Identifiant `zero2`, mot de passe `zero2` : il faut le changer tout de
suite.

### 3. Renvoyer

```sh
sudo nanopi-report > report.txt
```

`nanopi-report` rassemble ce que [materiel.md](materiel.md) demande de
tester (stockage, Ethernet, USB, PCIe et Wi-Fi, RTC, LEDs, boutons,
fréquence CPU, console USB, pstore, erreurs du noyau). Renvoyer
`report.txt`, et dire si la LED rouge bat et si la console USB-C est
apparue.

Le rapport cherche aussi les réseaux Wi-Fi quand la carte en a une (leur
nombre et leurs fréquences, pas leurs noms).

### 4. Ce que le rapport ne peut pas tester

Il faut une main sur la carte, ou quelque chose à l'autre bout. L'image est
livrée sans les listes de paquets d'apt : `sudo apt update` avant
d'installer quoi que ce soit.

**Un périphérique USB sur le port Type-A** (testé sur ZP2) : brancher une
clé USB, puis `lsusb; lsblk` : elle apparaît comme `sda`.

**Le watchdog** (testé sur ZP2) : `sudo wdctl` donne son délai, 44 s.
Ensuite, garder `/dev/watchdog0` ouvert sans le nourrir ; la carte
redémarre quand le délai est écoulé :

```sh
sudo sh -c 'exec 3>/dev/watchdog0; sleep 120'
```

**Une connexion Wi-Fi**, au partage de connexion d'un téléphone par
exemple. L'image a `wpa_supplicant` mais pas de fichier réseau pour le
Wi-Fi : en créer un pour le DHCP, écrire le nom et le mot de passe du
réseau, puis lancer `wpa_supplicant` sur l'interface (`wlp1s0` pour la
carte du port M.2 ; le nom est dans le rapport, sous `iw dev`). `country=`
est le pays où se trouve la carte : certains canaux 5 GHz en ont besoin.

```sh
printf '[Match]\nName=wl*\n\n[Network]\nDHCP=yes\n' | sudo tee /etc/systemd/network/25-wireless.network
{ echo 'country=FR'; wpa_passphrase '<nom du réseau>' '<mot de passe>'; } | sudo tee /etc/wpa_supplicant/wpa_supplicant-wlp1s0.conf >/dev/null
sudo chmod 600 /etc/wpa_supplicant/wpa_supplicant-wlp1s0.conf
sudo systemctl restart systemd-networkd
sudo systemctl start wpa_supplicant@wlp1s0
```

Après une dizaine de secondes, `sudo iw dev wlp1s0 link` montre la
connexion (SSID, fréquence, débit ; `iw` est dans `/usr/sbin`),
`ip -br address show wlp1s0` une adresse, et `ping -c 3 -I wlp1s0
debian.org` répond (testé sur ZP2 avec le partage de connexion d'un
téléphone ; les images d'avant l'ajout de `linux-sysctl-defaults` demandent
`sudo ping`). Renvoyer ces trois sorties, sans
le SSID si tu préfères. `sudo systemctl stop wpa_supplicant@wlp1s0`
l'arrête ; `sudo systemctl enable wpa_supplicant@wlp1s0` la garde à chaque
démarrage.

**L'USB-C en mode périphérique** (testé sur ZP2) : alimenter la carte par un ordinateur, par
le câble USB-C, sans autre alimentation. Sur la carte (en SSH),
`cat /sys/class/udc/*/state` dit `configured` une fois que l'ordinateur a
pris la carte comme périphérique USB. Sur l'ordinateur, la carte est un
port série : `lsusb` liste un `Gadget Serial` (`0525:a4a7`) et `dmesg` un
`ttyACM0` sous Linux, `/dev/tty.usbmodem*` sous macOS, un port COM dans le
Gestionnaire de périphériques sous Windows. L'ouvrir à 115200 bauds
(`tio /dev/ttyACM0`, ou `screen /dev/ttyACM0 115200`, ou PuTTY), appuyer
sur Entrée : une invite de connexion devrait répondre
([ADR 0004](../adr/0004-a-console-without-a-debug-uart.md)). Renvoyer le
`state`, ce que l'ordinateur a vu, et si l'invite est venue.

**Les boutons** : les deux boutons, MASK (`KEY_SETUP`) et
RECOVERY (`KEY_VENDOR`), sont lus par l'ADC, chacun comme un périphérique
d'entrée à part. Avec `evtest` (`sudo apt update && sudo apt install -y
evtest`) : `sudo evtest`, choisir le premier périphérique `adc-keys`,
appuyer sur MASK ; puis de nouveau avec le second et RECOVERY. Chaque
appui doit afficher une ligne `value 1` et une ligne `value 0`. Sans
`evtest`, `sudo timeout 20 cat /dev/input/event0 | od -An -tx1 | head`
affiche des octets pendant qu'on appuie (puis `event1`). Testé sur ZP2
(2026-12-04).

**Le nom de la partition racine** (à partir de l'image qui la désigne par
son PARTUUID, [ADR 0005](../adr/0005-the-root-partition-by-partuuid.md)) :
`cat /proc/cmdline` montre `root=PARTUUID=…`, et après le premier démarrage
c'est celui de la partition racine (`lsblk -o NAME,PARTUUID,MOUNTPOINTS`),
aussi dans `/etc/fstab`. Installée sur l'eMMC (README, étape 4) et allumée
avec la carte laissée en place, la carte démarre le système de la microSD,
sur la racine de la microSD (`findmnt /` dit `/dev/mmcblk1p1`) ; sans la
microSD, celui de l'eMMC, qui reçoit son propre PARTUUID à son premier
démarrage. Testé sur ZP2 avec l'image de la v0.1.0 (2026-12-04).

### Si rien ne se passe

Ni heartbeat, ni port série, ni réseau au bout de trois minutes :

1. Tester U-Boot seul avec l'image de test J1, plus haut.
2. Si U-Boot fonctionne, le noyau s'est arrêté tôt : noter ce que font les
   LEDs (une carte qui redémarre toutes les quelques secondes signale un
   plantage du noyau, l'image démarrant avec `panic=10`) et si l'ordinateur
   a vu apparaître un périphérique USB.

## L'image de diagnostic

Quand l'image ne démarre pas et qu'il n'y a pas de console série, l'image
de diagnostic trouve jusqu'où elle va :

```sh
sudo ./image/mk-diag-image.sh   # → out/image/nanopi-zero2-diag-linux7.3.7-*.img.xz
./image/test/qemu-diag.sh       # sa partie Linux, vérifiée dans QEMU
```

Elle contient le système de fichiers normal, plus une partition FAT `DIAG`
avec un script U-Boot ([image/diag/diag-boot.cmd](../../image/diag/diag-boot.cmd)).
Chaque mise sous tension démarre la variante suivante sur quatre, prises
dans le jeu choisi avec `DIAG_SET`
([image/diag/variants-*.cmd](../../image/diag/)). Le jeu par défaut,
`boot`, sert pour un noyau qui n'arrive pas jusqu'à l'espace utilisateur :

| Variante | Device tree             | Arguments du noyau en plus                                   |
| -------- | ----------------------- | ------------------------------------------------------------ |
| 1        | le nôtre (patch PCIe)   | —                                                            |
| 2        | officiel, sans patch    | `nokaslr`                                                    |
| 3        | officiel, sans patch    | `nokaslr nosmp`                                              |
| 4        | officiel, sans patch    | `nokaslr nosmp mitigations=off mem=1G`, sans gadget USB, sans fréquence CPU variable, horloges et domaines inutilisés gardés allumés |

Pour chacune, U-Boot écrit `vN.started` : ce qu'il a chargé, s'il a lancé
le noyau, ses `fdtfile` et `boot_targets`, qui distinguent notre U-Boot d'un
autre, `diag_bootsource`, le disque d'où le BootROM a chargé le premier
étage (`/soc/mmc@ffbf0000` l'eMMC, `/soc/mmc@ffc30000` la microSD, `none`
si le premier étage d'un autre chargeur a lancé notre U-Boot), et
`diag_root`, la partition racine de la carte, passée au noyau en
`root=PARTUUID=`. Linux écrit `vN-initramfs.txt` (son log, dès que l'initramfs
tourne) et `vN-system.txt` (log, journal, `nanopi-report`), puis redémarre.
Avant d'écrire `vN-system.txt`, le système lit 1 Gio de la carte, puis de
l'eMMC si la carte en a une, et compte les réajustements, les
réinitialisations de la carte et les lectures en échec que chaque lecture
provoque.

Le jeu `sdmmc` (`sudo DIAG_SET=sdmmc ./image/mk-diag-image.sh`, image
`nanopi-zero2-diag-sdmmc-linux*.img.xz`) compare les modes du bus de la
microSD, en retirant ou en ajoutant des propriétés `sd-uhs-*` de notre
device tree dans U-Boot :

| Variante | Mode de la microSD                                  |
| -------- | --------------------------------------------------- |
| 1        | SDR104, 150 MHz, 1,8 V, réglé (celui de l'image)    |
| 2        | SDR50, 100 MHz, 1,8 V, réglé                        |
| 3        | High Speed, 50 MHz, 3,3 V, sans réglage             |
| 4        | SDR104 à nouveau : l'écart entre deux démarrages    |

Le jeu `sdphase` garde le SDR104 et change `rockchip,default-sample-phase`,
la phase d'échantillonnage que le noyau prend quand son réglage trouve que
toutes les phases marchent : 180°, 225°, 270° et 315° (`rk3528.dtsi` a
90°). Il sert pour une carte dont le réglage passe à toutes les phases,
comme la carte C1 ([materiel.md](materiel.md#testé-sur-une-carte)). Avec C1,
les quatre lisent 1 Gio sans erreur là où 90° échouait : le patch `0005`
fixe 270°, et le jeu `sdmmc` construit avec `7.3.7-5` l'a confirmé
(55–68 Mo/s, sans erreur).

Le noyau garde son log en RAM dès ses premiers messages, même sans console.
Après un blocage, un **reset** (le bouton RESET, pas l'alimentation) laisse
en général le contenu de la RAM en place, et le démarrage suivant copie le
log de la tentative précédente dans `vN-logbuf.bin` avant de charger quoi que
ce soit. `strings vN-logbuf.bin` affiche les messages.

1. L'écrire sur une microSD (une copie neuve : une carte qui contient déjà
   des fichiers `v*.started` va directement à la fin). Ethernet branché ;
   alimentation par un ordinateur ou une batterie.
2. Allumer. Si la carte reste une minute verte allumée et rouge éteinte
   (U-Boot a lancé le noyau, qui n'est pas allé plus loin), appuyer sur
   **RESET**. Une LED rouge qui bat signifie que Linux tourne : le laisser
   redémarrer tout seul.
3. Quand la rouge est allumée et la verte éteinte, les quatre variantes sont
   faites : éteindre, lire la partition `DIAG` de la carte sur un ordinateur
   (ou, avec le câble USB-C sur un ordinateur, elle apparaît comme un
   lecteur), et renvoyer tous les fichiers `v*.started`, `v*.txt` et `v*.bin`.

### Une carte avec un système sur son eMMC

ZP2 est arrivée avec le système de FriendlyElec sur son eMMC. Notre U-Boot a
quand même démarré depuis la carte et lancé le diagnostic ; le problème est
venu après. Le système de fichiers racine de ce système porte l'étiquette
`rootfs`, comme le nôtre, et tant que l'image passait `root=LABEL=rootfs`,
le noyau montait le premier qu'il trouvait : dans une variante sur trois,
celui de l'eMMC. Le système de FriendlyElec a alors démarré sur notre noyau
et n'a écrit aucun log. Les signes :

- la carte reste allumée et ne redémarre pas ; la partition `DIAG` de la
  microSD a `vN.started` et `vN-initramfs.txt` pour cette variante, mais
  pas `vN-system.txt` ;
- la carte répond en SSH sous le nom `FriendlyElec` (utilisateur `root`,
  mot de passe `fa`), avec une racine en lecture seule : pour y lire la
  microSD, la monter sous `/run`
  (`mkdir /run/diag && mount /dev/mmcblk1p1 /run/diag`), pas `/mnt`.

Les images construites depuis passent la partition de la carte elle-même,
`root=PARTUUID=`, et ne montent plus celle de l'eMMC. Un autre chargeur
d'amorçage sur l'eMMC pourrait encore démarrer avant le nôtre : la partition
`DIAG` ne reçoit alors pas de `v1.started`, ou `v1.started` montre un
`fdtfile` autre que `rockchip/rk3528-nanopi-zero2.dtb`, un `boot_targets`
autre que `mmc1 mmc0 nvme scsi usb pxe dhcp spi`, ou `diag_bootsource=none`.
Le début du démarrage de Linux est alors plus lent aussi (`Freeing initrd
memory` vers 2,2 s au lieu de 0,6 s) : seul notre SPL relève la fréquence
du CPU, et il n'a pas tourné.

Pour tester avec un eMMC vide, retirer le module (les tests sautent alors
l'eMMC), ou, si ce qu'il contient peut partir, effacer son début depuis le
système qui y tourne, par SSH. **C'est irréversible :** le système de l'eMMC
ne démarre plus.

```sh
ls /dev/mmcblk*boot0     # l'eMMC est le seul disque avec des partitions de démarrage : /dev/mmcblkNboot0
disk=/dev/mmcblkN        # ce nom sans « boot0 »
lsblk "$disk"            # vérifier : la taille de l'eMMC
sudo dd if=/dev/zero of="$disk" bs=1M count=32 conv=fsync
sudo poweroff
```

Les partitions de démarrage distinguent l'eMMC de la microSD quel que soit
le système lancé et quels que soient les noms (le noyau du fabricant
numérote les disques autrement).

Les 32 premiers Mio contiennent le chargeur d'amorçage (à partir du secteur
64) et la table des partitions ; sans eux, le BootROM ne trouve rien à
lancer sur l'eMMC et passe à la microSD. L'eMMC de ZP2 a été effacé ainsi le
2026-12-03. Une fois notre système lancé sur la carte, l'image peut aller
sur l'eMMC ([README, Utiliser](README.md#utiliser)).

**Le BootROM essaie l'eMMC en premier** (`diag_bootsource` dans
`v1.started` nomme le disque dont le premier étage a tourné ; ZP2, avec
notre chargeur sur les deux disques :
[materiel.md](materiel.md#chargeur-damorçage)). Avec un chargeur sur
l'eMMC, l'U-Boot de la carte ne tourne pas : le nôtre, depuis l'eMMC,
démarre quand même d'abord le système de la carte, donc l'image de
diagnostic tourne depuis une carte sur une telle carte mère (vu sur ZP2),
mais un U-Boot en test sur une carte ne tourne pas tant que les 32 premiers
Mio de l'eMMC ne sont pas effacés.

## Remarques

- Le build d'U-Boot signale un binaire `tee-os` manquant : OP-TEE n'est pas
  utilisé, U-Boot fonctionne sans.
- Comment marche la console sans UART :
  [ADR 0004](../adr/0004-a-console-without-a-debug-uart.md) (en anglais).
