# Mise au point sur la carte

Version anglaise : [docs/bring-up.md](../bring-up.md).

Comment tester chaque jalon sur une NanoPi Zero2, et quoi renvoyer. Chaque
test demande la console série : sans elle, une carte qui ne démarre pas
n'affiche rien.

## Console série

- **Adaptateur :** 3,3 V, capable de **1 500 000 bauds** (CP2102N,
  FT232R/FT232H, CH343). Réglages : 1500000 8N1, sans contrôle de flux.
- **Câblage :** GND sur GND, TX de l'adaptateur sur le RX de l'UART0 de la
  carte, RX de l'adaptateur sur le TX de l'UART0. Ne pas brancher le VCC de
  l'adaptateur : la carte est alimentée par son port USB-C.
- **Où :** _à compléter_ — l'emplacement de l'UART de debug sur la carte
  n'est pas encore connu du projet (voir [materiel.md](materiel.md)).
- **Terminal :**

  ```sh
  tio -b 1500000 /dev/ttyUSB0          # Linux ; macOS : /dev/tty.usbserial-*
  picocom -b 1500000 /dev/ttyUSB0      # autre possibilité
  ```

  Sous Windows : PuTTY, type de connexion Serial, vitesse 1500000.

Ouvrir le terminal **avant** d'alimenter la carte, pour capturer les
premières lignes.

## J1 — U-Boot

### 1. Compiler ou récupérer l'image de test

```sh
./u-boot/build.sh          # → out/u-boot/u-boot-sd.img.xz et SHA256SUMS
```

Le build affiche un avertissement sur un binaire `tee-os` manquant : OP-TEE
n'est pas utilisé, U-Boot fonctionne sans.

### 2. L'écrire sur une microSD

Cela efface la carte. L'image fait 16 Mio : U-Boot au secteur 64, rien
d'autre.

```sh
xzcat out/u-boot/u-boot-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

Sous macOS, utiliser `/dev/rdiskN` et `bs=4m` ; sous Windows, balenaEtcher
ou Raspberry Pi Imager prennent le `.img.xz` tel quel.

> [!NOTE]
> Si un module eMMC contenant un système est en place, la carte peut démarrer
> dessus au lieu de la microSD. Pour ce test, retirer le module eMMC, ou
> vérifier la bannière : ce build affiche `U-Boot SPL 2026.10-g5508406582f6`.

### 3. Démarrer

MicroSD en place, terminal ouvert, puis alimentation. Attendu, dans cet
ordre :

```text
U-Boot SPL 2026.10-g5508406582f6 (Oct 05 2026 - 21:35:33 +0000)
...
U-Boot 2026.10-g5508406582f6 (Oct 05 2026 - 21:35:33 +0000)
...
Model: FriendlyElec NanoPi Zero2
DRAM:  ...
...
Hit any key to stop autoboot:  2
```

Appuyer sur une touche pour obtenir le prompt `=>`. Sans appui, U-Boot
cherche un système, n'en trouve aucun sur cette carte, et s'arrête de toute
façon au prompt.

### 4. Lancer ces commandes

Avec une clé USB dans le port Type-A et le câble Ethernet sur un réseau avec
DHCP :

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

`mmc dev 1` est la microSD, `mmc dev 0` l'eMMC (échoue si aucun module eMMC
n'est en place).

### 5. Renvoyer

Le **log complet**, de la mise sous tension à la dernière commande, ainsi que
la quantité de RAM de la carte et la présence ou non d'un module eMMC.

**J1 est terminé quand** la bannière et le prompt apparaissent, que
`mmc list` montre les cartes présentes, et que `dhcp` obtient une adresse.
