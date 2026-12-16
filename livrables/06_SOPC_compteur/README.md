# Exercice 6 : SOPC `sopc_compteur` (Nios II)

> Énoncé : « Réaliser le SOPC sopc_compteur, test expérimental sur carte. » Le SOPC dispose de deux entrées (boutons poussoirs actifs à 0) et de huit sorties (LEDs). Un programme C incrémente périodiquement une variable de type octet et l'affiche sur les LEDs ; les deux boutons permettent respectivement de remettre la variable à 0 et de bloquer le comptage.

*Exercice pas encore réalisé : ce dossier ne contient pour l'instant que le schéma prévisionnel.*

## Fichiers

| Fichier | Rôle |
|---|---|
| [`schemas/schema_sopc_compteur.png`](schemas/schema_sopc_compteur.png) | Schéma bloc prévisionnel du SOPC (aussi en `.svg`) |

## Schéma du SOPC

Même présentation que les schémas des exercices précédents. L'intérieur du bloc montre les composants ajoutés dans Platform Designer, reliés par le bus Avalon :

- processeur **Nios II/e** (version économique) ;
- **On-chip RAM** de 20 ko, choisie comme *reset vector* et *exception vector* du processeur ;
- **PIO BOUTONS** : 2 bits en entrée ;
- **PIO LEDS** : 8 bits en sortie ;
- **JTAG UART** sur l'interruption n° 16, pour la liaison avec le PC (téléchargement du programme, `printf`, debug) ;
- **sysid**, l'identifiant du système.

![Schéma bloc de sopc_compteur](schemas/schema_sopc_compteur.png)

La DE10-Nano n'a que deux boutons (KEY0 et KEY1), tous deux utilisés par `boutons[1..0]` : l'entrée `reset_n` du système devra être reliée à '1' (VCC) ou à un interrupteur. Les noms exacts des ports seront ceux générés par Platform Designer (par exemple `clk_clk`, `reset_reset_n`, `boutons_export`, `leds_export`) : le schéma sera mis à jour une fois le SOPC réalisé.

D'après le programme C du sujet (`a = *boutons & 3`, boutons actifs à 0) :

| `a` | Boutons appuyés | Action |
|---|---|---|
| 3 | aucun | `leds + 1` toutes les secondes |
| 2 | KEY0 (bit 0) | comptage bloqué |
| 1 | KEY1 (bit 1) | remise à 0 |
| 0 | les deux | remise à 0 |
