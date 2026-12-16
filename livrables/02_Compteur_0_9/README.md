# Exercice 2 : compteur de 0 à 9 et test sur carte

> Énoncé : « Modifier le programme pour que le comptage soit de 0 à 9 et le simuler, si simulation OK test expérimental sur la carte DE0 Nano. Remarque ? (Clk_50Mhz est la fréquence du Quartz présent sur la carte) »
>
> La carte utilisée est la **DE10-Nano** (Cyclone V 5CSEBA6U23I7).

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/compteur_0_9.vhd`](src/compteur_0_9.vhd) | Compteur synchrone 0 à 9 (entité `compteur_0_9`) |
| [`schemas/schema_compteur_0_9.png`](schemas/schema_compteur_0_9.png) | Schéma bloc de l'entité (aussi en `.svg`) |
| [`tb/TB_compteur_0_9.vhd`](tb/TB_compteur_0_9.vhd) | Testbench ModelSim (style `TB_TimerLed`, validation visuelle) |
| [`captures/sim_0_740ns.png`](captures/sim_0_740ns.png) | Chronogramme ModelSim de 0 à 740 ns environ |

## Schéma de l'entité

Schéma bloc de l'entité `compteur_0_9`, sur le modèle du schéma `ex_mae` donné au tableau : entrées à gauche, sorties à droite, horloge `clk` dessinée comme une source. Les annotations grises indiquent le branchement sur la DE10-Nano.

![Schéma bloc de compteur_0_9](schemas/schema_compteur_0_9.png)

## Modification par rapport à l'exercice 1

Seule la condition de rebouclage change : `if cpt = 15` devient **`if cpt = 9`**. Le compteur reste sur 4 bits, car il en faut 4 pour coder 9 (`1001`). Les valeurs 10 à 15 ne sont plus jamais atteintes.

Un cycle complet dure maintenant 10 × 20 ns = 200 ns à 50 MHz.

## Simulation (ModelSim)

### Temps de simulation

Aucune durée n'a été réduite pour cet exercice : l'horloge simulée a une période de **20 ns**, soit les 50 MHz réels de la carte, et le circuit réagit directement à chaque front d'horloge. Les instants du chronogramme correspondent donc exactement au fonctionnement réel.


Le testbench reprend la structure du `TB_TimerLed` fourni : le compteur est déclaré comme `COMPONENT` et instancié (`i1`), un process `clk_process` génère l'horloge en boucle, et un process `rst_process` pilote le reset. Il n'y a pas de vérification automatique : la validation se fait visuellement sur le chronogramme.

### Scénario (`clk_period = 20 ns`, fronts montants à 10, 30, 50… ns)

| Instant | Action | Valeur attendue de `q` |
|---|---|---|
| 0 → 40 ns | `rst = '0'` pendant 2 périodes | 0 |
| 40 ns | `rst = '1'`, le comptage démarre | 0 |
| 50 ns | 1er front après le reset | 1 |
| 210 ns | | 9 |
| 230 ns | passage de 9 à 0 | 0 |
| 410 → 430 ns | deuxième passage de 9 à 0 | 9 puis 0 |
| 530 ns | | 5 |
| 540 ns | `rst = '0'` en cours de comptage (après 25 périodes) | 0 immédiatement (reset asynchrone) |
| 600 ns | `rst = '1'` après 3 périodes de reset | 0 |
| 610 ns | reprise du comptage | 1 |
| 770 → 790 ns | passage de 9 à 0 | 9 puis 0 |

L'horloge tourne en continu (`while true loop`) : la simulation doit donc être arrêtée par la durée du `run`.

Le scénario a été vérifié avec GHDL sur 800 ns : les valeurs de `q` correspondent exactement au tableau ci-dessus.

### Lancer la simulation

```tcl
vlib work
vcom -93 compteur_0_9.vhd TB_compteur_0_9.vhd
vsim work.TB_compteur_0_9
add wave -radix unsigned sim:/tb_compteur_0_9/*
run 800 ns
```

### Capture

Signaux affichés : `clk`, `rst` et `q` (en décimal). La simulation a été lancée sur 1000 ns ; la vue montre les 740 premières nanosecondes environ.

![Chronogramme 0 à 740 ns](captures/sim_0_740ns.png)

### Analyse

- **Reset initial** : `q` reste à 0 tant que `rst = '0'` (0 à 40 ns).
- **Comptage** : au front de 50 ns, `q` passe à 1, puis augmente de 1 à chaque front montant (toutes les 20 ns) jusqu'à 9 à 210 ns.
- **Passage de 9 à 0** : au front suivant (230 ns), `q` revient à 0 au lieu de passer à 10. Le cycle se répète : 9 à 410 ns, 0 à 430 ns. Un cycle complet dure bien 10 × 20 ns = 200 ns, et la valeur ne dépasse jamais 9.
- **Reset en cours de comptage** : à 540 ns, `rst` passe à 0 alors que `q` vaut 5 (atteint à 530 ns, d'où la valeur très brève visible juste avant le 0). `q` tombe à 0 immédiatement, entre deux fronts : le reset est asynchrone.
- **Reprise** : `rst` revient à 1 à 600 ns, et le comptage repart à 1 au front de 610 ns, puis 2, 3…

Le compteur parcourt bien les valeurs 0 à 9 en boucle, et le reset le remet à 0 à tout moment. Le comportement est **conforme** à l'énoncé.

## Test sur la carte DE10-Nano

### Affectation des broches

| Signal | Broche FPGA | Élément de la carte | Standard d'E/S |
|---|---|---|---|
| `clk` | PIN_V11 | FPGA_CLK1_50 (50 MHz) | 3.3-V LVTTL |
| `rst` | PIN_AH17 | KEY0 (actif bas) | 3.3-V LVTTL |
| `q[0]` | PIN_W15 | LED0 | 3.3-V LVTTL |
| `q[1]` | PIN_AA24 | LED1 | 3.3-V LVTTL |
| `q[2]` | PIN_V16 | LED2 | 3.3-V LVTTL |
| `q[3]` | PIN_V15 | LED3 | 3.3-V LVTTL |

Équivalent dans le fichier `.qsf` :

```tcl
set_location_assignment PIN_V11  -to clk
set_location_assignment PIN_AH17 -to rst
set_location_assignment PIN_W15  -to q[0]
set_location_assignment PIN_AA24 -to q[1]
set_location_assignment PIN_V16  -to q[2]
set_location_assignment PIN_V15  -to q[3]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to rst
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to q[0]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to q[1]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to q[2]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to q[3]
```

### Remarque attendue

Le compteur est cadencé directement par le quartz de **50 MHz** : il avance de 1 toutes les **20 ns** et fait un tour complet (0 à 9) en 200 ns, soit **5 millions de tours par seconde**. L'œil ne distingue pas un clignotement au-delà d'environ 25 Hz (persistance rétinienne). On ne voit donc **pas le comptage** : les LEDs LED0 à LED3 paraissent **allumées en permanence**, mais avec une intensité réduite, qui dépend de la fraction du temps où chaque bit vaut 1 (rapport cyclique) :

| Bit | Valeurs de `q` où le bit vaut 1 | Rapport cyclique | Intensité théorique |
|---|---|---|---|
| `q[0]` (LED0) | 1, 3, 5, 7, 9 | 5/10 = 50 % | la plus forte |
| `q[1]` (LED1) | 2, 3, 6, 7 | 4/10 = 40 % | un peu plus faible |
| `q[2]` (LED2) | 4, 5, 6, 7 | 4/10 = 40 % | un peu plus faible |
| `q[3]` (LED3) | 8, 9 | 2/10 = 20 % | nettement plus faible |

Le seul effet visible est celui du reset : tant que KEY0 est appuyé, `q = 0000` et les quatre LEDs s'éteignent.

Conclusion : pour observer le comptage, il faut ralentir la cadence avec un **diviseur de fréquence** (comme dans `BE_Start`) qui ne fait avancer le compteur qu'une fois par seconde. C'est l'objet de l'exercice 3.

### Observation sur la carte

Après programmation de la DE10-Nano, on observe que **les quatre LEDs LED0 à LED3 sont toutes allumées en même temps, en permanence**. Il est impossible de voir le compteur passer d'une valeur à l'autre.

Cette observation confirme la remarque ci-dessus. Le compteur fonctionne (la simulation le prouve), mais il change de valeur toutes les 20 ns, soit 50 millions de fois par seconde. C'est bien trop rapide pour l'œil, qui ne perçoit que la moyenne : chaque LED semble simplement allumée. Pour rendre le comptage visible, il faut ralentir sa cadence à l'aide d'un diviseur de fréquence : c'est l'objet de l'exercice 3 (un pas par seconde).
