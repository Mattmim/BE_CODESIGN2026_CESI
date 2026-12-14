# Exercice 4 : machine à états `ex_mae`

> Énoncé : « Programmer, simuler et tester la machine à état suivante : ex_mae. »

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/ex_mae.vhd`](src/ex_mae.vhd) | Machine à états (entité `ex_mae`, 3 process) |
| [`tb/TB_ex_mae.vhd`](tb/TB_ex_mae.vhd) | Testbench ModelSim (style `TB_TimerLed`, validation visuelle) |
| `captures/` | Chronogrammes ModelSim et test sur carte *(à ajouter)* |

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
- **Sortie ajoutée pour l'observation** : `etat` (entier de 1 à 2), qui donne le numéro de l'état présent. Elle n'est pas dans le schéma du sujet ; elle sert à lire directement l'état actuel (1 ou 2) sur le chronogramme.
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

La sortie `etat` est calculée hors des 3 process, par une affectation concurrente : `etat <= 1 when ep = etat1 else 2;`. Elle suit `ep`, donc elle change en même temps que `out1`.

Le `when others => es <= etat1;` du process `evolution` ramène la machine dans l'état initial si `ep` prenait une valeur imprévue. Dans `sorties`, `in1` et `in2` figurent dans la liste de sensibilité comme dans l'extrait du cours, mais ils ne sont pas utilisés : seul `ep` compte pour une machine de Moore.

## Simulation (ModelSim)

Le testbench suit la structure du `TB_TimerLed` : `COMPONENT` instancié (`i1`), `clk_process`, `rst_process` pour le reset, et `stim_process` pour `in1` et `in2`. Les entrées changent sur les fronts **descendants** de l'horloge (multiples de 20 ns), pour que leur prise en compte au front montant suivant soit sans ambiguïté.

### Chronologie attendue (`clk_period = 20 ns`, fronts montants à 10, 30, 50… ns)

| Instant | Stimulus | État (`etat`) | `out1` |
|---|---|---|---|
| 0 → 40 ns | `rst = '1'` | etat1 (1) | 0 |
| 100 ns | `in1 = '1'` | etat1 (1) | 0 |
| 110 ns | front montant avec `in1 = '1'` | **etat2 (2)** | **1** |
| 140 ns | `in1 = '0'` | etat2 (2), mémorisé | 1 |
| 200 ns | `in2 = '1'` | etat2 (2) | 1 |
| 210 ns | front montant avec `in2 = '1'` | **etat1 (1)** | **0** |
| 240 ns | `in2 = '0'` | etat1 (1) | 0 |
| 300 → 340 ns | `in2 = '1'` alors qu'on est en etat1 | etat1 (1), aucun effet | 0 |
| 400 ns | `in1 = '1'` | etat1 (1) | 0 |
| 410 ns | front montant avec `in1 = '1'` | **etat2 (2)** | **1** |
| 440 ns | `in1 = '0'` | etat2 (2) | 1 |
| 500 ns | `rst = '1'` | **etat1 (1) immédiatement** (reset asynchrone) | **0** |
| 540 ns | `rst = '0'` | etat1 (1) | 0 |
| 600 ns | `in1 = '1'` et `in2 = '1'` ensemble | etat1 (1) | 0 |
| 610, 630, 650 ns | fronts montants avec les deux entrées à 1 | etat2, etat1, etat2 (2, 1, 2) | 1, 0, 1 |
| 660 ns | `in1 = '0'`, `in2 = '0'` | etat2 (2) | 1 |

Points à observer :

- **mémorisation** : après une transition, la machine reste dans son nouvel état même quand l'entrée repasse à 0 (110 → 200 ns) ;
- **synchronisme** : `out1` ne change que sur un front montant de `clk` (110, 210, 410 ns), et non au moment où `in1` ou `in2` changent (100, 200, 400 ns) ;
- **entrée sans effet** : `in2 = '1'` en etat1 ne fait rien (300 → 340 ns) ;
- **reset asynchrone** : à 500 ns, `out1` retombe à 0 sans attendre de front ;
- **deux entrées à 1** : la machine bascule à chaque front (610, 630, 650 ns).

Le scénario a été vérifié avec GHDL sur 700 ns : les valeurs de `out1` et de `etat` correspondent exactement au tableau.

### Lancer la simulation

```tcl
vlib work
vcom -93 ex_mae.vhd TB_ex_mae.vhd
vsim work.TB_ex_mae
add wave sim:/tb_ex_mae/*
add wave sim:/tb_ex_mae/i1/es
run 700 ns
```

`etat` apparaît avec les autres signaux du testbench et affiche 1 ou 2. L'état suivant `es`, signal interne, s'affiche avec les noms `etat1` / `etat2`.

### Captures

*(à compléter)*

### Analyse

*(à compléter)*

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
| `etat[0]` | PIN_AA24 | LED1 (allumée en etat1) | 3.3-V LVTTL |
| `etat[1]` | PIN_V16 | LED2 (allumée en etat2) | 3.3-V LVTTL |

Équivalent dans le fichier `.qsf` :

```tcl
set_location_assignment PIN_V11 -to clk
set_location_assignment PIN_Y24 -to in1
set_location_assignment PIN_W24 -to in2
set_location_assignment PIN_W20 -to rst
set_location_assignment PIN_W15 -to out1
set_location_assignment PIN_AA24 -to etat[0]
set_location_assignment PIN_V16 -to etat[1]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to in1
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to in2
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to rst
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to out1
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to etat[0]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to etat[1]
```

**Sortie `etat` en synthèse** : Quartus code un port `integer range 1 to 2` sur **2 bits** (`etat[1..0]`), en binaire : 1 = `01`, 2 = `10`. Il faut donc lui affecter 2 broches. Sans affectation, Quartus placerait ces 2 sorties sur des broches quelconques (avertissement « pins not assigned »). On les met sur LED1 et LED2 : LED1 s'allume en etat1, LED2 en etat2. Les noms exacts des broches sont à vérifier dans le *Pin Planner* après *Analysis & Elaboration*.

Les rebonds des interrupteurs ne gênent pas ici : un rebond sur `in1` ne peut qu'amener la machine en etat2, où elle se trouve déjà.

### Procédure de test et comportement attendu

1. Tous les interrupteurs en bas. Monter puis redescendre SW3 (reset) : LED0 éteinte, LED1 allumée (etat1).
2. Monter SW0 (`in1`) : LED0 s'allume, LED1 s'éteint et LED2 s'allume (etat2).
3. Redescendre SW0 : LED0 **reste allumée** (l'état est mémorisé).
4. Monter SW1 (`in2`) : LED0 s'éteint (etat1). Redescendre SW1 : elle reste éteinte.
5. Monter SW1 seul en etat1 : rien ne change.
6. En etat2, monter SW3 : LED0 s'éteint immédiatement (reset).
7. Avec SW0 et SW1 en haut en même temps, la machine change d'état à chaque front d'horloge (25 millions de fois par seconde) : LED0 paraît allumée à mi-intensité, comme les LEDs de l'exercice 2.

### Observation sur la carte

*(à compléter)*
