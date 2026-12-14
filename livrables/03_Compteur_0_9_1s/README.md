# Exercice 3 : compteur de 0 à 9 avec un temps de comptage de 1 s

> Énoncé : « Réalisation d'un compteur synchrone 0 - 9 avec un temps de comptage de 1 s. »
> Le compteur doit avancer de 1 **toutes les secondes**.

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/compteur_0_9_1s.vhd`](src/compteur_0_9_1s.vhd) | Diviseur + compteur 0 à 9 (entité `compteur_0_9_1s`) |
| [`tb/TB_compteur_0_9_1s.vhd`](tb/TB_compteur_0_9_1s.vhd) | Testbench ModelSim (style `TB_TimerLed`, diviseur réduit à 5, validation visuelle) |
| `captures/` | Chronogrammes ModelSim et photo de la carte *(à ajouter)* |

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

L'horloge tourne en continu (`while true loop`) : la simulation est arrêtée par la durée du `run`.

Le scénario a été vérifié avec GHDL sur 1600 ns : les valeurs de `q` et de `en` correspondent exactement au tableau ci-dessus.

### Lancer la simulation

```tcl
vlib work
vcom -93 compteur_0_9_1s.vhd TB_compteur_0_9_1s.vhd
vsim work.TB_compteur_0_9_1s
add wave -radix unsigned sim:/tb_compteur_0_9_1s/*
add wave sim:/tb_compteur_0_9_1s/i1/en
add wave -radix unsigned sim:/tb_compteur_0_9_1s/i1/cpt_div
run 1600 ns
```

### Captures

*(à compléter)*

### Analyse

*(à compléter avec les mesures relevées sur les captures)*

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
