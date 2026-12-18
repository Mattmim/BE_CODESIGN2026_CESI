# Livrables du TP VHDL Codesign 2026

Un dossier par exercice, contenant le code VHDL (`src/`), le testbench (`tb/`), les schémas (`schemas/`), les captures (`captures/`) et un `README.md` qui sert de base au rapport.

**Environnement** : Quartus Prime 18.1, ModelSim, Nios II SBT.
**Carte** : Terasic DE10-Nano, FPGA Cyclone V SE 5CSEBA6U23I7, horloge 50 MHz (FPGA_CLK1_50), 8 LEDs, 2 boutons KEY, 4 interrupteurs.
(Le sujet prévoit une DE0-Nano / Cyclone IV : les affectations de broches sont adaptées à la DE10-Nano.)

## Avancement

| Exercice | Dossier | État |
|---|---|---|
| Prise en main : TimerLed (`BE_Start`), LED à 1 Hz | [`00_TimerLed_BE_Start`](00_TimerLed_BE_Start/) | Simulé ; test sur carte à confirmer |
| 1. Compteur 0 à 15 | [`01_Compteur_0_15`](01_Compteur_0_15/) | Simulé |
| 2. Compteur 0 à 9 + test sur carte | [`02_Compteur_0_9`](02_Compteur_0_9/) | Terminé : simulé et testé sur carte (comptage invisible à 50 MHz, comme prévu) |
| 3. Compteur 0 à 9 cadencé à 1 s | [`03_Compteur_0_9_1s`](03_Compteur_0_9_1s/) | Simulé ; test sur carte à faire |
| 4. Machine à états `ex_mae` | [`04_MAE`](04_MAE/) | Simulé ; test sur carte à faire |
| 5. Compteur incrémenté par bouton avec anti-rebond 20 ms | [`05_Compteur_antirebond`](05_Compteur_antirebond/) | Code et testbench écrits ; simulation et test carte à faire |
| 6. SOPC Nios II `sopc_compteur` + programme C | [`06_SOPC_compteur`](06_SOPC_compteur/) | Préparé : guide Platform Designer, top-level, broches et programme C (vérifié sur PC) ; réalisation dans Quartus et test sur carte à faire |
| Partie 3. Composant propriétaire `avalon_pwm` (générateur PWM) intégré au SOPC | [`07_PWM_avalon`](07_PWM_avalon/) | Testé sur carte : registres relus, PWM mesurée à l'oscilloscope (48,776 kHz, 50 %) ; programme avec boutons et ModelSim à faire |
| BE. Acquisition du cap (boussole CMPS03 simulée par la PWM de la partie 3) : `gestion_compas` + `avalon_compas` | [`08_BE_compas`](08_BE_compas/) | Simulé (GHDL, et ModelSim pour `TB_gestion_compas`), composant ajouté à `mon_sopc`, compilé ; test sur carte à faire |
| BE. Acquisition de la vitesse du vent (anémomètre simulé par une 2e PWM, `avalon_pwm_1`) : `gestion_anemometre` + `avalon_anemometre` | [`09_BE_anemometre`](09_BE_anemometre/) | Préparé : VHDL, testbenchs simulés avec GHDL, script ModelSim, top-level avec boussole + anémomètre, broches, programmes C (vérifiés sur PC), niveau de tension vérifié ; Platform Designer, compilation et test sur carte à faire |

## Schémas des exercices

Chaque exercice a son schéma bloc, sur le modèle du schéma `ex_mae` donné au tableau (photo dans [`04_MAE/schemas/`](04_MAE/schemas/photo_tableau_ex_mae.jpg)) : nom de l'entité au-dessus du bloc, entrées à gauche, sorties à droite, horloge `clk` dessinée comme une source, branchement sur la DE10-Nano en gris. Pour les exercices 3, 5, 6, la partie 3 et les deux parties du BE, l'intérieur du bloc montre les sous-blocs. Chaque schéma existe en PNG et en SVG.

