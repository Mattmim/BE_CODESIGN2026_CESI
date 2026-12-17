// essai projet leds boutons
// Programme du sujet, adapte au projet sopc_compteur (DE10-Nano, modele Hello World Small) :
//   - printf remplace par alt_printf : printf (stdio.h) est trop gros pour les 20 ko de RAM
//     avec le modele Hello World Small ; alt_printf ne connait pas %d, on affiche avec %x
//     (a vaut 0 a 3, l'affichage est le meme) ;
//   - volatile ajoute sur leds : le compilateur relit et reecrit vraiment le PIO a chaque acces ;
//   - LEDs eteintes au demarrage.
//
//   a = 3 : aucun bouton appuye -> leds + 1 chaque seconde
//   a = 2 : KEY0 appuye         -> comptage bloque
//   a = 1 : KEY1 appuye         -> remise a 0
//   a = 0 : les deux            -> remise a 0
// Les boutons ne sont lus qu'une fois par seconde : garder le bouton appuye au moins 1 s.

#include "sys/alt_stdio.h"           // alt_putstr, alt_printf
#include "system.h"                  // BOUTONS_BASE, LEDS_BASE : adresses des PIO
#include "altera_avalon_pio_regs.h"  // pour eviter de renseigner les adresses physiques des peripheriques
#include "unistd.h"                  // pour la fonction delai usleep

#define boutons (volatile char *) BOUTONS_BASE
#define leds    (volatile unsigned int *) LEDS_BASE
unsigned int a;

int main()
{
  alt_putstr("Salut ext!\n");        // test si communication OK
  *leds = 0;                         // LEDs eteintes au demarrage

  while (1)
  {
    alt_putstr("Salut int!\n");      // test si communication OK
    //*leds = *boutons;
    a = *boutons & 3;
    alt_printf("boutons = %x\n", a);
    usleep(1000000);                 // 1 s
    switch (a)
    {
      case 0 : *leds = 0; break;
      case 1 : *leds = 0; break;
      case 2 : break;
      case 3 : *leds = *leds + 1; break;
      default : *leds = 0; break;
    }
  }
  return 0;
}
