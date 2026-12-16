# Exercice 4 : machine à états `ex_mae`

> Énoncé : « Programmer, simuler et tester la machine à état suivante : ex_mae. »

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/ex_mae.vhd`](src/ex_mae.vhd) | Machine à états (entité `ex_mae`, 3 process) |
| [`schemas/schema_ex_mae.png`](schemas/schema_ex_mae.png) | Schéma bloc de l'entité (aussi en `.svg`) |
| [`schemas/photo_tableau_ex_mae.jpg`](schemas/photo_tableau_ex_mae.jpg) | Photo du schéma donné au tableau |
| [`tb/TB_ex_mae.vhd`](tb/TB_ex_mae.vhd) | Testbench ModelSim (style `TB_TimerLed`, validation visuelle) |
| [`captures/sim_0_700ns.png`](captures/sim_0_700ns.png) | Chronogramme ModelSim de 0 à 700 ns environ |
| `captures/` | Test sur carte *(à ajouter)* |

## Schéma de l'entité

Schéma bloc de l'entité `ex_mae`, redessiné à partir de la photo du schéma donné au tableau ([`schemas/photo_tableau_ex_mae.jpg`](schemas/photo_tableau_ex_mae.jpg)), avec les mêmes ports dans le même ordre : `rst`, `clk`, `in1`, `in2` en entrée et `out1` en sortie. L'horloge `clk` est dessinée comme une source, et les annotations grises indiquent le branchement sur la DE10-Nano. Ce schéma sert de modèle aux schémas des autres exercices.

![Schéma bloc de ex_mae](schemas/schema_ex_mae.png)

## Spécification (schéma du sujet)

```
            rst = '1'
               │
               ▼
        ┌─────────────┐
   ┌──► │    etat1    │  out1 = '0'
   │    └─────────────┘
   │           │ in1 = '1'
   │           ▼
   │    ┌─────────────┐
   │    │    etat2    │  out1 = '1'
   │    └─────────────┘
   │           │ in2 = '1'
   └───────────┘
