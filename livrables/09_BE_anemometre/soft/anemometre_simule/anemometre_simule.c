// BE : anemometre simule par le generateur PWM avalon_pwm_1, vitesse lue par avalon_anemometre_0
// Projet Nios II SBT, modele Hello World Small (coller dans hello_world_small.c).
//
// Nous n'avons pas d'anemometre : avalon_pwm_1 fabrique un signal carre de
// 0 a 250 Hz (periode = 50 000 000 / f cycles de 20 ns, rapport cyclique 50 %).
// avalon_anemometre_0 compte ses fronts montants pendant 1 s : la mesure
// (8 bits) est la frequence en Hz.
//   SW1 = 1 : liaison interne dans le FPGA (rien a brancher)
//   SW1 = 0 : liaison par un fil entre JP1 broche 5 (GPIO_0[4], anemometre simule)
//             et JP1 broche 6 (GPIO_0[5], entree anemometre)
//
//   KEY0 (appui puis relachement) : le vent simule augmente de 10 Hz (250 Hz au plus)
//   KEY1 (appui puis relachement) : le vent simule diminue de 10 Hz (0 Hz au moins)
//   KEY0 + KEY1 ensemble          : mode continu <-> mode monocoup
//   Mode continu  : la mesure s'affiche des qu'elle change (une mesure par seconde)
//   Mode monocoup : une mesure est lancee apres chaque changement
//                   (start_stop = 1, attente de data_valid, start_stop = 0)
//   LEDs : la mesure (8 bits) en binaire, LED0 = bit 0 ... LED7 = bit 7

#include "sys/alt_stdio.h"           // alt_putstr, alt_putchar
#include "system.h"                  // AVALON_PWM_1_BASE, AVALON_ANEMOMETRE_0_BASE, BOUTONS_BASE, LEDS_BASE
#include "altera_avalon_pio_regs.h"  // IORD/IOWR_ALTERA_AVALON_PIO_DATA
#include "io.h"                      // IORD, IOWR
#include "alt_types.h"               // alt_u8, alt_u32
#include "unistd.h"                  // usleep

// registres de avalon_pwm_1 (numeros de mots)
#define PWM_FREQ        0
#define PWM_DUTY        1
#define PWM_CONTROL     2

// registres de avalon_anemometre_0 (numeros de mots)
#define ANEMO_CONFIG    0            // b2 = start_stop, b1 = continu, b0 = raz_n
#define ANEMO_CODE      1            // b9 = data_valid, b7..b0 = data_anemometre
#define RAZ_N           0x1
#define CONTINU         0x2
#define START_STOP      0x4
#define VALID           0x200
#define VITESSE_MASQUE  0xFF

#define HORLOGE         50000000     // 50 MHz
#define PAS             10           // variation du vent par appui (Hz)
#define F_MAX           250          // frequence maximale de l'anemometre (Hz)

alt_u32 f_simulee = 0;       // frequence fabriquee par la PWM (Hz)
alt_u32 f_mesuree = 999;     // derniere mesure lue (999 : pas encore de mesure)
alt_u8  continu = 1;         // 1 : mode continu, 0 : mode monocoup

// affiche un entier en decimal (alt_printf ne connait pas %d)
void afficher_dec(alt_u32 n)
{
  char txt[11];
  int i = 0;
  do { txt[i++] = '0' + n % 10; n = n / 10; } while (n != 0);
  while (i > 0) alt_putchar(txt[--i]);
}

// anemometre simule : signal carre de f Hz (avalon_pwm : periode = freq + 1 cycles,
// sortie a 1 pendant duty cycles) ; f = 0 : generateur arrete, sortie a 0
void regler_anemometre(alt_u32 f)
{
  if (f == 0)
    IOWR(AVALON_PWM_1_BASE, PWM_CONTROL, 0);
  else
  {
    alt_u32 periode = HORLOGE / f;               // 250 Hz : 200 000 cycles ; 1 Hz : 50 000 000
    IOWR(AVALON_PWM_1_BASE, PWM_DUTY, periode / 2);
    IOWR(AVALON_PWM_1_BASE, PWM_FREQ, periode - 1);
    IOWR(AVALON_PWM_1_BASE, PWM_CONTROL, 3);
  }
  alt_putstr("anemometre simule : ");
  afficher_dec(f);
  alt_putstr(" Hz\n");
}

// affiche la mesure sur la console et en binaire sur les LEDs
void afficher_mesure(alt_u32 v)
{
  alt_putstr("  vent mesure = ");
  afficher_dec(v);
  alt_putstr(" Hz");
  if (v == 255)
    alt_putstr(" (sature : 255 Hz ou plus)");
  alt_putstr("\n");
  IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, v);
}

// mesure monocoup : start_stop = 1, attente de data_valid, start_stop = 0
void mesure_monocoup(void)
{
  alt_u32 d, attente = 0;
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, RAZ_N | START_STOP);
  do
  {
    usleep(10000);
    attente += 10;
    d = IORD(AVALON_ANEMOMETRE_0_BASE, ANEMO_CODE);
  } while (!(d & VALID) && attente < 1500);      // une mesure dure 1 s (porte)
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, RAZ_N);   // start_stop = 0 : data_valid repasse a 0
  if (d & VALID)
  {
    f_mesuree = d & VITESSE_MASQUE;
    afficher_mesure(f_mesuree);
    alt_putstr("  (mesure monocoup en ");
    afficher_dec(attente);
    alt_putstr(" ms)\n");
  }
  else
    alt_putstr("  pas de mesure : module a l'arret ?\n");
}

int main()
{
  alt_u8 a, appuis, episode = 0;
  alt_u32 d;

  alt_putstr("BE : anemometre simule par la PWM\n");
  alt_putstr("KEY0 : +10 Hz, KEY1 : -10 Hz, KEY0 + KEY1 : continu / monocoup\n");

  // anemometre simule par le generateur PWM avalon_pwm_1
  regler_anemometre(f_simulee);

  // module anemometre : remise a zero, puis mode continu
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, 0);
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, RAZ_N | CONTINU);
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
        IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, continu ? (RAZ_N | CONTINU) : RAZ_N);
        alt_putstr(continu ? "mode continu\n" : "mode monocoup (une mesure par changement)\n");
        f_mesuree = 999;                             // affiche la prochaine mesure
        if (!continu)
          mesure_monocoup();
      }
      else
      {
        if (episode == 1 && f_simulee + PAS <= F_MAX)    // KEY0 : +10 Hz
          f_simulee = f_simulee + PAS;
        else if (episode == 2 && f_simulee >= PAS)       // KEY1 : -10 Hz
          f_simulee = f_simulee - PAS;
        regler_anemometre(f_simulee);
        if (!continu)
          mesure_monocoup();
      }
      episode = 0;
    }

    // mode continu : affichage quand la mesure change
    if (continu)
    {
      d = IORD(AVALON_ANEMOMETRE_0_BASE, ANEMO_CODE);
      if ((d & VALID) && (d & VITESSE_MASQUE) != f_mesuree)
      {
        f_mesuree = d & VITESSE_MASQUE;
        afficher_mesure(f_mesuree);
      }
    }
    usleep(10000);                                   // 10 ms
  }
  return 0;
}
