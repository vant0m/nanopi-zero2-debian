# Envoyer les patches en amont

Version anglaise : [docs/upstream.md](../upstream.md).

Chaque patch de `kernel/patches/` est destiné au noyau officiel, sauf si son
`Upstream-Status` dit le contraire. Cette page est la liste des étapes pour
en envoyer un.

## Pas à pas, sur ton ordinateur

Signer un patch et l'envoyer revient à celui qui l'envoie. Les patches ont
été écrits avec un assistant de code à IA : le noyau demande une balise
`Assisted-by:` (déjà dans chaque patch), le seul `Signed-off-by:` de
l'expéditeur (un assistant ne doit pas en ajouter), et de la transparence
sur ce que l'outil a fait et sur la façon dont le patch a été testé
(`Documentation/process/coding-assistants.rst` et `generated-content.rst` ;
les lire dans l'arbre où l'on envoie, le format de la balise a pu changer
depuis le `Assisted-by: LLM` de la 7.3).

### Une fois

1. L'arbre Rockchip, pour les patches du device tree (0001, 0005) :

   ```sh
   git clone https://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git
   ```

   et celui d'Ulf Hansson, pour le patch des domaines d'alimentation
   (0004) :

   ```sh
   git clone https://git.kernel.org/pub/scm/linux/kernel/git/ulfh/linux-pm.git
   ```

