# Exercice 3 : compteur de 0 à 9 avec un temps de comptage de 1 s

> Énoncé : « Réalisation d'un compteur synchrone 0 - 9 avec un temps de comptage de 1 s. »
> Le compteur doit avancer de 1 **toutes les secondes**.

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/compteur_0_9_1s.vhd`](src/compteur_0_9_1s.vhd) | Diviseur + compteur 0 à 9 (entité `compteur_0_9_1s`) |
| [`schemas/schema_compteur_0_9_1s.png`](schemas/schema_compteur_0_9_1s.png) | Schéma bloc de l'entité (aussi en `.svg`) |
| [`tb/TB_compteur_0_9_1s.vhd`](tb/TB_compteur_0_9_1s.vhd) | Testbench ModelSim (style `TB_TimerLed`, diviseur réduit à 5, validation visuelle) |
| [`captures/sim_0_2100ns.png`](captures/sim_0_2100ns.png) | Chronogramme de 0 à 2100 ns environ (démarrage, passage 9 → 0, reset, reprise) |
| [`captures/sim_1300_3300ns.png`](captures/sim_1300_3300ns.png) | Chronogramme de 1300 à 3300 ns environ (reprise après le reset, deux cycles 0 → 9) |
| `captures/` | Photo ou vidéo de la carte *(à ajouter)* |

## Schéma de l'entité

Schéma bloc de l'entité `compteur_0_9_1s`, sur le modèle du schéma `ex_mae` donné au tableau : entrées à gauche, sorties à droite, horloge `clk` dessinée comme une source. Les annotations grises indiquent le branchement sur la DE10-Nano. L'intérieur du bloc montre le diviseur et le compteur, reliés par l'impulsion `en`.

![Schéma bloc de compteur_0_9_1s](schemas/schema_compteur_0_9_1s.png)

## Principe

L'exercice 2 a montré qu'à 50 MHz le comptage est invisible. Il faut donc ralentir le compteur à un pas par seconde.

On garde une conception **entièrement synchrone, sur une seule horloge** `clk` (50 MHz) :

1. **Diviseur** : un compteur `cpt_div` compte de 0 à `max - 1`. Quand il atteint `max - 1`, il revient à 0 et produit une impulsion **`en = '1'` pendant un seul cycle** (20 ns). Avec `max = 50 000 000`, cette impulsion arrive toutes les 50 000 000 × 20 ns = **1 s**.
2. **Compteur 0 à 9** : il est cadencé par la même horloge `clk`, mais n'avance que lorsque `en = '1'` (signal d'autorisation, ou *enable*). Le reste du temps, il garde sa valeur.

```
clk (50 MHz) ──┬──────────────────────┐
               ▼                      ▼
        ┌─────────────┐  en    ┌─────────────┐  q (4 bits)
        │  Diviseur   │──────► │ Compteur 0-9│──────────► LED3..LED0
        │ (max cycles)│ 1 cycle│ (si en='1') │
        └─────────────┘ /1 s   └─────────────┘
