# Exercice 5 : compteur incrémenté par un bouton, avec anti-rebond

> Énoncé : « Programmer, simuler et tester le compteur suivant. Le compteur doit être incrémenté chaque fois que le bouton **go** est activé (afin d'éviter les rebonds du bouton, le temps d'appui minimum est de 20 ms). Remarque : une incrémentation par appui. »

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/compteur_antirebond.vhd`](src/compteur_antirebond.vhd) | Synchronisation du bouton, MAE, timer 20 ms et compteur 4 bits (entité `compteur_antirebond`) |
| [`schemas/schema_compteur_antirebond.png`](schemas/schema_compteur_antirebond.png) | Schéma bloc de l'entité (aussi en `.svg`) |
| [`tb/TB_compteur_antirebond.vhd`](tb/TB_compteur_antirebond.vhd) | Testbench ModelSim (style `TB_TimerLed`, timer réduit à 5 cycles, validation visuelle) |
| [`tb/TB_compteur_antirebond_reel.vhd`](tb/TB_compteur_antirebond_reel.vhd) | Testbench ModelSim en **temps réel** (timer de 20 ms) : appui court, appui long, reset |
| [`schemas/mae_antirebond.png`](schemas/mae_antirebond.png) | Diagramme de la machine à états (aussi en `.svg`) |
| [`captures/sim_reduit_0_1040ns.png`](captures/sim_reduit_0_1040ns.png) | Chronogramme ModelSim (testbench en temps réduit), de 0 à 1040 ns environ |
| [`captures/sim_reduit_0_1040ns_curseurs.png`](captures/sim_reduit_0_1040ns_curseurs.png) | Même capture, annotée avec les curseurs de validation |
| `captures/` | Suite du chronogramme (3, 4, 5 et reset), capture en temps réel et test sur carte *(à ajouter)* |

## Schéma de l'entité

Schéma bloc de l'entité `compteur_antirebond`, sur le modèle du schéma `ex_mae` donné au tableau : entrées à gauche, sorties à droite, horloge `clk` dessinée comme une source. Les annotations grises indiquent le branchement sur la DE10-Nano. L'intérieur du bloc montre la synchronisation du bouton, la MAE, le timer 20 ms et le compteur 4 bits.

![Schéma bloc de compteur_antirebond](schemas/schema_compteur_antirebond.png)

## Architecture (schéma du sujet)

```
              ┌──────────────┐   appui   ┌───────────────────┐ go_compte  ┌──────────────┐
 go (KEY1) ──►│Synchronisation├─────────►│  Machine à états  ├───────────►│ Compteur     ├──► dout (4 bits)
              │ + inversion   │          │ (etat1 à etat4)   │ 1 cycle    │ 4 bits       │    LED3..LED0
              └──────────────┘           │                   │ (20 ns)    └──────────────┘
                                         └──┬─────────────▲──┘
                                 lance_tempo│             │fin_tempo
                                         ┌──▼─────────────┴──┐
                                         │   Timer 20 ms     │
                                         └───────────────────┘
 clk (50 MHz) et rst (KEY0) : communs à tous les blocs