```

- **Entrées** : `in1`, `in2` (plus `clk` et `rst`). Le texte du sujet parle de « in0, in1 », mais le schéma utilise `in1` et `in2` : on suit le schéma.
- **Sortie** : `out1`.
- **États** : `etat1` (état initial, `out1 = '0'`) et `etat2` (`out1 = '1'`).
- **Transitions** : `etat1 → etat2` si `in1 = '1'` ; `etat2 → etat1` si `in2 = '1'`. Sinon, la machine reste dans son état.
- **Reset** : `rst = '1'` ramène la machine en `etat1`, de façon asynchrone (comme dans l'extrait du cours).

La sortie ne dépend que de l'état présent : c'est une **machine de Moore**.

## Conception

Structure imposée par le cours :

- un type énuméré `type state is (etat1, etat2);` ;
- deux signaux de ce type : `ep` (état présent) et `es` (état suivant) ;
- trois process :

| Process | Liste de sensibilité | Rôle | Nature |
|---|---|---|---|
| `evolution` | `ep, in1, in2` | calcule `es` à partir de `ep` et des entrées (`case` sur l'état, `if` pour les transitions) | combinatoire |
| `sequentiel` | `clk, rst` | mémorise `ep <= es` à chaque front montant ; `ep <= etat1` si `rst = '1'` | séquentiel (bascules) |
| `sorties` | `ep, in1, in2` | calcule `out1` à partir de `ep` | combinatoire |

Le `when others => es <= etat1;` du process `evolution` ramène la machine dans l'état initial si `ep` prenait une valeur imprévue. Dans `sorties`, `in1` et `in2` figurent dans la liste de sensibilité comme dans l'extrait du cours, mais ils ne sont pas utilisés : seul `ep` compte pour une machine de Moore.

## Simulation (ModelSim)

### Temps de simulation

Aucune durée n'a été réduite pour cet exercice : l'horloge simulée a une période de **20 ns**, soit les 50 MHz réels de la carte, et le circuit réagit directement à chaque front d'horloge. Les instants du chronogramme correspondent donc exactement au fonctionnement réel.


Le testbench suit la structure du `TB_TimerLed` : `COMPONENT` instancié (`i1`), `clk_process`, `rst_process` pour le reset, et `stim_process` pour `in1` et `in2`. Les entrées changent sur les fronts **descendants** de l'horloge (multiples de 20 ns), pour que leur prise en compte au front montant suivant soit sans ambiguïté.

### Chronologie attendue (`clk_period = 20 ns`, fronts montants à 10, 30, 50… ns)

| Instant | Stimulus | État | `out1` |
|---|---|---|---|
| 0 → 40 ns | `rst = '1'` | etat1 | 0 |
| 100 ns | `in1 = '1'` | etat1 | 0 |
| 110 ns | front montant avec `in1 = '1'` | **etat2** | **1** |
| 140 ns | `in1 = '0'` | etat2 (mémorisé) | 1 |
| 200 ns | `in2 = '1'` | etat2 | 1 |
| 210 ns | front montant avec `in2 = '1'` | **etat1** | **0** |
| 240 ns | `in2 = '0'` | etat1 | 0 |
| 300 → 340 ns | `in2 = '1'` alors qu'on est en etat1 | etat1 (aucun effet) | 0 |
| 400 ns | `in1 = '1'` | etat1 | 0 |
| 410 ns | front montant avec `in1 = '1'` | **etat2** | **1** |
| 440 ns | `in1 = '0'` | etat2 | 1 |
| 500 ns | `rst = '1'` | **etat1 immédiatement** (reset asynchrone) | **0** |
| 540 ns | `rst = '0'` | etat1 | 0 |
| 600 ns | `in1 = '1'` et `in2 = '1'` ensemble | etat1 | 0 |
| 610, 630, 650 ns | fronts montants avec les deux entrées à 1 | etat2, etat1, etat2 | 1, 0, 1 |
| 660 ns | `in1 = '0'`, `in2 = '0'` | etat2 | 1 |

Points à observer :

- **mémorisation** : après une transition, la machine reste dans son nouvel état même quand l'entrée repasse à 0 (110 → 200 ns) ;
- **synchronisme** : `out1` ne change que sur un front montant de `clk` (110, 210, 410 ns), et non au moment où `in1` ou `in2` changent (100, 200, 400 ns) ;
- **entrée sans effet** : `in2 = '1'` en etat1 ne fait rien (300 → 340 ns) ;
- **reset asynchrone** : à 500 ns, `out1` retombe à 0 sans attendre de front ;
- **deux entrées à 1** : la machine bascule à chaque front (610, 630, 650 ns).

Le scénario a été vérifié avec GHDL sur 700 ns : les valeurs de `out1` correspondent exactement au tableau.

### Lancer la simulation

```tcl
vlib work
vcom -93 ex_mae.vhd TB_ex_mae.vhd
vsim work.TB_ex_mae
add wave sim:/tb_ex_mae/*
add wave sim:/tb_ex_mae/i1/ep
add wave sim:/tb_ex_mae/i1/es
run 700 ns
```

Pour voir l'état actuel sur le chronogramme, on ajoute le signal interne `ep` (état présent) depuis l'instance `i1` : ModelSim l'affiche directement avec les noms `etat1` / `etat2`, de même que l'état suivant `es`.

### Capture

Signaux affichés : `clk`, `rst`, `in1`, `in2`, `out1` et l'état présent `/tb_ex_mae/i1/etat`, affiché sous forme de numéro (1 ou 2). La simulation a été lancée sur 1000 ns ; la vue montre les 700 premières nanosecondes environ.

> Pour cette capture, une version locale d'`ex_mae` contenait un **signal interne** `etat` (numéro de l'état présent, 1 ou 2), ajouté uniquement pour la lisibilité du chronogramme. Il ne change pas le fonctionnement de la machine et ne figure pas dans le code livré. Avec le code du dépôt, on obtient la même information en affichant `ep` (`add wave sim:/tb_ex_mae/i1/ep`), qui vaut `etat1` / `etat2`.

![Chronogramme 0 à 700 ns](captures/sim_0_700ns.png)

### Analyse

- **Reset initial** (0 à 40 ns) : la machine est en etat1, `out1 = 0`.
- **etat1 → etat2** : `in1` passe à 1 à 100 ns, mais l'état et `out1` ne changent qu'au **front montant de 110 ns** (`etat` passe à 2, `out1` à 1). La machine est bien **synchrone** : les entrées ne sont prises en compte que sur les fronts d'horloge.
- **Mémorisation** : `in1` retombe à 0 à 140 ns, mais la machine reste en etat2 et `out1` reste à 1 jusqu'à 210 ns.
- **etat2 → etat1** : `in2` passe à 1 à 200 ns ; au front de 210 ns, `etat` revient à 1 et `out1` à 0.
- **Entrée sans effet** : l'impulsion de `in2` entre 300 et 340 ns ne change rien, car en etat1 seule `in1` provoque une transition.
- **etat1 → etat2** à nouveau au front de 410 ns (`in1 = 1` depuis 400 ns).
- **Reset asynchrone** : `rst` passe à 1 à 500 ns alors que la machine est en etat2 ; `etat` revient à 1 et `out1` à 0 **immédiatement**, sans attendre de front d'horloge. La machine reste en etat1 après le relâchement à 540 ns.
- **Deux entrées à 1** (600 à 660 ns) : la condition de transition est vraie dans les deux états, donc la machine change d'état à chaque front (610, 630, 650 ns) : `etat` vaut 2, 1, 2 et `out1` 1, 0, 1. Elle reste ensuite en etat2.

Toutes les transitions du schéma sont respectées, la sortie ne dépend que de l'état présent (machine de Moore) et le reset ramène toujours en etat1. Le comportement est **conforme**.

## Test sur la carte DE10-Nano

### Choix des entrées

Les boutons KEY0 et KEY1 de la DE10-Nano sont **actifs à 0** (ils valent 0 quand on appuie), alors que la machine du cours attend des entrées et un reset **actifs à 1**. Pour garder l'entité `ex_mae` telle quelle, sans inverseur ni top-level supplémentaire, on utilise les **interrupteurs** SW0 à SW3, qui valent 1 en position haute :

| Signal | Broche FPGA | Élément de la carte | Standard d'E/S |
|---|---|---|---|
| `clk` | PIN_V11 | FPGA_CLK1_50 (50 MHz) | 3.3-V LVTTL |
| `in1` | PIN_Y24 | SW0 | 3.3-V LVTTL |
| `in2` | PIN_W24 | SW1 | 3.3-V LVTTL |
| `rst` | PIN_W20 | SW3 | 3.3-V LVTTL |
| `out1` | PIN_W15 | LED0 | 3.3-V LVTTL |

Équivalent dans le fichier `.qsf` :

```tcl
set_location_assignment PIN_V11 -to clk
set_location_assignment PIN_Y24 -to in1
set_location_assignment PIN_W24 -to in2
set_location_assignment PIN_W20 -to rst
set_location_assignment PIN_W15 -to out1
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to in1
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to in2
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to rst
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to out1
```

Les rebonds des interrupteurs ne gênent pas ici : un rebond sur `in1` ne peut qu'amener la machine en etat2, où elle se trouve déjà.

### Procédure de test et comportement attendu

1. Tous les interrupteurs en bas. Monter puis redescendre SW3 (reset) : LED0 éteinte (etat1).
2. Monter SW0 (`in1`) : LED0 s'allume (etat2).
3. Redescendre SW0 : LED0 **reste allumée** (l'état est mémorisé).
4. Monter SW1 (`in2`) : LED0 s'éteint (etat1). Redescendre SW1 : elle reste éteinte.
5. Monter SW1 seul en etat1 : rien ne change.
6. En etat2, monter SW3 : LED0 s'éteint immédiatement (reset).
7. Avec SW0 et SW1 en haut en même temps, la machine change d'état à chaque front d'horloge (25 millions de fois par seconde) : LED0 paraît allumée à mi-intensité, comme les LEDs de l'exercice 2.

### Observation sur la carte

*(à compléter)*
