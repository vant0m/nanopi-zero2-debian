# Matériel pris en charge

Version anglaise : [docs/hardware.md](../hardware.md).

Ce que possède la NanoPi Zero2, et ce que chaque noyau prend en charge. La
colonne « officiel » vient de la lecture des sources de Linux 7.3
(`rk3528.dtsi`, `rk3528-nanopi-zero2.dts`). La colonne « constructeur » vient
des fichiers `rk3528-nanopi-rev01.dts` et `rk3528-nanopi-common.dtsi` de
FriendlyElec (branche `nanopi6-v6.1.y`, 6.1.141). Ce qui a été essayé sur une
carte est sous [Testé sur une carte](#testé-sur-une-carte) ; une ligne
ci-dessous devient ✅ / ❌ « testé » quand un rapport le confirme.

## La carte

| Élément          | Détail                                                                                  |
| ---------------- | --------------------------------------------------------------------------------------- |
| SoC              | Rockchip RK3528A, 4 × Cortex-A53 jusqu'à 2,0 GHz, GPU Mali-450                          |
| RAM              | 1 Go ou 2 Go LPDDR4/LPDDR4X                                                             |
| Stockage         | microSD (UHS-I), support pour module eMMC                                               |
| Ethernet         | 1 × Gigabit, PHY RTL8211F sur le GMAC1 du SoC                                           |
| USB              | 1 × USB 2.0 Type-A hôte ; 1 × USB-C (alimentation, et USB 2.0 périphérique pour le flash) |
| M.2              | 1 × Key-E 2230, PCIe 2.1 x1, pour cartes Wi-Fi/Bluetooth                                |
| Extension        | FPC 30 broches : GPIO, PWM, UART, SPI, I2C, I2S, SPDIF, alimentation                    |
| Divers           | RTC HYM8563, deux boutons sur l'ADC (MASK et RECOVERY), LEDs rouge et verte             |
| Vidéo            | Aucune (sans écran)                                                                     |
| Console de debug | UART0, 1 500 000 bauds 8N1, 3,3 V                                                       |
| Dimensions       | 45 × 45 mm                                                                              |

Sources : [CNX Software][cnx], les device trees ci-dessus.

**Les cartes de ce projet :** 2 Go de RAM, un module eMMC de 64 Go, une
carte Wi-Fi Realtek RTL8822CE dans le port M.2 (vue en PCIe comme
`01:00.0 Network controller: Realtek RTL8822CE`), et pas de connecteur pour
l'UART de debug. La carte des tests jusqu'ici n'a ni le module eMMC ni de
carte dans le port M.2.

## Prise en charge par noyau

| Fonction                         | Linux 7.3 (officiel)                                                                          | Constructeur 6.1 (BSP) |
| -------------------------------- | --------------------------------------------------------------------------------------------- | :--------------------: |
| Console série (UART0)            | ✅ `stdout-path = "serial0:1500000n8"`                                                         | ✅                     |
| Ethernet Gigabit                 | ✅ `&gmac1`, `rgmii-id`, RTL8211F sur `&mdio1`. **Testé :** DHCP, 1000 Mb/s en duplex intégral    | ✅                     |
| eMMC                             | ✅ `&sdhci`, 8 bits, HS200                                                                     | ✅                     |
| microSD                          | ✅ `&sdmmc`, 4 bits, jusqu'à SDR104, bascule 1,8/3,3 V. **Testé** avec deux cartes, C1 (SanDisk Extreme 32 Go) et C2 (Samsung EVO Plus 32 Go), lecture de 1 Gio dans chaque mode : SDR50 (40 Mo/s) et High Speed (20 Mo/s) sans erreur sur les deux. En SDR104, quand le réglage trouve que toutes les phases marchent, le pilote se rabat sur la phase par défaut de `rk3528.dtsi`, 90°, et C1 échoue alors en lecture ; avec 180°, 225°, 270° ou 315° par défaut elle lit à 56–69 Mo/s sans erreur, et C2 lit à 55–58 Mo/s aux phases choisies par le réglage (241–281°). Le patch 0005 fixe 270° : avec `7.3.7-5`, C1 lit à 55–68 Mo/s en SDR104 et 47 Mo/s en SDR50, sans erreur. L'arbre de FriendlyElec règle ce contrôleur à sa façon (`rockchip,use-v2-tuning`), ce qui manque en mainline | ✅                     |
| USB 2.0 Type-A hôte              | ✅ `&usb_host0_ehci`, `&usb_host0_ohci`, `&usb2phy_host`. Les contrôleurs démarrent ; aucun périphérique essayé | ✅                     |
| USB-C en mode périphérique       | ❔ le contrôleur DWC3 est activé en `dr_mode = "otg"` ; mode gadget non testé                  | ✅                     |
| RTC                              | ✅ HYM8563 sur `&i2c1`. **Testé :** garde l'heure d'un démarrage à l'autre                       | ✅                     |
| Boutons                          | ✅ `adc-keys` sur les canaux 0 et 1 du SARADC. Trouvés au démarrage ; appuis pas encore essayés  | ✅                     |
| LEDs                             | ✅ `gpio-leds` : rouge (heartbeat), verte (status). **Testé :** la LED rouge bat                 | ✅                     |
| Fréquence CPU variable           | ✅ table OPP, régulateur PWM `vdd_arm`. **Testé :** `cpufreq-dt`, de 1,2 à 2,016 GHz             | ✅                     |
| Watchdog                         | ✅ dans `rk3528.dtsi`                                                                          | ✅                     |
| M.2 Key-E (PCIe)                 | 🩹 le contrôleur PCIe du SoC fonctionne en amont (ArmSoM Sige1, Radxa E20C, ROCK 2) mais n'est pas activé pour la Zero2 ; nous gardons un patch DTS (les broches PCIe du mux 1, comme sur la Radxa E20C et dans l'arbre constructeur). **Testé** sans carte : le contrôleur démarre et signale « Device not found », comme il se doit avec un port vide. Pas testé avec une carte | ✅ |
| Wi-Fi RTL8822CE (M.2)            | Pilote amont `rtw88_8822ce`, firmware `rtw88/rtw8822c_fw.bin` du paquet Debian `firmware-realtek` ; demande le patch PCIe ci-dessus | ✅ |
| Bluetooth de la RTL8822CE        | ❔ passe par l'USB sur les cartes M.2 ; on ne sait pas si le port de la Zero2 câble l'USB | ❔ |
| Sonde de température, bridage    | ❌ pas de nœud `tsadc` ni de zones thermiques en amont, toujours absent en 7.4-rc5            | ✅                     |
| Crypto et RNG matériels          | ❌ pas en amont                                                                                | ✅                     |
| GPU, décodeur vidéo              | Sans objet : pas de sortie vidéo                                                               | ✅                     |

