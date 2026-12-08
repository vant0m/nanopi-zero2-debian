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
| M.2              | 1 × Key-E 2230, PCIe 2.1 x1, pour cartes Wi-Fi (PCIe seul : pas d'USB, donc pas de Bluetooth) |
| Extension        | FPC 30 broches : GPIO, PWM, UART, SPI, I2C, I2S, SPDIF, alimentation                    |
| Divers           | RTC HYM8563, deux boutons sur l'ADC (MASK et RECOVERY), LEDs rouge et verte             |
| Vidéo            | Aucune (sans écran)                                                                     |
| Console de debug | UART0, 1 500 000 bauds 8N1, 3,3 V                                                       |
| Dimensions       | 45 × 45 mm                                                                              |

Sources : [CNX Software][cnx], les device trees ci-dessus.

**Les cartes de ce projet :** deux, toutes deux avec 2 Go de RAM et sans
connecteur pour l'UART de debug. ZP2 a un module eMMC de 64 Go (57,6 Gio,
`A3A561`) et une carte Wi-Fi Realtek RTL8822CE dans le port M.2 (ID PCIe
`[10ec:c822]`) ; ZP1 n'a ni l'un ni l'autre
([Testé sur une carte](#testé-sur-une-carte)).

## Prise en charge par noyau

| Fonction                         | Linux 7.3 (officiel)                                                                          | Constructeur 6.1 (BSP) |
| -------------------------------- | --------------------------------------------------------------------------------------------- | :--------------------: |
| Console série (UART0)            | ✅ `stdout-path = "serial0:1500000n8"`                                                         | ✅                     |
| Ethernet Gigabit                 | ✅ `&gmac1`, `rgmii-id`, RTL8211F sur `&mdio1`. **Testé :** DHCP, 1000 Mb/s en duplex intégral    | ✅                     |
| eMMC                             | ✅ `&sdhci`, 8 bits, HS200. **Testé** sur ZP2 : HS200, 8 bits, 198 MHz, 1 Gio lu à 170–172 Mo/s sans erreur, en six démarrages. Au démarrage le pilote affiche trois fois « Can't reduce the clock below 52MHz in HS200/HS400 mode », sans effet sur les lectures. **Démarrer** dessus testé aussi : l'image, écrite avec `dd` depuis le système de la microSD, démarre seule | ✅                     |
| microSD                          | ✅ `&sdmmc`, 4 bits, jusqu'à SDR104, bascule 1,8/3,3 V. **Testé** avec deux cartes, C1 (SanDisk Extreme 32 Go) et C2 (Samsung EVO Plus 32 Go), lecture de 1 Gio dans chaque mode : SDR50 (40 Mo/s) et High Speed (20 Mo/s) sans erreur sur les deux. En SDR104, quand le réglage trouve que toutes les phases marchent, le pilote se rabat sur la phase par défaut de `rk3528.dtsi`, 90°, et C1 échoue alors en lecture ; avec 180°, 225°, 270° ou 315° par défaut elle lit à 56–69 Mo/s sans erreur, et C2 lit à 55–58 Mo/s aux phases choisies par le réglage (241–281°). Le patch 0005 fixe 270° (accepté en amont pour Linux 7.5 : [`263af02de48b`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=263af02de48b)) : avec `7.3.7-5`, C1 lit à 55–68 Mo/s en SDR104 et 43–47 Mo/s en SDR50, sans erreur, sur ZP1 comme sur ZP2 ; C2, dont le réglage trouve une fenêtre, choisit toujours sa propre phase (242–245°) et lit à 58–60 Mo/s, sur ZP1. L'arbre de FriendlyElec règle ce contrôleur à sa façon (`rockchip,use-v2-tuning`), ce qui manque en mainline | ✅                     |
| USB 2.0 Type-A hôte              | ✅ `&usb_host0_ehci`, `&usb_host0_ohci`, `&usb2phy_host`. **Testé** sur ZP2 : une clé USB (SanDisk Ultra, `0781:5581`, 57 Gio) sur le bus EHCI est vue comme `sda`, avec sa partition | ✅                     |
| USB-C en mode périphérique       | ✅ le contrôleur DWC3 est activé en `dr_mode = "otg"`. **Testé** sur ZP2 : alimentée par un ordinateur en USB-C, la carte est un périphérique série USB (`fe500000.usb` `configured`), et `screen /dev/ttyACM0 115200` sur l'ordinateur donne une invite de connexion | ✅                     |
| RTC                              | ✅ HYM8563 sur `&i2c1`. **Testé :** garde l'heure d'un démarrage à l'autre, mais pas carte hors tension : celle de ZP2 l'a perdue en une coupure de 10 minutes | ✅                     |
| Boutons                          | ✅ `adc-keys` sur les canaux 0 et 1 du SARADC. **Testé** sur ZP2 : MASK envoie `KEY_SETUP` (141) sur `adc-keys-0`, RECOVERY `KEY_VENDOR` (360) sur `adc-keys-1`, un appui et un relâchement chacun (`evtest`) | ✅                     |
| LEDs                             | ✅ `gpio-leds` : rouge (heartbeat), verte (status). **Testé :** la LED rouge bat                 | ✅                     |
| Fréquence CPU variable           | ✅ table OPP, régulateur PWM `vdd_arm`. **Testé :** `cpufreq-dt`, de 1,2 à 2,016 GHz             | ✅                     |
| Watchdog                         | ✅ dans `rk3528.dtsi`, `dw_wdt`. **Testé** sur ZP2 : `/dev/watchdog0`, délai de 44 s (`wdctl`) ; ouvert puis plus nourri, il redémarre la carte au bout de 44 s | ✅                     |
| M.2 Key-E (PCIe)                 | 🩹 le contrôleur PCIe du SoC fonctionne en amont (ArmSoM Sige1, Radxa E20C, ROCK 2) mais n'est pas activé pour la Zero2 ; nous gardons un patch DTS (les broches PCIe du mux 1, comme sur la Radxa E20C et dans l'arbre constructeur), accepté en amont pour Linux 7.5 ([`dcd7267d63f2`](https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git/commit/?id=dcd7267d63f2)). **Testé** sur ZP1 avec le port vide : le contrôleur démarre et signale « Device not found », comme il se doit. Sur ZP2 avec la RTL8822CE : le lien monte en Gen 1 x1, la limite de la carte (son `LnkCap` est de 2,5 GT/s, celui du port racine de 5 GT/s), la carte est vue comme `[10ec:c822]`, ASPM L0s et L1 | ✅ |
| Wi-Fi RTL8822CE (M.2)            | ✅ pilote amont `rtw88_8822ce`, firmware `rtw88/rtw8822c_fw.bin` du paquet Debian `firmware-realtek` ; demande le patch PCIe ci-dessus. **Testé** sur ZP2 : le pilote charge le firmware (9.9.15, et 9.9.4 pour le réveil par le Wi-Fi) et crée `wlp1s0`, non bloquée par rfkill ; un scan trouve 17 réseaux, en 2,4 et 5 GHz ; connectée au partage de connexion d'un téléphone (`wpa_supplicant@wlp1s0`), elle obtient une adresse DHCP | ✅ |
| Bluetooth de la RTL8822CE        | ❌ indisponible : le Bluetooth d'une carte M.2 passe par l'USB, et le port n'en a pas. Les deux ports USB 2.0 du SoC vont aux connecteurs Type-A et USB-C (notre device tree comme celui de FriendlyElec), et sur ZP2, carte en place, rien n'apparaît sur le port hôte (`lsusb` : ses hubs racine seulement) et `/sys/class/bluetooth` n'existe pas. Un adaptateur Bluetooth USB sur le port Type-A utiliserait `btusb` | ❌ |
| Sonde de température, bridage    | ❌ pas de nœud `tsadc` ni de zones thermiques en amont, toujours absent en 7.4-rc5            | ✅                     |
| Crypto et RNG matériels          | ❌ pas en amont                                                                                | ✅                     |
| GPU, décodeur vidéo              | Sans objet : pas de sortie vidéo                                                               | ✅                     |

## Testé sur une carte

Deux cartes : **ZP1**, 2 Go de RAM, pas de module eMMC, port M.2 vide, sur
laquelle les lignes jusqu'à celle de `7.3.7-5` ont été testées ; et **ZP2**,
2 Go de RAM, avec un module eMMC (dont le contenu peut être effacé) et une
carte RTL8822CE dans le port M.2, pour les lignes eMMC, PCIe et Wi-Fi.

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
| 2026-12-03 | Image de diagnostic `sdmmc`, noyau `7.3.7-5`, ZP2, carte C1, système de FriendlyElec encore sur l'eMMC | 🔎 Notre U-Boot a tourné (`2026.10-g5508406582f6`, nos `boot_targets`) alors que le chargeur de FriendlyElec était sur l'eMMC ; le début du démarrage de Linux a été 2,7 fois plus lent que dans toutes les autres séries, signe que le premier étage de FriendlyElec a lancé notre U-Boot ([Chargeur d'amorçage](#chargeur-damorçage)). Les variantes 1 et 2 vont jusqu'à Debian. microSD : SDR104 55 Mo/s et SDR50 47 Mo/s à 270°, sans erreur. eMMC : HS200, 8 bits, 198 MHz, 1 Gio lu à 171 Mo/s, sans erreur, dans les deux. PCIe : lien monté en Gen 1 x1, la RTL8822CE vue ; `rtw88_8822ce` charge son firmware et crée `wlp1s0`. Aucun périphérique USB, donc pas de Bluetooth. Un bail DHCP à 1000 Mb/s ; aucune unité en échec. La RTC avait perdu l'heure. La variante 3 a monté le système de fichiers racine de l'eMMC au lieu de celui de la carte : les deux portent l'étiquette `rootfs`, et avec `root=LABEL=rootfs` le noyau prend le premier qu'il trouve. Le système de FriendlyElec a alors tourné sur notre noyau, depuis sa racine en lecture seule, sans écrire de log ; la variante 4 n'a jamais démarré. L'image de diagnostic passe maintenant `root=PARTUUID=` de sa propre partition. Les 32 premiers Mio de l'eMMC ont ensuite été effacés ([mise-au-point.md](mise-au-point.md#une-carte-avec-un-système-sur-son-emmc)) |
| 2026-12-03 | Image de diagnostic `sdmmc`, noyau `7.3.7-5`, ZP2 avec son eMMC effacé, carte C1 à nouveau (son système de fichiers déjà agrandi : pas de premier démarrage) | ✅ Les quatre variantes vont jusqu'à Debian, écrivent leurs logs et redémarrent seules ; notre U-Boot. microSD, 1 Gio lu dans chacune, sans erreur, nouveau réglage ni réinitialisation : SDR104 68 Mo/s deux fois (le réglage a trouvé une fenêtre et pris 280°), SDR50 46 Mo/s (toutes les phases marchent, 270°), High Speed 15 Mo/s (20–24 sur ZP1). L'eMMC vide : HS200, 170–172 Mo/s dans les quatre, sans erreur. Lien PCIe monté et `rtw88_8822ce` chargé dans les quatre ; toujours aucun périphérique USB. Un bail DHCP à 1000 Mb/s à chaque fois ; aucune unité en échec. La RTC a gardé l'heure pendant la mise hors tension qui a suivi l'effacement. Le début du démarrage de Linux aussi rapide que sur ZP1 |
| 2026-12-03 | Image normale, noyau `7.3.7-5`, ZP2, carte C1, eMMC vide | ✅ U-Boot démarre Debian depuis la microSD par `extlinux.conf`, sans le script de diagnostic ; le premier démarrage agrandit le système de fichiers et crée les clés SSH d'hôte ; connexion en SSH. Wi-Fi : un scan trouve 17 réseaux, en 2,4 et 5 GHz. PCIe : le `LnkCap` de la RTL8822CE est de 2,5 GT/s, celui du port racine de 5 GT/s : la Gen 1 est la limite de la carte. Un bail DHCP à 1000 Mb/s ; aucune unité en échec. La RTC avait de nouveau perdu l'heure |
| 2026-12-03 | Image normale sur l'eMMC, noyau `7.3.7-5`, ZP2, sans microSD | ✅ La carte démarre depuis l'eMMC : notre U-Boot depuis l'eMMC, Debian par `extlinux.conf`, racine `/dev/mmcblk0p1`. L'image a été écrite avec `dd` depuis le système de la microSD (850 Mio en 6 s). Le système de fichiers occupe les 57 Gio ; les clés SSH d'hôte sont là ; connexion en SSH. Scan Wi-Fi : 18 réseaux. Un bail DHCP à 1000 Mb/s ; aucune unité en échec. Le journal dit qu'un démarrage précédent ne s'est pas arrêté proprement : le courant avait été coupé pendant le premier démarrage, qui a donc repris au suivant. La RTC avait perdu l'heure en une coupure de 10 minutes |
| 2026-12-03 | Image normale sur l'eMMC, noyau `7.3.7-5`, ZP2 : USB hôte, watchdog | ✅ Une clé USB sur le port Type-A (SanDisk Ultra, `0781:5581`) : vue sur le bus EHCI, `sda`, 57,3 Gio, sa partition lue. Le watchdog : `dw_wdt`, délai de 44 s ; la carte a redémarré 44 s après l'ouverture de `/dev/watchdog0` laissé sans nourriture. `evtest`, pour les boutons, n'a pas été trouvé par apt : l'image est livrée sans listes de paquets jusqu'au premier `apt update` |
| 2026-12-03 | Image normale sur l'eMMC, noyau `7.3.7-5`, ZP2 : connexion Wi-Fi | ✅ Connectée au partage de connexion d'un téléphone avec `wpa_supplicant@wlp1s0` et un fichier `systemd-networkd` pour le DHCP : `wlp1s0` monté, avec une adresse donnée par le téléphone, à côté de celle de l'Ethernet. `ping` a échoué pour l'utilisateur `zero2` (« missing cap_net_raw ») : le `ping` de Debian 13 compte sur `net.ipv4.ping_group_range`, réglé par `linux-sysctl-defaults`, qui manquait à l'image ; ajouté depuis. `iw` est dans `/usr/sbin` : `sudo iw` |
| 2026-12-03 | Image normale sur l'eMMC, noyau `7.3.7-5`, ZP2 : USB-C en mode périphérique | ✅ Alimentée par un ordinateur par le seul câble USB-C : `/sys/class/udc/fe500000.usb/state` dit `configured`, et `screen /dev/ttyACM0 115200` sur l'ordinateur donne une invite de connexion, par laquelle on s'est connecté à la carte : le gadget série USB et le getty de systemd sur `ttyGS0` fonctionnent ([ADR 0004](../adr/0004-a-console-without-a-debug-uart.md)) |
| 2026-12-03 | Image de diagnostic `sdmmc`, noyau `7.3.7-5`, ZP2 avec notre image normale sur l'eMMC, carte C1 | ✅ **Le BootROM essaie l'eMMC en premier :** `bootsource` vaut `/soc/mmc@ffbf0000`, le contrôleur de l'eMMC, dans les quatre démarrages, pour le premier étage et pour le SPL. Notre U-Boot de l'eMMC a ensuite lancé le script de diagnostic de la carte, et les quatre variantes ont atteint Debian sur la racine de la carte (`root=PARTUUID=`) et écrit leurs journaux. Quand `ums` a rendu la main après les quatre, U-Boot est passé au système de l'eMMC, une image d'avant le passage au PARTUUID : avec `root=LABEL=rootfs`, elle a monté la racine de la carte ([ADR 0005](../adr/0005-the-root-partition-by-partuuid.md), en anglais). Le script de diagnostic reste maintenant dans `ums` jusqu'à la coupure du courant. microSD (C1 réécrite, donc la variante 1 était un premier démarrage), 1 Gio lu dans chacune, sans erreur, nouveau réglage ni réinitialisation : SDR104 63 Mo/s (premier démarrage) et 68 Mo/s, les deux sur les 270° par défaut (toutes les phases marchent), SDR50 43 Mo/s (270°), High Speed 24 Mo/s, comme sur ZP1. L'eMMC, avec notre image normale : HS200, 170–173 Mo/s dans les quatre. Le premier démarrage a donné un nouveau PARTUUID à la partition racine de la carte (`d2b0aa31…` devenu `f7a9090b…`) et l'a écrit dans `extlinux.conf` ; les variantes 2 à 4 ont démarré avec `root=PARTUUID=` le nouveau. Lien PCIe monté et `rtw88_8822ce` chargé dans les quatre ; un scan Wi-Fi trouve 17–18 réseaux. Un bail DHCP à 1000 Mb/s à chaque fois ; aucune unité en échec. La RTC avait perdu l'heure |
| 2026-12-03 | Image de diagnostic `sdmmc`, noyau `7.3.7-5`, ZP1, carte C2 | ✅ Notre U-Boot depuis la carte (`bootsource` est le contrôleur de la microSD : ZP1 n'a pas d'eMMC). Les quatre variantes atteignent Debian, écrivent leurs journaux et redémarrent seules. microSD, 1 Gio lu dans chacune, sans erreur, nouveau réglage ni réinitialisation : SDR104 60 Mo/s (premier démarrage) et 58 Mo/s, SDR50 42 Mo/s, High Speed 21 Mo/s. Le réglage a trouvé une fenêtre à chaque fois et choisi sa propre phase, 242° et 245° en SDR104 et 110° en SDR50, comme avec `7.3.7-4` (241°, 247°, 110°) : la valeur par défaut du patch 0005 ne sert que quand toutes les phases marchent, elle ne change donc rien pour cette carte. Le premier démarrage a donné un nouveau PARTUUID à la partition racine (`d2b0aa31…` devenu `4bb4bb75…`) ; les variantes 2 à 4 ont démarré avec. PCIe : le port vide, « Device not found » ; le début du démarrage de Linux attend ce lien environ 0,9 s de plus que sur ZP2, comme dans les séries précédentes de ZP1. Un bail DHCP à 1000 Mb/s à chaque fois ; aucune unité en échec. La RTC avait perdu l'heure |
| 2026-12-04 | Image normale de la v0.1.0 (depuis la Release), ZP2 : un PARTUUID pour chaque copie | ✅ Écrite sur la carte C1 et démarrée par l'U-Boot de l'eMMC, qui portait une image plus ancienne : le premier démarrage a donné un nouveau PARTUUID à la partition racine de la carte (le `2db33fb2…` de l'image est devenu `e6ac58e3…`) et l'a écrit dans `extlinux.conf`, `/etc/default/u-boot` et `/etc/fstab`. Après un redémarrage, U-Boot a passé `root=PARTUUID=e6ac58e3…` lu dans `extlinux.conf`, et le service du premier démarrage n'est pas repassé. L'image, écrite sur l'eMMC depuis le système de la carte (849 Mio à 104 Mo/s), y a le PARTUUID de l'image. Avec la carte laissée en place, la carte mère démarre le système de la carte, sur `/dev/mmcblk1p1`, et la partition de l'eMMC garde le PARTUUID de l'image. Sans la carte, le premier démarrage de l'eMMC lui donne le sien (`f95e296c…`), et le démarrage suivant trouve la racine avec. Aucune unité en échec. La connexion SSH a affiché « Could not chdir to home directory /home/zero2: Permission denied » : l'image construite par la CI avait tous ses fichiers à root, corrigé depuis ([CHANGELOG](CHANGELOG.md)) |
| 2026-12-04 | Image normale de la v0.1.0 sur l'eMMC, ZP2 : boutons | ✅ `evtest`, après `apt update` : MASK, sur `adc-keys-0`, envoie `KEY_SETUP` (141), et RECOVERY, sur `adc-keys-1`, `KEY_VENDOR` (360) ; chaque appui donne une ligne `value 1` et une ligne `value 0`, à 100–200 ms d'écart (l'ADC est lu toutes les 100 ms) |

## Chargeur d'amorçage

| Élément      | État en amont                                                                                                  |
| ------------ | -------------------------------------------------------------------------------------------------------------- |
| U-Boot       | `nanopi-zero2-rk3528_defconfig` dans v2026.10 : eMMC, SD, Ethernet, USB, boutons, LEDs, `ums`, `rockusb`        |
| Init RAM     | Binaire Rockchip uniquement : `rk3528_ddr_1056MHz_v1.14.bin` de rkbin                                          |
| BL31 (TF-A)  | Binaire Rockchip uniquement : `rk3528_bl31_v1.21.elf` de rkbin ; TF-A v2.14 n'a pas de portage RK3528           |

Voir l'[ADR 0003](../adr/0003-rockchip-binaries-for-ddr-init-and-bl31.md)
(en anglais).

**Ordre de démarrage** (testé sur ZP2, 2026-12-03) : le BootROM essaie
l'eMMC avant la microSD. Avec notre chargeur sur les deux disques, l'image
de diagnostic a noté `bootsource` = `/soc/mmc@ffbf0000`, le contrôleur de
l'eMMC, dans les quatre démarrages. Avec un chargeur sur l'eMMC, le nôtre ou
celui de FriendlyElec, celui de la carte ne tourne jamais ; plus tôt, le
premier étage de FriendlyElec sur l'eMMC de ZP2 avait lancé notre U-Boot
depuis la carte, à la fréquence CPU plus basse que notre SPL aurait
relevée. Notre U-Boot, depuis l'un ou l'autre disque, cherche ensuite un
système d'abord sur la microSD (`boot_targets=mmc1 mmc0 ...`, `mmc1` étant
`&sdmmc`) : une carte démarre donc toujours son propre système, par l'U-Boot
de l'eMMC. Pour essayer un autre U-Boot depuis une carte sur une carte mère
dont l'eMMC en a un, effacer les 32 premiers Mio de l'eMMC
([mise-au-point.md](mise-au-point.md#une-carte-avec-un-système-sur-son-emmc)).

## Encore inconnu

- L'UART de debug : les photos de la carte montrent un connecteur 2 × 4
  broches marqué `CON28`, à côté du port USB-C, qui correspond au « debug
  UART 8 broches » des fiches techniques ; son brochage n'est pas connu ici.
  Les cartes du projet ont été signalées sans broches de debug : les tests
  se font donc sans console ([mise-au-point.md](mise-au-point.md)).
- Si 270° convient à d'autres cartes microSD et à d'autres Zero2 : la bonne
  phase dépend du routage de la carte mère et de la carte microSD. Testé
  avec C1 sur ZP1 et ZP2 ; C2 ne s'y rabat jamais, son réglage trouve une
  fenêtre. Pourquoi C1 a lu à
  20 Mo/s à 281° réglés sur ZP1 (jeu `sdmmc` avec `7.3.7-4`, variante 4),
  mais à 68 Mo/s à 270° sur la même carte et à 280° réglés sur ZP2, n'est
  pas connu.
- Ce qui ralentit la microSD au premier démarrage d'une carte fraîchement
  écrite : la variante 1 a lu à 55–56 Mo/s contre 67–69 dans les autres,
  dans le jeu `sdphase` (à 180°) et avec `7.3.7-5` (à 270°, sur ZP1 et
  ZP2). Dans la deuxième série sur ZP2, où la variante 1 n'était pas un
  premier démarrage, elle a lu à 68 Mo/s ; dans la troisième, de nouveau
  un premier démarrage, 63 Mo/s. C2 ne montre pas cet écart (60 contre
  58 Mo/s). Sans doute ext4 qui initialise
  les nouvelles tables d'inodes en arrière-plan après l'agrandissement du
  système de fichiers ; pas vérifié.
- Pourquoi la RTC de ZP2 a gardé l'heure une fois sans courant : elle l'a
  perdue en une coupure de 10 minutes, celle de ZP1 l'avait perdue aussi
  (2026-12-03), et aucune pile n'est montée sur les deux cartes, à notre
  connaissance ; pourtant elle l'a gardée pendant la coupure qui a suivi
  l'effacement de l'eMMC, alimentation débranchée. Un condensateur qui tient
  une coupure courte expliquerait les deux ; pas vérifié.
- La température de la carte en charge, sans bridage thermique.

[cnx]: https://www.cnx-software.com/2024/09/13/nanopi-zero2-tiny-headless-arm-linux-computer-with-gigabit-ethernet-usb-port-and-m-2-key-e-socket/
