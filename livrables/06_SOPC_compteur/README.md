# Exercice 6 : SOPC `sopc_compteur` (Nios II)

> Énoncé : « Réaliser le SOPC sopc_compteur, test expérimental sur carte. » Le SOPC dispose de deux entrées et de huit sorties logiques. Le logiciel d'application, développé en langage C, incrémente périodiquement une variable de type octet et l'affiche sur huit LEDs. Les deux entrées (boutons poussoirs actifs à 0) permettent respectivement de remettre la variable à 0 et de bloquer le comptage. La mémoire utilisée est intégrée au FPGA (RAM on-chip).

Un SOPC (*System On Programmable Chip*) est un microcontrôleur construit dans le FPGA : un processeur *softcore* **Nios II** (processeur 32 bits d'Intel décrit en HDL), de la mémoire et des périphériques, assemblés avec **Platform Designer** (anciennement Qsys / SOPC Builder). On développe d'abord le **matériel** (Quartus + Platform Designer), puis le **logiciel** (programme C dans Nios II Software Build Tools for Eclipse).

*État : système `mon_sopc` créé dans Platform Designer, projet compilé (`sopc_computer.sof`, ressources relevées). Il reste le logiciel Nios II et le test sur carte (section [Test sur carte](#test-sur-carte) à compléter).*

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/sopc_compteur.vhd`](src/sopc_compteur.vhd) | Top-level VHDL : instancie le système `mon_sopc` et le relie à la carte (remplace la feuille `sopc_compteur.bdf` du sujet, voir [1.5](#15-retour-dans-quartus--qip-top-level-broches-compilation)) |
| [`src/sopc_compteur_pins.tcl`](src/sopc_compteur_pins.tcl) | Script d'affectation des broches DE10-Nano (Tools > Tcl Scripts) |
| [`src/sopc_compteur.sdc`](src/sopc_compteur.sdc) | Contrainte d'horloge 50 MHz pour le Timing Analyzer (facultatif) |
| [`soft/test_boutons/boutons_leds.c`](soft/test_boutons/boutons_leds.c) | Premier programme de test : les boutons allument les LEDs (projet `test_boutons`) |
| [`soft/test_sujet/leds_boutons_sujet.c`](soft/test_sujet/leds_boutons_sujet.c) | Programme C du sujet, adapté au projet (même structure : pointeurs sur les PIO, `switch`) |
| [`soft/test_compteur/compteur.c`](soft/test_compteur/compteur.c) | Programme C du compteur (projet `test_compteur`, modèle *Hello World Small*) |
| [`schemas/schema_sopc_compteur.png`](schemas/schema_sopc_compteur.png) | Schéma bloc du SOPC avec les noms réels des ports (aussi en `.svg`) |
| [`captures/platform_designer_address_map.png`](captures/platform_designer_address_map.png) | Carte des adresses du système `mon_sopc` (Platform Designer, onglet *Address Map*) |
| `captures/` | Rapport de compilation, console Nios II, photo de la carte *(à ajouter)* |

## Schéma du SOPC

Même présentation que les schémas des exercices précédents. Le bloc extérieur est le top-level `sopc_compteur` (ports `clk`, `boutons`, `leds`). Il contient l'instance `u0` du système **`mon_sopc`** généré par Platform Designer, dont les ports (en bleu, police fixe) portent les noms générés : `clk_clk`, `reset_reset_n`, `boutons_export`, `leds_export`. À l'intérieur, chaque bloc porte le nom du composant dans Platform Designer.

![Schéma bloc de sopc_compteur](schemas/schema_sopc_compteur.png)

Le système s'appelle `mon_sopc` (nom utilisé par le sujet pour le `.sopcinfo`) et non `sopc_compteur`, pour ne pas avoir deux entités du même nom : `sopc_compteur` est déjà le top-level du projet.

La DE10-Nano n'a que deux boutons, KEY0 et KEY1, tous deux pris par `boutons[1..0]`. L'entrée `reset_reset_n` du système est donc reliée à `'1'` (reset inactif). Ce n'est pas gênant : le téléchargement du programme par le JTAG remet le processeur à zéro.

## Partie 1 : développement du matériel

### 1.1 Projet Quartus

- File > New Project Wizard : répertoire de travail, nom du projet **`sopc_compteur`**, top-level **`sopc_compteur`**.
- Composant : **Cyclone V SE `5CSEBA6U23I7`** (DE10-Nano). Le sujet indique le EP4CE22F17C6N de la DE0-Nano, qui n'est pas notre carte.

### 1.2 Platform Designer : création du système `mon_sopc`

Tools > Platform Designer, puis File > Save As **`mon_sopc.qsys`** dans le répertoire du projet. Le composant d'horloge `clk_0` (50 MHz) est déjà présent. Les composants s'ajoutent depuis l'*IP Catalog* (à gauche, le champ de recherche trouve chaque IP par le mot-clé indiqué). On les renomme par clic droit > Rename.

| Composant (mot-clé dans l'IP Catalog) | Nom à donner | Réglages |
|---|---|---|
| Nios II Processor (`nios`) | `cpu` | Onglet *Main* : **Nios II/e** (version économique). Les vecteurs se règlent après les connexions (1.4). |
| On-Chip Memory (RAM or ROM) (`on-chip`) | `onchip_ram` | Type **RAM (Writable)**, largeur 32 bits, *Total memory size* **20480** octets (20 ko) |
| PIO (Parallel I/O) (`pio`) | `boutons` | *Width* **2**, *Direction* **Input**, pas d'interruption ni de capture de front |
| PIO (Parallel I/O) (`pio`) | `leds` | *Width* **8**, *Direction* **Output**, *Output Port Reset Value* 0x00 |
| JTAG UART (`jtag uart`) | `jtag_uart` | Réglages par défaut (FIFO de 64 octets) |
| System ID Peripheral (`system id`) | `sysid` | *32 bit System ID* : un numéro au choix, par exemple 6 |

Les **noms comptent** : le fichier `system.h` du logiciel crée ses constantes à partir d'eux (`boutons` donne `BOUTONS_BASE`, `leds` donne `LEDS_BASE`). Le programme C ne compile que si les deux PIO s'appellent exactement `boutons` et `leds`.

Le sujet parle de trois versions du Nios II (économique, standard, rapide). Dans Quartus 18.1, le Nios II « Gen2 » ne propose plus que **Nios II/e** (économique) et **Nios II/f** (rapide). On prend la /e, la plus petite, qui ne demande pas de licence.

### 1.3 Connexions (onglet *System Contents*)

Une connexion se fait en cliquant sur le rond blanc à l'intersection de deux lignes (rond noir = connecté).

| Depuis | Vers |
|---|---|
| `clk_0.clk` | l'entrée `clk` de tous les composants (`cpu`, `onchip_ram`, `boutons`, `leds`, `jtag_uart`, `sysid`) |
| `clk_0.clk_reset` | l'entrée `reset` de tous les composants |
| `cpu.debug_reset_request` | l'entrée `reset` de tous les composants (le debugger peut ainsi remettre le système à zéro) |
| `cpu.data_master` | `onchip_ram.s1`, `boutons.s1`, `leds.s1`, `jtag_uart.avalon_jtag_slave`, `sysid.control_slave`, `cpu.debug_mem_slave` |
| `cpu.instruction_master` | `onchip_ram.s1`, `cpu.debug_mem_slave` |
| `jtag_uart.irq` | `cpu.irq`, avec le numéro **16** dans la colonne IRQ |

Signaux à **exporter** (colonne *Export*, double-clic), avec ces noms :

| Interface | Nom d'export | Port généré |
|---|---|---|
| `clk_0.clk_in` | `clk` (par défaut) | `clk_clk` |
| `clk_0.clk_in_reset` | `reset` (par défaut) | `reset_reset_n` |
| `boutons.external_connection` | **`boutons`** | `boutons_export` |
| `leds.external_connection` | **`leds`** | `leds_export` |

Par défaut, Platform Designer propose `boutons_external_connection` : il faut raccourcir le nom en `boutons` (et `leds`), sinon le port s'appelle `boutons_external_connection_export` et le top-level VHDL fourni ne correspond plus.

### 1.4 Vecteurs, adresses, génération

1. Double-clic sur `cpu`, onglet *Vectors* : **Reset vector memory = `onchip_ram.s1`** et **Exception vector memory = `onchip_ram.s1`** (décalages proposés : 0x0 et 0x20). La RAM n'apparaît dans la liste qu'une fois reliée à `instruction_master`.
2. System > **Assign Base Addresses** : Platform Designer place chaque composant dans l'espace d'adressage du processeur. Ne pas utiliser ensuite *Assign Interrupt Numbers*, qui renumérote les IRQ (le JTAG UART doit rester sur la 16).
3. La fenêtre *System Messages* doit indiquer **0 erreur**. Avant l'étape 1, elle signale *exception slave is not specified* : c'est normal.
4. File > Save, puis **Generate HDL…** : *Synthesis* en **VHDL**, cocher *Create block symbol file (.bsf)*, *Simulation* à *None*, puis *Generate*.

Adresses attribuées par *Assign Base Addresses* (onglet *Address Map*) :

![Address Map de mon_sopc dans Platform Designer](captures/platform_designer_address_map.png)

| Composant | Interface | Adresse de base | Adresse de fin | Taille |
|---|---|---|---|---|
| `onchip_ram` | `s1` | 0x0000 8000 | 0x0000 CFFF | 0x5000 = 20 480 octets (20 ko) |
| `cpu` | `debug_mem_slave` | 0x0001 0800 | 0x0001 0FFF | 2 ko (module de debug JTAG) |
| `leds` | `s1` | 0x0001 1000 | 0x0001 100F | 16 octets (4 registres de 32 bits) |
| `boutons` | `s1` | 0x0001 1010 | 0x0001 101F | 16 octets (4 registres de 32 bits) |
| `sysid` | `control_slave` | 0x0001 1020 | 0x0001 1027 | 8 octets |
| `jtag_uart` | `avalon_jtag_slave` | 0x0001 1028 | 0x0001 102F | 8 octets |

Lecture de la carte des adresses :

- La RAM et le module de debug sont vus par les **deux maîtres** du processeur (`instruction_master` pour lire le programme, `data_master` pour les données). Les périphériques ne sont vus que par `data_master`.
- La RAM de 20 ko commence à **0x8000** et non à 0 : Platform Designer aligne chaque composant sur une adresse multiple de sa taille arrondie à la puissance de 2 supérieure (32 ko = 0x8000). Le *reset vector* est donc en 0x0000 8000 et l'*exception vector* en 0x0000 8020.
- Ces adresses se retrouvent dans `system.h` du BSP (`LEDS_BASE` = 0x11000, `BOUTONS_BASE` = 0x11010) : c'est pour cela que le programme C utilise les noms et pas les valeurs.

### 1.5 Retour dans Quartus : `.qip`, top-level, broches, compilation

1. **Ajouter le système au projet** : Project > Add/Remove Files in Project > `mon_sopc/synthesis/mon_sopc.qip`.
2. **Top-level**, au choix (pas les deux, les deux fichiers définissent la même entité `sopc_compteur`) :
   - **Version VHDL (fichier fourni)** : ajouter [`src/sopc_compteur.vhd`](src/sopc_compteur.vhd) au projet, puis Project > Set as Top-Level Entity. Il n'y a rien d'autre à faire : le fichier contient déjà la déclaration du composant `mon_sopc` (recopiée du modèle `mon_sopc/mon_sopc_inst.vhd` généré par Platform Designer) et son instanciation, nommée `u0` dans le code (`u0 : mon_sopc port map (...)`). Après Processing > Start > Start Analysis & Elaboration, l'onglet *Hierarchy* du Project Navigator montre `sopc_compteur`, puis en dessous `mon_sopc:u0` avec ses composants (`cpu`, `onchip_ram`, `boutons`, `leds`…).
   - **Version schéma (méthode du sujet)** : File > New > Block Diagram/Schematic File, enregistrer en `sopc_compteur.bdf`. Double-clic dans la feuille > Project > `mon_sopc`. Ajouter une broche d'entrée `clk`, une broche d'entrée `boutons[1..0]`, une broche de sortie `leds[7..0]` (fils de bus épais pour les vecteurs) et un symbole `vcc` sur `reset_reset_n`.
3. **Broches** : Tools > Tcl Scripts > [`src/sopc_compteur_pins.tcl`](src/sopc_compteur_pins.tcl) > Run, ou à la main dans le Pin Planner :

| Port | Signal de la carte | Broche |
|---|---|---|
| `clk` | FPGA_CLK1_50 | PIN_V11 |
| `boutons[0]` | KEY0 | PIN_AH17 |
| `boutons[1]` | KEY1 | PIN_AH16 |
| `leds[0]` à `leds[3]` | LED0 à LED3 | PIN_W15, PIN_AA24, PIN_V16, PIN_V15 |
| `leds[4]` à `leds[7]` | LED4 à LED7 | PIN_AF26, PIN_AE26, PIN_Y16, PIN_AA23 |

   Toutes en **3.3-V LVTTL**. Le manuel de la DE10-Nano ne liste que LED0 à LED5 (son tableau 3-8 s'arrête là) ; LED6 et LED7 viennent du manuel de la DE0-Nano-SoC, carte jumelle qui utilise les mêmes broches pour LED0 à LED5.
4. *(Facultatif)* ajouter [`src/sopc_compteur.sdc`](src/sopc_compteur.sdc) au projet : il déclare l'horloge de 50 MHz pour le Timing Analyzer.
5. Processing > Start Compilation : on obtient `output_files/sopc_compteur.sof`.

Résultats de compilation (Compilation Report > Fitter > Resource Usage Summary, projet compilé le 16/12/2026) :

| Ressource | Utilisé | Remarque |
|---|---|---|
| ALM (logique) | 714 / 41 910 (2 %) | le Nios II/e et ses périphériques sont très petits |
| Registres | 976 | |
| Broches d'E/S | 11 / 314 (4 %) | `clk` + 2 boutons + 8 LEDs |
| Bits de mémoire bloc | 175 104 / 5 662 720 (3 %) | voir le calcul ci-dessous |
| Blocs M10K | 37 / 553 (7 %) | soit 378 880 bits réservés (37 × 10 240) |
| Blocs DSP, PLL | 0 | le Nios II/e n'a pas de multiplieur matériel |
| Fmax de `clk` (Timing Analyzer, *Slow 1100mV 100C Model*) | **110,53 MHz** | supérieure aux 50 MHz de la carte : marge × 2,2 (période minimale 9,05 ns pour 20 ns disponibles) ; modèle à 100 °C car le 5CSEBA6U23**I**7 est en gamme industrielle (-40 °C à 100 °C) |
| Fmax de `altera_reserved_tck` | 90,39 MHz | horloge du JTAG (téléchargement, debug, JTAG UART), fournie par le câble USB-Blaster II à une fréquence bien plus basse |

Les 175 104 bits de mémoire se décomposent exactement ainsi (calcul fait à partir des tailles des composants) :

| Mémoire | Bits |
|---|---|
| RAM on-chip `onchip_ram` : 20 480 octets × 8 | 163 840 |
| RAM du module de debug du `cpu` (*debug_mem_slave*, 256 mots de 32 bits) | 8 192 |
| Banc de registres du Nios II : 32 registres × 32 bits, en 2 copies pour lire 2 registres à la fois | 2 048 |
| FIFO d'émission et de réception du `jtag_uart` : 2 × 64 octets × 8 | 1 024 |
| **Total** | **175 104** |

Quartus réserve pourtant 37 blocs M10K (378 880 bits), car un bloc ne peut servir qu'à une seule mémoire : chaque petite mémoire occupe un bloc entier. Le total tombe juste si la RAM de 20 ko utilise 32 blocs, chacun en mode 8K × 1 bit (un bit de chaque mot de 32 bits, 5 120 cases utilisées sur 8 192). Les 5 autres blocs servent aux mémoires du debug, du banc de registres et du JTAG UART. Cette répartition est déduite du calcul : elle se vérifie dans le Fitter, rubrique *RAM Summary*.

### 1.6 Programmation du FPGA

Tools > Programmer, comme pour les exercices précédents : *Hardware Setup* = **DE-SoC [USB-1]**, *Auto Detect* (la chaîne JTAG contient le processeur ARM de la carte, `SOCVHPS`, puis le FPGA `5CSEBA6`), sélectionner la ligne du **5CSEBA6** > *Change File* > `sopc_compteur.sof` > cocher *Program/Configure* > *Start*.

Après la programmation, les LEDs restent éteintes : le Nios II attend son programme.

## Partie 2 : développement du logiciel

### 2.1 Projet Nios II SBT

On fait deux projets logiciels sur le même matériel : d'abord **`test_boutons`**, un petit programme qui vérifie les boutons et les LEDs, puis **`test_compteur`**, le compteur du sujet. Chaque projet a son propre `main`, il faut donc un projet par programme.

1. Tools > **Nios II Software Build Tools for Eclipse**, espace de travail : un dossier `software` dans le répertoire du projet.
2. File > New > **Nios II Application and BSP from Template** :
   - *SOPC Information File* : `mon_sopc.sopcinfo` (répertoire du projet), *CPU* : `cpu` ;
   - *Project name* : **`test_boutons`** (puis, pour le second projet, **`test_compteur`**) ;
   - *Template* : **Hello World Small**, puis *Finish*.

   Deux projets apparaissent : `test_boutons` (l'application) et `test_boutons_bsp` (le *Board Support Package* : pilotes, `system.h`, éditeur de liens).
3. Remplacer `hello_world_small.c` par le programme ([`boutons_leds.c`](soft/test_boutons/boutons_leds.c) pour `test_boutons`, [`compteur.c`](soft/test_compteur/compteur.c) pour `test_compteur`) : copier le fichier dans le dossier du projet, supprimer `hello_world_small.c`, puis clic droit > Refresh. On peut aussi simplement coller le code dans `hello_world_small.c`.
4. Clic droit sur le projet > **Build Project**. La console indique la taille du programme (*KBytes program size*) et la place restante (*KBytes free for stack + heap*) dans les 20 ko : à relever.

### 2.2 Premier programme : les boutons allument les LEDs

Avant le compteur, [`boutons_leds.c`](soft/test_boutons/boutons_leds.c) vérifie que le matériel fonctionne : lecture du PIO `boutons`, écriture du PIO `leds` et messages sur la console par le JTAG UART.

```c
boutons = IORD_ALTERA_AVALON_PIO_DATA(BOUTONS_BASE) & 3;   // bit à 0 = bouton appuyé
appuis  = ~boutons & 3;                                    // bit à 1 = bouton appuyé
leds = 0;
if (appuis & 1) leds |= 0x0F;                              // KEY0 : LED0 à LED3
if (appuis & 2) leds |= 0xF0;                              // KEY1 : LED4 à LED7
IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, leds);
```

| Boutons appuyés | `boutons` lu | LEDs allumées | `leds` |
|---|---|---|---|
| aucun | 3 (`11`) | aucune | 0x00 |
| KEY0 | 2 (`10`) | LED0 à LED3 | 0x0F |
| KEY1 | 1 (`01`) | LED4 à LED7 | 0xF0 |
| les deux | 0 (`00`) | les 8 | 0xFF |

La boucle tourne sans pause : les LEDs suivent les boutons immédiatement. La console affiche une ligne `boutons = …, leds = …` à chaque changement.

L'inversion `~boutons` est nécessaire parce que les boutons sont **actifs à 0**. La version la plus courte, en commentaire dans le programme du sujet (`*leds = *boutons;`), fait l'inverse de ce qu'on attend : LED0 et LED1 sont **allumées au repos** et s'éteignent quand on appuie. C'est une bonne façon de constater que les boutons sont actifs à 0.

Le programme a été vérifié sur PC (gcc, faux registres PIO) pour les 4 combinaisons de boutons.

### 2.3 Le programme du sujet, adapté au projet

[`leds_boutons_sujet.c`](soft/test_sujet/leds_boutons_sujet.c) reprend le programme donné dans le sujet, avec sa structure (pointeurs `boutons` et `leds` sur les adresses des PIO, lecture une fois par seconde, `switch` sur `a`). Trois modifications le font fonctionner sur notre projet *Hello World Small* :

| Programme du sujet | Version adaptée | Raison |
|---|---|---|
| `#include <stdio.h>` et `printf("boutons = %d \n", a)` | `alt_printf("boutons = %x\n", a)` | `printf` est trop gros pour les 20 ko de RAM avec ce modèle (voir l'erreur *onchip_ram overflowed*). `alt_printf` ne connaît pas `%d` ; `a` valant 0 à 3, `%x` affiche la même chose. |
| `#define leds (unsigned int*) LEDS_BASE` | `(volatile unsigned int *) LEDS_BASE` | `volatile` oblige le compilateur à réellement lire et écrire le PIO à chaque accès. |
| — | `*leds = 0;` avant la boucle | LEDs éteintes au démarrage. |

`*leds = *leds + 1` fonctionne parce qu'une lecture du registre de données d'un PIO en sortie renvoie la valeur présente sur ses sorties. Comme le PIO ne fait que 8 bits, 255 + 1 revient à 0. Les boutons ne sont lus qu'une fois par seconde, après `usleep(1000000)` : il faut garder un bouton appuyé au moins 1 s pour que l'action soit prise en compte. C'est ce que corrige `compteur.c` (2.4), qui lit les boutons toutes les 10 ms.

Vérifié sur PC (gcc, faux registres) sur 11 secondes simulées : comptage, blocage par KEY0, remise à 0 par KEY1 puis par les deux boutons.

### 2.4 Le programme `compteur.c`

```c
a = IORD_ALTERA_AVALON_PIO_DATA(BOUTONS_BASE) & 3;   // lecture des 2 boutons
switch (a)
{
    case 0 :                                         // les deux boutons appuyés
    case 1 : compteur = 0; ticks = 0; break;         // KEY1 appuyé : remise à 0
    case 2 : break;                                  // KEY0 appuyé : comptage bloqué
    case 3 : if (++ticks >= 100) { ticks = 0; compteur++; } break;   // on compte
}
IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, compteur);    // affichage sur les LEDs
usleep(10000);                                       // 10 ms
```

Les boutons sont **actifs à 0** : un bit vaut 0 quand son bouton est appuyé.

| `a` (bit 1 = KEY1, bit 0 = KEY0) | Boutons appuyés | Action |
|---|---|---|
| 3 (`11`) | aucun | `compteur + 1` chaque seconde |
| 2 (`10`) | KEY0 | comptage bloqué |
| 1 (`01`) | KEY1 | remise à 0 |
| 0 (`00`) | les deux | remise à 0 |

La logique est celle du programme du sujet (même `switch` sur `a = *boutons & 3`), avec quelques différences :

| | Programme du sujet | `compteur.c` |
|---|---|---|
| Variable comptée | relit le registre des LEDs (`*leds = *leds + 1`) | variable octet `compteur` (`alt_u8`), comme le demande le cahier des charges ; 255 + 1 revient à 0 |
| Accès aux PIO | pointeurs sur `BOUTONS_BASE` et `LEDS_BASE` | macros `IORD/IOWR_ALTERA_AVALON_PIO_DATA` de `altera_avalon_pio_regs.h` (même accès, écrit de façon plus lisible) |
| Lecture des boutons | une fois par seconde, après `usleep(1000000)` : il faut garder le bouton appuyé jusqu'à 1 s | toutes les 10 ms : réaction immédiate ; le comptage a lieu toutes les 100 lectures (1 s) |
| Console | `printf("boutons = %d")` chaque seconde | `alt_printf` seulement quand les boutons ou le compteur changent |

`alt_printf` (de `sys/alt_stdio.h`) est la version légère de `printf` utilisée par le modèle *Hello World Small* : elle ne connaît que `%c`, `%s` et `%x`, d'où l'affichage en hexadécimal. Elle laisse beaucoup plus de place libre dans les 20 ko de RAM que `printf`. Les variables `compteur` et `a` sont globales pour pouvoir les observer dans le debugger.

Les rebonds des boutons ne gênent pas : les KEY de la DE10-Nano sont déjà filtrées sur la carte par un trigger de Schmitt (manuel, § 3.6.1), et le programme ne lit les boutons que toutes les 10 ms.

Le programme a été vérifié avant le test sur carte : compilé sur PC avec `gcc`, avec de fausses versions de `system.h` et des registres PIO, et un scénario de boutons sur 268 s simulées (comptage, blocage par KEY0, remise à 0 par KEY1 puis par les deux boutons, passage de 255 à 0). Les 15 vérifications sont correctes.

### 2.5 Exécution et débogage

1. Programmer d'abord le FPGA avec `sopc_compteur.sof` (1.6).
2. Clic droit sur le projet (`test_boutons`, puis `test_compteur`) > **Run As > Nios II Hardware**. Si l'onglet *Target Connection* ne trouve pas le processeur : *Refresh Connections*. Le programme est téléchargé dans la RAM on-chip puis lancé ; la console *Nios II Console* affiche les messages du JTAG UART.
3. **Debug As > Nios II Hardware** : le programme s'arrête sur la première ligne de `main`. *Resume* lance, *Suspend* arrête, double-clic dans la marge = point d'arrêt. Pour voir `compteur` et `a` : suspendre, puis dans la vue *Variables* > clic droit > *Add Global Variables*.

## Simulation et temps réduits

### Temps réduits pour la simulation

| Paramètre | Valeur réelle (carte) | Valeur en simulation |
|---|---|---|
| Période de comptage (programme C) | 100 × `usleep(10000)` = 1 s | pas de simulation ModelSim : pas de réduction |

La simulation est facultative dans le sujet (« éventuellement simulation avec ModelSim »). Simuler le SOPC demanderait de simuler tout le processeur avec le programme chargé dans la RAM, soit 50 millions de cycles par seconde de comptage. Le test se fait donc directement sur la carte, après la vérification du programme sur PC décrite plus haut.

## Test sur carte

### Programme `test_boutons`

| Essai | Attendu | Observé |
|---|---|---|
| Aucun bouton | LEDs éteintes | *à compléter* |
| KEY0 appuyé | LED0 à LED3 allumées | *à compléter* |
| KEY1 appuyé | LED4 à LED7 allumées | *à compléter* |
| KEY0 + KEY1 | les 8 LEDs allumées | *à compléter* |
| Console Nios II | `Test boutons -> LEDs` puis une ligne par changement | *à compléter* |

### Programme `test_compteur`

Comportement attendu après *Run As* :

- la console affiche `sopc_compteur : demarrage`, puis `boutons = 3` et `compteur = 0x1`, `0x2`… chaque seconde ;
- les LEDs comptent en binaire : LED0 change chaque seconde, LED1 toutes les 2 s, … LED7 toutes les 128 s ; un tour complet (0 à 255) dure 256 s, soit 4 min 16 s ;
- **KEY0 maintenu** : les LEDs restent figées ; le comptage reprend au relâchement ;
- **KEY1** : les LEDs s'éteignent immédiatement (compteur à 0) ; le comptage repart une seconde après le relâchement ;
- **KEY0 + KEY1** : remise à 0.

| Essai | Attendu | Observé |
|---|---|---|
| Aucun bouton | +1 par seconde (10 incréments ≈ 10 s au chronomètre) | *à compléter* |
| KEY0 maintenu | comptage bloqué | *à compléter* |
| KEY1 appuyé | remise à 0 | *à compléter* |
| Console Nios II | messages `boutons = …` et `compteur = …` | *à compléter* |

`usleep` est une attente active étalonnée sur la fréquence du processeur (50 MHz). Chaque tour de boucle ajoute le temps d'exécution du programme, donc une « seconde » peut durer un peu plus de 1 s.

## Problèmes fréquents

| Symptôme | Cause et solution |
|---|---|
| *System Messages* : `mon_sopc.cpu -> exception slave is not specified` (ou *reset slave*) | Erreur normale tant que les vecteurs ne sont pas réglés : double-clic sur `cpu` > onglet *Vectors* > *Reset vector memory* et *Exception vector memory* = `onchip_ram.s1` (1.4, étape 1). Si `onchip_ram.s1` n'est pas proposé, relier d'abord `cpu.instruction_master` et `cpu.data_master` à `onchip_ram.s1`. |
| `BOUTONS_BASE` ou `LEDS_BASE` non déclaré à la compilation C | Les PIO ne s'appellent pas `boutons` et `leds` dans Platform Designer. Les renommer, regénérer, puis clic droit sur le projet `..._bsp` > Nios II > Generate BSP. |
| Erreur sur `boutons_export` ou `leds_export` à la compilation Quartus | Nom d'export différent (par exemple `boutons_external_connection_export`) : renommer l'export (1.3) ou adapter le `port map` de `sopc_compteur.vhd`. |
| `mon_sopc` introuvable dans Quartus | Le `.qip` n'est pas dans le projet (1.5, étape 1). |
| *System ID mismatch* ou *timestamp mismatch* au téléchargement | Le `.sof` et le BSP ne viennent pas de la même génération du système. Reprogrammer le `.sof`, regénérer le BSP (Nios II > Generate BSP) et recompiler. |
| *Unable to validate connection settings* au *Run As* | La configuration de lancement n'a pas de câble JTAG choisi. Run As > Run Configurations… > *Nios II Hardware* > la configuration du projet > onglet *Target Connection* > **Refresh Connections** (le câble `DE-SoC [USB-1]` et le processeur doivent apparaître) ; si besoin cocher *Ignore mismatched system ID* et *Ignore mismatched system timestamp* ; Apply puis Run. Liste vide : reprogrammer le FPGA avec le `.sof`. |
| *Target Connection* : liste *Processors* vide (le `jtaguart_0` apparaît dans *Byte Stream Devices*), bouton Run grisé | Le Nios II n'a pas d'horloge : les broches n'ont pas été affectées et Quartus a placé `clk` ailleurs que sur PIN_V11 (le JTAG UART se détecte quand même, il utilise l'horloge du câble). Vérifier la colonne *Location* dans le Pin Planner, affecter les broches (1.5, étape 3), recompiler, reprogrammer le `.sof`, puis Refresh Connections. Problème rencontré pendant le TP. |
| *Downloading ELF Process failed* au *Run As* | Liaison JTAG bloquée (souvent après plusieurs lancements ou une recompilation). Solution trouvée pendant le TP : débrancher puis rebrancher le câble USB de la carte, reprogrammer le `.sof` (le FPGA perd sa configuration), Refresh Connections, puis Run. |
| *No Nios II target connection* | Le FPGA n'est pas programmé avec `sopc_compteur.sof`, ou le câble n'est pas sélectionné : Programmer d'abord, puis *Refresh Connections*. |
| Le programme se bloque quand la console est fermée | Le JTAG UART attend que le PC lise ses messages (FIFO de 64 octets pleine). Garder la console Nios II ouverte, ou lancer `nios2-terminal`. |
| Programme trop gros pour la RAM : `region 'onchip_ram' overflowed by 15800 bytes` | Le projet a été créé avec le modèle *Hello World* (fichier `hello_world.c`, `printf` et bibliothèque C complets, environ 35 ko) au lieu de *Hello World Small* (`hello_world_small.c`, environ 1 ko). Supprimer les deux projets (application et `_bsp`) et les recréer avec *Hello World Small* ; utiliser `alt_printf` à la place de `printf`. |
