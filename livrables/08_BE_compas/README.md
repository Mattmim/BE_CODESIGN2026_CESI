# BE : acquisition du cap (boussole CMPS03 / CMPS10)

> Cahier des charges (spécification 5) : module `gestion_compas` qui mesure le signal PWM d'une boussole CMPS03 ou CMPS10 et donne le cap en degrés sur 9 bits, en mode monocoup ou continu (rafraîchi toutes les secondes), plus une interface Avalon à deux registres pour l'intégrer au SOPC.

| Entrée / sortie | Rôle |
|---|---|
| `clk_50M` | horloge 50 MHz |
| `raz_n` | reset actif à 0 : initialise le circuit |
| `in_pwm_compas` | signal PWM de la boussole, durée à 1 de 1 ms à 36,9 ms |
| `continu` | 0 : mode monocoup ; 1 : mode continu, donnée rafraîchie toutes les secondes |
| `start_stop` | en monocoup, 1 démarre une acquisition ; 0 remet `data_valid` à 0 |
| `data_valid` | 1 lorsqu'une mesure est valide ; remis à 0 quand `start_stop` passe à 0 |
| `out_1s` | top seconde (contrôle, normalement pas utilisé) |
| `data_compas` | cap en degrés, codé sur 9 bits |

| Registre | Adresse (mot / octet) | Bits |
|---|---|---|
| `config` | 0 / +0 | b2 = `start_stop`, b1 = `continu`, b0 = `raz_n` |
| `compas` | 1 / +4 | b9 = `data_valid`, b8..b0 = `data_compas` |

