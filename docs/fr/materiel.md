# Matériel pris en charge

Version anglaise : [docs/hardware.md](../hardware.md).

Ce que possède la NanoPi Zero2, et ce que chaque noyau prend en charge. La
colonne « officiel » vient de la lecture des sources de Linux 7.3
(`rk3528.dtsi`, `rk3528-nanopi-zero2.dts`). La colonne « constructeur » vient
des fichiers `rk3528-nanopi-rev01.dts` et `rk3528-nanopi-common.dtsi` de
FriendlyElec (branche `nanopi6-v6.1.y`, 6.1.141). **Rien n'a encore été testé
sur une carte** ; chaque ligne deviendra ✅ / ❌ « testé » pendant J2.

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
l'UART de debug.

## Prise en charge par noyau

| Fonction                         | Linux 7.3 (officiel)                                                                          | Constructeur 6.1 (BSP) |
| -------------------------------- | --------------------------------------------------------------------------------------------- | :--------------------: |
| Console série (UART0)            | ✅ `stdout-path = "serial0:1500000n8"`                                                         | ✅                     |
| Ethernet Gigabit                 | ✅ `&gmac1`, `rgmii-id`, RTL8211F sur `&mdio1`                                                 | ✅                     |
| eMMC                             | ✅ `&sdhci`, 8 bits, HS200                                                                     | ✅                     |
| microSD                          | ✅ `&sdmmc`, 4 bits, jusqu'à SDR104, bascule 1,8/3,3 V                                         | ✅                     |
| USB 2.0 Type-A hôte              | ✅ `&usb_host0_ehci`, `&usb_host0_ohci`, `&usb2phy_host`                                       | ✅                     |
| USB-C en mode périphérique       | ❔ le contrôleur DWC3 est activé en `dr_mode = "otg"` ; mode gadget non testé                  | ✅                     |
| RTC                              | ✅ HYM8563 sur `&i2c1`                                                                         | ✅                     |
| Boutons                          | ✅ `adc-keys` sur les canaux 0 et 1 du SARADC                                                  | ✅                     |
| LEDs                             | ✅ `gpio-leds` : rouge (heartbeat), verte (status)                                             | ✅                     |
| Fréquence CPU variable           | ✅ table OPP, régulateur PWM `vdd_arm`                                                         | ✅                     |
| Watchdog                         | ✅ dans `rk3528.dtsi`                                                                          | ✅                     |
| M.2 Key-E (PCIe)                 | 🩹 le contrôleur PCIe du SoC fonctionne en amont (ArmSoM Sige1, Radxa E20C, ROCK 2) mais n'est pas activé pour la Zero2 ; nous gardons un patch DTS (reset sur GPIO1_A2, comme dans l'arbre constructeur) | ✅ |
| Wi-Fi RTL8822CE (M.2)            | Pilote amont `rtw88_8822ce`, firmware `rtw88/rtw8822c_fw.bin` du paquet Debian `firmware-realtek` ; demande le patch PCIe ci-dessus | ✅ |
| Bluetooth de la RTL8822CE        | ❔ passe par l'USB sur les cartes M.2 ; on ne sait pas si le port de la Zero2 câble l'USB | ❔ |
| Sonde de température, bridage    | ❌ pas de nœud `tsadc` ni de zones thermiques en amont, toujours absent en 7.4-rc5            | ✅                     |
| Crypto et RNG matériels          | ❌ pas en amont                                                                                | ✅                     |
| GPU, décodeur vidéo              | Sans objet : pas de sortie vidéo                                                               | ✅                     |

## Testé sur une carte

| Date       | Quoi                         | Résultat                                                                                       |
| ---------- | ---------------------------- | ---------------------------------------------------------------------------------------------- |
| 2026-12-02 | Image de test J1 (U-Boot)    | ✅ démarre depuis la microSD ; microSD vue ; USB démarré ; l'Ethernet obtient une adresse DHCP. Pas d'eMMC, pas de clé USB |
| 2026-12-02 | Image, noyau `7.3.7-1`       | ❌ le noyau s'est arrêté avant le pilote des LEDs (LED rouge fixe, pas de réseau) |
| 2026-12-02 | Image, noyau `7.3.7-2` (sans ramoops) | ❌ pareil |
| 2026-12-03 | Image A, noyau `7.3.7-3` (correctif de Daniel Bozeman) | 🟡 le noyau passe le plantage : la LED rouge bat (déclencheur heartbeat). Pas encore de réseau ; l'image de diagnostic avec ce noyau vient ensuite |
| 2026-12-02 | Image de diagnostic, log du noyau capturé après RESET | 🔎 le noyau va loin (4 CPU, PSCI, mémoire, SCMI) et meurt dans le pilote des domaines d'alimentation Rockchip : mettre au repos PD_RKVENC/VO/VPU, qui n'ont pas d'interrupteur, fait échouer la lecture suivante du PMU (`synchronous external abort` dans `rockchip_pmu_set_idle_request`). Pareil avec toutes les variantes. Corrigé par `kernel/patches/0002`–`0004` (paquets `7.3.7-3`), à tester |
| 2026-12-02 | Image de diagnostic, premier jeu de variantes | ❌ U-Boot a chargé noyau, initramfs et device tree et lancé le noyau dans les quatre (`diag_stage=booti`) ; aucune n'a atteint l'initramfs : ni notre patch du device tree, ni le gadget USB, la fréquence CPU, les horloges ou les domaines d'alimentation |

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
- Ce que le BootROM essaie en premier, l'eMMC ou la microSD (le test J1 le
  dira).
- Si le port M.2 câble l'USB, pour le Bluetooth de la RTL8822CE.
- La température de la carte en charge, sans bridage thermique.

[cnx]: https://www.cnx-software.com/2024/09/13/nanopi-zero2-tiny-headless-arm-linux-computer-with-gigabit-ethernet-usb-port-and-m-2-key-e-socket/