2. Dans chacun, ton nom et ton adresse tels que les listes les verront
   (pas l'adresse noreply de GitHub) :

   ```sh
   git config user.name "Prénom Nom"
   git config user.email "toi@exemple.org"
   ```

3. Un moyen d'envoyer : `git send-email` avec le serveur SMTP de ton
   fournisseur (Gmail demande un mot de passe d'application), ou
   [b4](https://b4.docs.kernel.org/) (`b4 send` peut passer par le service
   web de kernel.org, sans SMTP). Envoyer le premier à toi-même
   (`--to=toi@exemple.org`, sans `--cc`) pour voir le résultat.
4. Pour la vérification du device tree : `pip install dtschema yamllint`,
   et un compilateur croisé arm64 (`aarch64-linux-gnu-gcc`).

### Patches 0001 et 0005 : une série de deux

Dans `linux-rockchip`, avec `$REPO` le clone de ce dépôt :

```sh
git fetch origin && git checkout -b zero2-dts origin/for-next
git am -3 "$REPO"/kernel/patches/0001-*.patch "$REPO"/kernel/patches/0005-*.patch
```

Si `git am` s'arrête, le contexte a bougé (dans la 7.4, les parties
communes des NanoPi sont passées dans `rk3528-nanopi.dtsi`) : remettre la
modification dans `rk3528-nanopi-zero2.dts`, puis `git add` et
`git am --continue`.

Ensuite, d'un coup : toi comme auteur, notre ligne `Upstream-Status:`
retirée, ton `Signed-off-by:` sous `Assisted-by:` :

```sh
git rebase -x 'git log -1 --format=%B | sed "/^Upstream-Status:/d" | git commit --amend --reset-author -s -F -' HEAD~2
```

Vérifier, compiler et vérifier contre les bindings :

```sh
./scripts/checkpatch.pl --strict -g origin/for-next..HEAD
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CHECK_DTBS=y rockchip/rk3528-nanopi-zero2.dtb
```

Écrire la série avec une lettre de présentation, à partir de
[`kernel/upstream/dts-cover-letter.txt`](../../kernel/upstream/dts-cover-letter.txt)
(en anglais) :

```sh
git format-patch --cover-letter -o ../zero2-dts origin/for-next..HEAD
```

Modifier `../zero2-dts/0000-cover-letter.patch` (sujet et texte), puis
trouver les destinataires et envoyer, en ajoutant les mainteneurs MMC pour
la question de la lettre :

```sh
./scripts/get_maintainer.pl ../zero2-dts/000[12]-*.patch
./scripts/get_maintainer.pl -f drivers/mmc/host/dw_mmc-rockchip.c
git send-email --dry-run --to=heiko@sntech.de --cc=... ../zero2-dts/*.patch
```

Sans `--dry-run` une fois la liste des destinataires juste.

### Patches 0002–0004 : un rapport, puis 0004 seul

1. Sur [lore.kernel.org](https://lore.kernel.org/linux-rockchip/),
   chercher « skip QoS operations for idle-only domains » : vérifier si la
   série a été intégrée ou a une version plus récente, et répondre à la
   dernière.
2. Répondre à tous, en texte brut, avec
   [`kernel/upstream/pmdomain-tested-by-reply.txt`](../../kernel/upstream/pmdomain-tested-by-reply.txt)
   (en anglais), ton nom et ton adresse dedans. Depuis un client mail, ou
   avec `git send-email --in-reply-to=<Message-ID>` (le Message-ID est sur
   la page de lore, `b4 mbox <Message-ID>` télécharge le fil).
3. Envoyer 0004 seul, dans `linux-pm` :

   ```sh
   git fetch origin && git checkout -b rockchip-pd-clk origin/next
   git am -3 "$REPO"/kernel/patches/0004-*.patch
   git log -1 --format=%B | sed '/^Upstream-Status:/d' | git commit --amend --reset-author -s -F -
   ./scripts/checkpatch.pl --strict -g HEAD
   git format-patch -1 -o ../rockchip-pd-clk
   ./scripts/get_maintainer.pl ../rockchip-pd-clk/*.patch
   ```

   Sous le `---` du fichier du patch, ajouter une ligne avec le lien du fil
   de l'étape 2 et une pour la transparence, par exemple « Prepared with an
   AI coding assistant; tested on two NanoPi Zero2 boards. » Puis
   `git send-email` à Ulf Hansson, Heiko Stübner et aux listes que donne
   `get_maintainer.pl`.

### Après l'envoi

Envoyer les liens de lore.kernel.org : le `Upstream-Status:` de chaque
patch devient `Submitted <lien>`, puis `Backport <commit>` une fois
intégré, et le patch disparaît quand `LINUX_VERSION` le contient.

## Patch 0001 : PCIe pour le port M.2

**État :** `Pending`. Il passe `checkpatch.pl --strict` (à part la ligne
`Signed-off-by` manquante, voir plus bas) et la vérification des bindings du
device tree (`kernel/test/dtbs-check.sh`, lancée aussi par la CI).

**Avant d'envoyer :**

1. **Testé sur ZP2**, avec une RTL8822CE dans le port M.2, en six
   démarrages : le lien monte (Gen 1 x1), `lspci` montre la carte
   (`[10ec:c822]`), `rtw88_8822ce` charge son firmware et crée `wlp1s0`, et
   un scan trouve 17 réseaux en 2,4 et 5 GHz. La Gen 1 est la limite de la
   carte elle-même (`LnkCap` 2,5 GT/s). Les mainteneurs demandent sur quoi
   un patch a été testé : le dire dans une ligne `Tested-by:` ou sous le
   `---`.
2. **Le rebaser sur l'arbre Rockchip**, pas sur la 7.3 : dans Linux 7.4, les
   parties communes des cartes NanoPi sont passées dans
   `rk3528-nanopi.dtsi`. Le nœud PCIe reste dans `rk3528-nanopi-zero2.dts`
   (les NanoPi NEO3 Plus et R28S utilisent le PCIe pour autre chose). Arbre :
   `git://git.kernel.org/pub/scm/linux/kernel/git/mmind/linux-rockchip.git`,
   branche `for-next`.
3. **Le signer soi-même.** `Signed-off-by: Ton Nom <toi@example.org>`
   certifie le [Developer's Certificate of Origin][dco] ; seule la personne
   qui envoie le patch peut l'ajouter. Ajouter des lignes `Tested-by:` pour
   ceux qui l'ont testé. Retirer notre ligne `Upstream-Status:`, qui sert au
   suivi de ce dépôt, pas à l'amont.

**Envoyer :**

```sh
./scripts/checkpatch.pl --strict 0001-*.patch
./scripts/get_maintainer.pl 0001-*.patch
git send-email --to=heiko@sntech.de \
  --cc=linux-rockchip@lists.infradead.org \
  --cc=devicetree@vger.kernel.org \
  --cc=linux-arm-kernel@lists.infradead.org \
  --cc=linux-kernel@vger.kernel.org \
  --cc=robh@kernel.org --cc=krzk+dt@kernel.org --cc=conor+dt@kernel.org \
  0001-*.patch
```

`b4 prep` / `b4 send` fait la même chose plus simplement. La liste à la date
de Linux 7.3, d'après `get_maintainer.pl` : Heiko Stübner (Rockchip), Rob
Herring, Krzysztof Kozlowski et Conor Dooley (device tree), et les listes
ci-dessus.

## Patches 0002–0004 : domaines d'alimentation Rockchip

**État :** `Pending`. 0002 et 0003 suivent le correctif proposé sur
linux-rockchip en mars 2026 pour le même plantage de la NanoPi Zero2 (série
« pmdomain/rockchip: skip QoS ... », deux patches, pas intégrée à la date de
Linux 7.4-rc5) ; 0004 corrige l'avertissement `clk_put` vu dans le même log.
Une fois l'image corrigée démarrée sur la carte, le plus utile en amont est
une réponse `Tested-by:` sur ce fil, avec la carte et la version du noyau,
plutôt qu'une deuxième série ; 0004 peut partir seul aux mêmes destinataires
plus Ulf Hansson (`get_maintainer.pl` liste les mainteneurs pmdomain).

### Deux correctifs candidats, comparés sur la carte

Le fil amont ([linux-rockchip, avril 2026][thread]) propose deux façons
d'éviter le plantage, toutes deux avec « ignorer les domaines qui doivent
attendre » (notre 0003) :

| Image | Patch 0002                                              | Proposé par     |
| ----- | ------------------------------------------------------- | --------------- |
| A     | `rockchip_pd_power()` laisse tranquilles les domaines « repos seulement » | Daniel Bozeman |
| B     | `GENPD_FLAG_NO_STAY_ON` seulement sur les domaines avec interrupteur ou bit d'état, ce qui annule le changement de comportement du commit `2bc12a8199a0` | Jonas Karlman |

A se construit depuis `kernel/patches/` ; B remplace par
`kernel/patches-alt/no-stay-on/` :

```sh
mkdir -p out-b && cp -r out/u-boot out-b/
KERNEL_PATCHES_ALT=kernel/patches-alt/no-stay-on OUT_DIR=out-b ./kernel/build.sh
OUT_DIR=out-b ./rootfs/build.sh && sudo OUT_DIR=out-b ./image/mk-image.sh
```

Celle qui démarre (ou les deux) va dans le rapport sur le fil : la carte, la
version du noyau, le plantage sans correctif, et le résultat de chacune.

**Sur la carte (2026-12-03) :** les deux passent le plantage. Avec l'une ou
l'autre, le noyau continue jusqu'à l'initramfs et la LED rouge se met à
battre, là où `7.3.7-2` mourait dans le pilote des domaines d'alimentation.
La suite du démarrage (réseau, PCIe, Wi-Fi) attendait un correctif sans
rapport, chez nous (la console,
[ADR 0004](../adr/0004-a-console-without-a-debug-uart.md), en anglais). Avec
lui, A et B démarrent tous deux Debian jusqu'au réseau dans les quatre
variantes du diagnostic : le rapport peut partir.

À signaler sur le fil : avec « ignorer les domaines qui doivent attendre »,
PD_GPU n'est jamais enregistré. Il attend parce que le CRU, un
`builtin_platform_driver`, démarre après le pilote des domaines
d'alimentation, et fw_devlink ne peut pas ordonner les deux (« Failed to
create device link ... for .../power-domain@4 » : le consommateur de
l'horloge est un nœud enfant, pas un périphérique). Rien ne le retente :
`lima ff700000.gpu` échoue avec -110 après le délai des probes différés, et
`sync_state()` reste en attente. Sans conséquence sur une carte sans écran,
mais le domaine devrait revenir une fois le CRU présent.

[thread]: https://ratatoskr.run/linux-rockchip/2026/04/3492434/t

## Patch 0005 : la phase d'échantillonnage par défaut de la microSD

**État :** `Pending`, dans les paquets `7.3.7-5`. Il ajoute
`rockchip,default-sample-phase = <270>;` au nœud `&sdmmc` de la carte.

**Pourquoi :** quand le réglage (tuning) SDR104 trouve que toutes les phases
d'échantillonnage passent, `dw_mmc-rockchip` affiche « All phases work,
using default phase » et prend la valeur par défaut du device tree, 90°
venant de `rk3528.dtsi`. Avec une SanDisk Extreme 32 Go le réglage finit
souvent là, et 90° échoue alors en charge : une lecture de 1 Gio s'est
arrêtée après 8 Mio, avec 27 nouveaux réglages et 10 réinitialisations de la
carte. Le jeu de diagnostic `sdphase` a démarré la même carte avec 180°,
225°, 270° et 315° par défaut : les quatre lisent 1 Gio sans erreur (56 à
69 Mo/s). Les fenêtres que le réglage a trouvées, avec cette carte et une
Samsung EVO Plus 32 Go, étaient centrées entre 241° et 281° ; 270° est dans
toutes et n'a pas besoin de l'élément de retard fin. Résultats dans
[materiel.md](materiel.md#testé-sur-une-carte).

**Avant d'envoyer :**

1. **Testé avec `7.3.7-5`** sur ZP1 avec C1 : SDR104 55 et 68 Mo/s, SDR50
   47 Mo/s, sans erreur (le message du patch le dit) ; sur ZP2 avec C1 :
   SDR104 55–68 Mo/s, SDR50 43–47 Mo/s, sans erreur, en dix démarrages ;
   et sur ZP1 avec C2, dont le réglage trouve une fenêtre et choisit sa
   propre phase (242° et 245° en SDR104, 110° en SDR50) : 58–60 Mo/s, sans
   erreur, le patch ne la change donc pas. Une carte dont toutes les phases
   marchent, comme C1, est ce pour quoi le patch existe ; C2 ne peut pas
   arriver à 270° sans la forcer.
2. **Le rebaser sur l'arbre Rockchip** (`for-next`, comme 0001) : dans 7.4
   les parties communes des NanoPi sont passées dans `rk3528-nanopi.dtsi`.
   Garder la propriété dans `rk3528-nanopi-zero2.dts` tant qu'elle n'est pas
   testée sur les autres cartes qui partagent ce fichier : la bonne phase
   dépend du routage de la carte.
3. **Le signer soi-même** et retirer la ligne `Upstream-Status:`, comme
   pour 0001.

**Envoi :** les mêmes destinataires que 0001 (`get_maintainer.pl` donne la
même liste pour le `.dts` de la carte). Utile, sous le `---` : le noyau du
fabricant n'a pas ce problème parce que son `rockchip,use-v2-tuning` garde
la phase de U-Boot ; et une question aux mainteneurs MMC (Jaehoon Chung,
Shawn Lin, Ulf Hansson) : « All phases work » doit-il vraiment revenir à une
phase fixe à 150 MHz, où une fenêtre aussi large a peu de chances d'être
réelle ?

**Après l'envoi :** passer le `Upstream-Status:` du patch à
`Submitted <lien vers le fil sur lore.kernel.org>` ; une fois intégré, à
`Backport <commit>`, puis le supprimer quand `LINUX_VERSION` le contient.

[dco]: https://docs.kernel.org/process/submitting-patches.html#sign-your-work-the-developer-s-certificate-of-origin
