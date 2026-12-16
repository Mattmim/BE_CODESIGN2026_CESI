# Exercice de prise en main : TimerLed (entité `BE_Start`)

Diviseur de fréquence qui fait clignoter une LED de la DE10-Nano à 1 Hz à partir de l'horloge 50 MHz.

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/BE_Start.vhd`](src/BE_Start.vhd) | Description VHDL synthétisable (entité `BE_Start`, ex-`TimerLed`) |
| [`schemas/schema_BE_Start.png`](schemas/schema_BE_Start.png) | Schéma bloc de l'entité (aussi en `.svg`) |
| [`tb/TB_BE_Start.vhd`](tb/TB_BE_Start.vhd) | Testbench ModelSim |
| [`captures/sim_vue_globale.png`](captures/sim_vue_globale.png) | Chronogramme complet de la simulation |
| [`captures/sim_mesures_curseurs.png`](captures/sim_mesures_curseurs.png) | Chronogramme zoomé avec les mesures par curseurs |

## Schéma de l'entité

Schéma bloc de l'entité `BE_Start`, sur le modèle du schéma `ex_mae` donné au tableau : entrées à gauche, sorties à droite, horloge `clk` dessinée comme une source. Les annotations grises indiquent le branchement sur la DE10-Nano.

![Schéma bloc de BE_Start](schemas/schema_BE_Start.png)

## Description

- Entrées : `clk` (horloge 50 MHz), `rst` (reset asynchrone **actif bas**).
- Sortie : `led`.
- Paramètre générique `max` (par défaut 25 000 000).

À chaque front montant de `clk`, le compteur `temp` est incrémenté. Quand il atteint `max`, il revient à 0 et la variable `tout` est inversée ; `led` recopie `tout`.

Avec `max = 25 000 000` et une horloge de 50 MHz (période 20 ns) :

- demi-période = 25 000 000 × 20 ns = **0,5 s** ;
- la LED est donc allumée 0,5 s puis éteinte 0,5 s, soit une fréquence de clignotement de **1 Hz**.

Tant que `rst = '0'`, `led`, `temp` et `tout` sont forcés à 0, indépendamment de l'horloge.

## Cible matérielle

La carte utilisée est une **DE10-Nano** (et non la DE0-Nano du sujet) :

- FPGA : Cyclone V SE, device **5CSEBA6U23I7** ;
- outil : Quartus Prime 18.1.

### Affectation des broches

| Signal | Broche FPGA | Élément de la carte | Standard d'E/S |
|---|---|---|---|
| `clk` | PIN_V11 | FPGA_CLK1_50 (50 MHz) | 3.3-V LVTTL |
| `rst` | PIN_AH17 | KEY0 (bouton, actif bas) | 3.3-V LVTTL |
| `led` | PIN_W15 | LED0 | 3.3-V LVTTL |

Équivalent dans le fichier `.qsf` :

```tcl
set_location_assignment PIN_V11  -to clk
set_location_assignment PIN_AH17 -to rst
set_location_assignment PIN_W15  -to led
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to rst
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to led
```

Le bouton KEY0 vaut 0 quand il est appuyé : appuyer sur KEY0 remet donc le montage à zéro (LED éteinte), ce qui correspond au reset actif bas de l'entité.

## Programmation de la carte

- Programmeur : **USB-Blaster II** intégré à la DE10-Nano (port USB mini-B).
- La chaîne JTAG détectée contient deux équipements : **SOCVHPS** (le processeur ARM du SoC) puis **5CSEBA6U23** (le FPGA). Le fichier `.sof` est affecté au second.

### Problème rencontré : erreur 209015

```
Error (209015): Can't configure device. Expected JTAG ID code 0x02D110DD for device 2, but found JTAG ID code 0x02D020DD.
```

Cause : le projet avait été compilé pour un autre device que celui présent sur la carte (l'ID JTAG attendu par le `.sof` ne correspondait pas à celui lu sur la carte).

Correction : dans *Assignments > Device*, sélection du device **5CSEBA6U23I7**, recompilation complète, puis reprogrammation.

**Résultat sur carte** : *(à compléter : LED0 clignote-t-elle à 1 Hz, KEY0 l'éteint-il tant qu'il est maintenu ?)*

## Simulation (ModelSim)

### Temps réduits pour la simulation

| Paramètre | Valeur réelle (carte) | Durée réelle | Valeur en simulation | Durée simulée |
|---|---|---|---|---|
| `max` (demi-période de la LED) | 25 000 000 cycles | 0,5 s | **5 cycles** | **100 ns** |

L'horloge reste à 20 ns (50 MHz), comme sur la carte. Simuler les durées réelles imposerait des millions de cycles d'horloge : la simulation serait très longue et le chronogramme illisible, car on ne distinguerait plus les fronts d'horloge. Comme la durée est un paramètre générique, le testbench lui donne une petite valeur avec `GENERIC MAP`. Le code synthétisé pour la carte, lui, garde la valeur par défaut, et le comportement reste identique : seule l'échelle de temps change.


Simuler 25 000 000 cycles serait inutilement long : le testbench surcharge le générique avec **`max = 5`**. La demi-période attendue de la LED est alors 5 × 20 ns = **100 ns**.

Scénario du testbench (`T_CLK = 20 ns`) :

| Instant | Action |
|---|---|
| 0 → 50 ns | `rst = '0'` (reset actif) |
| 50 ns | `rst = '1'`, le compteur démarre |
| 650 ns | `rst = '0'` (deuxième reset pendant le fonctionnement) |
| 710 ns | vérification par `assert` que `led = '0'`, puis `rst = '1'` |
| 1010 ns | arrêt de l'horloge (`fin = true`) et message « Fin de simulation » |

### Vue globale

![Chronogramme complet](captures/sim_vue_globale.png)

- `led` reste à 0 pendant le reset initial (0 à 50 ns).
- Premier passage à 1 vers 150 ns (5 fronts d'horloge après la fin du reset), puis basculement toutes les 100 ns.
- Le second reset (650 à 710 ns) force `led` à 0.
- Après le relâchement, le comptage repart de zéro : `led` repasse à 1 à 810 ns.
- L'horloge s'arrête vers 1010 ns, `led` reste figée.

### Mesures par curseurs

![Mesures par curseurs](captures/sim_mesures_curseurs.png)

| Curseur | Instant | Événement observé |
|---|---|---|
| 1 | 250 ns | `led` passe de 1 à 0 |
| 2 | 350 ns | `led` repasse à 1 (100 ns après le curseur 1) |
| 3 | 650 ns | début du second reset : `led` forcée à 0 |
| 4 | 710 ns | fin du reset (durée 60 ns) |
| 5 | 810 ns | `led` repasse à 1 (100 ns après la fin du reset) |
| 6 | 910 ns | `led` repasse à 0 (100 ns plus tard) |

### Conclusion

La demi-période mesurée est de **100 ns = 5 × 20 ns**, ce qui correspond exactement à `max = 5`. Le reset asynchrone remet bien la sortie à 0 immédiatement, et le comptage redémarre de zéro à son relâchement (1er basculement 5 cycles après, à 810 ns). Le comportement est conforme ; avec `max = 25 000 000` on obtient bien 0,5 s par demi-période sur la carte.