| Exercice | Schéma |
|---|---|
| TimerLed (`BE_Start`) | [`schema_BE_Start.png`](00_TimerLed_BE_Start/schemas/schema_BE_Start.png) |
| 1. Compteur 0 à 15 | [`schema_compteur_0_15.png`](01_Compteur_0_15/schemas/schema_compteur_0_15.png) |
| 2. Compteur 0 à 9 | [`schema_compteur_0_9.png`](02_Compteur_0_9/schemas/schema_compteur_0_9.png) |
| 3. Compteur 0 à 9 à 1 s | [`schema_compteur_0_9_1s.png`](03_Compteur_0_9_1s/schemas/schema_compteur_0_9_1s.png) |
| 4. MAE `ex_mae` | [`schema_ex_mae.png`](04_MAE/schemas/schema_ex_mae.png) |
| 5. Anti-rebond | [`schema_compteur_antirebond.png`](05_Compteur_antirebond/schemas/schema_compteur_antirebond.png) (et la MAE : [`mae_antirebond.png`](05_Compteur_antirebond/schemas/mae_antirebond.png)) |
| 6. SOPC `sopc_compteur` | [`schema_sopc_compteur.png`](06_SOPC_compteur/schemas/schema_sopc_compteur.png) (avec les noms des ports générés par Platform Designer) |
| Partie 3. Composant `avalon_pwm` | [`schema_avalon_pwm.png`](07_PWM_avalon/schemas/schema_avalon_pwm.png) et le SOPC complet : [`schema_sopc_pwm.png`](07_PWM_avalon/schemas/schema_sopc_pwm.png) |
| BE. Acquisition du cap | [`schema_gestion_compas.png`](08_BE_compas/schemas/schema_gestion_compas.png), [`schema_avalon_compas.png`](08_BE_compas/schemas/schema_avalon_compas.png) et la MAE : [`mae_gestion_compas.png`](08_BE_compas/schemas/mae_gestion_compas.png) |
| BE. Vitesse du vent | [`schema_gestion_anemometre.png`](09_BE_anemometre/schemas/schema_gestion_anemometre.png), [`schema_avalon_anemometre.png`](09_BE_anemometre/schemas/schema_avalon_anemometre.png) et la MAE : [`mae_gestion_anemometre.png`](09_BE_anemometre/schemas/mae_gestion_anemometre.png) |

Les schémas sont générés par [`outils/schemas/gen_schemas.py`](../outils/schemas/gen_schemas.py) (SVG), puis convertis en PNG par [`outils/schemas/render.js`](../outils/schemas/render.js).

## Temps utilisés en simulation

Pour les besoins de la simulation, les durées longues sont réduites par un paramètre générique : sinon il faudrait simuler des millions de cycles d'horloge. Le code programmé sur la carte garde les valeurs réelles. L'horloge simulée est toujours de 20 ns (50 MHz), comme sur la carte.

| Exercice | Paramètre | Valeur réelle (carte) | Valeur en simulation |
|---|---|---|---|
| TimerLed (`BE_Start`) | `max` : demi-période de la LED | 25 000 000 cycles = 0,5 s | 5 cycles = 100 ns |
| 1. Compteur 0 à 15 | aucun | 20 ns par pas | identique (pas de réduction) |
| 2. Compteur 0 à 9 | aucun | 20 ns par pas | identique (pas de réduction) |
| 3. Compteur 0 à 9 à 1 s | `max` : temps de comptage | 50 000 000 cycles = 1 s | 5 cycles = 100 ns |
| 4. MAE `ex_mae` | aucun | transitions sur les fronts de 20 ns | identique (pas de réduction) |
| 5. Anti-rebond | `duree` : temps d'appui minimum | 1 000 000 cycles = 20 ms | 5 cycles = 100 ns (appui valide en simulation) ; un second testbench utilise les 20 ms réels |
| 6. SOPC `sopc_compteur` | période de comptage du programme C | 100 × `usleep(10000)` = 1 s | pas de simulation ModelSim (facultative dans le sujet) : test direct sur carte |
| Partie 3. `avalon_pwm` | registres `freq` et `duty` (écrits par le testbench) | `freq` = 1023 : période 1024 cycles = 20,48 µs | `freq` = 9 : période 10 cycles = 200 ns |
| BE. `gestion_compas` | `N_100US` (1 degré) et `N_1S` (1 seconde) | 5000 cycles = 100 µs ; 50 000 000 cycles = 1 s | 10 cycles = 200 ns ; 25 000 cycles = 500 µs |
| BE. `gestion_anemometre` | `N_1S` (porte de 1 s) | 50 000 000 cycles = 1 s | 25 000 cycles = 500 µs (100 Hz simulés : période de 5 µs) |
