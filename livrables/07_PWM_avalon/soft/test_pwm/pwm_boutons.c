// Partie 3 : reglage de la PWM avec les boutons
// Projet Nios II SBT test_pwm, modele Hello World Small.
//
//   KEY1 (appui puis relachement)     : rapport cyclique + 1/8
//   KEY0 (appui puis relachement)     : rapport cyclique - 1/8
//   KEY0 + KEY1 puis relachement      : change de mode
//       mode rapide : 48,83 kHz (periode 1024 cycles) -> la luminosite de LED7 varie
//       mode lent   : 1 Hz (periode 50 000 000 cycles) -> LED7 clignote, allumee niveau/8 s par seconde
//   LED0 a LED6 : barre-graphe du niveau (0 a 7 LEDs allumees ; 8 = 100 %)
//   LED7        : sortie PWM (aussi sur GPIO_0[0], JP1 broche 1)
//
// Les registres du composant sont ecrits avec IOWR et relus avec IORD (io.h) :
//   IOWR(base, n, valeur) ecrit le mot n, a l'adresse base + 4 x n.
//   C'est le meme acces que les pointeurs du programme du sujet.
// Le processeur n'intervient que pour changer les reglages : la PWM est
// produite par le materiel, sans charge pour le Nios II.

#include "sys/alt_stdio.h"           // alt_putstr, alt_printf, alt_putchar
#include "system.h"                  // AVALON_PWM_0_BASE, BOUTONS_BASE, LEDS_BASE
#include "altera_avalon_pio_regs.h"  // IORD/IOWR_ALTERA_AVALON_PIO_DATA
#include "io.h"                      // IORD, IOWR
#include "alt_types.h"               // alt_u8, alt_u32
#include "unistd.h"                  // usleep

// numeros des registres du composant avalon_pwm (address sur 2 bits)
#define PWM_FREQ     0   // octet +0
#define PWM_DUTY     1   // octet +4
#define PWM_CONTROL  2   // octet +8

#define PERIODE_RAPIDE  1024        // cycles de 20 ns : 20,48 us -> 48,83 kHz
#define PERIODE_LENTE   50000000    // cycles de 20 ns : 1 s -> 1 Hz
#define NB_NIVEAUX      8           // rapport cyclique reglable par pas de 1/8

alt_u32 niveau = 4;   // rapport cyclique = niveau / 8 (4 -> 50 %)
alt_u8  lent   = 0;   // 0 : mode rapide, 1 : mode lent

// affiche un entier en decimal (alt_printf ne connait pas %d)
void afficher_dec(alt_u32 n)
{
  char txt[11];
  int i = 0;
  do { txt[i++] = '0' + n % 10; n = n / 10; } while (n != 0);
  while (i > 0) alt_putchar(txt[--i]);
}

// ecrit les reglages dans le composant, met a jour les LEDs et la console
void appliquer(void)
{
  alt_u32 periode = lent ? PERIODE_LENTE : PERIODE_RAPIDE;
  alt_u32 d = (periode / NB_NIVEAUX) * niveau;   // duree a '1' en cycles

  IOWR(AVALON_PWM_0_BASE, PWM_FREQ, periode - 1);  // le compteur va de 0 a freq : freq + 1 cycles
  IOWR(AVALON_PWM_0_BASE, PWM_DUTY, d);            // niveau 8 : d = periode > freq -> 100 %
  IOWR(AVALON_PWM_0_BASE, PWM_CONTROL, 3);         // marche + comptage

  IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, (1 << niveau) - 1);   // barre-graphe LED0..LED6

  alt_putstr(lent ? "mode lent (1 Hz)" : "mode rapide (48,83 kHz)");
  alt_putstr(", niveau ");
  afficher_dec(niveau);
  alt_putstr("/8 = ");
  afficher_dec(niveau * 125 / 10);                 // pourcentage : 1/8 = 12,5 %
  alt_putchar(',');
  afficher_dec(niveau * 125 % 10);
  alt_putstr(" %, freq = ");
  afficher_dec(IORD(AVALON_PWM_0_BASE, PWM_FREQ));  // relecture par le bus Avalon
  alt_putstr(", duty = ");
  afficher_dec(IORD(AVALON_PWM_0_BASE, PWM_DUTY));
  alt_putstr("\n");
}

int main()
{
  alt_u8 a;            // boutons lus (bit a 0 = appuye)
  alt_u8 appuis;       // boutons appuyes (bit a 1 = appuye)
  alt_u8 episode = 0;  // boutons appuyes depuis le dernier relachement

  alt_putstr("Partie 3 : PWM reglee par les boutons\n");
  appliquer();

  while (1)
  {
    a = IORD_ALTERA_AVALON_PIO_DATA(BOUTONS_BASE) & 3;
    appuis = ~a & 3;
    if (appuis != 0)
    {
      episode |= appuis;                 // on retient les boutons appuyes
    }
    else if (episode != 0)               // tout est relache : on agit
    {
      if (episode == 3)                  // les deux boutons : change de mode
        lent = !lent;
      else if (episode == 2)             // KEY1 : plus
      {
        if (niveau < NB_NIVEAUX) niveau++;
      }
      else                               // KEY0 : moins
      {
        if (niveau > 0) niveau--;
      }
      episode = 0;
      appliquer();
    }
    usleep(10000);                       // boutons lus toutes les 10 ms
  }
  return 0;
}
