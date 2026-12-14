# Livrables du TP VHDL Codesign 2026

Un dossier par exercice, contenant le code VHDL (`src/`), le testbench (`tb/`), les captures (`captures/`) et un `README.md` qui sert de base au rapport.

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
| 6. SOPC Nios II `sopc_compteur` + programme C | | À faire |