```

Toute la conception est **synchrone sur l'horloge 50 MHz**, avec un reset asynchrone **actif bas** (KEY0), comme pour les exercices 1 à 3.

### Entrée `go` et synchronisation

- Le bouton KEY1 de la DE10-Nano vaut **'0' quand il est appuyé**. L'entité garde cette convention sur son port `go`, et l'inversion est faite à l'intérieur : `appui = '1'` signifie « bouton appuyé ». On peut ainsi relier `go` directement à KEY1, sans top-level supplémentaire.
- Le bouton n'est pas synchronisé avec l'horloge : il peut changer à n'importe quel moment, y compris pendant le temps de prépositionnement d'une bascule (risque de **métastabilité**). On le fait donc passer par **2 bascules en série** (`go_s1`, `go_s2`) avant de l'utiliser. Cela ajoute 2 cycles de retard (40 ns), négligeables.

### Machine à états (3 process, comme à l'exercice 4)

![Machine à états de l'exercice 5](schemas/mae_antirebond.png)

*Diagramme aussi disponible en vectoriel : [`schemas/mae_antirebond.svg`](schemas/mae_antirebond.svg).*

Lecture du diagramme : chaque état porte ses **actions** (valeurs des sorties `lance_tempo` et `go_compte`, machine de Moore), et chaque flèche porte sa **condition de transition**, évaluée au front montant de `clk`. `appui` est l'inverse de `go`, après synchronisation sur l'horloge.

| Depuis | Condition | Vers |
|---|---|---|
| (n'importe quel état) | `rst = '0'` (reset asynchrone) | etat1 |
| etat1 (attente) | `appui = 1` | etat2 |
| etat1 (attente) | `appui = 0` | etat1 (reste) |
| etat2 (mesure) | `appui = 0` (rebond, appui trop court) | etat1 |
| etat2 (mesure) | `appui = 1` et `fin_tempo = 1` | etat3 |
| etat2 (mesure) | `appui = 1` et `fin_tempo = 0` | etat2 (reste) |
| etat3 (compte) | toujours (après 1 cycle) | etat4 |
| etat4 (relâche) | `appui = 0` | etat1 |
| etat4 (relâche) | `appui = 1` | etat4 (reste) |

Version texte (Mermaid) du même diagramme :

```mermaid
stateDiagram-v2
    direction LR
    [*] --> etat1 : rst = 0
    etat1 : etat1 - attente
    etat1 : lance_tempo = 0, go_compte = 0
    etat2 : etat2 - mesure
    etat2 : lance_tempo = 1, go_compte = 0
    etat3 : etat3 - compte
    etat3 : lance_tempo = 0, go_compte = 1
    etat4 : etat4 - relache
    etat4 : lance_tempo = 0, go_compte = 0
    etat1 --> etat1 : appui = 0
    etat1 --> etat2 : appui = 1
    etat2 --> etat1 : appui = 0 (rebond)
    etat2 --> etat2 : appui = 1 et fin_tempo = 0
    etat2 --> etat3 : appui = 1 et fin_tempo = 1
    etat3 --> etat4 : toujours (1 cycle)
    etat4 --> etat4 : appui = 1
    etat4 --> etat1 : appui = 0
