# Partie 3 : composant propriétaire `avalon_pwm` (générateur PWM)

> Énoncé : créer un circuit générateur de PWM, l'interfacer au bus Avalon (composant `avalon_pwm`), l'intégrer au SOPC dans Platform Designer et le piloter par un programme C. Le sujet fournit `pwm.vhd`, `avalon_pwm.vhd`, le synoptique du composant et un exemple de programme.

Platform Designer ne propose que des composants génériques (processeur, mémoires, PIO, UART…). Quand une fonction manque, il faut **intégrer un composant tiers** ou **créer son propre composant**. On le fait pour :

- disposer d'une fonction absente des bibliothèques ;
- accélérer un traitement (le matériel travaille en parallèle du processeur) ;
- décharger le processeur : ici, le Nios II écrit trois registres et le composant produit la PWM tout seul, sans aucune instruction ensuite.

L'autre méthode (citée par le sujet) consiste à décrire le composant en VHDL hors du système et à le relier au Nios II par des PIO : simple, mais il faut un PIO par signal, ce qui devient lourd quand le composant a beaucoup d'entrées et de sorties. Avec l'interface Avalon, le composant est directement un périphérique du processeur, à une adresse, comme les PIO.

*État : code VHDL, testbenchs (simulés avec GHDL), top-level, broches et programmes C (vérifiés sur PC) prêts. Composant `avalon_pwm` créé dans le Component Editor et ajouté à `mon_sopc` (adresse 0x11000, 17/12/2026). Système généré, compilé et programmé ; le programme du sujet tourne sur la carte, relit les registres, et la PWM mesurée à l'oscilloscope est conforme (48,776 kHz, 50 %). Il reste le programme avec les boutons, les ressources de compilation et la simulation ModelSim (tableaux à compléter).*

## Fichiers