rst (KEY0) ──► reset asynchrone des deux process
```

**Pourquoi un enable plutôt qu'une horloge à 1 Hz ?** On pourrait faire basculer un signal à 1 Hz (comme `led` dans `BE_Start`) et s'en servir comme horloge du compteur (`rising_edge(clk_1hz)`). Mais ce signal sortirait d'une bascule, et non du réseau d'horloge dédié du FPGA : il arriverait avec un retard et un décalage (*skew*) mal maîtrisés, et l'outil d'analyse temporelle aurait du mal à le contraindre. Avec un enable, toutes les bascules restent sur la même horloge, propre et contrainte, et le design est plus fiable.

Le paramètre générique `max` permet au testbench d'utiliser un diviseur réduit, pour ne pas simuler 50 millions de cycles.

## Simulation (ModelSim)

### Temps réduits pour la simulation

| Paramètre | Valeur réelle (carte) | Durée réelle | Valeur en simulation | Durée simulée |
|---|---|---|---|---|
| `max` (temps de comptage) | 50 000 000 cycles | 1 s | **5 cycles** | **100 ns** |

L'horloge reste à 20 ns (50 MHz), comme sur la carte. En simulation, le compteur avance donc toutes les 100 ns au lieu de toutes les secondes, et un tour complet de 0 à 9 dure 1 µs au lieu de 10 s. Simuler les durées réelles imposerait des millions de cycles d'horloge : la simulation serait très longue et le chronogramme illisible, car on ne distinguerait plus les fronts d'horloge. Comme la durée est un paramètre générique, le testbench lui donne une petite valeur avec `GENERIC MAP`. Le code synthétisé pour la carte, lui, garde la valeur par défaut, et le comportement reste identique : seule l'échelle de temps change.


Le testbench reprend la structure du `TB_TimerLed` fourni : le compteur est déclaré comme `COMPONENT` (avec son générique `max`) et instancié (`i1`) avec **`GENERIC MAP (max => 5)`**, un process `clk_process` génère l'horloge en boucle et un process `rst_process` pilote le reset. La validation se fait visuellement sur le chronogramme.

Avec `max = 5`, `q` avance de 1 toutes les 5 × 20 ns = **100 ns** (au lieu de 1 s sur la carte).

### Chronologie attendue (`clk_period = 20 ns`, fronts montants à 10, 30, 50… ns)

| Instant | Événement | Valeur de `q` |
|---|---|---|
| 0 → 40 ns | `rst = '0'` pendant 2 périodes | 0 |
| 40 ns | `rst = '1'`, le diviseur démarre | 0 |
| 130 ns | 1re impulsion `en` (5e front après le reset : 50, 70, 90, 110, 130 ns) | 0 |
| 150 ns | le compteur prend en compte `en` | 1 |
| 250, 350… 950 ns | une impulsion `en` toutes les 100 ns, +1 à chaque fois | 2, 3… 9 |
| 1050 ns | passage de 9 à 0 | 0 |
| 1150, 1250 ns | | 1, 2 |
| 1280 ns | `rst = '0'` en cours de comptage (après 62 périodes) | 0 immédiatement (reset asynchrone) |
| 1340 ns | `rst = '1'` après 3 périodes de reset ; le diviseur repart aussi de 0 | 0 |
| 1430 ns | 1re impulsion `en` après la reprise | 0 |
| 1450 ns | | 1 |
| 1550 ns | | 2 |

`en` est à 1 pendant un seul cycle, et `q` change sur le front **suivant** (20 ns après le front où `en` monte), car `en` est lui-même une sortie de bascule.

L'horloge tourne en continu (`while true loop`) : la simulation est arrêtée par la durée du `run` (1600 ns suffisent pour voir le reset et la reprise ; 4 µs montrent deux cycles complets de plus).

Le scénario a été vérifié avec GHDL sur 1600 ns : les valeurs de `q` et de `en` correspondent exactement au tableau ci-dessus.

### Lancer la simulation

```tcl
vlib work
vcom -93 compteur_0_9_1s.vhd TB_compteur_0_9_1s.vhd
vsim work.TB_compteur_0_9_1s
add wave -radix unsigned sim:/tb_compteur_0_9_1s/*
add wave sim:/tb_compteur_0_9_1s/i1/en
add wave -radix unsigned sim:/tb_compteur_0_9_1s/i1/cpt_div
run 4 us
```

### Captures

La simulation a été lancée sur **4 µs** (`run 4 us`), pour voir plusieurs cycles complets après le reset. L'échelle de temps de ModelSim est en ps (1 000 000 ps = 1 µs). Signaux affichés : `clk`, `rst` et `q` (en décimal).

**De 0 à 2100 ns environ**

![Chronogramme 0 à 2100 ns](captures/sim_0_2100ns.png)

**De 1300 à 3300 ns environ**

![Chronogramme 1300 à 3300 ns](captures/sim_1300_3300ns.png)

### Analyse

- **Reset initial** : `q` reste à 0 tant que `rst = '0'` (0 à 40 ns), puis encore jusqu'à 150 ns : le diviseur doit d'abord compter ses 5 cycles avant de produire la première impulsion `en`.
- **Comptage à pas constant** : `q` passe à 1 à 150 ns, puis augmente de 1 toutes les **100 ns** (2 à 250 ns, 3 à 350 ns…) jusqu'à 9 à 950 ns. Entre deux incréments, `q` reste stable pendant 5 périodes d'horloge, alors que `clk` continue de battre : c'est l'effet de l'impulsion d'autorisation. 100 ns = 5 × 20 ns, ce qui correspond bien à `max = 5`.
- **Passage de 9 à 0** : à 1050 ns, `q` revient à 0 puis repart (1 à 1150 ns, 2 à 1250 ns).
- **Reset en cours de comptage** : à 1280 ns, `rst` passe à 0 et `q` tombe de 2 à 0 immédiatement, entre deux fronts : le reset est bien asynchrone.
- **Reprise** : `rst` revient à 1 à 1340 ns. Le diviseur ayant lui aussi été remis à 0, la première incrémentation arrive 5 cycles plus tard : `q = 1` à 1450 ns.
- **Cycles suivants** : la deuxième capture montre deux cycles complets 0 → 9 après la reprise (9 à 2250 ns, 0 à 2350 ns, 9 à 3250 ns), toujours avec un pas de 100 ns. À la fin de la simulation (4 µs), `q` vaut 6, ce qui est cohérent (0 à 3350 ns, puis 6 incréments).

Le compteur parcourt bien 0 à 9 en boucle, avec un incrément tous les `max` cycles d'horloge, et le reset le remet à 0 à tout moment. Le comportement est **conforme**. Sur la carte, avec `max = 50 000 000`, le pas sera de 50 000 000 × 20 ns = **1 s**.

## Test sur la carte DE10-Nano

Le paramètre `max` garde sa valeur par défaut (50 000 000) : rien à modifier pour la synthèse.

| Signal | Broche FPGA | Élément de la carte | Standard d'E/S |
|---|---|---|---|
| `clk` | PIN_V11 | FPGA_CLK1_50 (50 MHz) | 3.3-V LVTTL |
| `rst` | PIN_AH17 | KEY0 (actif bas) | 3.3-V LVTTL |
| `q[0]` | PIN_W15 | LED0 | 3.3-V LVTTL |
| `q[1]` | PIN_AA24 | LED1 | 3.3-V LVTTL |
| `q[2]` | PIN_V16 | LED2 | 3.3-V LVTTL |
| `q[3]` | PIN_V15 | LED3 | 3.3-V LVTTL |

### Comportement attendu

- Les LEDs LED3 à LED0 affichent la valeur du compteur en binaire, qui change **une fois par seconde** : 0000, 0001, 0010, … 1001 (9), puis 0000. Un tour complet dure 10 s.
- LED0 change d'état chaque seconde, LED3 ne s'allume que pour 8 et 9.
- Tant que KEY0 est appuyé, toutes les LEDs sont éteintes. Au relâchement, le comptage repart de 0 et la première incrémentation arrive 1 s plus tard.

### Observation sur la carte

*(à compléter : séquence observée, effet de KEY0, éventuellement une photo ou une courte vidéo)*
