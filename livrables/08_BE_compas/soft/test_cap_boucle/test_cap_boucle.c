// BE : test de l'acquisition du cap SANS boussole (SW0 = 1)
// Projet Nios II SBT, modele Hello World Small (coller dans hello_world_small.c).
//
// Avec SW0 = 1, le top-level sopc_be relie la sortie du generateur avalon_pwm_0
// a l'entree du module avalon_compas_0. Le programme simule la boussole CMPS03
// avec la PWM (comme sa datasheet : 1 ms + cap x 100 us a 1, puis 65 ms a 0),
// puis compare le cap mesure par avalon_compas_0 au cap emis.
//   1) mode continu : 9 caps de 0 a 359 degres (1,5 s par cap)
//   2) mode monocoup : start_stop = 1, attente de data_valid, start_stop = 0
// LEDs : rose des vents (LED0 = N, LED1 = NE ... LED7 = NO).

#include "sys/alt_stdio.h"           // alt_putstr, alt_putchar
#include "system.h"                  // AVALON_PWM_0_BASE, AVALON_COMPAS_0_BASE, LEDS_BASE
#include "altera_avalon_pio_regs.h"  // IOWR_ALTERA_AVALON_PIO_DATA
#include "io.h"                      // IORD, IOWR
#include "alt_types.h"               // alt_u32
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
void simuler_boussole(alt_u32 cap)
{
  alt_u32 impulsion = CYCLES_1MS + cap * CYCLES_100US;
  IOWR(AVALON_PWM_0_BASE, PWM_DUTY, impulsion);
  IOWR(AVALON_PWM_0_BASE, PWM_FREQ, impulsion + CYCLES_65MS - 1);
}

// rose des vents sur les LEDs : LED0 = N, LED1 = NE, ... LED7 = NO
void afficher_leds(alt_u32 cap)
{
  IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, 1 << (((cap + 22) / 45) % 8));
}

// affiche une mesure et la compare au cap emis ; renvoie 1 si erreur
int comparer(alt_u32 emis, alt_u32 d)
{
  alt_u32 mesure = d & CAP_MASQUE;
  alt_putstr("  emis = ");
  afficher_dec(emis);
  alt_putstr(", mesure = ");
  afficher_dec(mesure);
  alt_putstr((d & VALID) ? ", valid = 1" : ", valid = 0");
  if ((d & VALID) && mesure == emis)
  {
    alt_putstr("  OK\n");
    afficher_leds(mesure);
    return 0;
  }
  alt_putstr("  ERREUR\n");
  return 1;
}

int main()
{
  alt_u32 caps[9] = {0, 45, 90, 135, 180, 225, 270, 315, 359};
  alt_u32 i, d, attente;
  alt_u32 erreurs = 0;

  alt_putstr("BE : test de l'acquisition du cap (SW0 = 1 : PWM rebouclee)\n");

  // boussole simulee par le generateur PWM
  simuler_boussole(0);
  IOWR(AVALON_PWM_0_BASE, PWM_CONTROL, 3);

  // module compas : remise a zero, puis mode continu
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, 0);
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, RAZ_N | CONTINU);

  alt_putstr("1) mode continu (une mesure par seconde)\n");
  for (i = 0; i < 9; i++)
  {
    simuler_boussole(caps[i]);
    usleep(1500000);   // au moins un top seconde + une impulsion complete apres le changement
    d = IORD(AVALON_COMPAS_0_BASE, COMPAS_DATA);
    erreurs += comparer(caps[i], d);
  }

  alt_putstr("2) mode monocoup\n");
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, RAZ_N);               // monocoup, start_stop = 0
  simuler_boussole(123);
  usleep(200000);
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, RAZ_N | START_STOP);  // demarre une mesure
  attente = 0;
  do
  {
    usleep(1000);
    attente++;
    d = IORD(AVALON_COMPAS_0_BASE, COMPAS_DATA);
  } while (!(d & VALID) && attente < 500);                        // 500 ms au plus
  alt_putstr("  mesure obtenue en ");
  afficher_dec(attente);
  alt_putstr(" ms\n");
  erreurs += comparer(123, d);
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, RAZ_N);               // start_stop = 0 -> valid = 0
  d = IORD(AVALON_COMPAS_0_BASE, COMPAS_DATA);
  alt_putstr((d & VALID) ? "  apres start_stop = 0 : valid = 1  ERREUR\n"
                         : "  apres start_stop = 0 : valid = 0  OK\n");
  if (d & VALID) erreurs++;

  alt_putstr("Fin du test : ");
  afficher_dec(erreurs);
  alt_putstr(" erreur(s)\n");
  while (1);
  return 0;
}