| Fichier | Rôle |
|---|---|
| [`src/pwm.vhd`](src/pwm.vhd) | 3.1 : partie fonctionnelle seule (code du sujet, commenté) |
| [`src/avalon_pwm.vhd`](src/avalon_pwm.vhd) | 3.2 : composant complet (interface Avalon + registres + partie fonctionnelle), code du sujet avec deux corrections. **C'est ce fichier qu'on donne à Platform Designer.** |
| [`tb/TB_pwm.vhd`](tb/TB_pwm.vhd) | Testbench de `pwm` (run 2800 ns) |
| [`tb/TB_avalon_pwm.vhd`](tb/TB_avalon_pwm.vhd) | Testbench de `avalon_pwm` : joue le rôle du Nios II sur le bus Avalon (run 2200 ns) |
| [`src/sopc_pwm.vhd`](src/sopc_pwm.vhd) | Top-level : système `mon_sopc` + sortie PWM sur LED7 et sur GPIO_0[0] |
| [`src/sopc_pwm_pins.tcl`](src/sopc_pwm_pins.tcl) | Broches DE10-Nano (celles de l'exercice 6 + `gpio_pwm`) |
| [`soft/test_pwm_sujet/pwm_sujet.c`](soft/test_pwm_sujet/pwm_sujet.c) | Programme du sujet, complété (projet `test_pwm_sujet`) |
| [`soft/test_pwm/pwm_boutons.c`](soft/test_pwm/pwm_boutons.c) | Rapport cyclique réglé par les boutons (projet `test_pwm`) |
| [`schemas/synoptique_avalon_pwm_sujet.png`](schemas/synoptique_avalon_pwm_sujet.png) | Synoptique du composant donné par le sujet |
| [`schemas/schema_avalon_pwm.png`](schemas/schema_avalon_pwm.png) | Schéma bloc du composant (aussi en `.svg`) |
| [`schemas/schema_sopc_pwm.png`](schemas/schema_sopc_pwm.png) | Schéma du SOPC avec le composant (aussi en `.svg`) |
| [`captures/component_editor_erreur_out_pwm.png`](captures/component_editor_erreur_out_pwm.png) | Component Editor avant correction : `out_pwm` dans `avalon_slave_0` (erreurs *writeresponsevalid* et *associated reset*) |
| [`captures/component_editor_signaux_corriges.png`](captures/component_editor_signaux_corriges.png) | Component Editor corrigé : les 4 interfaces `avalon_slave_0`, `clock`, `conduit_end`, `reset` |
| [`captures/platform_designer_address_map.png`](captures/platform_designer_address_map.png) | Carte des adresses de `mon_sopc` avec `avalon_pwm_0` |
| [`captures/console_pwm_sujet.png`](captures/console_pwm_sujet.png) | Console Nios II du programme du sujet : registres relus |
| [`captures/oscilloscope_pwm_sujet.png`](captures/oscilloscope_pwm_sujet.png) | Oscilloscope sur GPIO_0[0], programme du sujet : 48,776 kHz, 10,242 µs à 1 |
| `captures/` | Simulations ModelSim *(à ajouter)* |

## Schémas

Synoptique du sujet : à gauche, les signaux du bus Avalon ; au centre, les registres FREQ et DUTY ; à droite, la partie fonctionnelle qui produit la sortie.

![Synoptique avalon_pwm du sujet](schemas/synoptique_avalon_pwm_sujet.png)

Même découpage dans notre schéma, avec le troisième registre `control` du code VHDL et les noms des process :

![Schéma bloc de avalon_pwm](schemas/schema_avalon_pwm.png)

Le composant s'ajoute au système `mon_sopc` de l'exercice 6, sous le nom `avalon_pwm_0` :

![Schéma du SOPC sopc_pwm](schemas/schema_sopc_pwm.png)

La DE10-Nano n'a que 8 LEDs, toutes prises par le PIO `leds` à l'exercice 6. La sortie PWM remplace donc le bit 7 du PIO sur **LED7** (on voit la luminosité varier) et sort aussi sur **GPIO_0[0]** (connecteur JP1, broche 1) pour l'oscilloscope. LED0 à LED6 restent commandées par le PIO.

## 3.1 Partie fonctionnelle : `pwm.vhd`

Le circuit comprend :

- un **compteur libre** 32 bits `counter`, piloté par `clk` ;
- un **comparateur avec `freq`** (le modulo) : quand `counter >= freq`, le compteur repart à 0. Il compte donc de 0 à `freq`, soit **`freq + 1` cycles par période** ;
- un **comparateur avec `duty`** (le rapport cyclique) : la sortie passe à 1 quand `counter = 0` et retombe à 0 dès que `counter >= duty`. Elle reste à 1 pendant **`duty` cycles**.

Avec une horloge de 50 MHz (20 ns) :

- période = (`freq` + 1) × 20 ns, fréquence = 50 MHz / (`freq` + 1) ;
- rapport cyclique = `duty` / (`freq` + 1) ;
- `duty` = 0 : sortie toujours à 0 ; `duty` > `freq` : sortie toujours à 1.

| `freq` | `duty` | Période | Fréquence | Rapport cyclique |
|---|---|---|---|---|
| 0x400 = 1024 (exemple du sujet) | 0x200 = 512 | 1025 cycles = 20,50 µs | 48,78 kHz | 49,95 % |
| 0x3FF = 1023 | 512 | 1024 cycles = 20,48 µs | 48,83 kHz | 50 % exactement |
| 49 999 999 | 25 000 000 | 50 000 000 cycles = 1 s | 1 Hz | 50 % |
| 9 (simulation) | 3 | 10 cycles = 200 ns | 5 MHz | 30 % |

Le commentaire du sujet « divise clk par 1024 » pour `freq = 0x400` est donc approché : la division est par 1025. Pour diviser exactement par N, il faut écrire `freq = N - 1`.

Le test `counter >= freq` (et non `=`) sert quand on diminue `freq` en cours de route : si le compteur est déjà au-dessus de la nouvelle valeur, il repart à 0 au lieu de compter jusqu'à 2³².

### Simulation de `pwm` (`TB_pwm`, run 2800 ns)

Horloge de 20 ns (fronts montants à 10, 30, 50… ns), `reset_n` à 0 jusqu'à 40 ns. Résultats obtenus avec GHDL (à retrouver dans ModelSim) :

| Instant | Réglage | `out_pwm` observé |
|---|---|---|
| 0 à 40 ns | reset | 0 |
| 50 ns | `freq` = 9, `duty` = 3 | à 1 de 50 à 110 ns (60 ns = 3 cycles), puis toutes les 200 ns : 250-310, 450-510, 650-710, 850-910 |
| 1000 ns | `duty` = 7 | à 1 pendant 140 ns : 1050-1190, 1250-1390, 1450-1590 |
| 1600 ns | `duty` = 0 | reste à 0 (plus d'impulsion à 1650 ns) |
| 2000 ns | `duty` = 12 (> `freq`) | passe à 1 à 2050 ns et y reste (100 %) |
| 2400 ns | `freq` = 4, `duty` = 2 | à 0 à 2410 ns, puis à 1 pendant 40 ns toutes les 100 ns : 2430-2470, 2530-2570, 2630-2670, 2730-2770 |

Pour voir le compteur : `add wave sim:/tb_pwm/i1/counter` (radix *unsigned*).

## 3.2 Composant `avalon_pwm` : interface Avalon et registres

Les ports du composant portent les **noms des signaux Avalon** (colonne de gauche du synoptique) : `clk`, `reset_n`, `address`, `chipselect`, `write_n`, `writedata`, `readdata`. Platform Designer les reconnaît et les range seul dans les bonnes interfaces (horloge, reset, esclave Avalon). Seule la sortie `out_pwm`, propre au composant, est à déclarer à la main (3.3).

### Registres

L'adresse `address` est sur 2 bits et compte en **mots de 32 bits** : le processeur voit les registres tous les 4 octets.

| `address` | Adresse vue par le processeur | Registre | Rôle |
|---|---|---|---|
| `"00"` | `AVALON_PWM_0_BASE + 0` | `freq` (32 bits) | période = `freq` + 1 cycles |
| `"01"` | `AVALON_PWM_0_BASE + 4` | `duty` (32 bits) | durée à 1, en cycles |
| `"10"` | `AVALON_PWM_0_BASE + 8` | `control` (2 bits) | bit 0 = marche, bit 1 = comptage |
| `"11"` | `AVALON_PWM_0_BASE + 12` | aucun | relu à 0 |

| `control` | Effet |
|---|---|
| 0 ou 2 (bit 0 = 0) | arrêt : compteur à 0, sortie à 0 |
| 1 | pause : compteur figé, la sortie garde son niveau |
| 3 | marche normale |

- **Écriture** (`process_write`) : quand le Nios II écrit, Platform Designer met `chipselect` à 1 et `write_n` à 0 pendant un cycle, avec `address` et `writedata` ; le registre choisi est chargé au front montant. Au reset, les trois registres sont à 0 (sortie arrêtée).
- **Lecture** (`process_read`) : combinatoire, `readdata` est le registre désigné par `address`. Le processeur peut ainsi relire les réglages.

### Corrections apportées au code du sujet

| Code du sujet | `src/avalon_pwm.vhd` | Raison |
|---|---|---|
| `address: std_logic_vector (1 downto 0);` | `address : in std_logic_vector(1 downto 0);` | Le mode est oublié. C'est accepté (le mode par défaut est `in`), mais on l'écrit comme pour les autres ports. |
| `divide` et `compare` : `if control(0) = '0' then … elsif clk'event and clk = '1'`, liste de sensibilité `(clk, reset_n)` | `if reset_n = '0' then … elsif clk'event and clk = '1' then if control(0) = '0' then …` | Le sujet utilise `control(0)` comme reset asynchrone sans le mettre dans la liste de sensibilité, et n'utilise pas `reset_n`. Quartus le signale (warning 10492 : *signal "control" is read inside the Process Statement but isn't in the Process Statement's sensitivity list*) et la simulation ne correspond plus au matériel : ModelSim n'applique la remise à 0 qu'au front d'horloge suivant, et le compteur reste indéfini (`U`) jusqu'au premier front. Corrigé : `reset_n` est le reset asynchrone, `control(0)` agit au front d'horloge. |
| `pwm_on <= '1'` quand `control(0) = '0'` | `pwm_on <= '0'` | Sans effet sur la sortie (masquée par `and control(0)`), mais la première impulsion après la mise en marche durait `duty + 1` cycles. Même valeur que dans `pwm.vhd`. |

Le reste est inchangé (bibliothèques `std_logic_unsigned` et `std_logic_arith`, registres, lecture). Le comportement sur la carte est le même, à un cycle (20 ns) près au démarrage. Les deux versions ont été simulées avec le même testbench : elles ne diffèrent que par la première impulsion (90-210 ns avec le code du sujet, 110-210 ns avec la version corrigée) et par le compteur indéfini de 0 à 10 ns dans la version du sujet.

### Simulation de `avalon_pwm` (`TB_avalon_pwm`, run 2200 ns)

Le testbench joue le rôle du processeur : chaque écriture met `chipselect` à 1 et `write_n` à 0 pendant un cycle. Résultats obtenus avec GHDL :

| Instant | Accès sur le bus | Effet observé |
|---|---|---|
| 0 à 40 ns | reset | registres à 0, `out_pwm` à 0 |
| 40-100 ns | écriture `freq` = 9 (front de 50 ns), `duty` = 5 (70 ns), `control` = 3 (90 ns) | |
| 110 ns | | `out_pwm` à 1 de 110 à 210 ns (100 ns sur 200 ns : 50 %), puis 310-410, 510-610, 710-810 |
| 700-820 ns | lecture : `address` = 00, 01, 10 (40 ns chacun) | `readdata` = 9, puis 5, puis 3 |
| 900-920 ns | écriture `duty` = 7 | à 1 pendant 140 ns : 910-1050, 1110-1250, 1310-1450 |
| 1500-1520 ns | écriture `control` = 1 (pause) | `out_pwm` passe à 1 à 1510 ns et y reste : compteur figé à 1 de 1530 à 1710 ns |
| 1700-1720 ns | écriture `control` = 3 (reprise) | le comptage reprend ; l'impulsion se termine à 1850 ns (140 ns + 200 ns de pause) ; suivante à 1910 ns |
| 2000-2020 ns | écriture `control` = 0 (arrêt) | `out_pwm` à 0 dès 2010 ns |

En dehors des lectures, `readdata` affiche quand même le registre désigné par `address` (ici `freq`, car `address` = 00 au repos) : c'est normal, le processeur ne prend `readdata` en compte que pendant une lecture.

Signaux utiles dans ModelSim : `add wave sim:/tb_avalon_pwm/i1/freq sim:/tb_avalon_pwm/i1/duty sim:/tb_avalon_pwm/i1/control sim:/tb_avalon_pwm/i1/counter` (radix *unsigned*).

## 3.3 Intégration dans Platform Designer

On repart du système `mon_sopc` de l'exercice 6 (le « microcontrôleur vu au début du document ») et on lui ajoute le composant.

### Étape 0 : copie du projet de l'exercice 6

Pour garder l'exercice 6 intact (son top-level ne connaît pas la sortie PWM), copier le dossier du projet Quartus de l'exercice 6 (projet `sopc_computer`) dans l'explorateur Windows, par exemple en `sopc_pwm`, puis ouvrir le `.qpf` de la copie. Les chemins d'un projet Quartus sont relatifs : la copie fonctionne telle quelle (les dossiers `db` et `incremental_db` peuvent être supprimés de la copie, ils seront recréés).

Autre possibilité, retenue pendant le TP : faire une copie de sauvegarde du projet de l'exercice 6 (sur le bureau) et continuer la partie 3 dans le projet d'origine `sopc_computer`. Pour revenir à l'exercice 6, on rouvre la copie.

Copier [`src/avalon_pwm.vhd`](src/avalon_pwm.vhd) dans le dossier du projet copié (à côté de `mon_sopc.qsys`).

### Étape 1 : création du composant (Component Editor)

Tools > Platform Designer > ouvrir `mon_sopc.qsys`. Dans l'**IP Catalog** (à gauche), cliquer sur **New…** en bas : le *Component Editor* s'ouvre. On passe d'un onglet à l'autre avec *Next*.

1. Onglet **Component Type** : *Name* **`avalon_pwm`**, *Display name* `avalon_pwm`, *Group* au choix (par exemple `TP Codesign`), *Description* « Générateur PWM ».
2. Onglet **Block Symbol** : rien à faire (il se remplit après l'analyse).
3. Onglet **Files** : dans *Synthesis Files*, **+ (Add File…)** > `avalon_pwm.vhd`, puis **Analyze Synthesis Files**. Le message *Analyzing Synthesis Files: completed successfully* doit apparaître, et `avalon_pwm` est proposé comme *Top-level File*.
4. Onglet **Parameters** : vide (pas de `generic`).
5. Onglet **Signals & Interfaces** : vérifier que les signaux sont rangés ainsi.

| Interface | Type | Signal (*Signal Type*) |
|---|---|---|
| `clock` | Clock Input | `clk` (`clk`) |
| `reset` | Reset Input | `reset_n` (`reset_n`) |
| `avalon_slave_0` | Avalon Memory Mapped Slave | `address` (`address`), `chipselect` (`chipselect`), `readdata` (`readdata`), `write_n` (`write_n`), `writedata` (`writedata`) |
| `conduit_end` | Conduit | `out_pwm` (**`export`**), *Direction* output, *Width* 1 |

   - Si `out_pwm` n'est pas dans un *Conduit* (pendant le TP, l'éditeur l'avait mis dans `avalon_slave_0` avec le type `writeresponsevalid_n`, d'où l'erreur *Interface with writeresponsevalid requires response signal* ; capture ci-dessous) : **<<add interface>>** > *Conduit*, glisser `out_pwm` dedans, et taper **`export`** dans *Signal Type*. C'est ce type qui donnera le port `pwm_export` (comme `leds_export` pour le PIO).

     ![Component Editor : out_pwm rangé par erreur dans avalon_slave_0](captures/component_editor_erreur_out_pwm.png)

     *Erreur rencontrée pendant le TP : `out_pwm` dans `avalon_slave_0` avec le type `writeresponsevalid_n`, et* Associated Reset *à `none`.*

     Après correction (`out_pwm` dans `conduit_end` en `export`, *Associated Reset* = `reset`) :

     ![Component Editor : interfaces corrigées](captures/component_editor_signaux_corriges.png)

   - Cliquer sur `avalon_slave_0` : **Associated Clock = `clock`**, **Associated Reset = `reset`** (sinon : *Interface must have an associated reset*). Laisser *Address units* = **WORDS** (c'est ce qui place les registres à +0, +4, +8) et les temps (*Timing*) par défaut.
   - Cliquer sur `reset` : *Associated Clock* = `clock`. Faire de même pour `conduit_end` si un avertissement le demande.
6. La fenêtre de messages en bas doit indiquer **0 erreur**. **Finish…** > *Yes, Save* : Platform Designer écrit `avalon_pwm_hw.tcl` dans le dossier du projet. C'est la description du composant ; il ne faut pas le supprimer.

Le composant apparaît dans l'IP Catalog, sous *Project* (ou le *Group* choisi).

### Étape 2 : ajout au système `mon_sopc`

1. Double-clic sur `avalon_pwm` dans l'IP Catalog > *Finish* : l'instance s'appelle **`avalon_pwm_0`**. Garder ce nom : il donne la constante `AVALON_PWM_0_BASE` du programme du sujet.
2. Connexions, comme pour les autres composants :

| Depuis | Vers |
|---|---|
| `clk_0.clk` | `avalon_pwm_0.clock` |
| `clk_0.clk_reset` et `cpu.debug_reset_request` | `avalon_pwm_0.reset` |
| `cpu.data_master` | `avalon_pwm_0.avalon_slave_0` |

3. Colonne *Export* de `avalon_pwm_0.conduit_end` : double-clic, nom **`pwm`** (Platform Designer propose `avalon_pwm_0_conduit_end`). Port généré : **`pwm_export`**.
4. System > **Assign Base Addresses**. Le composant occupe 16 octets (4 mots : `address` sur 2 bits). Les adresses des autres composants peuvent changer : ce n'est pas gênant, le programme utilise les noms de `system.h`.

   Adresses obtenues (onglet *Address Map*, 17/12/2026) :

   ![Address Map de mon_sopc avec avalon_pwm_0](captures/platform_designer_address_map.png)

| Composant | Interface | Partie 3 | Exercice 6 |
|---|---|---|---|
| `avalon_pwm_0` | `avalon_slave_0_1` | **0x0001 1000 - 0x0001 100F** (16 octets) | — |
| `leds` | `s1` | 0x0001 1010 - 0x0001 101F | 0x0001 1000 |
| `boutons` | `s1` | 0x0001 1020 - 0x0001 102F | 0x0001 1010 |
| `sysid` | `control_slave` | 0x0001 1030 - 0x0001 1037 | 0x0001 1020 |
| `jtag_uart` | `avalon_jtag_slave` | 0x0001 1038 - 0x0001 103F | 0x0001 1028 |
| `cpu` | `debug_mem_slave` | 0x0001 0800 - 0x0001 0FFF | inchangé |
| `onchip_ram` | `s1` | 0x0000 8000 - 0x0000 CFFF | inchangé |

   Les registres du composant sont donc en 0x11000 (`freq`), 0x11004 (`duty`) et 0x11008 (`control`). *Assign Base Addresses* a placé `avalon_pwm_0` en premier et décalé les autres périphériques de 0x10 : c'est pour cela que le programme C utilise `AVALON_PWM_0_BASE`, `LEDS_BASE`… et jamais les valeurs. Le nom d'interface `avalon_slave_0_1` (au lieu de `avalon_slave_0`) n'a pas d'effet : la constante de `system.h` vient du nom de l'instance.
5. *System Messages* : 0 erreur. File > Save, puis **Generate HDL…** (*Synthesis* en VHDL, *Create block symbol file*, *Simulation* à *None*) > *Generate*.

Après la génération, ouvrir `mon_sopc/mon_sopc_inst.vhd` : la liste des ports doit contenir `pwm_export : out std_logic`. Si le nom est différent (par exemple `pwm_new_signal`), renommer le *Signal Type* en `export` dans le Component Editor (clic droit sur le composant > *Edit…*), ou adapter le `port map` de `sopc_pwm.vhd`.

### Étape 3 : Quartus (top-level, broches, compilation)

1. Le `mon_sopc.qip` est déjà dans le projet copié (Project > Add/Remove Files) ; rien à ajouter pour le composant : la génération a copié `avalon_pwm.vhd` dans `mon_sopc/synthesis/submodules/`.
2. Ajouter [`src/sopc_pwm.vhd`](src/sopc_pwm.vhd) au projet > Project > **Set as Top-Level Entity**. Retirer `sopc_compteur.vhd` du projet copié : sa déclaration de `mon_sopc` n'a pas le port `pwm_export`.
3. Broches : Tools > Tcl Scripts > [`src/sopc_pwm_pins.tcl`](src/sopc_pwm_pins.tcl) > Run. Les broches de l'exercice 6 sont reprises ; on ajoute :

| Port | Signal de la carte | Broche |
|---|---|---|
| `gpio_pwm` | GPIO_0[0] (connecteur JP1, broche 1 ; masse sur la broche 12 ou 30) | PIN_V12 |
| `leds[7]` | LED7 (déjà affectée à l'exercice 6, maintenant reliée à la PWM) | PIN_AA23 |

   Source : DE10-Nano User Manual, figure 3-20 et tableau 3-10 (`Doc/DE10_Nano_User_manual_a_b-1108056.pdf` sur la branche `develop`). Standard 3.3-V LVTTL.
4. Processing > Start Compilation, puis relever les ressources (Fitter > Resource Usage Summary) et les comparer avec l'exercice 6 (714 ALM, 976 registres) : le composant ajoute trois registres de 32 bits (`freq`, `duty`, `counter`), les 2 bits de `control` et `pwm_on`, soit 99 bascules, plus deux comparateurs 32 bits, un additionneur 32 bits et le multiplexeur de lecture (`readdata` est combinatoire, ce n'est pas un registre).

| Ressource | Exercice 6 | Partie 3 | Différence |
|---|---|---|---|
| ALM | 714 | *à compléter* | |
| Registres | 976 | *à compléter* | |
| Broches | 11 | *à compléter* (12 attendu) | |
| Fmax `clk` | 110,53 MHz | *à compléter* | |

5. Tools > Programmer : charger le nouveau `.sof` sur le 5CSEBA6, comme à l'exercice 6.

## 3.4 Logiciel

Le système a changé : il faut **un nouveau BSP**. Dans Nios II SBT (espace de travail du projet copié), File > New > *Nios II Application and BSP from Template*, avec le `mon_sopc.sopcinfo` du projet copié, *Template* **Hello World Small**, projets **`test_pwm_sujet`** puis **`test_pwm`**. Le `system.h` du BSP contient alors `AVALON_PWM_0_BASE` (et `AVALON_PWM_0_SPAN` = 16).

### Programme du sujet : [`pwm_sujet.c`](soft/test_pwm_sujet/pwm_sujet.c)

```c
#define freq    (volatile unsigned int *) AVALON_PWM_0_BASE
#define duty    (volatile unsigned int *) (AVALON_PWM_0_BASE + 4)
#define control (volatile unsigned int *) (AVALON_PWM_0_BASE + 8)

*freq = 0x0400;   // divise clk par 1025 (période = freq + 1)
*duty = 0x0200;   // RC = 50 %
*control = 3;     // control(0) et control(1) à 1
```

| Programme du sujet | Version complétée | Raison |
|---|---|---|
| `(unsigned int *)` | `(volatile unsigned int *)` | Le compilateur écrit et relit vraiment les registres à chaque accès. |
| `...` | `alt_printf` des 3 registres relus | Vérifie le chemin de lecture (`readdata`) : la console doit afficher `400`, `200`, `3`. |
| `...` | `while (1);` | Le programme ne doit pas se terminer ; la PWM continue sans le processeur. |

Résultat attendu : LED7 allumée à mi-luminosité, signal de 48,78 kHz à l'oscilloscope sur GPIO_0[0], à 1 pendant 10,24 µs sur 20,50 µs.

### Programme avec les boutons : [`pwm_boutons.c`](soft/test_pwm/pwm_boutons.c)

Le rapport cyclique se règle par pas de 1/8 avec les boutons ; LED0 à LED6 montrent le niveau en barre-graphe. L'action a lieu au **relâchement** des boutons, ce qui permet de reconnaître l'appui des deux boutons ensemble.

| Boutons (appui puis relâchement) | Action |
|---|---|
| KEY1 | rapport cyclique + 1/8 (jusqu'à 8/8 = 100 %) |
| KEY0 | rapport cyclique − 1/8 (jusqu'à 0) |
| KEY0 + KEY1 | change de mode : rapide (48,83 kHz) ↔ lent (1 Hz) |

| Mode | `freq` | `duty` | LED7 |
|---|---|---|---|
| rapide | 1023 (1024 cycles = 20,48 µs) | niveau × 128 | luminosité proportionnelle au niveau |
| lent | 49 999 999 (1 s) | niveau × 6 250 000 | clignote : allumée niveau/8 s par seconde (contrôle au chronomètre, sans oscilloscope) |

Au démarrage : niveau 4/8 (50 %), mode rapide, LED0 à LED3 allumées. La console affiche par exemple `mode rapide (48,83 kHz), niveau 5/8 = 62,5 %, freq = 1023, duty = 640`, avec les valeurs **relues** dans le composant. Comme `alt_printf` ne connaît pas `%d`, le programme a sa propre fonction `afficher_dec`.

Ce programme accède aux registres avec les macros `IOWR` et `IORD` de `io.h` : `IOWR(AVALON_PWM_0_BASE, 1, d)` écrit le mot 1, à l'adresse `AVALON_PWM_0_BASE + 4`, exactement comme `*duty = d`. Les macros ont un avantage sur un Nios II/f (avec cache de données) : elles contournent le cache, alors qu'un simple pointeur pourrait écrire dans le cache au lieu du composant. Sur notre Nios II/e (sans cache), les deux écritures sont équivalentes.

L'œil ne perçoit pas la luminosité de façon linéaire : la différence entre 1/8 et 2/8 se voit beaucoup plus qu'entre 7/8 et 8/8.

Les deux programmes ont été vérifiés sur PC (gcc, faux registres et faux `system.h`) : le premier affiche bien `400`, `200`, `3` ; pour le second, un scénario de boutons parcourt les 9 niveaux dans les deux sens, les butées 0 et 8, et les deux changements de mode. Les valeurs écrites (`freq`, `duty`, `control`, LEDs) sont celles des tableaux ci-dessus.

## Simulation et temps réduits

### Temps réduits pour la simulation

| Paramètre | Valeur réelle (carte) | Valeur en simulation |
|---|---|---|
| `freq` (période) | 1023 → 1024 cycles = 20,48 µs (ou 1 s en mode lent) | 9 → 10 cycles = 200 ns (puis 4 → 100 ns dans `TB_pwm`) |
| `duty` | 512 (50 %) | 3, 5, 7 cycles (30, 50, 70 %) |

Ici, pas de `generic` : les valeurs sont des registres, le testbench les choisit directement. L'horloge reste à 20 ns.

### Lancer les simulations dans ModelSim

Comme pour les exercices précédents : compiler `src/pwm.vhd` et `tb/TB_pwm.vhd`, simuler `TB_pwm`, `add wave *`, `run 2800 ns`. Puis `src/avalon_pwm.vhd` et `tb/TB_avalon_pwm.vhd`, simuler `TB_avalon_pwm`, `run 2200 ns`. Ajouter les signaux internes cités plus haut pour voir le compteur et les registres. Captures à ajouter dans `captures/`.

## Test sur carte

### Programme `test_pwm_sujet`

| Essai | Attendu | Observé |
|---|---|---|
| Console Nios II | `Test du composant avalon_pwm`, puis `freq = 0x400`, `duty = 0x200`, `control = 0x3` | **Conforme** (17/12/2026) : les 3 registres sont relus avec les valeurs écrites, l'écriture et la lecture par le bus Avalon fonctionnent ([capture](captures/console_pwm_sujet.png)) |
| LED7 | allumée à mi-luminosité | **Conforme** : LED7 allumée (à 48,78 kHz l'œil ne voit pas le clignotement, seulement la luminosité moyenne) |
| Oscilloscope sur GPIO_0[0] | période 20,50 µs (48,78 kHz), à 1 pendant 10,24 µs | **Conforme** : 20,502 µs, 48,776 kHz, à 1 pendant 10,242 µs (voir ci-dessous) |

Console Nios II du programme `test_pwm_sujet` (projet `hello_world_small` réutilisé, BSP regénéré) :

![Console Nios II : relecture des registres](captures/console_pwm_sujet.png)

Signal mesuré à l'oscilloscope (Keysight DSOX1202G) sur GPIO_0[0], programme `test_pwm_sujet` :

![Oscilloscope : PWM à 48,776 kHz, rapport cyclique 50 %](captures/oscilloscope_pwm_sujet.png)

| | Théorie (`freq` = 0x400, `duty` = 0x200) | Mesure |
|---|---|---|
| Période | 1025 × 20 ns = 20,500 µs | 20,502 µs |
| Fréquence | 50 MHz / 1025 = 48,780 kHz | 48,776 kHz |
| Largeur à 1 | 512 × 20 ns = 10,240 µs | 10,242 µs |
| Rapport cyclique | 512 / 1025 = 49,95 % | 49,96 % |
| Niveau haut | 3,3 V (3.3-V LVTTL) | environ 3,3 V (seuil de déclenchement à 1,66 V) |

- La mesure confirme que la période vaut **`freq` + 1 cycles** : avec 1024 cycles on aurait mesuré 20,48 µs et 48,83 kHz. Pour diviser exactement par 1024, il faut `freq` = 0x3FF.
- L'écart de 2 ns (0,01 %) vient de la précision de l'oscillateur 50 MHz de la carte et de la base de temps de l'oscilloscope, pas du composant.

### Programme `test_pwm`

| Essai | Attendu | Observé |
|---|---|---|
| Démarrage | niveau 4/8 : LED0 à LED3 allumées, LED7 à mi-luminosité | *à compléter* |
| KEY1 × 4 | niveau 8/8 : LED0 à LED6 allumées, LED7 à pleine luminosité | *à compléter* |
| KEY0 × 8 | niveau 0 : LEDs éteintes, LED7 éteinte | *à compléter* |
| KEY0 + KEY1, puis KEY1 × 4 | mode lent, niveau 4/8 : LED7 clignote à 1 Hz, allumée 0,5 s | *à compléter* |
| Oscilloscope, mode rapide, niveau 2/8 | période 20,48 µs, à 1 pendant 5,12 µs | *à compléter* |

## Problèmes possibles

| Symptôme | Cause et solution |
|---|---|
| Component Editor : `Error: avalon_slave_0: Interface must have an associated reset` (ou *clock*) | Cliquer sur `avalon_slave_0` dans *Signals & Interfaces* et choisir *Associated Reset* = `reset`, *Associated Clock* = `clock`. Erreur rencontrée pendant le TP. |
| Component Editor : `Error: avalon_slave_0: Interface with writeresponsevalid requires response signal` | L'éditeur a rangé `out_pwm` (qu'il ne reconnaît pas) dans `avalon_slave_0` avec le type `writeresponsevalid_n` (réponse d'écriture Avalon, inutile ici), voir [la capture](captures/component_editor_erreur_out_pwm.png). **<<add interface>>** > *Conduit*, y glisser `out_pwm` (ou choisir `conduit_end` dans son champ *Interface*), *Signal Type* = `export`. Erreur rencontrée pendant le TP. |
| `avalon_pwm` absent de l'IP Catalog en rouvrant Platform Designer | `avalon_pwm_hw.tcl` n'est pas dans le dossier du projet. Le remettre à côté de `mon_sopc.qsys` (avec `avalon_pwm.vhd`), ou ajouter son dossier dans Tools > Options > *IP Search Path*. |
| Quartus : `Error (12002): Port "pwm_export" does not exist in macrofunction "u0"` | Le conduit n'est pas exporté sous le nom `pwm` (ou son *Signal Type* n'est pas `export`). Pendant le TP, l'export avait gardé le nom proposé : `mon_sopc_inst.vhd` contenait `avalon_pwm_0_conduit_end_export`. Dans *System Contents*, colonne *Export* de `avalon_pwm_0.conduit_end` : taper `pwm`, enregistrer, **Generate HDL**, recompiler. (Autre solution : remplacer `pwm_export` par le nom généré dans `sopc_pwm.vhd`.) |
| Quartus : warning 10492 sur `control` | C'est le code d'origine du sujet ; la version de `src/avalon_pwm.vhd` le corrige. |
| `AVALON_PWM_0_BASE` non déclaré à la compilation C | BSP créé avant l'ajout du composant, ou instance renommée. Regénérer le BSP (clic droit sur `..._bsp` > Nios II > Generate BSP) ; le nom de la constante suit le nom de l'instance. |
| Nios II SBT : `Symbol 'AVALON_PWM_0_BASE' could not be resolved` (type *Semantic Error*) alors que le BSP est regénéré | Ce n'est pas une erreur de compilation : l'indexeur d'Eclipse n'a pas relu le nouveau `system.h` (qui contient bien `AVALON_PWM_0_BASE 0x11000`). Enregistrer le `.c` (Ctrl+S), *Build Project* ; pour effacer les soulignements : clic droit sur le projet > *Index > Rebuild*. Rencontré pendant le TP. |
| *System ID mismatch* au téléchargement | Le `.sof` programmé n'est pas celui du nouveau système : reprogrammer le FPGA, regénérer le BSP. |
| LED7 éteinte | `control` n'est pas à 3, ou `duty` = 0. Relire les registres sur la console. |