## Testé sur une carte

Deux cartes : **ZP1**, 2 Go de RAM, pas de module eMMC, port M.2 vide, sur
laquelle toutes les lignes ci-dessous ont été testées ; et **ZP2**, avec un
module eMMC (dont le contenu peut être effacé) et une carte RTL8822CE dans le
port M.2, la suivante : les lignes eMMC, PCIe et Wi-Fi l'attendent.

| Date       | Quoi                         | Résultat                                                                                       |
| ---------- | ---------------------------- | ---------------------------------------------------------------------------------------------- |
| 2026-12-02 | Image de test J1 (U-Boot)    | ✅ démarre depuis la microSD ; microSD vue ; USB démarré ; l'Ethernet obtient une adresse DHCP. Pas d'eMMC, pas de clé USB |
| 2026-12-02 | Image, noyau `7.3.7-1`       | ❌ le noyau s'est arrêté avant le pilote des LEDs (LED rouge fixe, pas de réseau) |
| 2026-12-02 | Image, noyau `7.3.7-2` (sans ramoops) | ❌ pareil |
| 2026-12-02 | Image de diagnostic, premier jeu de variantes | ❌ U-Boot a chargé noyau, initramfs et device tree et lancé le noyau dans les quatre (`diag_stage=booti`) ; aucune n'a atteint l'initramfs : ni notre patch du device tree, ni le gadget USB, la fréquence CPU, les horloges ou les domaines d'alimentation |
| 2026-12-02 | Image de diagnostic, log du noyau capturé après RESET | 🔎 le noyau va loin (4 CPU, PSCI, mémoire, SCMI) et meurt dans le pilote des domaines d'alimentation Rockchip : mettre au repos PD_RKVENC/VO/VPU, qui n'ont pas d'interrupteur, fait échouer la lecture suivante du PMU (`synchronous external abort` dans `rockchip_pmu_set_idle_request`). Pareil avec toutes les variantes. Corrigé par `kernel/patches/0002`–`0004` (paquets `7.3.7-3`) : les images A et B ci-dessous le passent |
| 2026-12-03 | Image A, noyau `7.3.7-3` (correctif de Daniel Bozeman) | 🟡 le noyau passe le plantage : la LED rouge bat (déclencheur heartbeat). Pas de réseau : init se bloque, voir la ligne de diagnostic plus bas |
| 2026-12-03 | Image B, noyau `7.3.7-3` (correctif de Jonas Karlman) | 🟡 comme A : la LED rouge bat, pas de réseau, pour la même raison. Les deux correctifs passent le plantage |
| 2026-12-03 | Image de diagnostic, noyau `7.3.7-3` | 🔎 le noyau démarre jusqu'au bout : contrôleur Ethernet trouvé (RGMII), microSD en SDR104 avec ses deux partitions, puis `Run /init`. Dans les variantes 1 à 3, plus rien ensuite, et le système de fichiers racine n'est jamais monté ; la variante 4, sans le gadget série USB, le monte. Cause : `/dev/console` était le gadget (`console=ttyGS0`), et y écrire bloque tant qu'un ordinateur n'a pas ouvert le port : sur un chargeur, init restait bloqué à son premier message. Corrigé en mettant l'UART0 en dernier sur la ligne de commande ([ADR 0004](../adr/0004-a-console-without-a-debug-uart.md), en anglais) : ça marche, ligne suivante |
| 2026-12-03 | Image de diagnostic A, noyau `7.3.7-3`, console corrigée | ✅ les quatre variantes arrivent jusqu'à Debian, écrivent leurs journaux et redémarrent seules. Ethernet : bail DHCP, 1000 Mb/s en duplex intégral. microSD en SDR104, avec des réajustements et des lectures anticipées en échec, à surveiller. Les contrôleurs USB hôte démarrent (aucun périphérique branché). La RTC garde l'heure d'un démarrage à l'autre. LEDs et boutons ADC trouvés. Fréquence CPU de 1,2 à 2,016 GHz. Swap zram fonctionnel, sans zstd (corrigé dans `7.3.7-4`). PCIe : le contrôleur démarre, « Device not found » : le port était vide. Le pilote du GPU échoue : son domaine d'alimentation est ignoré (patch 0003), sans usage sans écran |
| 2026-12-03 | Image de diagnostic B, noyau `7.3.7-3` (correctif de Jonas Karlman), console corrigée | ✅ comme A : les quatre variantes arrivent jusqu'à Debian, écrivent leurs journaux et redémarrent seules ; 1000 Mb/s, un bail DHCP dans trois d'entre elles (la variante 2 d'un autre sous-réseau, la variante 3 aucun en 30 s : la mise à jour d'un équipement réseau avait fait tomber le VLAN de la carte, rien du côté de la carte). Les deux correctifs des domaines d'alimentation fonctionnent. microSD : lectures anticipées en échec dans trois variantes (8 dans la première), aucune dans la deuxième, et « Card stuck being busy » au démarrage dans la quatrième : ça change d'un démarrage à l'autre, à la même vitesse. La carte ou le noyau : voir la ligne suivante |
| 2026-12-03 | Image de diagnostic `sdmmc`, noyau `7.3.7-4`, deux microSD : C1 (SanDisk Extreme 32 Go, `SE32G`) et C2 (Samsung EVO Plus 32 Go, `EB2MW`) | 🔎 lecture de 1 Gio dans chaque mode. C2 : SDR104 55–58 Mo/s (phases réglées 241° et 247°), SDR50 39 Mo/s, High Speed 20 Mo/s, sans erreur. C1 : SDR50 40 Mo/s et High Speed 20 Mo/s, sans erreur. C1 en SDR104 : la lecture a échoué après 8 Mio au premier démarrage, où chaque réglage a trouvé que toutes les phases marchent et a pris la phase par défaut, 90° ; au quatrième, le réglage a trouvé une fenêtre et choisi 281°, et 1 Gio a été lu sans erreur (20 Mo/s). Le bloc de réglage de C1 passe à toutes les phases, ses données non, et la phase par défaut ne convient pas à cette carte mère (ligne suivante). Les deux correctifs de `7.3.7-4` marchent : zstd pour zram, pas de nom d'hôte venu du DHCP. Un bail DHCP à chaque démarrage |
| 2026-12-03 | Image de diagnostic `sdphase`, noyau `7.3.7-4`, carte C1 | ✅ SDR104 avec la phase d'échantillonnage par défaut à 180°, 225°, 270° et 315° (U-Boot modifie le device tree). Dans les quatre, le réglage a trouvé que toutes les phases marchent et a pris la phase par défaut ; 1 Gio lu sans erreur, sans nouveau réglage ni réinitialisation : 56, 67, 69 et 68 Mo/s. C1 lit bien dès que la phase est la bonne : le problème venait de 90°, pas de la carte. Le patch 0005 fixe 270° dans `7.3.7-5` |
| 2026-12-03 | Image de diagnostic `sdmmc`, noyau `7.3.7-5` (patch 0005), ZP1, carte C1 | ✅ 1 Gio lu dans chaque mode, sans erreur, nouveau réglage ni réinitialisation : SDR104 55 et 68 Mo/s, SDR50 47 Mo/s, High Speed 24 Mo/s. Chaque réglage a trouvé que toutes les phases marchent et a pris 270°, en SDR50 aussi. `vN.started` et le rapport montrent notre U-Boot (`2026.10-g5508406582f6`, `boot_targets=mmc1 mmc0 ...`). Un bail DHCP à chaque démarrage. La RTC avait perdu l'heure pendant que la carte était hors tension ; NTP l'a remise au premier démarrage. « mmc0: Failed to initialize a non-removable card » : ZP1 n'a pas de module eMMC |

