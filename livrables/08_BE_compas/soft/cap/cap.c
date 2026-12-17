// BE : lecture du cap de la boussole CMPS03 / CMPS10 (SW0 = 0)
// Projet Nios II SBT, modele Hello World Small (coller dans hello_world_small.c).
//
//   Au demarrage : mode continu, le cap est rafraichi toutes les secondes.
//   KEY0 (appui puis relachement) : passe du mode continu au mode monocoup et inversement
//   KEY1 (appui puis relachement) : en monocoup, lance une mesure
//   Console : le cap a chaque changement (ou a chaque mesure monocoup)
//   LEDs    : rose des vents, LED0 = N, LED1 = NE, LED2 = E ... LED7 = NO

#include "sys/alt_stdio.h"           // alt_putstr, alt_putchar
#include "system.h"                  // AVALON_COMPAS_0_BASE, BOUTONS_BASE, LEDS_BASE
#include "altera_avalon_pio_regs.h"  // IORD/IOWR_ALTERA_AVALON_PIO_DATA
#include "io.h"                      // IORD, IOWR
#include "alt_types.h"               // alt_u8, alt_u32
#include "unistd.h"                  // usleep

// registres de avalon_compas_0 (numeros de mots)
#define COMPAS_CONFIG   0            // b2 = start_stop, b1 = continu, b0 = raz_n
#define COMPAS_DATA     1            // b9 = data_valid, b8..b0 = data_compas
#define RAZ_N           0x1
#define CONTINU         0x2
#define START_STOP      0x4
#define VALID           0x200
#define CAP_MASQUE      0x1FF

const char *nom_direction[8] = {"N", "NE", "E", "SE", "S", "SO", "O", "NO"};

alt_u32 cap = 0;          // dernier cap lu (degres)
alt_u8  continu = 1;      // 1 : mode continu, 0 : mode monocoup

// affiche un entier en decimal (alt_printf ne connait pas %d)
void afficher_dec(alt_u32 n)
{
  char txt[11];
  int i = 0;
  do { txt[i++] = '0' + n % 10; n = n / 10; } while (n != 0);
  while (i > 0) alt_putchar(txt[--i]);
}

// affiche le cap sur la console et sur les LEDs (rose des vents)
void afficher_cap(alt_u32 c)
{
  alt_u32 octant = ((c + 22) / 45) % 8;   // 0 = N (338 a 22 degres), 1 = NE ...
  alt_putstr("cap = ");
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
    cap = d & CAP_MASQUE;
    afficher_cap(cap);
  }
  else
    alt_putstr("pas de mesure : boussole branchee ? (SW0 = 0 ?)\n");
}

int main()
{
  alt_u8 a, appuis, episode = 0;
  alt_u32 d;

  alt_putstr("BE : cap de la boussole\n");
  alt_putstr("KEY0 : continu / monocoup, KEY1 : mesure (monocoup)\n");
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, 0);                  // remise a zero du module
  IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, RAZ_N | CONTINU);    // mode continu
  IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, 0);
  alt_putstr("mode continu\n");

  while (1)
  {
    // boutons : on agit au relachement
    a = IORD_ALTERA_AVALON_PIO_DATA(BOUTONS_BASE) & 3;
    appuis = ~a & 3;
    if (appuis != 0)
      episode |= appuis;
    else if (episode != 0)
    {
      if (episode & 1)                               // KEY0 : change de mode
      {
        continu = !continu;
        IOWR(AVALON_COMPAS_0_BASE, COMPAS_CONFIG, continu ? (RAZ_N | CONTINU) : RAZ_N);
        alt_putstr(continu ? "mode continu\n" : "mode monocoup (KEY1 : mesure)\n");
      }
      else if (!continu)                             // KEY1 en monocoup : une mesure
        mesure_monocoup();
      episode = 0;
    }

    // mode continu : affichage quand le cap change
    if (continu)
    {
      d = IORD(AVALON_COMPAS_0_BASE, COMPAS_DATA);
      if ((d & VALID) && (d & CAP_MASQUE) != cap)
      {
        cap = d & CAP_MASQUE;
        afficher_cap(cap);
      }
    }
    usleep(10000);                                   // 10 ms
  }
  return 0;
}
