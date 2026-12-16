# Exercice 1 : compteur de 0 à 15

> Énoncé : « Faire le programme VHDL d'un compteur de 0 à 15 et le simuler. »

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/compteur_0_15.vhd`](src/compteur_0_15.vhd) | Compteur synchrone 4 bits (entité `compteur_0_15`) |
| [`schemas/schema_compteur_0_15.png`](schemas/schema_compteur_0_15.png) | Schéma bloc de l'entité (aussi en `.svg`) |
| [`tb/TB_compteur_0_15.vhd`](tb/TB_compteur_0_15.vhd) | Testbench ModelSim auto-vérifiant |
| [`captures/sim_0_560ns.png`](captures/sim_0_560ns.png) | Chronogramme de 0 à 560 ns (démarrage, premier passage 15 → 0, reset) |
| [`captures/sim_480_1000ns.png`](captures/sim_480_1000ns.png) | Chronogramme de 480 à 1000 ns (reset, reprise, second passage 15 → 0, fin) |

## Schéma de l'entité

Schéma bloc de l'entité `compteur_0_15`, sur le modèle du schéma `ex_mae` donné au tableau : entrées à gauche, sorties à droite, horloge `clk` dessinée comme une source. Les annotations grises indiquent le branchement sur la DE10-Nano.

![Schéma bloc de compteur_0_15](schemas/schema_compteur_0_15.png)

## Description

- Entrées : `clk` (horloge 50 MHz), `rst` (reset asynchrone **actif bas**, comme dans `BE_Start`).
- Sortie : `q`, vecteur 4 bits (`std_logic_vector(3 downto 0)`).
- Bibliothèque : `ieee.numeric_std` (type `unsigned` pour le calcul, conversion en `std_logic_vector` pour la sortie).

Fonctionnement :

- tant que `rst = '0'`, le compteur interne `cpt` est forcé à 0, sans attendre l'horloge ;
- à chaque front montant de `clk`, `cpt` augmente de 1 ;
- quand `cpt` vaut 15, le front suivant le ramène à 0 (le retour est écrit explicitement avec `if cpt = 15`, même si un `unsigned` 4 bits reviendrait de toute façon à 0 par débordement).

Le compteur parcourt donc 16 valeurs (0 à 15) : un cycle complet dure 16 × 20 ns = 320 ns à 50 MHz.

## Simulation (ModelSim)

### Temps de simulation

Aucune durée n'a été réduite pour cet exercice : l'horloge simulée a une période de **20 ns**, soit les 50 MHz réels de la carte, et le circuit réagit directement à chaque front d'horloge. Les instants du chronogramme correspondent donc exactement au fonctionnement réel.


### Scénario du testbench (`T_CLK = 20 ns`, fronts montants à 10, 30, 50… ns)

Le reset est relâché à 45 ns, entre deux fronts, pour que le premier comptage tombe sans ambiguïté sur le front de 50 ns.

| Instant | Action | Valeur attendue de `q` |
|---|---|---|
| 0 → 45 ns | `rst = '0'` | 0 |
| 50 ns | 1er front après le reset | 1 |
| 330 ns | | 15 |
| 350 ns | passage de 15 à 0 | 0 |
| 490 ns | | 7 |
| 505 ns | `rst = '0'` en cours de comptage | 0 immédiatement (reset asynchrone) |
| 565 ns | vérification `q = "0000"` par `assert`, puis `rst = '1'` | 0 |
| 570 ns | reprise du comptage | 1 |
| 850 ns | | 15 |
| 870 ns | deuxième passage de 15 à 0 | 0 |
| 950 ns | arrêt de l'horloge, message « Fin de simulation » | 4 |

Un second process (`verif`) calcule la valeur attendue à chaque front d'horloge et la compare à `q` 1 ns plus tard. Toute différence affiche un message `Erreur : q = …, attendu …` dans la console ModelSim. Une simulation correcte n'affiche que « Fin de simulation ».

Le testbench a été vérifié avec GHDL (VHDL-93 et VHDL-2008) : aucune erreur. En modifiant volontairement le compteur pour qu'il reboucle à 14, le testbench signale bien l'erreur à 331 ns.

### Lancer la simulation

Dans la console (Transcript) de ModelSim, depuis le dossier contenant les deux fichiers :

```tcl
vlib work
vcom -93 compteur_0_15.vhd TB_compteur_0_15.vhd
vsim work.TB_compteur_0_15
add wave -radix unsigned sim:/tb_compteur_0_15/*
run 1 us
```

### Captures

Signaux affichés : `clk`, `rst`, `q` (en décimal, puis détaillé bit par bit `q(3)` à `q(0)`) et `fin`.

**De 0 à 560 ns**

![Chronogramme 0 à 560 ns](captures/sim_0_560ns.png)

**De 480 à 1000 ns**

![Chronogramme 480 à 1000 ns](captures/sim_480_1000ns.png)

### Analyse

- **Reset initial** : `q` reste à 0 tant que `rst = '0'` (0 à 45 ns), malgré les fronts d'horloge à 10 et 30 ns.
- **Comptage** : dès le front de 50 ns, `q` prend la valeur 1, puis augmente de 1 à chaque front montant (toutes les 20 ns) : 2, 3, … jusqu'à 15 à 330 ns.
- **Passage de 15 à 0** : au front de 350 ns, `q` revient à 0 puis repart à 1, 2, … Sur le détail des bits, on voit que `q(0)` change à chaque front, `q(1)` tous les 2 fronts, `q(2)` tous les 4 et `q(3)` tous les 8 : c'est le comptage binaire naturel. `q(3)` passe à 1 de 8 à 15 (190 à 350 ns), puis retombe avec les autres bits au retour à 0.
- **Reset en cours de comptage** : à 505 ns, `q` vaut 7 et tombe à 0 immédiatement, au milieu d'une période d'horloge, sans attendre le front de 510 ns. Cela confirme que le reset est **asynchrone**. Il reste à 0 jusqu'à 565 ns.
- **Reprise** : le comptage repart de 1 au front de 570 ns, atteint 15 à 850 ns et revient à 0 à 870 ns, soit exactement 16 fronts (320 ns) après la reprise.
- **Fin** : `fin` passe à TRUE à 950 ns, l'horloge s'arrête et `q` reste figé à 4.

Le compteur parcourt bien les 16 valeurs de 0 à 15 puis reboucle, et le reset actif bas le remet à 0 à tout moment. Le comportement est **conforme** à l'énoncé.

## Sur la carte (pour plus tard)

Les 4 bits pourront être affichés sur LED0 à LED3 de la DE10-Nano :

| Signal | Broche FPGA | Élément de la carte |
|---|---|---|
| `clk` | PIN_V11 | FPGA_CLK1_50 |
| `rst` | PIN_AH17 | KEY0 |
| `q[0]` | PIN_W15 | LED0 |
| `q[1]` | PIN_AA24 | LED1 |
| `q[2]` | PIN_V16 | LED2 |
| `q[3]` | PIN_V15 | LED3 |

Standard d'E/S : 3.3-V LVTTL. À 50 MHz le comptage est bien trop rapide pour l'œil : les LEDs paraîtraient toutes allumées à moitié. Il faudra ralentir le comptage avec un diviseur, comme dans `BE_Start` (c'est l'objet de l'exercice 3).
