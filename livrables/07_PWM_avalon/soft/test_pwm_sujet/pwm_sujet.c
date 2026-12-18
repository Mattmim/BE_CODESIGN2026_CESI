// Partie 3 : programme du sujet pour le composant avalon_pwm
// Projet Nios II SBT test_pwm_sujet, modele Hello World Small.
// Complete et adapte au projet :
//   - volatile sur les pointeurs : le compilateur ecrit et relit vraiment les registres ;
//   - relecture des 3 registres et affichage sur la console (verifie readdata) ;
//   - alt_printf (version legere de printf, %x seulement) comme a l'exercice 6.
//
// Resultat attendu : LED7 allumee a mi-luminosite ; a l'oscilloscope sur GPIO_0[0]
// (JP1 broche 1), un signal carre de 48,78 kHz (periode 20,5 us), a '1' pendant 10,24 us.
// La periode vaut freq + 1 = 1025 cycles (et non 1024) : avec freq = 0x3FF, on
// diviserait exactement par 1024.

#include "sys/alt_stdio.h"   // alt_putstr, alt_printf
#include "system.h"          // AVALON_PWM_0_BASE : adresse du composant avalon_pwm_0

#define freq    (volatile unsigned int *) AVALON_PWM_0_BASE
#define duty    (volatile unsigned int *) (AVALON_PWM_0_BASE + 4)
#define control (volatile unsigned int *) (AVALON_PWM_0_BASE + 8)

int main()
{
  alt_putstr("Test du composant avalon_pwm\n");

  *freq = 0x0400;     // divise clk par 1024 (exactement 1025 : periode = freq + 1)
  *duty = 0x0200;     // RC = 50 % (512 / 1025 = 49,95 %)
  *control = 3;       // control(0) et control(1) a 1 : marche et comptage

  // relecture des registres par le bus Avalon
  alt_printf("freq    = 0x%x\n", *freq);      // attendu : 0x400
  alt_printf("duty    = 0x%x\n", *duty);      // attendu : 0x200
  alt_printf("control = 0x%x\n", *control);   // attendu : 0x3

  while (1);          // le composant genere la PWM tout seul : le processeur n'a plus rien a faire
  return 0;
}
