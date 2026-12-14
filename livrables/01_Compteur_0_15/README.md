# Exercice 1 : compteur de 0 à 15

> Énoncé : « Faire le programme VHDL d'un compteur de 0 à 15 et le simuler. »

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/compteur_0_15.vhd`](src/compteur_0_15.vhd) | Compteur synchrone 4 bits (entité `compteur_0_15`) |
| [`tb/TB_compteur_0_15.vhd`](tb/TB_compteur_0_15.vhd) | Testbench ModelSim auto-vérifiant |
| `captures/` | Chronogrammes ModelSim *(à ajouter)* |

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

*(à compléter : chronogramme complet, et zoom sur le passage 15 → 0 et sur le reset)*

### Analyse

*(à compléter avec les mesures relevées sur les captures)*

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
