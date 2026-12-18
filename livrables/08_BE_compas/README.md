# BE : acquisition du cap (boussole CMPS03 simulée par la PWM)

> Cahier des charges (spécification 5) : module `gestion_compas` qui mesure le signal PWM d'une boussole CMPS03 ou CMPS10 et donne le cap en degrés sur 9 bits, en mode monocoup ou continu (rafraîchi toutes les secondes), plus une interface Avalon à deux registres pour l'intégrer au SOPC.

> **Nous n'avons pas la boussole** : elle est **simulée par le générateur PWM de la partie 3** (`avalon_pwm_0`), réglé pour produire exactement le signal décrit dans la datasheet de la CMPS03 (voir [La boussole simulée par la PWM](#la-boussole-simulée-par-la-pwm)). Le module `gestion_compas` mesure ce signal comme il mesurerait la vraie boussole.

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

*État : VHDL, testbenchs (simulés avec GHDL et `TB_gestion_compas` avec ModelSim, y compris la chaîne PWM → mesure avec le signal de la datasheet), top-level, broches et deux programmes C (vérifiés sur PC avec un modèle du matériel) prêts. Composant ajouté à `mon_sopc` par Matteo le 17/12 (Address Map ci-dessous), système généré et projet compilé (ressources dans la partie Quartus). **Testé sur carte (17-18/12)** : oscilloscope et console conformes pour 0, 180, 250 et 350°. Reste en option : simulation ModelSim de `TB_avalon_compas`, essais monocoup et SW0 = 0 avec le fil (lignes à compléter).*

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/gestion_compas.vhd`](src/gestion_compas.vhd) | Partie fonctionnelle : mesure de l'impulsion, modes, top seconde |
| [`src/avalon_compas.vhd`](src/avalon_compas.vhd) | Composant Avalon : registres `config` et `compas` + instance de `gestion_compas`. **Les deux fichiers vont dans le Component Editor.** |
| [`tb/TB_gestion_compas.vhd`](tb/TB_gestion_compas.vhd) | Testbench du module, avec une boussole simulée (run 2800 us) |
| [`tb/sim_gestion_compas.do`](tb/sim_gestion_compas.do) | Script ModelSim : compile, simule et affiche les chronogrammes de `TB_gestion_compas` (dont la MAE) |
| [`tb/TB_avalon_compas.vhd`](tb/TB_avalon_compas.vhd) | Testbench du composant : joue le rôle du Nios II sur le bus (run 1400 us) |
| [`src/sopc_be.vhd`](src/sopc_be.vhd) | Top-level du BE : `mon_sopc` avec `avalon_pwm_0` (boussole simulée) et `avalon_compas_0` ; SW0 = 1 : liaison interne, SW0 = 0 : par un fil |
| [`src/sopc_be_pins.tcl`](src/sopc_be_pins.tcl) | Broches DE10-Nano |
| [`soft/boussole_simulee/boussole_simulee.c`](soft/boussole_simulee/boussole_simulee.c) | **Programme principal** : KEY0 / KEY1 font tourner la boussole simulée, le cap mesuré s'affiche (console + rose des vents sur les LEDs), continu ou monocoup |
| [`soft/test_cap_boucle/test_cap_boucle.c`](soft/test_cap_boucle/test_cap_boucle.c) | Test automatique : 9 caps en continu + 1 en monocoup, cap émis comparé au cap mesuré |
| [`schemas/schema_gestion_compas.png`](schemas/schema_gestion_compas.png) | Schéma bloc du module `gestion_compas` (aussi en `.svg`), sur le modèle du schéma du tableau ([`schema_tableau_cap.png`](schemas/schema_tableau_cap.png)) |
| [`schemas/schema_avalon_compas.png`](schemas/schema_avalon_compas.png) | Schéma bloc du composant (aussi en `.svg`) |
| [`schemas/mae_gestion_compas.png`](schemas/mae_gestion_compas.png) | Machine à états (aussi en `.svg`) |

## Le signal de la boussole

D'après la documentation du constructeur (Devantech), [CMPS03](../../Doc/CMPS03%20documentation.pdf) (copie dans [`Doc/`](../../Doc/), brochage dans [`Doc/CMPS03.png`](../../Doc/CMPS03.png)) comme [CMPS10](https://embdev.net/attachment/633682/CMPS10.pdf) (la copie [`Doc/CMPS10 Serial documentation.pdf`](../../Doc/CMPS10%20Serial%20documentation.pdf) ne décrit que le mode série) :

- la sortie PWM est à 1 pendant **1 ms (0°) à 36,99 ms (359,9°)** : **100 µs par degré, plus 1 ms de décalage** ;
- elle reste ensuite à 0 pendant **65 ms** : une période dure de 66 à 102 ms ;
- la CMPS03 s'alimente en **5 V** (25 mA nominal) ; la CMPS10 de 3,6 V à 5 V.

Donc **cap = (durée à 1 − 1 ms) / 100 µs**. À 50 MHz, 100 µs = 5000 cycles d'horloge.

### La boussole simulée par la PWM

Le générateur `avalon_pwm` de la partie 3 met sa sortie à 1 pendant `duty` cycles, puis à 0 jusqu'à la fin de la période de `freq + 1` cycles. Pour reproduire la datasheet, le programme écrit :

- **`duty` = 50 000 + cap × 5000** (1 ms + cap × 100 µs à 1) ;
- **`freq` = `duty` + 3 250 000 − 1** (puis 65 ms à 0 : la période vaut 65 ms + l'impulsion, comme la vraie boussole).

| Cap simulé | `duty` | `freq` | À 1 | À 0 | Période |
|---|---|---|---|---|---|
| 0° | 50 000 | 3 299 999 | 1 ms | 65 ms | 66 ms |
| 90° | 500 000 | 3 749 999 | 10 ms | 65 ms | 75 ms |
| 180° | 950 000 | 4 199 999 | 19 ms | 65 ms | 84 ms |
| 359° | 1 845 000 | 5 094 999 | 36,9 ms | 65 ms | 101,9 ms |

La datasheet donne une résolution de 0,1° (10 µs) ; le cap du cahier des charges est en degrés entiers sur 9 bits, donc la boussole simulée avance par degrés entiers et le module arrondit au degré le plus proche.

Vérifié en simulation (GHDL, `avalon_pwm` relié à `avalon_compas`, temps divisés par 500) avec ce signal : 0, 45, 90, 180, 270, 359, 10, 350, 123 et 0° émis, les mêmes caps mesurés, `data_valid` = 1, y compris quand la période change d'un cap à l'autre.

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

### Conformité au cahier des charges

Relecture point par point du cahier des charges (17/12) avec le code de [`gestion_compas.vhd`](src/gestion_compas.vhd) et les simulations (temps de `TB_gestion_compas`, réduits).

| Cahier des charges | Réalisation | Vérifié par | Bilan |
|---|---|---|---|
| `clk_50M` : horloge 50 MHz | tous les process sur `rising_edge(clk_50M)` ; generics 5000 cycles = 100 µs, 50 000 000 cycles = 1 s | calcul, compilation (marge 10,77 ns) | conforme |
| `raz_n` : reset actif à 0, initialise le circuit | reset asynchrone de tous les process : `ep` = etat1, cap = 0, `data_valid` = 0, compteurs à 0 | `TB_avalon_compas` (`config` = 0 à 1300 µs → lecture 0) | conforme |
| `in_pwm_compas` : durée de 1 ms à 36,9 ms | 2 bascules de synchronisation, mesure par pas de 100 µs arrondie, cap = pas − 10 borné de 0 à 359 ; au-delà de 51,1 ms : rejet | TB : 90, 270, 45, 359, 0 mesurés exactement ; impulsions ±4 cycles, 600 pas rejetés | conforme |
| `continu` = 1 : donnée rafraîchie toutes les secondes | une acquisition à chaque top seconde, cap mis à jour en fin de mesure (≤ 140 ms après le top) | TB : tops à 500 et 1000 µs, cap 90 à 623 µs, 270 à 1181 µs | conforme |
| `continu` = 0 : mode monocoup | aucune mesure sans demande de `start_stop` | TB : 1250-1350 µs, pas de mesure | conforme |
| `start_stop` = 1 démarre une acquisition (monocoup) | démarrage sur le **passage** à 1 : une mesure par demande | TB : `start_stop` = 1 à 1350 µs → 45 à 1463 µs | conforme (choix : front et non niveau, sinon mesures en boucle tant que `start_stop` = 1) |
| `start_stop` = 0 remet `data_valid` à 0 | sur le passage à 0, `data_valid` ← 0 ; en monocoup, une mesure en cours est abandonnée | TB : 1650 et 2050 µs, `data_valid` = 0 | conforme |
| `data_valid` = 1 quand une mesure est valide | passe à 1 en etat4 (fin d'impulsion complète) ; en continu reste à 1 | TB : 623, 1463, 2011 µs | conforme |
| `data_valid` remis à 0 quand `start_stop` passe à 0 | idem ligne `start_stop` = 0 (dans les deux modes) | TB | conforme |
| `out_1s` : top seconde de contrôle | impulsion d'un cycle chaque seconde, sortie sur GPIO_0[2] | TB : tops à 500,09 et 1000,09 µs | conforme |
| `data_compas` : cap réel en degrés sur 9 bits | `data_compas[8..0]`, 0 à 359 ; garde la dernière mesure | TB, boucle PWM → mesure (10 caps) | conforme |
| Registres Avalon : `config` (b2, b1, b0) en 0, `compas` (b9, b8..b0) en 1 | `avalon_compas.vhd`, adresses 0x11000 et 0x11004 | `TB_avalon_compas` (0x27B, 0x2C8…), Address Map | conforme |

## Simulation

### Temps réduits pour la simulation

| Paramètre (`generic`) | Valeur réelle (carte) | Valeur en simulation |
|---|---|---|
| `N_100US` : cycles pour 1 degré | 5000 cycles = 100 µs | 10 cycles = 200 ns |
| `N_1S` : cycles pour 1 seconde | 50 000 000 cycles = 1 s | 25 000 cycles = 500 µs |
| Boussole simulée (testbench) | 1 ms + cap × 100 µs, puis 65 ms à 0 | (10 + cap) × 200 ns, puis 130 µs à 0 |

La boussole du testbench utilise la même échelle que le module : le cap mesuré doit être exactement le cap simulé. L'horloge reste à 20 ns.

### `TB_gestion_compas` (run 2800 us)

Dans ModelSim : mettre `gestion_compas.vhd`, `TB_gestion_compas.vhd` et [`tb/sim_gestion_compas.do`](tb/sim_gestion_compas.do) dans le même dossier, File > Change Directory vers ce dossier, puis taper `do sim_gestion_compas.do` dans le Transcript. Le script compile, lance la simulation, affiche les entrées, la MAE (`i1/ep` avec le nom des états, `i1/etat` en nombre, `i1/nb_pas`, `i1/top_1s`) et les sorties (`data_compas` en décimal), puis fait `run 2800 us`. etat4 ne dure qu'un cycle (20 ns) : zoomer sur la fin d'une impulsion pour le voir.

Résultats obtenus avec GHDL (à retrouver dans ModelSim) :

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

**Simulation ModelSim (Matteo, 17/12)** : `do sim_gestion_compas.do`, run 2800 us.

![Simulation ModelSim de TB_gestion_compas](captures/modelsim_TB_gestion_compas.png)

| Ce qu'on lit sur la capture | Attendu | Bilan |
|---|---|---|
| `top_1s` : 5 impulsions (500, 1000, 1500, 2000, 2500 µs) | une par « seconde » de 500 µs | conforme |
| `front_montant` à chaque début d'impulsion de la boussole, ignoré en etat1 | la mesure ne part qu'au front qui suit le déclenchement | conforme |
| Continu, cap 90 : etat1 → 2 → 3 → 4 → 1 après le top de 500 µs, `nb_pas` = 100, **`data_compas` = 90**, `data_valid` = 1 | 90 à 623 µs | conforme |
| Cap 270 : mesure après le top de 1000 µs, `nb_pas` = 280, **270** | 270 à 1181 µs | conforme |
| `continu` = 0 à 1250 µs, cap 45 : rien au top de 1500 µs | pas de mesure sans `start_stop` | conforme |
| `start_stop` = 1 à 1350 µs : `data_valid` tombe à 0, `nb_pas` = 55, **45**, `data_valid` = 1 | 45 à 1463 µs | conforme |
| `start_stop` = 0 à 1650 µs | `data_valid` = 0 | conforme |
| Cap 359, `start_stop` = 1 à 1750 µs : etat2 dure jusqu'au front suivant, `nb_pas` = 369, **359** | impulsion commencée ignorée, 359 à 2011 µs | conforme |
| `start_stop` = 0 à 2050 µs, puis continu et cap 0 | `data_valid` = 0, puis **0** et `data_valid` = 1 après le top de 2500 µs (`nb_pas` = 10) | conforme |

Les résultats ModelSim sont identiques à ceux de GHDL. Mesures au curseur faites en zoomant : un tour de `prediv` (0 à 9) dure 200 ns entre deux fronts (fronts à 1 136 950 et 1 137 150 ns, `nb_pas` 60 → 61), soit 100 µs sur la carte ; l'écart de 10 entre `nb_pas` et `data_compas` est la 1 ms de décalage de la boussole.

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
| `sw0` | SW0 | PIN_Y24 | 1 : boussole simulée reliée en interne ; 0 : entrée cap prise sur GPIO_0[1] |
| `compas_pwm` | GPIO_0[1], JP1 broche 2 | PIN_E8 | entrée cap (fil depuis JP1 broche 1 quand SW0 = 0) |
| `gpio_1s` | GPIO_0[2], JP1 broche 3 | PIN_W12 | top seconde (oscilloscope) |
| `gpio_pwm` | GPIO_0[0], JP1 broche 1 | PIN_V12 | sortie de la boussole simulée (PWM, inchangé) |

   Les 8 LEDs reviennent au PIO `leds` (LED7 n'est plus reliée à la PWM) : le programme y affiche la rose des vents.
3. Compiler, relever les ressources (comparer avec la partie 3), programmer le `.sof`.

Compilation réussie le 17/12 à 14:12 (top-level `sopc_be`, Quartus 18.1 Lite, `output_files/sopc_computer.sof`) :

| Ressource | Exercice 6 | BE (exo 6 + `avalon_pwm_0` + `avalon_compas_0`) |
|---|---|---|
| Logique (ALM) | 714 | **896** / 41 910 (2 %) |
| Registres | 976 | **1243** |
| Broches | 11 | **15** / 314 (5 %) : + `sw0`, `compas_pwm`, `gpio_pwm`, `gpio_1s` |
| Mémoire | 175 104 bits, 37 M10K | 175 104 bits, 37 M10K (inchangé : RAM du Nios II) |
| DSP, PLL | 0 | 0 |
| Timing `clk` (*Slow 1100mV 100C*, setup) | Fmax 110,53 MHz | marge de **10,77 ns** sur 20 ns (≈ 108 MHz), aucune violation (TNS = 0) |

Par rapport à l'exercice 6 : + 182 ALM et + 267 registres. Environ 99 bascules viennent d'`avalon_pwm` (partie 3) et environ 70 d'`avalon_compas` (compteurs `cpt_1s` 26 bits, `prediv` 13 bits, `nb_pas` 9 bits, cap 9 bits, `config` 3 bits, bascules de synchronisation, machine à états) ; le reste vient de l'interconnexion Avalon générée par Platform Designer pour les deux esclaves en plus (décodage d'adresses, adaptateurs).

### Liaison boussole simulée → entrée cap

| SW0 | Liaison | À brancher |
|---|---|---|
| 1 | dans le FPGA : `pwm_export` → `compas_in_pwm` | rien |
| 0 | par l'extérieur : GPIO_0[0] → GPIO_0[1] | un fil (Dupont femelle-femelle) entre **JP1 broche 1 et JP1 broche 2**, voisines sur le connecteur ([`pinout PWm.png`](../07_PWM_avalon/captures/pinout%20PWm.png)) |

Les deux broches sont en 3,3 V : pas d'adaptation. SW0 = 0 avec le fil montre que le signal sort vraiment de la carte, comme celui d'une boussole branchée. Oscilloscope : boussole simulée sur JP1 broche 1, top seconde sur JP1 broche 3, masse sur JP1 broche 12 ou 30.

### Annexe : avec une vraie CMPS03 (non disponible)

D'après [`Doc/CMPS03.png`](../../Doc/CMPS03.png) et la datasheet :

| CMPS03 (broche) | DE10-Nano |
|---|---|
| 1 : +5 V | JP1 broche 11 (5 V) |
| 9 : 0 V | JP1 broche 12 (GND) |
| 4 : PWM | **pont diviseur** : 1,8 kΩ en série vers JP1 broche 2 (GPIO_0[1]), 3,3 kΩ de GPIO_0[1] à la masse ; SW0 = 0 |
| 2 : SCL et 3 : SDA | reliées au +5 V par des résistances de tirage d'environ 47 kΩ (la datasheet le demande quand on utilise la PWM) |
| 5, 6, 7, 8 | non connectées (5 : indicateur d'étalonnage ; 6 : étalonnage, résistance de tirage sur le module ; 7 et 8 inutilisées) |

La sortie PWM de la CMPS03 monte à 5 V alors que le FPGA est en 3,3 V : le pont diviseur ramène 5 V à 5 × 3,3 / (1,8 + 3,3) = 3,24 V. Le programme `boussole_simulee.c` resterait utilisable pour lire le cap (sans tenir compte du cap simulé).

## Logiciel

Comme pour la partie 3 : après la génération, **Nios II > Generate BSP** sur `hello_world_small_bsp` (sinon `AVALON_COMPAS_0_BASE` est inconnu), coller le programme dans `hello_world_small.c`, enregistrer, *Build*, programmer le `.sof`, *Run As*.

### Programme principal : [`boussole_simulee.c`](soft/boussole_simulee/boussole_simulee.c)

Au démarrage : boussole simulée à 0°, module en mode continu (`config` = 3).

| Action | Effet |
|---|---|
| KEY0 (appui puis relâchement) | la boussole tourne de +10° : `boussole simulee : 10 degres` |
| KEY1 (appui puis relâchement) | la boussole tourne de −10° (0 → 350) |
| KEY0 + KEY1 ensemble | bascule continu / monocoup |
| Mode continu | le cap mesuré s'affiche dès qu'il change (une mesure par seconde) : `  cap mesure = 10 degres (N)` |
| Mode monocoup | une mesure après chaque rotation : `config` = 5, attente de `data_valid`, lecture, `config` = 1 ; durée affichée (140 ms au plus : attente du front montant + impulsion) |

LEDs : une seule allumée, la direction la plus proche du cap mesuré (LED0 = N, LED1 = NE, LED2 = E, LED3 = SE, LED4 = S, LED5 = SO, LED6 = O, LED7 = NO ; secteurs de 45° centrés sur chaque direction).

### Test automatique : [`test_cap_boucle.c`](soft/test_cap_boucle/test_cap_boucle.c)

Même boussole simulée ; le programme compare le cap mesuré au cap émis :

1. mode continu : 0, 45, 90, 135, 180, 225, 270, 315, 359 degrés, 1,5 s par cap (au moins un top seconde et une impulsion complète après chaque changement) ;
2. mode monocoup : cap 123, `config` = 5, attente de `data_valid` (500 ms au plus), lecture, `config` = 1, vérification que `data_valid` = 0.

Console attendue : une ligne `emis = …, mesure = …, valid = 1  OK` par cap, puis `Fin du test : 0 erreur(s)`.

Les deux programmes ont été vérifiés sur PC (gcc) avec un modèle en C du matériel (registres, top seconde, durée de mesure) : le test automatique donne 0 erreur ; `boussole_simulee.c` (KEY0, KEY0, KEY1, KEY1, KEY1, puis monocoup, KEY0, retour en continu, KEY0) affiche 0, 10, 20, 10, 0, 350, 350, 0, 10° mesurés, égaux aux caps simulés.

## Test sur carte

### `test_cap_boucle` (SW0 = 1, ou SW0 = 0 avec le fil)

| Essai | Attendu | Observé |
|---|---|---|
| Mode continu, 9 caps | `emis` = `mesure`, `valid = 1`, `OK` | *à compléter* |
| Mode monocoup, cap 123 | mesure en moins de 140 ms, `OK`, puis `valid = 0` | *à compléter* |
| Bilan | `0 erreur(s)` | *à compléter* |
| Oscilloscope GPIO_0[2] | une impulsion de 20 ns par seconde | *à compléter* |

### `boussole_simulee`

| Essai | Attendu | Observé |
|---|---|---|
| Démarrage (SW0 = 1) | `cap mesure = 0 degres (N)`, LED0 | `boussole simulee : 0 degres`, `cap mesure = 0 degres (N)` : conforme |
| 9 appuis sur KEY0 | cap simulé et mesuré 90, `(E)`, LED2 | *à compléter* |
| KEY1 depuis 0 | 350, `(N)` | `cap mesure = 350 degres (N)` : conforme |
| KEY0 + KEY1, puis rotations | `mode monocoup`, une mesure par appui, en 140 ms au plus | *à compléter* |
| SW0 = 0 sans fil | plus de nouvelle mesure (monocoup : `pas de mesure`) | *à compléter* |
| SW0 = 0 avec le fil JP1 1 → 2 | mêmes résultats qu'avec SW0 = 1 | *à compléter* |
| Oscilloscope JP1 broche 1 (boussole simulée) | largeur = 1 ms + cap × 100 µs, période = largeur + 65 ms | conforme, voir ci-dessous |

**Signal de la boussole simulée à l'oscilloscope** (Keysight DSOX1202G, voie 1 sur GPIO_0[0], 17/12) :

| Cap simulé | Largeur attendue | Largeur mesurée | Période attendue | Période mesurée | Fréquence mesurée | Cap retrouvé = (largeur − 1 ms) / 100 µs | Cap mesuré par le FPGA (console Nios II) |
|---|---|---|---|---|---|---|---|
| 0° | 1 ms | **1,00 ms** | 66 ms | **66,00 ms** | 15,152 Hz | 0° | **0 (N)** |
| 180° | 19 ms | **19,00 ms** | 84 ms | **84,00 ms** | 11,905 Hz | 180° | **180 (S)** |
| 250° | 26 ms | **26,00 ms** | 91 ms | **91,00 ms** | 10,989 Hz | 250° | **250 (O)** |
| 350° | 36 ms | **36,00 ms** | 101 ms | **101,00 ms** | 9,901 Hz | 350° | **350 (N)** |

Le générateur PWM reproduit exactement le signal de la datasheet de la CMPS03 : l'impulsion vaut 1 ms + cap × 100 µs, et le signal reste toujours 65 ms à 0 (période − largeur = 65,00 ms dans les quatre cas). Pour retrouver le cap, il faut donc **retirer la 1 ms de décalage** puis diviser par 100 µs : c'est le calcul `cap = nb_pas − 10` de `gestion_compas` (10 pas de 100 µs = 1 ms).

| Cap 0° | Cap 180° |
|---|---|
| ![Cap 0](captures/oscilloscope_cap_000.png) | ![Cap 180](captures/oscilloscope_cap_180.png) |
| **Cap 250°** | **Cap 350°** |
| ![Cap 250](captures/oscilloscope_cap_250.png) | ![Cap 350](captures/oscilloscope_cap_350.png) |

**Console Nios II correspondante** (programme `boussole_simulee`, 18/12) : le cap mesuré par `avalon_compas_0` est égal au cap simulé dans les quatre cas, et la direction affichée est la bonne (0 et 350 → N, 180 → S, 250 → O).

| 0° | 180° | 250° | 350° |
|---|---|---|---|
| ![Console cap 0](captures/console_cap_000.png) | ![Console cap 180](captures/console_cap_180.png) | ![Console cap 250](captures/console_cap_250.png) | ![Console cap 350](captures/console_cap_350.png) |

**Bilan du test sur carte** : la chaîne complète fonctionne. Le Nios II règle la PWM (boussole simulée), le signal sort sur GPIO_0[0] conforme à la datasheet, `gestion_compas` le mesure et le Nios II relit dans le registre `compas` le même cap que celui qu'il a simulé.

## Problèmes possibles

| Symptôme | Cause et solution |
|---|---|
| Component Editor : *Interface with writeresponsevalid requires response signal*, *must have an associated reset* | Mêmes erreurs qu'à la partie 3 : `in_pwm_compas` et `out_1s` à mettre dans un *Conduit* (types `in_pwm` et `out_1s`), *Associated Reset* = `reset` sur `avalon_slave_0`. |
| Component Editor : `gestion_compas` introuvable à l'analyse | `gestion_compas.vhd` n'est pas dans les *Synthesis Files* : l'ajouter à côté d'`avalon_compas.vhd`. |
| Quartus : `compas_in_pwm` n'existe pas dans `u0` (erreur 12002) | Export du conduit non renommé en `compas`, ou *Signal Types* différents : voir les noms réels dans `mon_sopc_inst.vhd`. |
| Quartus : *Port "in_pwm" does not exist in macrofunction "avalon_compas_0"* + `compas_in_pwm` / `compas_out_1s` absents de `u0` (rencontré le 17/12) | Dans le conduit, la colonne **Name** a été changée en `in_pwm` (le port VHDL s'appelle `in_pwm_compas`) et les *Signal Types* sont restés `beginbursttransfer` / `writeresponsevalid_n` : `mon_sopc_inst.vhd` montrait `compas_beginbursttransfer` et `compas_writeresponsevalid_n`. Correction : dans `avalon_compas_hw.tcl`, `add_interface_port conduit_end in_pwm_compas in_pwm Input 1` et `add_interface_port conduit_end out_1s out_1s Output 1` (ou la même chose dans le Component Editor : *Name* = nom VHDL, *Signal Type* = `in_pwm` / `out_1s`), puis File > Refresh System, Generate HDL, recompiler. |
| `AVALON_COMPAS_0_BASE` inconnu | BSP non regénéré (Nios II > Generate BSP). Les soulignements rouges seuls viennent de l'indexeur d'Eclipse (*Index > Rebuild*). |
| Build : `make[1]: *** [public.mk] Error 1` et `[../hello_world_small_bsp/-recurs-make-lib] Error 2`, plus `alt_u32` / `alt_u8` non résolus (rencontré le 17/12) | Le BSP datait d'avant l'ajout de `avalon_compas_0` (son `system.h` n'avait pas `AVALON_COMPAS_0_BASE` et gardait `AVALON_PWM_0_BASE` = 0x11000) alors que `mon_sopc.sopcinfo` avait changé. Generate BSP, Project > Clean, Build, puis programmer le nouveau `.sof` avant *Run As*. |
| Après Generate BSP, il ne reste que des *Semantic Error* (`alt_u32`, `alt_u8` non résolus) (rencontré le 17/12) | Erreurs de l'indexeur seulement : le `.elf` est bien produit. Vérifier surtout que le code collé est **enregistré** (Ctrl+S, plus d'astérisque sur l'onglet) : sinon c'est l'ancien programme qui est compilé. Puis Index > Rebuild, ou *Proceed* au lancement. |
| `valid` reste à 0 | `config` b0 (`raz_n`) à 0, ou pas de signal sur l'entrée : SW0 = 0 sans le fil entre JP1 broches 1 et 2, ou PWM arrêtée (`control` ≠ 3). Vérifier JP1 broche 1 à l'oscilloscope. |
| Avec une vraie boussole : cap faux ou qui saute | Boussole non étalonnée ou près d'objets métalliques / de la carte ; la CMPS03 s'étalonne avec sa broche 6 (procédure dans sa documentation). |
