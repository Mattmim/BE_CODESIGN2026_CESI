// BE : test automatique de l'acquisition de la vitesse du vent
// Projet Nios II SBT, modele Hello World Small (coller dans hello_world_small.c).
//
// avalon_pwm_1 simule l'anemometre (signal carre de f Hz) ; le programme compare
// la frequence emise a la mesure de avalon_anemometre_0.
//   SW1 = 1 : liaison interne ; SW1 = 0 : fil entre JP1 broches 5 et 6.
//   1) mode continu : 0, 10, 25, 50, 100, 125, 150, 200, 250 Hz, 2,2 s par valeur
//      (la porte de 1 s en cours au changement melange les deux frequences :
//       on lit apres au moins une porte complete) ;
//   2) mode monocoup : 123 Hz, config = 5, attente de data_valid, lecture, config = 1,
//      verification que data_valid = 0 ;
//   3) hors plage : 300 Hz en continu, mesure attendue 255 (saturation).
// Ecart accepte : 1 Hz (comptage des fronts pendant 1 s : erreur de +/- 1 periode).

#include "sys/alt_stdio.h"           // alt_putstr, alt_putchar
#include "system.h"                  // AVALON_PWM_1_BASE, AVALON_ANEMOMETRE_0_BASE, LEDS_BASE
#include "altera_avalon_pio_regs.h"  // IOWR_ALTERA_AVALON_PIO_DATA
#include "io.h"                      // IORD, IOWR
#include "alt_types.h"               // alt_u32
#include "unistd.h"                  // usleep

#define PWM_FREQ        0
#define PWM_DUTY        1
#define PWM_CONTROL     2
#define ANEMO_CONFIG    0            // b2 = start_stop, b1 = continu, b0 = raz_n
#define ANEMO_CODE      1            // b9 = data_valid, b7..b0 = data_anemometre
#define RAZ_N           0x1
#define CONTINU         0x2
#define START_STOP      0x4
#define VALID           0x200
#define VITESSE_MASQUE  0xFF
#define HORLOGE         50000000

alt_u32 erreurs = 0;

void afficher_dec(alt_u32 n)
{
  char txt[11];
  int i = 0;
  do { txt[i++] = '0' + n % 10; n = n / 10; } while (n != 0);
  while (i > 0) alt_putchar(txt[--i]);
}

void regler_anemometre(alt_u32 f)
{
  if (f == 0)
    IOWR(AVALON_PWM_1_BASE, PWM_CONTROL, 0);
  else
  {
    alt_u32 periode = HORLOGE / f;
    IOWR(AVALON_PWM_1_BASE, PWM_DUTY, periode / 2);
    IOWR(AVALON_PWM_1_BASE, PWM_FREQ, periode - 1);
    IOWR(AVALON_PWM_1_BASE, PWM_CONTROL, 3);
  }
}

// compare la mesure lue (registre code) a la valeur attendue, a 1 Hz pres
void verifier(alt_u32 emis, alt_u32 attendu, alt_u32 d)
{
  alt_u32 mesure = d & VITESSE_MASQUE;
  alt_u32 ecart = (mesure > attendu) ? mesure - attendu : attendu - mesure;
  alt_putstr("emis = ");
  afficher_dec(emis);
  alt_putstr(" Hz, mesure = ");
  afficher_dec(mesure);
  alt_putstr(" Hz, valid = ");
  afficher_dec((d & VALID) ? 1 : 0);
  if ((d & VALID) && ecart <= 1)
    alt_putstr("  OK\n");
  else
  {
    alt_putstr("  ERREUR\n");
    erreurs++;
  }
  IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, mesure);
}

int main()
{
  const alt_u32 liste[9] = {0, 10, 25, 50, 100, 125, 150, 200, 250};
  alt_u32 i, d, attente;

  alt_putstr("BE : test de l'acquisition de la vitesse du vent\n");
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, 0);           // remise a zero
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, RAZ_N | CONTINU);

  // 1) mode continu
  alt_putstr("1) mode continu\n");
  for (i = 0; i < 9; i++)
  {
    regler_anemometre(liste[i]);
    usleep(2200000);                                         // au moins une porte complete
    verifier(liste[i], liste[i], IORD(AVALON_ANEMOMETRE_0_BASE, ANEMO_CODE));
  }

  // 2) mode monocoup
  alt_putstr("2) mode monocoup\n");
  regler_anemometre(123);
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, RAZ_N);       // monocoup, start_stop = 0
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, RAZ_N | START_STOP);
  attente = 0;
  do
  {
    usleep(10000);
    attente += 10;
    d = IORD(AVALON_ANEMOMETRE_0_BASE, ANEMO_CODE);
  } while (!(d & VALID) && attente < 1500);
  verifier(123, 123, d);
  alt_putstr("   duree de la mesure : ");
  afficher_dec(attente);
  alt_putstr(" ms\n");
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, RAZ_N);       // start_stop = 0
  d = IORD(AVALON_ANEMOMETRE_0_BASE, ANEMO_CODE);
  alt_putstr("   apres start_stop = 0 : valid = ");
  afficher_dec((d & VALID) ? 1 : 0);
  if (d & VALID)
  {
    alt_putstr("  ERREUR\n");
    erreurs++;
  }
  else
    alt_putstr("  OK\n");

  // 3) hors plage : saturation a 255
  alt_putstr("3) hors plage\n");
  IOWR(AVALON_ANEMOMETRE_0_BASE, ANEMO_CONFIG, RAZ_N | CONTINU);
  regler_anemometre(300);
  usleep(2200000);
  verifier(300, 255, IORD(AVALON_ANEMOMETRE_0_BASE, ANEMO_CODE));

  alt_putstr("Fin du test : ");
  afficher_dec(erreurs);
  alt_putstr(" erreur(s)\n");
  regler_anemometre(0);
  while (1);
  return 0;
}