## Chargeur d'amorçage

| Élément      | État en amont                                                                                                  |
| ------------ | -------------------------------------------------------------------------------------------------------------- |
| U-Boot       | `nanopi-zero2-rk3528_defconfig` dans v2026.10 : eMMC, SD, Ethernet, USB, boutons, LEDs, `ums`, `rockusb`        |
| Init RAM     | Binaire Rockchip uniquement : `rk3528_ddr_1056MHz_v1.14.bin` de rkbin                                          |
| BL31 (TF-A)  | Binaire Rockchip uniquement : `rk3528_bl31_v1.21.elf` de rkbin ; TF-A v2.14 n'a pas de portage RK3528           |

Voir l'[ADR 0003](../adr/0003-rockchip-binaries-for-ddr-init-and-bl31.md)
(en anglais).

## Encore inconnu

- L'UART de debug : les photos de la carte montrent un connecteur 2 × 4
  broches marqué `CON28`, à côté du port USB-C, qui correspond au « debug
  UART 8 broches » des fiches techniques ; son brochage n'est pas connu ici.
  Les cartes du projet ont été signalées sans broches de debug : les tests
  se font donc sans console ([mise-au-point.md](mise-au-point.md)).
- Ce que le BootROM essaie en premier, l'eMMC ou la microSD. La carte du
  test J1 n'avait pas d'eMMC, et Rockchip ne publie pas l'ordre du RK3528 ;
  sur ses autres SoC l'eMMC passe en premier. ZP2 le dira.
  Notre U-Boot, lui, cherche d'abord sur la microSD (`boot_targets=mmc1 mmc0
  ...`, `mmc1` étant `&sdmmc`).
- Si le port M.2 câble l'USB, pour le Bluetooth de la RTL8822CE.
- Si 270° convient à d'autres cartes microSD et à d'autres Zero2 : la bonne
  phase dépend du routage de la carte mère et de la carte microSD. Testé
  avec C1 sur ZP1 ; C2 et ZP2 sont les suivantes. Pourquoi C1 a lu à
  20 Mo/s à 281° réglés (jeu `sdmmc` avec `7.3.7-4`, variante 4) mais à
  68 Mo/s à 270° n'est pas connu.
- Pourquoi la variante 1 lit plus lentement que les autres : 55–56 Mo/s
  contre 67–69, dans le jeu `sdphase` (à 180°) et avec `7.3.7-5` (à 270°).
  Sans doute le premier démarrage : il agrandit le système de fichiers, et
  ext4 initialise ensuite les nouvelles tables d'inodes en arrière-plan
  pendant la lecture. Pas vérifié.
- Si la RTC peut garder l'heure carte hors tension : celle de ZP1 l'avait
  perdue (2026-12-03).
- La température de la carte en charge, sans bridage thermique.

[cnx]: https://www.cnx-software.com/2024/09/13/nanopi-zero2-tiny-headless-arm-linux-computer-with-gigabit-ethernet-usb-port-and-m-2-key-e-socket/
