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

## Remarques

- Le build d'U-Boot signale un binaire `tee-os` manquant : OP-TEE n'est pas
  utilisé, U-Boot fonctionne sans.
- À partir de J2, sans console série, Linux aura une console sur le port
  USB-C (gadget série USB) et par le réseau ; voir la
  [feuille de route](feuille-de-route.md).
