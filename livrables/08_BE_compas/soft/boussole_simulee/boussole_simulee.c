// BE : boussole simulee par le generateur PWM (partie 3), cap lu par avalon_compas_0
// Projet Nios II SBT, modele Hello World Small (coller dans hello_world_small.c).
//
// Nous n'avons pas de boussole : avalon_pwm_0 fabrique le signal de la broche 4
// de la CMPS03, comme dans sa datasheet (Doc/CMPS03 documentation.pdf) :
//   a 1 pendant 1 ms + cap x 100 us (1 ms = 0 degre ... 36,9 ms = 359 degres),
//   puis a 0 pendant 65 ms : periode = 65 ms + impulsion (66 a 102 ms).
// avalon_compas_0 mesure ce signal comme il mesurerait la vraie boussole.
//   SW0 = 1 : liaison interne dans le FPGA (rien a brancher)
//   SW0 = 0 : liaison par un fil entre JP1 broche 1 (GPIO_0[0], sortie PWM)
//             et JP1 broche 2 (GPIO_0[1], entree cap)
//
//   KEY0 (appui puis relachement) : la boussole tourne de +10 degres
//   KEY1 (appui puis relachement) : la boussole tourne de -10 degres
//   KEY0 + KEY1 ensemble          : mode continu <-> mode monocoup
//   Mode continu  : le cap mesure s'affiche des qu'il change (une mesure par seconde)
//   Mode monocoup : une mesure est lancee apres chaque rotation
//                   (start_stop = 1, attente de data_valid, start_stop = 0)
//   LEDs : rose des vents du cap mesure (LED0 = N, LED1 = NE ... LED7 = NO)

#include "sys/alt_stdio.h"           // alt_putstr, alt_putchar
#include "system.h"                  // AVALON_PWM_0_BASE, AVALON_COMPAS_0_BASE, BOUTONS_BASE, LEDS_BASE
#include "altera_avalon_pio_regs.h"  // IORD/IOWR_ALTERA_AVALON_PIO_DATA
#include "io.h"                      // IORD, IOWR
#include "alt_types.h"               // alt_u8, alt_u32
#include "unistd.h"                  // usleep

// registres de avalon_pwm_0 (numeros de mots)
#define PWM_FREQ        0
#define PWM_DUTY        1
#define PWM_CONTROL     2

// registres de avalon_compas_0 (numeros de mots)
#define COMPAS_CONFIG   0            // b2 = start_stop, b1 = continu, b0 = raz_n
#define COMPAS_DATA     1            // b9 = data_valid, b8..b0 = data_compas
#define RAZ_N           0x1
#define CONTINU         0x2
#define START_STOP      0x4
#define VALID           0x200
#define CAP_MASQUE      0x1FF

// durees en cycles d'horloge (50 MHz, 20 ns)
#define CYCLES_1MS      50000        // decalage de 1 ms (0 degre)
#define CYCLES_100US    5000         // 100 us par degre
#define CYCLES_65MS     3250000      // 65 ms a 0 entre deux impulsions
#define PAS             10           // rotation par appui (degres)

const char *nom_direction[8] = {"N", "NE", "E", "SE", "S", "SO", "O", "NO"};

alt_u32 cap_simule = 0;      // cap fabrique par la PWM
alt_u32 cap_mesure = 999;    // dernier cap lu (999 : pas encore de mesure)
alt_u8  continu = 1;         // 1 : mode continu, 0 : mode monocoup

// affiche un entier en decimal (alt_printf ne connait pas %d)
void afficher_dec(alt_u32 n)
{
  char txt[11];
  int i = 0;
  do { txt[i++] = '0' + n % 10; n = n / 10; } while (n != 0);
  while (i > 0) alt_putchar(txt[--i]);
}

