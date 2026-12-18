# BE : acquisition de la vitesse du vent (anémomètre simulé par une PWM)

> Cahier des charges (spécification 3, « circuit acquisition vitesse vent ») : module `gestion_anemometre` qui mesure le signal de fréquence variable d'un anémomètre (0 à 250 Hz) et donne la vitesse du vent codée sur 8 bits, en mode monocoup ou continu (rafraîchie toutes les secondes), plus une interface Avalon à deux registres pour l'intégrer au SOPC, à côté de l'acquisition du cap ([`08_BE_compas`](../08_BE_compas/)).

> **Nous n'avons pas d'anémomètre** : comme la boussole, il est **simulé par le générateur PWM de la partie 3**. Le générateur `avalon_pwm_0` fabrique déjà le signal de la boussole : on ajoute donc **une deuxième instance, `avalon_pwm_1`**, réglée en signal carré de 0 à 250 Hz (voir [L'anémomètre simulé par la PWM](#lanémomètre-simulé-par-la-pwm)). Les deux capteurs simulés fonctionnent en même temps.

| Entrée / sortie | Rôle |
|---|---|
| `clk_50M` | horloge 50 MHz |
| `raz_n` | reset actif à 0 : initialise le circuit |
| `in_freq_anemometre` | signal de fréquence variable, de 0 à 250 Hz |
| `continu` | 0 : mode monocoup ; 1 : mode continu, donnée rafraîchie toutes les secondes |
| `start_stop` | en monocoup, 1 démarre une acquisition ; 0 remet `data_valid` à 0 |
| `data_valid` | 1 lorsqu'une mesure est valide ; remis à 0 quand `start_stop` passe à 0 |
| `data_anemometre` | vitesse du vent codée sur 8 bits (fréquence en Hz) |

| Registre | Adresse (mot / octet) | Bits |
|---|---|---|
| `config` | 0 / +0 | b2 = `start_stop`, b1 = `continu`, b0 = `raz_n` |
| `code` | 1 / +4 | b9 = `data_valid`, b7..b0 = `data_anemometre` (b8 = 0) |

*État : VHDL, testbenchs (simulés avec GHDL, y compris la chaîne PWM → mesure), script ModelSim, top-level, broches, deux programmes C (vérifiés sur PC avec un modèle du matériel), schémas et guide prêts. Reste à faire par Matteo : Component Editor et `mon_sopc` (ajout de `avalon_pwm_1` et `avalon_anemometre_0`), compilation, captures ModelSim, test sur carte (tableaux à compléter).*

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/gestion_anemometre.vhd`](src/gestion_anemometre.vhd) | Partie fonctionnelle : fréquencemètre (porte de 1 s), modes, `data_valid` |
| [`src/avalon_anemometre.vhd`](src/avalon_anemometre.vhd) | Composant Avalon : registres `config` et `code` + instance de `gestion_anemometre`. **Les deux fichiers vont dans le Component Editor.** |
| [`tb/TB_gestion_anemometre.vhd`](tb/TB_gestion_anemometre.vhd) | Testbench du module, avec un anémomètre simulé (run 3700 us) |
| [`tb/sim_gestion_anemometre.do`](tb/sim_gestion_anemometre.do) | Script ModelSim : compile, simule et affiche les chronogrammes de `TB_gestion_anemometre` (dont la MAE) |
| [`tb/TB_avalon_anemometre.vhd`](tb/TB_avalon_anemometre.vhd) | Testbench du composant : joue le rôle du Nios II sur le bus (run 1700 us) |
| [`src/sopc_be_anemometre.vhd`](src/sopc_be_anemometre.vhd) | Top-level du BE complet : `mon_sopc` avec la boussole (`avalon_pwm_0` + `avalon_compas_0`) et l'anémomètre (`avalon_pwm_1` + `avalon_anemometre_0`) ; SW1 = 1 : liaison interne, SW1 = 0 : par un fil |
| [`src/sopc_be_anemometre_pins.tcl`](src/sopc_be_anemometre_pins.tcl) | Broches DE10-Nano (celles du BE boussole + `sw1`, `gpio_vent`, `vent_freq`) |
| [`soft/anemometre_simule/anemometre_simule.c`](soft/anemometre_simule/anemometre_simule.c) | **Programme principal** : KEY0 / KEY1 font varier le vent simulé de ± 10 Hz, la mesure s'affiche (console + binaire sur les LEDs), continu ou monocoup |
| [`soft/test_vent_boucle/test_vent_boucle.c`](soft/test_vent_boucle/test_vent_boucle.c) | Test automatique : 9 fréquences en continu, 1 en monocoup, 1 hors plage ; fréquence émise comparée à la mesure |
| [`schemas/schema_gestion_anemometre.png`](schemas/schema_gestion_anemometre.png) | Schéma bloc du module (aussi en `.svg`) |
| [`schemas/schema_avalon_anemometre.png`](schemas/schema_avalon_anemometre.png) | Schéma bloc du composant (aussi en `.svg`) |
| [`schemas/mae_gestion_anemometre.png`](schemas/mae_gestion_anemometre.png) | Machine à états (aussi en `.svg`) |

## Le signal de l'anémomètre

Le cahier des charges donne seulement : **un signal de fréquence variable de 0 à 250 Hz**, la fréquence augmentant avec la vitesse du vent (anémomètre à impulsions : un ou plusieurs contacts par tour). Aucune documentation d'anémomètre n'est fournie (rien dans [`Doc/`](../../Doc/) ni dans le sujet) : ni le modèle, ni sa tension, ni le coefficient entre la fréquence et la vitesse.

Le module mesure donc la **fréquence en Hz**, qui tient sur 8 bits (0 à 250, avec une marge jusqu'à 255) : c'est le « code » de la vitesse. La vitesse en km/h ou en nœuds s'obtient par une multiplication, **vitesse = K × f**, avec le coefficient K de la datasheet du capteur. Cette conversion se fait dans le programme ; tant que le capteur n'est pas connu, les programmes affichent la fréquence.

### Niveau de tension du signal

Comme pour la boussole, on vérifie que le signal peut entrer dans le FPGA sans l'abîmer et qu'il est bien lu.

**Ce que le FPGA accepte** (entrée `vent_freq` sur GPIO_0[5], standard 3.3-V LVTTL comme toutes les broches du projet) :

| Grandeur | Valeur | Source |
|---|---|---|
| Broches du connecteur GPIO 0 (JP1) | « connected directly to the Cyclone V SoC FPGA » : pas de protection sur la carte | [DE10-Nano User Manual](../../Doc/DE10_Nano_User_manual_a_b-1108056.pdf), § 3.6.2 |
| Alimentations disponibles sur JP1 | 5 V (broche 11), 3,3 V (broche 29), masse (broches 12 et 30) | même manuel, figure 3-20 |
| 0 logique reconnu | V<sub>IL</sub> ≤ 0,8 V | [Cyclone V Device Datasheet, *Single-Ended I/O Standards*](https://www.intel.com/content/www/us/en/docs/programmable/683801/current/single-ended-i-o-standards.html), 3.3-V LVTTL |
| 1 logique reconnu | V<sub>IH</sub> ≥ 1,7 V, et **3,6 V au plus** | même tableau |
| Maximum absolu (au-delà : composant détruit) | V<sub>I</sub> = **3,8 V** | [Cyclone V Device Datasheet, *Absolute Maximum Ratings*](https://www.intel.com/content/www/us/en/docs/programmable/683801/current/absolute-maximum-ratings.html) |

**Anémomètre simulé (notre cas)** : le signal sort de `avalon_pwm_1` par GPIO_0[4], une sortie 3.3-V LVTTL du même FPGA (V<sub>OH</sub> ≥ 2,4 V, V<sub>OL</sub> ≤ 0,45 V d'après le même tableau). Le niveau haut (≈ 3,3 V) est au-dessus de 1,7 V et au-dessous de 3,6 V, le niveau bas au-dessous de 0,8 V : **le fil JP1 broche 5 → broche 6 se branche directement, sans adaptation**. Avec SW1 = 1, le signal ne sort même pas du FPGA. À vérifier à l'oscilloscope sur JP1 broche 5 : 0 V / 3,3 V (voir [Test sur carte](#test-sur-carte)).

**Avec un vrai anémomètre** : tout dépend de sa sortie, à lire dans sa datasheet avant de le brancher. Ne **jamais** mettre plus de 3,6 V sur GPIO_0[5] (pas de protection sur la DE10-Nano).

| Sortie de l'anémomètre | Branchement sur la DE10-Nano | Niveau obtenu |
|---|---|---|
| Contact sec (interrupteur à lame souple ILS, le cas des anémomètres à coupelles courants) | résistance de tirage de 10 kΩ entre GPIO_0[5] et le **3,3 V** (JP1 broche 29), contact entre GPIO_0[5] et la masse (broche 30) | 0 V / 3,3 V : direct |
| Collecteur ouvert (capteur à effet Hall, transistor NPN) | même tirage de 10 kΩ vers le **3,3 V**, surtout pas vers le 5 V | 0 V / 3,3 V : direct |
| Sortie active en 5 V | pont diviseur comme pour la boussole : 1,8 kΩ en série, 3,3 kΩ vers la masse | 5 × 3,3 / 5,1 = **3,24 V** |
| Sortie active en 12 V | pont diviseur 10 kΩ en série, 3,3 kΩ vers la masse | 12 × 3,3 / 13,3 = **2,98 V** |
| Sortie en 24 V, ou capteur à isoler | optocoupleur (côté FPGA : tirage vers 3,3 V) | 0 V / 3,3 V |
| Sortie analogique (0-5 V, 4-20 mA) | non compatible : ce module attend une fréquence | — |

Dans tous les cas le niveau haut obtenu est compris entre 1,7 V et 3,6 V. Pour un contact sec, les rebonds du contact seraient comptés comme des fronts : prévoir un filtre, par exemple un condensateur de 22 nF entre l'entrée et la masse (avec le tirage de 10 kΩ : constante de temps 0,22 ms, petite devant les 2 ms d'un demi-signal à 250 Hz), à ajuster avec la datasheet du capteur.

### L'anémomètre simulé par la PWM

Le générateur `avalon_pwm` de la partie 3 met sa sortie à 1 pendant `duty` cycles, puis à 0 jusqu'à la fin de la période de `freq + 1` cycles. Pour un signal carré de f Hz, le programme écrit dans `avalon_pwm_1` :

- **`freq` = 50 000 000 / f − 1** (période de 50 000 000 / f cycles de 20 ns) ;
- **`duty` = (50 000 000 / f) / 2** (rapport cyclique 50 %) ;
- **`control` = 3** ; pour 0 Hz (pas de vent), `control` = 0 : sortie à 0.

| Fréquence simulée | `freq` | `duty` | Période |
|---|---|---|---|
| 1 Hz | 49 999 999 | 25 000 000 | 1 s |
| 10 Hz | 4 999 999 | 2 500 000 | 100 ms |
| 100 Hz | 499 999 | 250 000 | 10 ms |
| 123 Hz | 406 503 | 203 252 | 8,13 ms (123,0001 Hz) |
| 250 Hz | 199 999 | 100 000 | 4 ms |
| 0 Hz | — | — | `control` = 0, sortie à 0 |

Les registres de 32 bits suffisent : la plus grande valeur, 49 999 999 pour 1 Hz, tient sur 26 bits.

## Fonctionnement de `gestion_anemometre`

![Schéma bloc de gestion_anemometre](schemas/schema_gestion_anemometre.png)

Le module est un **fréquencemètre** : il compte les fronts montants de l'entrée pendant une **porte de 1 s**. Le nombre de fronts comptés en 1 s est la fréquence en Hz.

- **Synchronisation** : `in_freq_anemometre` vient de l'extérieur, sans rapport avec l'horloge. Il passe par 2 bascules, puis une troisième sert à détecter le front montant (`front_montant` dure un cycle par période du signal). `start_stop` est aussi mémorisé pour détecter ses fronts. Même montage que pour la boussole.
- **Porte de 1 s** : un compteur `cpt_porte` de 0 à `N_1S − 1` (50 000 000 cycles) ; `fin_porte` = 1 sur le dernier cycle.
- **Comptage** : pendant la porte, `nb_fronts` augmente de 1 à chaque front montant. Il **sature à 255** : un signal de plus de 255 Hz (anormal) donne 255.
- **Mémorisation** : à la fin de la porte, `data_anemometre` = `nb_fronts` et `data_valid` = 1.
- **Pas de trou entre deux portes** : en continu, le cycle de mémorisation compte déjà pour la porte suivante (`cpt_porte` repart à 1, et un front présent sur ce cycle est compté). Chaque porte dure exactement 50 000 000 cycles et aucun front n'est perdu.

**Précision** : 1 Hz (une période de plus ou de moins selon la position des fronts par rapport à la porte). Avec l'anémomètre simulé, dont la période est un nombre entier de cycles, la mesure est exacte pour toutes les fréquences qui divisent 50 000 000 (10, 25, 50, 100, 125, 200, 250 Hz…), et à 1 Hz près pour les autres.

**Après un changement de vent**, la porte en cours compte une partie des fronts à l'ancienne fréquence et une partie à la nouvelle : la première mesure est intermédiaire, la suivante est la bonne (exemple en simulation : 100 Hz puis 250 Hz au milieu de la porte → 189, puis 250). C'est normal pour un fréquencemètre, et le vent réel change de toute façon en continu.

### Machine à états

Même convention que pour la boussole : états `etat1` à `etat3`, `ep` (état présent) et `es` (état suivant), et un signal `etat` (1 à 3) à afficher dans ModelSim.

![Machine à états de gestion_anemometre](schemas/mae_gestion_anemometre.png)

| État | Rôle | Sortie vers |
|---|---|---|
| `etat1` attente | compteurs à 0 ; attend le mode continu ou le passage à 1 de `start_stop` (monocoup) | `etat2` |
| `etat2` comptage | porte ouverte : compte les fronts montants pendant 1 s | `etat3` à la fin de la porte ; `etat1` si abandon |
| `etat3` mémorisation | `data_anemometre` = `nb_fronts`, `data_valid` = 1 (un cycle) | `etat2` en continu (porte suivante) ; `etat1` en monocoup |

Il n'y a que 3 états (4 pour la boussole) : un fréquencemètre n'a pas besoin d'attendre un front pour commencer, la porte peut s'ouvrir à n'importe quel moment.

### Modes et `data_valid`

| Situation | Comportement |
|---|---|
| `raz_n` = 0 | tout est remis à 0 (vitesse, `data_valid`, compteurs, machine à états) |
| Mode continu (`continu` = 1) | portes de 1 s les unes après les autres : une nouvelle mesure **chaque seconde** ; `data_valid` passe à 1 à la première mesure (1 s après le passage en continu) et y reste |
| Mode monocoup (`continu` = 0) | une acquisition quand `start_stop` **passe** à 1 ; `data_valid` = 0 pendant la mesure, 1 à la fin ; pour une nouvelle mesure, remettre `start_stop` à 0 puis à 1 |
| `start_stop` passe à 0 | `data_valid` = 0 ; en monocoup, une mesure en cours est abandonnée |
| Durée d'une mesure monocoup | **1 s** (la porte), plus 2 cycles |

Choix faits là où le cahier des charges ne précise pas (les mêmes que pour la boussole) :

- en monocoup, l'acquisition part sur le **front montant** de `start_stop` (et non sur le niveau), sinon le module referait des mesures tant que `start_stop` reste à 1. `data_valid` est remis à 0 au départ, pour que le programme sache que la valeur lue est bien la nouvelle ;
- en continu, `data_valid` reste à 1 : la valeur lue est toujours la dernière mesure complète ;
- le registre `code` est indiqué R/W, mais son contenu vient de l'anémomètre : une écriture à l'adresse 1 est **sans effet** ;
- b8 de `code` reste à 0 (le cahier des charges place la vitesse en b7..b0 et `valid` en b9) ;
- pas de sortie `out_1s` : le cahier des charges de l'anémomètre n'en demande pas ;
- `raz_n` est le bit 0 de `config`. Au reset du système, `config` = 0 : le module reste à l'arrêt tant que le programme n'a pas écrit b0 = 1.

### Valeurs à écrire dans `config`

| `config` | b2 `start_stop` | b1 `continu` | b0 `raz_n` | Effet |
|---|---|---|---|---|
| 0 | 0 | 0 | 0 | module à l'arrêt (remis à 0) |
| 3 | 0 | 1 | 1 | mode continu |
| 1 | 0 | 0 | 1 | monocoup, en attente ; remet `data_valid` à 0 après une mesure |
| 5 | 1 | 0 | 1 | monocoup : démarre une mesure |

Lecture de `code` : `vitesse = valeur & 0xFF`, `valide = (valeur >> 9) & 1`. Exemple : 0x264 = 10 0110 0100 → valide, 0x64 = 100 Hz.

### Conformité au cahier des charges

| Cahier des charges | Réalisation | Vérifié par | Bilan |
|---|---|---|---|
| `clk_50M` : horloge 50 MHz | tous les process sur `rising_edge(clk_50M)` ; `N_1S` = 50 000 000 cycles = 1 s | calcul | conforme |
| `raz_n` : reset actif à 0, initialise le circuit | reset asynchrone de tous les process : `ep` = etat1, vitesse = 0, `data_valid` = 0, compteurs à 0 | `TB_avalon_anemometre` (`config` = 0 à 1600 µs → lecture 0) | conforme |
| `in_freq_anemometre` : fréquence de 0 à 250 Hz | 2 bascules de synchronisation, comptage des fronts montants pendant 1 s ; au-delà de 255 Hz : saturation à 255 | TB : 100, 250, 40, 0 Hz mesurés exactement, 500 Hz → 255 ; boucle PWM → mesure de 0 à 250 Hz | conforme |
| `continu` = 1 : donnée rafraîchie toutes les secondes | portes de 1 s sans interruption, une mesure par seconde | TB : mesures à 500, 1000, 1500 µs (« secondes » de 500 µs) | conforme |
| `continu` = 0 : mode monocoup | aucune mesure sans demande de `start_stop` ; passer en monocoup abandonne la porte en cours | TB : 1550-1600 µs, pas de mesure | conforme |
| `start_stop` = 1 démarre une acquisition (monocoup) | démarrage sur le **passage** à 1 : une mesure par demande | TB : `start_stop` = 1 à 1600 µs → 40 à 2100 µs | conforme (choix : front et non niveau) |
| `start_stop` = 0 remet `data_valid` à 0 | sur le passage à 0, `data_valid` ← 0 ; en monocoup, une mesure en cours est abandonnée | TB : 2200 et 3100 µs, `data_valid` = 0 ; abandon à 2500 µs | conforme |
| `data_valid` = 1 quand une mesure est valide | passe à 1 en etat3 (fin d'une porte complète) ; en continu reste à 1 | TB : 500, 2100, 3050, 3650 µs | conforme |
| `data_anemometre` : vitesse du vent sur 8 bits | `data_anemometre[7..0]` = fréquence en Hz (0 à 255) ; garde la dernière mesure | TB, boucle PWM → mesure | conforme (conversion en km/h par le programme, coefficient du capteur) |
| Registres Avalon : `config` (b2, b1, b0) en 0, `code` (b9, b7..b0) en 1 | `avalon_anemometre.vhd` | `TB_avalon_anemometre` (0x264, 0x2C8, 0x0C8) | conforme |

## Simulation

### Temps réduits pour la simulation

| Paramètre | Valeur réelle (carte) | Valeur en simulation |
|---|---|---|
| `N_1S` (`generic`) : durée de la porte | 50 000 000 cycles = 1 s | 25 000 cycles = 500 µs |
| Anémomètre simulé (testbench) : f Hz | période 1 s / f (100 Hz → 10 ms) | période 500 µs / f (100 Hz → 5 µs, 250 Hz → 2 µs) |

L'anémomètre du testbench utilise la même échelle que le module : la mesure doit être exactement la fréquence simulée. L'horloge reste à 20 ns.

### `TB_gestion_anemometre` (run 3700 us)

Dans ModelSim : mettre `gestion_anemometre.vhd`, `TB_gestion_anemometre.vhd` et [`tb/sim_gestion_anemometre.do`](tb/sim_gestion_anemometre.do) dans le même dossier, File > Change Directory vers ce dossier, puis taper `do sim_gestion_anemometre.do` dans le Transcript. Le script compile, lance la simulation, affiche les entrées, la MAE (`i1/ep` avec le nom des états, `i1/etat` en nombre, `i1/cpt_porte`, `i1/nb_fronts`, `i1/fin_porte`) et les sorties (`data_anemometre` en décimal), puis fait `run 3700 us`. etat3 ne dure qu'un cycle (20 ns) : zoomer sur la fin d'une porte pour le voir.

Résultats obtenus avec GHDL (à retrouver dans ModelSim) :

| Instant | Scénario | Résultat |
|---|---|---|
| 0 à 100 ns | `raz_n` = 0 | tout à 0 |
| 110 ns | mode continu, 100 Hz | `etat` = 2 : la première porte s'ouvre |
| 500,13 µs | fin de la 1re porte | **`data_anemometre` = 100**, `data_valid` = 1 |
| 700 µs | 250 Hz | |
| 1000,13 µs | fin de la 2e porte (200 µs à 100 Hz + 300 µs à 250 Hz) | **189** (mesure intermédiaire, attendu ≈ 40 + 150) |
| 1500,13 µs | fin de la 3e porte | **250** |
| 1550 µs | passage en monocoup, 40 Hz | la porte en cours est abandonnée (`etat` = 1) |
| 1600 µs | `start_stop` = 1 | `data_valid` = 0, porte 1600-2100 µs |
| 2100,03 µs | | **40**, `data_valid` = 1 |
| 2200 µs | `start_stop` = 0 | `data_valid` = 0 |
| 2250 µs | 500 Hz (hors plage) | |
| 2300 à 2500 µs | `start_stop` = 1 puis 0 avant la fin de la porte | abandon : pas de nouvelle mesure (reste 40) |
| 2550 µs | `start_stop` = 1 | porte 2550-3050 µs |
| 3050,03 µs | | **255** (saturé), `data_valid` = 1 |
| 3100 µs | `start_stop` = 0, plus de vent (0 Hz) | `data_valid` = 0 |
| 3150 µs | retour en continu | porte 3150-3650 µs |
| 3650,03 µs | | **0**, `data_valid` = 1 |

La mesure apparaît 20 ns après la fin de la porte (cycle de mémorisation `etat3`).

**Simulation ModelSim** : *capture à ajouter (Matteo)*.

### `TB_avalon_anemometre` (run 1700 us)

| Instant | Accès du processeur | `readdata` |
|---|---|---|
| 60 ns | écriture `config` = 3 (continu), anémomètre à 100 Hz | |
| 500,11 µs | (fin de la 1re porte) | |
| 700 µs | lecture `code` puis `config` | **0x264** (valide, 100 Hz), puis 3 |
| 800 µs | écriture `config` = 1 (monocoup, la porte en cours est abandonnée), 200 Hz | |
| 850 µs | écriture `config` = 5 (`start_stop` = 1) | `data_valid` passe à 0, mesure à 1350,05 µs |
| 1400 µs | lecture `code` | **0x2C8** (valide, 200 Hz) |
| 1450 µs | écriture `config` = 1 | `data_valid` = 0 |
| 1500 µs | écriture de 0x3FF à l'adresse 1, puis lecture | **0x0C8** : l'écriture est sans effet, 200 Hz non valide |
| 1600 µs | écriture `config` = 0 (`raz_n` = 0) | vitesse remise à 0 (lecture à 1650 µs : 0) |

Une simulation provisoire **PWM → anémomètre** (sortie de `avalon_pwm` reliée à l'entrée de `avalon_anemometre`, comme avec SW1 = 1 sur la carte, même échelle) relit 0, 10, 25, 37, 50, 100, 123, 125, 200 et 250 Hz exactement, 300 Hz → 255, et en monocoup 77 Hz puis `data_valid` = 0 après `config` = 1.

## Intégration dans Platform Designer

![Schéma bloc de avalon_anemometre](schemas/schema_avalon_anemometre.png)

On ajoute deux composants au même système `mon_sopc` (projet `sopc_computer`), qui contient déjà `avalon_pwm_0` et `avalon_compas_0` : **`avalon_pwm_1`** (deuxième générateur, l'anémomètre simulé) et **`avalon_anemometre_0`**. Copier `avalon_anemometre.vhd` et `gestion_anemometre.vhd` dans le dossier du projet.

### Component Editor

IP Catalog > **New…**, comme pour `avalon_compas` :

1. *Component Type* : *Name* **`avalon_anemometre`**.
2. *Files* : dans *Synthesis Files*, ajouter **les deux fichiers** `avalon_anemometre.vhd` et `gestion_anemometre.vhd`, puis *Analyze Synthesis Files*. Choisir **`avalon_anemometre`** comme *Top-level File*.
3. *Parameters* : `N_1S` = 50000000 apparaît. Garder cette valeur (c'est celle de la carte).
4. *Signals & Interfaces* : arriver à ce rangement.

| Interface | Type | Signaux (*Name* → *Signal Type*) |
|---|---|---|
| `clock` | Clock Input | `clk` → `clk` |
| `reset` | Reset Input | `reset_n` → `reset_n` |
| `avalon_slave_0` | Avalon Memory Mapped Slave | `address`, `chipselect`, `readdata`, `write_n`, `writedata` |
| `conduit_end` | Conduit | `in_freq_anemometre` → **`in_freq`**, Input, largeur 1 |

   - L'éditeur range sans doute `in_freq_anemometre` dans `avalon_slave_0` avec un type Avalon erroné : **<<add interface>>** > *Conduit*, y glisser le signal, et taper son *Signal Type* : `in_freq`.
   - Attention à l'erreur rencontrée avec la boussole : on change le **Signal Type**, pas le **Name** (le *Name* doit rester `in_freq_anemometre`, le nom du port VHDL).
   - `avalon_slave_0` : *Associated Clock* = `clock`, **Associated Reset = `reset`**.
   - `conduit_end` et `reset` : *Associated Clock* = `clock` si demandé.
5. 0 erreur, puis *Finish* > *Yes, Save* (`avalon_anemometre_hw.tcl`).

Vérification dans `avalon_anemometre_hw.tcl` : la ligne du conduit doit être `add_interface_port conduit_end in_freq_anemometre in_freq Input 1`.

### Système `mon_sopc`

1. **Deuxième générateur PWM** : dans l'IP Catalog, double-clic sur `avalon_pwm` (le composant de la partie 3) > *Finish* : instance **`avalon_pwm_1`** (nom à garder : il donne `AVALON_PWM_1_BASE`). Connexions comme `avalon_pwm_0` : `clk_0.clk` → `clock` ; `clk_0.clk_reset` et `cpu.debug_reset_request` → `reset` ; `cpu.data_master` → son interface Avalon. Colonne *Export* de son conduit : taper **`pwm_vent`** → port `pwm_vent_export`.
2. **Anémomètre** : double-clic sur `avalon_anemometre` > *Finish* : instance **`avalon_anemometre_0`** (donne `AVALON_ANEMOMETRE_0_BASE`). Mêmes connexions. Colonne *Export* de `conduit_end` : taper **`anemometre`** → port `anemometre_in_freq`.
3. *Assign Base Addresses*, 0 erreur, File > Save, **Generate HDL**. Vérifier dans `mon_sopc/mon_sopc_inst.vhd` les ports `anemometre_in_freq` et `pwm_vent_export`, à côté de `pwm_export`, `compas_in_pwm` et `compas_out_1s`. Relever l'*Address Map* : les adresses peuvent encore bouger, ce n'est pas grave (les programmes utilisent les noms de `system.h`), mais il faudra **regénérer le BSP**.

Address Map relevé : *à compléter (capture)*.

| Composant | Adresses |
|---|---|
| `avalon_anemometre_0.avalon_slave_0` | *à relever* (`config` à +0, `code` à +4) |
| `avalon_pwm_1` | *à relever* |
| `avalon_compas_0`, `avalon_pwm_0`, `leds`, `boutons`, `sysid`, `jtag_uart` | *à relever* |

### Quartus

1. Ajouter [`src/sopc_be_anemometre.vhd`](src/sopc_be_anemometre.vhd) au projet, **Set as Top-Level Entity**, et retirer `sopc_be.vhd` du projet (sa déclaration de `mon_sopc` n'a pas les ports `anemometre_in_freq` et `pwm_vent_export`). Garder `sopc_compteur.sdc`.
2. Broches : Tools > Tcl Scripts > [`src/sopc_be_anemometre_pins.tcl`](src/sopc_be_anemometre_pins.tcl) > Run. Nouvelles broches (celles de la boussole ne changent pas) :

| Port | Signal de la carte | Broche | Rôle |
|---|---|---|---|
| `sw1` | SW1 | PIN_W24 | 1 : anémomètre simulé relié en interne ; 0 : entrée prise sur GPIO_0[5] |
| `gpio_vent` | GPIO_0[4], JP1 broche 5 | PIN_D8 | sortie de l'anémomètre simulé (oscilloscope, fil) |
| `vent_freq` | GPIO_0[5], JP1 broche 6 | PIN_AH13 | entrée anémomètre (fil depuis JP1 broche 5 quand SW1 = 0) |

3. Compiler, relever les ressources (comparer avec le BE boussole : 896 ALM, 1243 registres, 15 broches), programmer le `.sof`.

Compilation : *à compléter*.

| Ressource | BE boussole | BE boussole + anémomètre |
|---|---|---|
| Logique (ALM) | 896 | *à relever* |
| Registres | 1243 | *à relever* (attendu : environ + 99 pour `avalon_pwm_1` et + 52 pour `avalon_anemometre_0`, plus l'interconnexion Avalon) |
| Broches | 15 | **18** : + `sw1`, `gpio_vent`, `vent_freq` |
| Timing `clk` (setup) | marge 10,77 ns | *à relever* |

### Liaison anémomètre simulé → entrée

| SW1 | Liaison | À brancher |
|---|---|---|
| 1 | dans le FPGA : `pwm_vent_export` → `anemometre_in_freq` | rien |
| 0 | par l'extérieur : GPIO_0[4] → GPIO_0[5] | un fil (Dupont femelle-femelle) entre **JP1 broche 5 et JP1 broche 6**, voisines sur le connecteur, comme les broches 1 et 2 de la boussole |

Les deux broches sont en 3,3 V : pas d'adaptation (voir [Niveau de tension du signal](#niveau-de-tension-du-signal)). Oscilloscope : anémomètre simulé sur JP1 broche 5, masse sur JP1 broche 12 ou 30.

## Logiciel

Comme pour la boussole : après la génération, **Nios II > Generate BSP** sur `hello_world_small_bsp` (sinon `AVALON_PWM_1_BASE` et `AVALON_ANEMOMETRE_0_BASE` sont inconnus), coller le programme dans `hello_world_small.c`, **enregistrer** (Ctrl+S), *Build*, programmer le `.sof`, *Run As*.

### Programme principal : [`anemometre_simule.c`](soft/anemometre_simule/anemometre_simule.c)

Au démarrage : anémomètre simulé à 0 Hz, module en mode continu (`config` = 3).

| Action | Effet |
|---|---|
| KEY0 (appui puis relâchement) | le vent simulé augmente de 10 Hz (250 Hz au plus) : `anemometre simule : 10 Hz` |
| KEY1 (appui puis relâchement) | le vent simulé diminue de 10 Hz (0 Hz au moins) |
| KEY0 + KEY1 ensemble | bascule continu / monocoup |
| Mode continu | la mesure s'affiche dès qu'elle change (une mesure par seconde) : `  vent mesure = 10 Hz`. Juste après un changement, une valeur intermédiaire peut s'afficher, puis la bonne |
| Mode monocoup | une mesure après chaque changement : `config` = 5, attente de `data_valid`, lecture, `config` = 1 ; durée affichée (environ 1000 ms) |

LEDs : la mesure en binaire (LED0 = bit 0 … LED7 = bit 7). Exemple : 100 Hz = 0110 0100 → LED6, LED5 et LED2 allumées ; 250 Hz = 1111 1010.

### Test automatique : [`test_vent_boucle.c`](soft/test_vent_boucle/test_vent_boucle.c)

1. mode continu : 0, 10, 25, 50, 100, 125, 150, 200, 250 Hz, 2,2 s par valeur (au moins une porte complète après chaque changement) ;
2. mode monocoup : 123 Hz, `config` = 5, attente de `data_valid` (1,5 s au plus), lecture, `config` = 1, vérification que `data_valid` = 0 ;
3. hors plage : 300 Hz en continu, mesure attendue 255.

Écart accepté : 1 Hz. Console attendue : une ligne `emis = … Hz, mesure = … Hz, valid = 1  OK` par valeur, puis `Fin du test : 0 erreur(s)` (environ 23 s).

Les deux programmes ont été vérifiés sur PC (gcc) avec un modèle en C du matériel (registres, portes de 1 s, mesure intermédiaire après un changement) : le test automatique donne 0 erreur ; `anemometre_simule.c` (KEY0 ×3, KEY1, monocoup, KEY0, KEY1 ×3, retour en continu, KEY0 jusqu'à 250 Hz) affiche des mesures égales aux fréquences simulées, avec une valeur intermédiaire après chaque changement en continu.

## Test sur carte

### `test_vent_boucle` (SW1 = 1, ou SW1 = 0 avec le fil)

| Essai | Attendu | Observé |
|---|---|---|
| Mode continu, 9 fréquences | `emis` = `mesure` (± 1 Hz), `valid = 1`, `OK` | *à compléter* |
| Mode monocoup, 123 Hz | mesure en 1000 ms environ, `OK`, puis `valid = 0` | *à compléter* |
| Hors plage, 300 Hz | 255, `OK` | *à compléter* |
| Bilan | `0 erreur(s)` | *à compléter* |

### `anemometre_simule`

| Essai | Attendu | Observé |
|---|---|---|
| Démarrage (SW1 = 1) | `vent mesure = 0 Hz`, LEDs éteintes | *à compléter* |
| 10 appuis sur KEY0 | vent simulé 100 Hz, mesure 100 Hz, LEDs 0110 0100 | *à compléter* |
| KEY0 + KEY1, puis KEY0 | `mode monocoup`, une mesure par appui en 1 s environ | *à compléter* |
| SW1 = 0 sans fil | plus de front : mesure 0 Hz | *à compléter* |
| SW1 = 0 avec le fil JP1 5 → 6 | mêmes résultats qu'avec SW1 = 1 | *à compléter* |
| Oscilloscope JP1 broche 5 (anémomètre simulé) | signal carré de la fréquence simulée, rapport cyclique 50 %, **niveaux 0 V et 3,3 V** | *à compléter* |

## Problèmes possibles

| Symptôme | Cause et solution |
|---|---|
| Component Editor : `gestion_anemometre` introuvable à l'analyse | `gestion_anemometre.vhd` n'est pas dans les *Synthesis Files* : l'ajouter à côté d'`avalon_anemometre.vhd`. |
| Quartus : `anemometre_in_freq` ou `pwm_vent_export` n'existe pas dans `u0` (erreur 12002) | Export non renommé (`anemometre`, `pwm_vent`), ou *Name* du signal changé à la place du *Signal Type* : voir les noms réels dans `mon_sopc_inst.vhd` et dans `avalon_anemometre_hw.tcl` (`add_interface_port conduit_end in_freq_anemometre in_freq Input 1`). |
| `AVALON_ANEMOMETRE_0_BASE` ou `AVALON_PWM_1_BASE` inconnu, ou `public.mk` en erreur | BSP non regénéré après Generate HDL : Generate BSP, Project > Clean, Build, programmer le nouveau `.sof`. |
| `valid` reste à 0 | `config` b0 (`raz_n`) à 0, ou moins d'une seconde depuis le passage en continu. |
| Mesure toujours 0 | pas de signal : SW1 = 0 sans le fil entre JP1 broches 5 et 6, ou `avalon_pwm_1` arrêté (`control` ≠ 3). Vérifier JP1 broche 5 à l'oscilloscope. |
| Mesure un peu fausse juste après un changement | normal : la porte en cours mélange les deux fréquences, la mesure suivante est la bonne. |
| Avec un vrai anémomètre à contact : mesure trop grande ou qui saute | rebonds du contact : ajouter le condensateur du filtre RC ; vérifier le tirage vers le 3,3 V. |