```

| N° | État (rôle) | Description | Sorties | Transitions |
|---|---|---|---|---|
| 1 | `etat1` (attente) | bouton relâché | `lance_tempo = 0`, `go_compte = 0` | `appui = 1` → `etat2` |
| 2 | `etat2` (mesure) | appui en cours, le timer mesure sa durée | `lance_tempo = 1` | `appui = 0` → `etat1` (appui trop court : rebond ignoré) ; `fin_tempo = 1` → `etat3` |
| 3 | `etat3` (compte) | appui validé | `go_compte = 1` (un seul cycle) | → `etat4` (sans condition) |
| 4 | `etat4` (relâche) | on attend que le bouton soit relâché | `lance_tempo = 0`, `go_compte = 0` | `appui = 0` → `etat1` |

Les états sont déclarés par `type state is (etat1, etat2, etat3, etat4);`, et le rôle de chacun est rappelé en commentaire dans le code.

Pour la visualisation, un **signal interne** `etat` (entier de 1 à 4) donne le numéro de l'état présent : `etat <= 1 when ep = etat1 else 2 when ep = etat2 else 3 when ep = etat3 else 4;`. Il ne sert qu'à lire l'état sur le chronogramme. Ce n'est pas un port, et Quartus le supprime à la synthèse puisqu'il n'est relié à aucune sortie.

- **Anti-rebond** : un appui ne compte que si `appui` reste à 1 pendant toute la durée du timer (20 ms). Le moindre retour à 0 (rebond) ramène en `etat1` et remet le timer à 0.
- **Une incrémentation par appui** : l'état `etat3` ne dure qu'un cycle et la machine passe ensuite en `etat4`, où elle reste tant que le bouton est maintenu. Il faut relâcher puis réappuyer pour compter à nouveau.
- Les rebonds au **relâchement** ne posent pas de problème non plus : ils ramènent au plus la machine en `etat2` pendant quelques microsecondes, ce qui est bien inférieur à 20 ms.

### Timer 20 ms

Un compteur `cpt_tempo` avance tant que la MAE envoie `lance_tempo = '1'` (état `etat2`) et revient à 0 sinon. Quand il atteint `duree - 1`, il signale `fin_tempo = '1'` à la MAE. Avec le générique **`duree = 1 000 000`**, cela représente 1 000 000 × 20 ns = **20 ms**. Le testbench réduit `duree` à 5.

### Compteur

Compteur 4 bits (0 à 15, puis retour à 0), incrémenté uniquement quand `go_compte = '1'`. Comme `go_compte` dure un seul cycle (20 ns), chaque appui validé donne exactement +1.

## Simulation (ModelSim)

### Temps réduits pour la simulation

| Paramètre | Valeur réelle (carte) | Durée réelle | Valeur en simulation | Durée simulée |
|---|---|---|---|---|
| `duree` (temps d'appui minimum) | 1 000 000 cycles | 20 ms | **5 cycles** | **100 ns** |
| `duree` dans `TB_compteur_antirebond_reel` | 1 000 000 cycles | 20 ms | 1 000 000 cycles (pas de réduction) | **20 ms** |

En simulation, un appui est donc **valide s'il dure au moins 100 ns environ** (au lieu de 20 ms), et les « rebonds » du testbench sont des impulsions de 20 à 60 ns (au lieu de quelques millisecondes ou microsecondes en réalité). L'horloge reste à 20 ns (50 MHz), comme sur la carte. Simuler les durées réelles imposerait des millions de cycles d'horloge : la simulation serait très longue et le chronogramme illisible, car on ne distinguerait plus les fronts d'horloge. C'est pourquoi le testbench principal réduit `duree` ; le testbench en temps réel (voir plus bas) montre en complément que le même code fonctionne avec les 20 ms réels. Comme la durée est un paramètre générique, le testbench lui donne une petite valeur avec `GENERIC MAP`. Le code synthétisé pour la carte, lui, garde la valeur par défaut, et le comportement reste identique : seule l'échelle de temps change.


Le testbench suit la structure du `TB_TimerLed` : `COMPONENT` instancié (`i1`) avec **`GENERIC MAP (duree => 5)`**, `clk_process`, `rst_process` et `go_process`. Avec `duree = 5`, un appui doit durer environ **100 ns** pour être compté (au lieu de 20 ms). Comme sur la carte, `go` est **actif à '0'**.

### Chronologie attendue (`clk_period = 20 ns`, fronts montants à 10, 30, 50… ns)

| Instant | Stimulus sur `go` | Réaction | `dout` |
|---|---|---|---|
| 0 → 40 ns | `rst = '0'` | tout à 0 | 0 |
| 100 → 300 ns | **rebonds** : appuis de 40, 60 et 20 ns | `appui` suit avec 2 cycles de retard ; la MAE passe en `etat2` puis revient en `etat1` à chaque relâchement ; `fin_tempo` ne monte jamais | **0** |
| 300 ns | **appui long** (jusqu'à 600 ns) | `appui = 1` à 330 ns ; `fin_tempo = 1` à 430 ns ; `go_compte = 1` de 450 à 470 ns | **1** à 470 ns |
| 600 → 640 ns | relâchement avec un rebond de 20 ns | ignoré | 1 |
| 800 ns | **appui maintenu** 600 ns (jusqu'à 1400 ns) | `go_compte = 1` de 950 à 970 ns, puis la MAE reste en `etat4` jusqu'au relâchement | **2** à 970 ns, puis **reste à 2** |
| 1500 ns | appui valide (200 ns) | `go_compte = 1` de 1650 à 1670 ns | **3** à 1670 ns |
| 1800 ns | appui valide (200 ns) | `go_compte = 1` de 1950 à 1970 ns | **4** à 1970 ns |
| 2100 ns | appui valide (200 ns) | `go_compte = 1` de 2250 à 2270 ns | **5** à 2270 ns |
| 2400 ns | `rst = '0'` pendant 40 ns | reset asynchrone | **0** à 2400 ns |

Entre l'appui (300 ns) et l'incrémentation (470 ns), il y a 170 ns : 2 cycles de synchronisation, 1 cycle pour entrer en `etat2`, 5 cycles de timer, puis 1 cycle en `etat3`. Sur la carte, ce retard (20 ms + quelques dizaines de ns) est imperceptible.

Évolution du numéro d'état `etat` :

- rebonds : 2 à 150 ns, 1 à 190 ns, 2 à 210 ns, 1 à 270 ns, 2 à 290 ns, 1 à 310 ns ;
- appui long : 2 à 350 ns, **3 à 450 ns** (pendant un seul cycle), 4 à 470 ns, 1 à 650 ns ;
- rebond au relâchement : 2 à 670 ns, 1 à 690 ns (trop court, aucun comptage) ;
- appui maintenu : 2 à 850 ns, **3 à 950 ns**, puis 4 de 970 à 1450 ns, 1 à 1450 ns ;
- appuis valides suivants : 2 à 1550 ns, **3 à 1650 ns**, 4 à 1670 ns, 1 à 1750 ns ; puis 2 à 1850 ns, **3 à 1950 ns**, 4 à 1970 ns, 1 à 2050 ns ; puis 2 à 2150 ns, **3 à 2250 ns**, 4 à 2270 ns, 1 à 2350 ns.

Le scénario a été vérifié avec GHDL (VHDL-93 et VHDL-2008) sur 2,5 µs : `dout`, `go_compte`, `fin_tempo` et `etat` correspondent exactement à ces valeurs.

### Lancer la simulation

```tcl
vlib work
vcom -93 compteur_antirebond.vhd TB_compteur_antirebond.vhd
vsim work.TB_compteur_antirebond
add wave sim:/tb_compteur_antirebond/*
add wave sim:/tb_compteur_antirebond/i1/appui
add wave sim:/tb_compteur_antirebond/i1/etat
add wave -radix unsigned sim:/tb_compteur_antirebond/i1/cpt_tempo
add wave sim:/tb_compteur_antirebond/i1/fin_tempo
add wave sim:/tb_compteur_antirebond/i1/go_compte
run 2500 ns
```

Dans ModelSim, mettre `dout` en affichage décimal (clic droit > *Radix* > *Unsigned*).

### Testbench en temps réel (20 ms)

Un second testbench, `TB_compteur_antirebond_reel`, vérifie le fonctionnement avec la **durée réelle** de l'anti-rebond : il n'y a pas de `GENERIC MAP`, donc `duree` garde sa valeur par défaut (1 000 000 cycles = **20 ms**). Il ne teste que trois cas.

| Instant | Stimulus | Réaction | `dout` |
|---|---|---|---|
| 0 → 40 ns | `rst = '0'` | tout à 0 | 0 |
| 1 ms → 11 ms | **appui court** de 10 ms (< 20 ms) | `appui = 1` à 1 ms + 30 ns, `etat` = 2 ; au relâchement (11 ms + 30 ns), retour en etat1 ; `fin_tempo` ne monte jamais | **0** |
| 15 ms → 45 ms | **appui long** de 30 ms (> 20 ms) | `appui = 1` à 15 ms + 30 ns, `etat` = 2 à 15 ms + 50 ns ; 20 ms plus tard, `fin_tempo = 1` à 35 000 030 ns ; `go_compte = 1` de 35 000 050 à 35 000 070 ns ; `etat` = 4 jusqu'au relâchement | **1** à 35 000 070 ns (≈ 35 ms) |
| 50 ms → 51 ms | `rst = '0'` | reset asynchrone | **0** à 50 ms |

Le comptage arrive donc **20 ms après le début de l'appui** (plus 70 ns de synchronisation et de passage par les états), ce qui correspond exactement au cahier des charges. L'appui de 10 ms, lui, est rejeté.

Vérifié avec GHDL sur 55 ms : les instants ci-dessus sont ceux obtenus en simulation.

```tcl
vlib work
vcom -93 compteur_antirebond.vhd TB_compteur_antirebond_reel.vhd
vsim work.TB_compteur_antirebond_reel
add wave sim:/tb_compteur_antirebond_reel/*
add wave sim:/tb_compteur_antirebond_reel/i1/etat
add wave sim:/tb_compteur_antirebond_reel/i1/fin_tempo
add wave sim:/tb_compteur_antirebond_reel/i1/go_compte
add wave -radix unsigned sim:/tb_compteur_antirebond_reel/i1/cpt_tempo
run 55 ms
wave zoom full
```

Cette simulation couvre 2,75 millions de cycles d'horloge : elle prend quelques secondes à quelques dizaines de secondes dans ModelSim. Sur la vue complète, l'horloge apparaît comme une bande pleine ; il faut zoomer autour de 35 ms pour voir l'impulsion `go_compte` d'un seul cycle. `cpt_tempo`, affiché en décimal, monte jusqu'à environ 500 000 pendant l'appui court, puis jusqu'à 999 999 pendant l'appui long.

### Captures

**Testbench en temps réduit** (`TB_compteur_antirebond`, `duree = 5`), vue de 0 à 1040 ns environ. Signaux : `clk`, `rst`, `appui`, `lance_tempo`, `cpt_tempo`, `fin_tempo`, `go_compte`, `dout`, `go` et `etat` (numéro de l'état).

![Chronogramme en temps réduit](captures/sim_reduit_0_1040ns.png)

Même capture, annotée avec les curseurs de validation :

![Chronogramme annoté avec les curseurs](captures/sim_reduit_0_1040ns_curseurs.png)

### Analyse

Curseurs de validation (à placer dans ModelSim avec *Add Cursor*, les écarts entre curseurs s'affichent en bas du chronogramme) :

| Curseur | Instant | Ce qu'on observe | Ce que cela prouve |
|---|---|---|---|
| R1 | 190 ns | `appui` passe à 1 (2e rebond), `etat` passe à 2 au front suivant | la MAE démarre la mesure dès qu'un appui est vu |
| R2 | 250 ns | `appui` retombe après **60 ns** ; `etat` revient à 1, `cpt_tempo` revient à 0 | **rebond ignoré** : 60 ns < 100 ns, `fin_tempo` ne monte pas et `dout` reste à 0 |
| A | 330 ns | `appui` passe à 1 et reste à 1 (appui long) | début d'un appui valide |
| B | 430 ns | `cpt_tempo` = 4, **`fin_tempo` = 1** (A → B = 100 ns = 5 cycles) | la durée minimale d'appui est atteinte |
| C | 450 ns | `etat` = 3, **`go_compte` = 1** | l'appui est validé |
| D | 470 ns | `go_compte` = 0, **`dout` = 1**, `etat` = 4 | `go_compte` ne dure qu'**un cycle** (C → D = 20 ns) et le compteur fait **+1** |
| E | 830 ns | `appui` passe à 1 pour l'appui maintenu (600 ns) | début de l'appui maintenu |
| F | 970 ns | **`dout` = 2**, puis `etat` reste à 4 et `dout` reste à 2 | **une seule incrémentation** malgré l'appui prolongé |

Autres points visibles :

- au relâchement de l'appui long (600 ns), le petit rebond de 620 à 640 ns fait passer `etat` à 2 pendant 20 ns (650 → 670 ns), puis il revient à 1 : rien n'est compté ;
- `lance_tempo` vaut 1 exactement quand `etat` = 2, et `cpt_tempo` ne compte que pendant ce temps ;
- `appui` est l'inverse de `go`, décalé de 30 ns (2 bascules de synchronisation puis le front suivant).

*(Suite à compléter : appuis 3, 4 et 5 à 1670, 1970 et 2270 ns, et reset à 2400 ns, avec un curseur sur chacun.)*

## Test sur la carte DE10-Nano

Le générique `duree` garde sa valeur par défaut (1 000 000, soit 20 ms) : rien à modifier pour la synthèse.

| Signal | Broche FPGA | Élément de la carte | Standard d'E/S |
|---|---|---|---|
| `clk` | PIN_V11 | FPGA_CLK1_50 (50 MHz) | 3.3-V LVTTL |
| `rst` | PIN_AH17 | KEY0 (actif bas) | 3.3-V LVTTL |
| `go` | PIN_AH16 | KEY1 (actif bas) | 3.3-V LVTTL |
| `dout[0]` | PIN_W15 | LED0 | 3.3-V LVTTL |
| `dout[1]` | PIN_AA24 | LED1 | 3.3-V LVTTL |
| `dout[2]` | PIN_V16 | LED2 | 3.3-V LVTTL |
| `dout[3]` | PIN_V15 | LED3 | 3.3-V LVTTL |

Équivalent dans le fichier `.qsf` :

```tcl
set_location_assignment PIN_V11  -to clk
set_location_assignment PIN_AH17 -to rst
set_location_assignment PIN_AH16 -to go
set_location_assignment PIN_W15  -to dout[0]
set_location_assignment PIN_AA24 -to dout[1]
set_location_assignment PIN_V16  -to dout[2]
set_location_assignment PIN_V15  -to dout[3]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to rst
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to go
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to dout[0]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to dout[1]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to dout[2]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to dout[3]
```

### Comportement attendu

- Chaque appui sur KEY1 incrémente de 1 la valeur affichée en binaire sur LED3..LED0 (0000, 0001, 0010…, 1111, puis 0000).
- Un appui maintenu ne compte qu'**une fois**, quelle que soit sa durée.
- Le compteur ne « saute » jamais de 2 ou 3 valeurs d'un coup : les rebonds du bouton sont filtrés.
- Un effleurement très bref (moins de 20 ms) n'est pas compté. Un appui normal dure environ 100 ms, il est donc toujours pris en compte.
- KEY0 remet le compteur à 0.

Pour comparer, un compteur qui serait incrémenté directement sur le front du bouton, sans anti-rebond, avancerait souvent de plusieurs valeurs par appui.

### Observation sur la carte

*(à compléter)*