// boussole simulee : a 1 pendant 1 ms + cap x 100 us, puis a 0 pendant 65 ms
// (avalon_pwm : sortie a 1 pendant duty cycles, periode = freq + 1 cycles)
void regler_boussole(alt_u32 cap)
{
  alt_u32 impulsion = CYCLES_1MS + cap * CYCLES_100US;
  IOWR(AVALON_PWM_0_BASE, PWM_DUTY, impulsion);
  IOWR(AVALON_PWM_0_BASE, PWM_FREQ, impulsion + CYCLES_65MS - 1);
  alt_putstr("boussole simulee : ");
  afficher_dec(cap);
  alt_putstr(" degres\n");
}

// affiche le cap mesure sur la console et sur les LEDs (rose des vents)
void afficher_mesure(alt_u32 c)
{
  alt_u32 octant = ((c + 22) / 45) % 8;   // 0 = N (338 a 22 degres), 1 = NE ...
  alt_putstr("  cap mesure = ");
  afficher_dec(c);
  alt_putstr(" degres (");
  alt_putstr(nom_direction[octant]);
  alt_putstr(")\n");
  IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, 1 << octant);
}

// mesure monocoup : start_stop = 1, attente de data_valid, start_stop = 0
void mesure_monocoup(void)
{
  alt_u32 d, attente = 0;
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, RAZ_N | START_STOP);
  do
  {
    usleep(1000);
    attente++;
    d = IORD(AVALON_COMPAS_0_BASE, COMPAS_DATA);
  } while (!(d & VALID) && attente < 500);       // une mesure dure 140 ms au plus
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, RAZ_N);   // start_stop = 0 : data_valid repasse a 0
  if (d & VALID)
  {
    cap_mesure = d & CAP_MASQUE;
    afficher_mesure(cap_mesure);
    alt_putstr("  (mesure monocoup en ");
    afficher_dec(attente);
    alt_putstr(" ms)\n");
  }
  else
    alt_putstr("  pas de mesure : fil entre JP1 broches 1 et 2, ou SW0 = 1 ?\n");
}

int main()
{
  alt_u8 a, appuis, episode = 0;
  alt_u32 d;

  alt_putstr("BE : boussole simulee par la PWM\n");
  alt_putstr("KEY0 : +10 degres, KEY1 : -10 degres, KEY0 + KEY1 : continu / monocoup\n");

  // boussole simulee par le generateur PWM
  regler_boussole(cap_simule);
  IOWR(AVALON_PWM_0_BASE, PWM_CONTROL, 3);

  // module compas : remise a zero, puis mode continu
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, 0);
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, RAZ_N | CONTINU);
  IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, 0);
  alt_putstr("mode continu\n");

  while (1)
  {
    // boutons : on agit au relachement (KEY0 + KEY1 = les deux pendant le meme appui)
    a = IORD_ALTERA_AVALON_PIO_DATA(BOUTONS_BASE) & 3;
    appuis = ~a & 3;
    if (appuis != 0)
      episode |= appuis;
    else if (episode != 0)
    {
      if (episode == 3)                              // KEY0 + KEY1 : change de mode
      {
        continu = !continu;
        IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, continu ? (RAZ_N | CONTINU) : RAZ_N);
        alt_putstr(continu ? "mode continu\n" : "mode monocoup (une mesure par rotation)\n");
        cap_mesure = 999;                            // affiche la prochaine mesure
        if (!continu)
          mesure_monocoup();
      }
      else
      {
        if (episode == 1)                            // KEY0 : +10 degres
          cap_simule = (cap_simule + PAS) % 360;
        else                                         // KEY1 : -10 degres
          cap_simule = (cap_simule + 360 - PAS) % 360;
        regler_boussole(cap_simule);
        if (!continu)
          mesure_monocoup();
      }
      episode = 0;
    }

    // mode continu : affichage quand le cap mesure change
    if (continu)
    {
      d = IORD(AVALON_COMPAS_0_BASE, COMPAS_DATA);
      if ((d & VALID) && (d & CAP_MASQUE) != cap_mesure)
      {
        cap_mesure = d & CAP_MASQUE;
        afficher_mesure(cap_mesure);
      }
    }
    usleep(10000);                                   // 10 ms
  }
  return 0;
}