*État : VHDL, testbenchs (simulés avec GHDL), top-level, broches et deux programmes C (vérifiés sur PC avec un modèle du matériel) prêts. Composant ajouté à `mon_sopc` par Matteo le 17/12 (Address Map ci-dessous). Reste à faire : simulation ModelSim, génération et compilation, test sur carte (tableaux à compléter).*

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/gestion_compas.vhd`](src/gestion_compas.vhd) | Partie fonctionnelle : mesure de l'impulsion, modes, top seconde |
| [`src/avalon_compas.vhd`](src/avalon_compas.vhd) | Composant Avalon : registres `config` et `compas` + instance de `gestion_compas`. **Les deux fichiers vont dans le Component Editor.** |
| [`tb/TB_gestion_compas.vhd`](tb/TB_gestion_compas.vhd) | Testbench du module, avec une boussole simulée (run 2800 us) |
| [`tb/TB_avalon_compas.vhd`](tb/TB_avalon_compas.vhd) | Testbench du composant : joue le rôle du Nios II sur le bus (run 1400 us) |
| [`src/sopc_be.vhd`](src/sopc_be.vhd) | Top-level du BE : `mon_sopc` avec `avalon_pwm_0` et `avalon_compas_0`, mode test par SW0 |
| [`src/sopc_be_pins.tcl`](src/sopc_be_pins.tcl) | Broches DE10-Nano |
| [`soft/test_cap_boucle/test_cap_boucle.c`](soft/test_cap_boucle/test_cap_boucle.c) | Test **sans boussole** : la PWM du FPGA simule la boussole (SW0 = 1) |
| [`soft/cap/cap.c`](soft/cap/cap.c) | Lecture du cap de la vraie boussole, rose des vents sur les LEDs (SW0 = 0) |
| [`schemas/schema_gestion_compas.png`](schemas/schema_gestion_compas.png) | Schéma bloc du module `gestion_compas` (aussi en `.svg`), sur le modèle du schéma du tableau ([`schema_tableau_cap.png`](schemas/schema_tableau_cap.png)) |
| [`schemas/schema_avalon_compas.png`](schemas/schema_avalon_compas.png) | Schéma bloc du composant (aussi en `.svg`) |
| [`schemas/mae_gestion_compas.png`](schemas/mae_gestion_compas.png) | Machine à états (aussi en `.svg`) |

## Le signal de la boussole

D'après la documentation du constructeur (Devantech), [CMPS03](../../Doc/CMPS03%20documentation.pdf) (copie dans [`Doc/`](../../Doc/), brochage dans [`Doc/CMPS03.png`](../../Doc/CMPS03.png)) comme [CMPS10](https://embdev.net/attachment/633682/CMPS10.pdf) (la copie [`Doc/CMPS10 Serial documentation.pdf`](../../Doc/CMPS10%20Serial%20documentation.pdf) ne décrit que le mode série) :

- la sortie PWM est à 1 pendant **1 ms (0°) à 36,99 ms (359,9°)** : **100 µs par degré, plus 1 ms de décalage** ;
- elle reste ensuite à 0 pendant **65 ms** : une période dure de 66 à 102 ms ;
- la CMPS03 s'alimente en **5 V** (25 mA nominal) ; la CMPS10 de 3,6 V à 5 V.

Donc **cap = (durée à 1 − 1 ms) / 100 µs**. À 50 MHz, 100 µs = 5000 cycles d'horloge.

## Fonctionnement de `gestion_compas`

![Schéma bloc de gestion_compas](schemas/schema_gestion_compas.png)

### Comparaison avec le schéma du tableau

![Schéma du tableau (cap.vhd)](schemas/schema_tableau_cap.png)

| Schéma du tableau | Module réalisé | Bilan |
|---|---|---|
| Entrées `clk_50M`, `raz_n`, `in_pwm_compas`, `continu`, `start_stop` | les mêmes, mêmes noms | conforme |
| Sorties `data_valid` et `data_compas` (9 bits) | les mêmes, `data_compas[8..0]` | conforme |
| Une MAE dans le bloc | MAE etat1 … etat4, plus la synchronisation, le top seconde, la mesure et la mémorisation du cap autour | conforme (détail en plus) |
| Fichier `cap.vhd` | `gestion_compas.vhd`, entité `gestion_compas` (nom du cahier des charges) | nom différent |
| Pas de sortie `out_1s` | sortie `out_1s` (top seconde), demandée par le cahier des charges ; reliée à GPIO_0[2] pour l'oscilloscope | en plus |

- **Synchronisation** : `in_pwm_compas` vient de l'extérieur, sans rapport avec l'horloge. Il passe par 2 bascules avant d'être utilisé, puis une troisième bascule sert à détecter les fronts. `start_stop` est aussi mémorisé pour détecter ses fronts.
- **Top seconde** : un compteur de 0 à `N_1S − 1` (50 000 000 cycles) donne une impulsion d'un cycle chaque seconde, `top_1s`, recopiée sur `out_1s`.
- **Mesure** : pendant l'impulsion, un pré-diviseur compte 5000 cycles (100 µs) et incrémente `nb_pas` à chaque tour. Il démarre à 2500 (la moitié) au front montant : `nb_pas` est ainsi **arrondi au pas le plus proche** au lieu d'être tronqué. À la fin de l'impulsion, `data_compas = nb_pas − 10` (on retire la 1 ms), borné entre 0 et 359.
- **Front montant obligatoire** : une acquisition attend toujours le front montant de l'entrée. Si elle démarre au milieu d'une impulsion, celle-ci est ignorée et c'est la suivante qui est mesurée (sinon on mesurerait un cap trop petit).
- **Impulsion anormale** : au-delà de 511 pas (51,1 ms), la mesure est abandonnée et l'ancienne valeur est gardée.

### Machine à états

Même convention qu'à l'exercice 5 : états `etat1` à `etat4`, `ep` (état présent) et `es` (état suivant), et un signal `etat` (1 à 4) à afficher dans ModelSim.

![Machine à états de gestion_compas](schemas/mae_gestion_compas.png)

| État | Rôle | Sortie vers |
|---|---|---|
| `etat1` attente | attend le top seconde (continu) ou le passage à 1 de `start_stop` (monocoup) | `etat2` |
| `etat2` attente front | prépare la mesure (`prediv` = N/2, `nb_pas` = 0), attend le front montant de l'entrée | `etat3` ; `etat1` si abandon |
| `etat3` mesure | compte les pas de 100 µs tant que l'entrée est à 1 | `etat4` à la fin de l'impulsion ; `etat1` si abandon ou impulsion trop longue |
| `etat4` fin | mémorise le cap, `data_valid` = 1 (un cycle) | `etat1` |

### Modes et `data_valid`

| Situation | Comportement |
|---|---|
| `raz_n` = 0 | tout est remis à 0 (cap, `data_valid`, top seconde, machine à états) |
| Mode continu (`continu` = 1) | une acquisition à chaque top seconde ; le cap est mis à jour à la fin de chaque mesure ; `data_valid` passe à 1 à la première mesure et y reste |
| Mode monocoup (`continu` = 0) | une acquisition quand `start_stop` **passe** à 1 ; `data_valid` = 0 pendant la mesure, 1 à la fin ; pour une nouvelle mesure, remettre `start_stop` à 0 puis à 1 |
| `start_stop` passe à 0 | `data_valid` = 0 ; en monocoup, une mesure en cours est abandonnée |
| Durée d'une mesure | après le déclenchement : attente du front montant (jusqu'à 102 ms) + impulsion (jusqu'à 37 ms), soit **140 ms au plus** |

Choix faits là où le cahier des charges ne précise pas :

- en monocoup, l'acquisition part sur le **front montant** de `start_stop` (et non sur le niveau), sinon le module referait des mesures tant que `start_stop` reste à 1. `data_valid` est remis à 0 au départ, pour que le programme sache que la valeur lue est bien la nouvelle ;
- en continu, `data_valid` reste à 1 : la valeur lue est toujours la dernière mesure complète, le registre n'est jamais à moitié mis à jour ;
- le registre `compas` est indiqué R/W, mais son contenu vient de la boussole : une écriture à l'adresse 1 est **sans effet** ;
- `out_1s` est une impulsion d'un cycle (20 ns) chaque seconde, visible à l'oscilloscope sur GPIO_0[2] ;
- `raz_n` est le bit 0 de `config`. Au reset du système, `config` = 0 : le module reste à l'arrêt tant que le programme n'a pas écrit b0 = 1.

### Valeurs à écrire dans `config`

| `config` | b2 `start_stop` | b1 `continu` | b0 `raz_n` | Effet |
|---|---|---|---|---|
| 0 | 0 | 0 | 0 | module à l'arrêt (remis à 0) |
| 3 | 0 | 1 | 1 | mode continu |
| 1 | 0 | 0 | 1 | monocoup, en attente ; remet `data_valid` à 0 après une mesure |
| 5 | 1 | 0 | 1 | monocoup : démarre une mesure |

Lecture de `compas` : `cap = valeur & 0x1FF`, `valide = (valeur >> 9) & 1`. Exemple : 0x27B = 1 0111 1011 → valide, cap 123.

## Simulation

### Temps réduits pour la simulation

| Paramètre (`generic`) | Valeur réelle (carte) | Valeur en simulation |
|---|---|---|
| `N_100US` : cycles pour 1 degré | 5000 cycles = 100 µs | 10 cycles = 200 ns |
| `N_1S` : cycles pour 1 seconde | 50 000 000 cycles = 1 s | 25 000 cycles = 500 µs |
| Boussole simulée (testbench) | 1 ms + cap × 100 µs, puis 65 ms à 0 | (10 + cap) × 200 ns, puis 130 µs à 0 |

La boussole du testbench utilise la même échelle que le module : le cap mesuré doit être exactement le cap simulé. L'horloge reste à 20 ns.

### `TB_gestion_compas` (run 2800 us)

Résultats obtenus avec GHDL (à retrouver dans ModelSim ; ajouter `i1/etat`, `i1/nb_pas` et `i1/top_1s`) :

| Instant | Scénario | Résultat |
|---|---|---|
| 0 à 100 ns | `raz_n` = 0 | tout à 0 |
| 500,09 µs | top seconde (mode continu, cap simulé 90) | `etat` = 2, puis mesure de l'impulsion 603-623 µs |
| 623,07 µs | | **`data_compas` = 90**, `data_valid` = 1 |
| 700 µs | cap simulé 270 | |
| 1000,09 µs | top seconde | mesure de l'impulsion 1125-1181 µs → **270** à 1181,07 µs |
| 1250 µs | passage en monocoup, cap simulé 45 | pas de mesure au top de 1500 µs |
| 1350 µs | `start_stop` = 1 | `data_valid` = 0, impulsion 1452-1463 µs → **45** et `data_valid` = 1 à 1463,07 µs |
| 1650 µs | `start_stop` = 0 | `data_valid` = 0 |
| 1750 µs | cap simulé 359, `start_stop` = 1 | une impulsion est déjà commencée (1734 µs) : elle est ignorée ; mesure de la suivante (1937,8-2011,6 µs) → **359** à 2011,67 µs |
| 2050 µs | `start_stop` = 0 | `data_valid` = 0 |
| 2100 µs | retour en continu, cap simulé 0 | top de 2500 µs → **0** et `data_valid` = 1 à 2539,67 µs |

Le cap apparaît 70 ns (3,5 cycles) après la fin de l'impulsion : 2 bascules de synchronisation, puis `etat3` → `etat4` → mémorisation.

Vérifié aussi par un testbench provisoire (non livré) : impulsions décalées de ±4 cycles (40 % d'un pas) toujours mesurées au bon degré pour 0, 1, 17, 180, 358 et 359 ; impulsion de 600 pas rejetée, ancienne valeur gardée.

### `TB_avalon_compas` (run 1400 us)

| Instant | Accès du processeur | `readdata` |
|---|---|---|
| 60 ns | écriture `config` = 3 (continu) | |
| 656 µs | (mesure du cap simulé 123) | |
| 700 µs | lecture `compas` puis `config` | **0x27B** (valide, 123), puis 3 |
| 800 µs | écriture `config` = 1 (monocoup), cap simulé 200 | |
| 850 µs | écriture `config` = 5 (`start_stop` = 1) | `data_valid` passe à 0, mesure à 984,67 µs |
| 1100 µs | lecture `compas` | **0x2C8** (valide, 200) |
| 1150 µs | écriture `config` = 1 | `data_valid` = 0 |
| 1200 µs | écriture de 0x3FF à l'adresse 1, puis lecture | **0x0C8** : l'écriture est sans effet, cap 200 non valide |
| 1300 µs | écriture `config` = 0 (`raz_n` = 0) | cap remis à 0 |

Une simulation provisoire **PWM → compas** (sortie de `avalon_pwm` reliée à l'entrée de `avalon_compas`, comme avec SW0 = 1 sur la carte) relit aussi exactement 0, 45, 90, 180, 270 et 359.

## Intégration dans Platform Designer

![Schéma bloc de avalon_compas](schemas/schema_avalon_compas.png)

On ajoute le composant au même système `mon_sopc` (projet `sopc_computer`), qui contient déjà `avalon_pwm_0`. Copier `avalon_compas.vhd` et `gestion_compas.vhd` dans le dossier du projet.

### Component Editor

IP Catalog > **New…**, comme pour `avalon_pwm` :

1. *Component Type* : *Name* **`avalon_compas`**.
2. *Files* : dans *Synthesis Files*, ajouter **les deux fichiers** `avalon_compas.vhd` et `gestion_compas.vhd`, puis *Analyze Synthesis Files*. Choisir **`avalon_compas`** comme *Top-level File* (attribut *Top-level File* sur la ligne d'`avalon_compas.vhd`, si l'éditeur ne l'a pas fait).
3. *Parameters* : `N_100US` = 5000 et `N_1S` = 50000000 apparaissent. Garder ces valeurs (ce sont celles de la carte).
4. *Signals & Interfaces* : arriver à ce rangement.

| Interface | Type | Signaux (*Signal Type*) |
|---|---|---|
| `clock` | Clock Input | `clk` (`clk`) |
| `reset` | Reset Input | `reset_n` (`reset_n`) |
| `avalon_slave_0` | Avalon Memory Mapped Slave | `address`, `chipselect`, `readdata`, `write_n`, `writedata` |
| `conduit_end` | Conduit | `in_pwm_compas` (**`in_pwm`**, Input), `out_1s` (**`out_1s`**, Output) |

   - Comme pour `avalon_pwm`, l'éditeur range sans doute `in_pwm_compas` et `out_1s` dans `avalon_slave_0` avec un type Avalon erroné : **<<add interface>>** > *Conduit*, y glisser les deux signaux, et taper leurs *Signal Type* : `in_pwm` et `out_1s` (deux noms différents, obligatoire dans un même conduit).
   - `avalon_slave_0` : *Associated Clock* = `clock`, **Associated Reset = `reset`**.
   - `conduit_end` et `reset` : *Associated Clock* = `clock` si demandé.
5. 0 erreur, puis *Finish* > *Yes, Save* (`avalon_compas_hw.tcl`).

### Système `mon_sopc`

1. Double-clic sur `avalon_compas` > *Finish* : instance **`avalon_compas_0`** (nom à garder : il donne `AVALON_COMPAS_0_BASE`).
2. Connexions : `clk_0.clk` → `clock` ; `clk_0.clk_reset` et `cpu.debug_reset_request` → `reset` ; `cpu.data_master` → `avalon_slave_0`.
3. Colonne *Export* de `avalon_compas_0.conduit_end` : taper **`compas`** (et non le nom proposé, voir l'erreur 12002 de la partie 3). Ports générés : `compas_in_pwm` et `compas_out_1s`.
4. *Assign Base Addresses*, 0 erreur, File > Save, **Generate HDL**. Vérifier dans `mon_sopc/mon_sopc_inst.vhd` les ports `compas_in_pwm`, `compas_out_1s` et `pwm_export`. Relever l'*Address Map*.

Address Map relevé (17/12) :

![Address Map avec avalon_compas_0](captures/platform_designer_address_map.png)

| Composant | Adresses | Avant le BE (partie 3) |
|---|---|---|
| `avalon_compas_0.avalon_slave_0` | 0x11000 - 0x1100F (config 0x11000, compas 0x11004) | absent |
| `leds.s1` | 0x11010 - 0x1101F | 0x11010 |
| `boutons.s1` | 0x11020 - 0x1102F | 0x11020 |
| `avalon_pwm_0.avalon_slave_0_1` | 0x11030 - 0x1103F | **0x11000** |
| `sysid.control_slave` | 0x11040 - 0x11047 | 0x11030 |
| `jtag_uart.avalon_jtag_slave` | 0x11048 - 0x1104F | 0x11038 |
| `cpu.debug_mem_slave` | 0x10800 - 0x10FFF | inchangé |
| `onchip_ram.s1` | 0x8000 - 0xCFFF | inchangé |

`avalon_compas_0` a pris la place de `avalon_pwm_0` : les programmes utilisent les noms de `system.h` (`AVALON_PWM_0_BASE`, `AVALON_COMPAS_0_BASE`…), il suffit donc de **regénérer le BSP**, aucune adresse n'est écrite en dur.

### Quartus

1. Ajouter [`src/sopc_be.vhd`](src/sopc_be.vhd) au projet, **Set as Top-Level Entity**, et retirer `sopc_pwm.vhd` du projet (sa déclaration de `mon_sopc` n'a pas les ports `compas_…`). Garder `sopc_compteur.sdc`.
2. Broches : Tools > Tcl Scripts > [`src/sopc_be_pins.tcl`](src/sopc_be_pins.tcl) > Run. Nouvelles broches :

| Port | Signal de la carte | Broche | Rôle |
|---|---|---|---|
| `sw0` | SW0 | PIN_Y24 | 1 = mode test : la PWM du FPGA remplace la boussole |
| `compas_pwm` | GPIO_0[1], JP1 broche 2 | PIN_E8 | entrée PWM de la boussole |
| `gpio_1s` | GPIO_0[2], JP1 broche 3 | PIN_W12 | top seconde (oscilloscope) |
| `gpio_pwm` | GPIO_0[0], JP1 broche 1 | PIN_V12 | sortie PWM (inchangé) |

   Les 8 LEDs reviennent au PIO `leds` (LED7 n'est plus reliée à la PWM) : le programme y affiche la rose des vents.
3. Compiler, relever les ressources (comparer avec la partie 3), programmer le `.sof`.

### Branchement de la boussole

| CMPS03 (broche) | DE10-Nano |
|---|---|
| 1 : +5 V | JP1 broche 11 (5 V) |
| 9 : 0 V | JP1 broche 12 (GND) |
| 4 : PWM | **pont diviseur** : 1,8 kΩ en série vers JP1 broche 2 (GPIO_0[1]), 3,3 kΩ de GPIO_0[1] à la masse |
| 2 : SCL et 3 : SDA | reliées au +5 V par des résistances de tirage d'environ 47 kΩ (le module n'en a pas ; la documentation le demande quand l'I2C n'est pas utilisé) |
| 5 : Calibrating | non connectée (sortie à 0 pendant l'étalonnage ; on peut y mettre une LED vers le +5 V avec 390 Ω) |
| 6 : Calibrate | non connectée (résistance de tirage sur le module ; sert seulement à l'étalonnage) |
| 7 et 8 | non connectées (inutilisées, résistances de tirage sur le module) |

**Attention** : la sortie PWM de la CMPS03 monte à 5 V, alors que les broches du FPGA sont en 3,3 V (3.3-V LVTTL). Le pont diviseur donne 5 × 3,3 / (1,8 + 3,3) = 3,24 V. Sans lui, on risque d'abîmer le FPGA. La CMPS10 demande au moins 3,6 V : elle s'alimente aussi en 5 V (JP1 broche 11), donc même pont diviseur ; voir sa documentation pour le brochage et le choix du mode PWM.

## Logiciel

Comme pour la partie 3 : après la génération, **Nios II > Generate BSP** sur `hello_world_small_bsp` (sinon `AVALON_COMPAS_0_BASE` est inconnu), coller le programme dans `hello_world_small.c`, enregistrer, *Build*, programmer le `.sof`, *Run As*.

### Test sans boussole : [`test_cap_boucle.c`](soft/test_cap_boucle/test_cap_boucle.c) (SW0 = 1)

Avec SW0 = 1, le top-level relie dans le FPGA la sortie de `avalon_pwm_0` à l'entrée de `avalon_compas_0`. Le programme règle la PWM comme une boussole (période 100 ms, `duty` = (10 + cap) × 5000 cycles), puis compare le cap mesuré au cap émis :

1. mode continu : 0, 45, 90, 135, 180, 225, 270, 315, 359 degrés, 1,5 s par cap (au moins un top seconde et une impulsion complète après chaque changement) ;
2. mode monocoup : cap 123, `config` = 5, attente de `data_valid` (500 ms au plus), lecture, `config` = 1, vérification que `data_valid` = 0.

Console attendue : une ligne `emis = …, mesure = …, valid = 1  OK` par cap, puis `Fin du test : 0 erreur(s)`. Les LEDs suivent la rose des vents.

### Lecture du cap : [`cap.c`](soft/cap/cap.c) (SW0 = 0, boussole branchée)

| Action | Effet |
|---|---|
| Démarrage | mode continu : le cap s'affiche à chaque changement (au plus une fois par seconde) |
| KEY0 (relâché) | bascule continu / monocoup |
| KEY1 (relâché), en monocoup | une mesure : `config` = 5, attente de `data_valid`, lecture, `config` = 1 |

Console : `cap = 123 degres (SE)`. LEDs : une seule allumée, la direction la plus proche (LED0 = N, LED1 = NE, LED2 = E, LED3 = SE, LED4 = S, LED5 = SO, LED6 = O, LED7 = NO ; chaque secteur fait 45°, centré sur sa direction).

Les deux programmes ont été vérifiés sur PC (gcc) avec un modèle en C du composant (registres, top seconde, durée de mesure) : le test en boucle donne 0 erreur, et le scénario de `cap.c` (caps 10, 100, 200 en continu, mesures monocoup à 300 et 45, retour en continu à 350) affiche les bons caps et les bonnes LEDs.

## Test sur carte

### `test_cap_boucle` (SW0 = 1)

| Essai | Attendu | Observé |
|---|---|---|
| Mode continu, 9 caps | `emis` = `mesure`, `valid = 1`, `OK` | *à compléter* |
| Mode monocoup, cap 123 | mesure en moins de 140 ms, `OK`, puis `valid = 0` | *à compléter* |
| Bilan | `0 erreur(s)` | *à compléter* |
| Oscilloscope GPIO_0[2] | une impulsion de 20 ns par seconde | *à compléter* |

### `cap` (SW0 = 0, boussole)

| Essai | Attendu | Observé |
|---|---|---|
| Boussole vers le nord | cap proche de 0, LED0 | *à compléter* |
| Rotation lente d'un tour | le cap augmente de 0 à 359 dans le sens horaire, la LED allumée tourne | *à compléter* |
| Monocoup (KEY0 puis KEY1) | une mesure par appui | *à compléter* |
| Oscilloscope sur GPIO_0[1] | impulsion de 1 ms + cap × 100 µs toutes les 66 à 102 ms | *à compléter* |

## Problèmes possibles

| Symptôme | Cause et solution |
|---|---|
| Component Editor : *Interface with writeresponsevalid requires response signal*, *must have an associated reset* | Mêmes erreurs qu'à la partie 3 : `in_pwm_compas` et `out_1s` à mettre dans un *Conduit* (types `in_pwm` et `out_1s`), *Associated Reset* = `reset` sur `avalon_slave_0`. |
| Component Editor : `gestion_compas` introuvable à l'analyse | `gestion_compas.vhd` n'est pas dans les *Synthesis Files* : l'ajouter à côté d'`avalon_compas.vhd`. |
| Quartus : `compas_in_pwm` n'existe pas dans `u0` (erreur 12002) | Export du conduit non renommé en `compas`, ou *Signal Types* différents : voir les noms réels dans `mon_sopc_inst.vhd`. |
| Quartus : *Port "in_pwm" does not exist in macrofunction "avalon_compas_0"* + `compas_in_pwm` / `compas_out_1s` absents de `u0` (rencontré le 17/12) | Dans le conduit, la colonne **Name** a été changée en `in_pwm` (le port VHDL s'appelle `in_pwm_compas`) et les *Signal Types* sont restés `beginbursttransfer` / `writeresponsevalid_n` : `mon_sopc_inst.vhd` montrait `compas_beginbursttransfer` et `compas_writeresponsevalid_n`. Correction : dans `avalon_compas_hw.tcl`, `add_interface_port conduit_end in_pwm_compas in_pwm Input 1` et `add_interface_port conduit_end out_1s out_1s Output 1` (ou la même chose dans le Component Editor : *Name* = nom VHDL, *Signal Type* = `in_pwm` / `out_1s`), puis File > Refresh System, Generate HDL, recompiler. |
| `AVALON_COMPAS_0_BASE` inconnu | BSP non regénéré (Nios II > Generate BSP). Les soulignements rouges seuls viennent de l'indexeur d'Eclipse (*Index > Rebuild*). |
| `valid` reste à 0 | `config` b0 (`raz_n`) à 0, pas de signal sur l'entrée (SW0 = 0 sans boussole, ou PWM arrêtée avec SW0 = 1), ou boussole mal alimentée. Vérifier GPIO_0[1] à l'oscilloscope. |
| Cap faux ou qui saute avec la vraie boussole | Boussole non étalonnée ou près d'objets métalliques / de la carte ; la CMPS03 s'étalonne avec sa broche 6 (procédure dans sa documentation). |
