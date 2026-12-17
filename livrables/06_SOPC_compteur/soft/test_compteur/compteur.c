/*
 * Exercice 6 : programme C du SOPC sopc_compteur (processeur Nios II/e)
 *
 * Cahier des charges : incrementer periodiquement une variable de type octet
 * et l'afficher sur les 8 LEDs. Les deux boutons (actifs a 0) permettent de
 * remettre la variable a 0 et de bloquer le comptage.
 *
 *   boutons = 3 (aucun bouton appuye)  : compteur + 1 chaque seconde
 *   boutons = 2 (KEY0 appuye, bit 0=0) : comptage bloque
 *   boutons = 1 (KEY1 appuye, bit 1=0) : remise a 0
 *   boutons = 0 (les deux appuyes)     : remise a 0
 *
 * Meme logique que le programme du sujet (switch sur a = boutons & 3), avec :
 *   - une variable octet "compteur" (alt_u8) au lieu de relire le PIO des LEDs ;
 *   - une lecture des boutons toutes les 10 ms (reaction immediate a l'appui)
 *     et un comptage toutes les 100 lectures (100 x 10 ms = 1 s) ;
 *   - alt_printf (version legere de printf) pour tenir dans les 20 ko de RAM.
 *
 * Projet Nios II SBT : test_compteur (modele "Hello World Small"),
 * BSP test_compteur_bsp genere depuis mon_sopc.sopcinfo.
 * outil logiciel : Quartus Prime 18.1 + Nios II Software Build Tools for Eclipse
 */

#include "sys/alt_stdio.h"           /* alt_putstr, alt_printf                    */
#include "system.h"                  /* BOUTONS_BASE, LEDS_BASE (Platform Designer) */
#include "altera_avalon_pio_regs.h"  /* IORD/IOWR_ALTERA_AVALON_PIO_DATA          */
#include "alt_types.h"               /* alt_u8 : entier non signe sur 8 bits       */
#include <unistd.h>                  /* usleep                                     */

#define PERIODE_US     10000         /* lecture des boutons toutes les 10 ms       */
#define TICKS_PAR_SEC  100           /* 100 x 10 ms = 1 s                          */

/* variables globales : visibles dans le debugger (Variables > Add Global Variables) */
alt_u8       compteur = 0;           /* la variable octet affichee sur les LEDs    */
unsigned int a;                      /* etat des 2 boutons, de 0 a 3               */

int main(void)
{
	unsigned int a_prec = 4;         /* 4 : valeur impossible, force le 1er affichage */
	unsigned int ticks = 0;          /* nombre de periodes de 10 ms ecoulees          */
	alt_u8 compteur_prec = 0;

	alt_putstr("sopc_compteur : demarrage\n");      /* test de la liaison JTAG UART */
	IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, compteur);

	while (1)
	{
		a = IORD_ALTERA_AVALON_PIO_DATA(BOUTONS_BASE) & 3;

		if (a != a_prec)                             /* affichage a chaque changement */
		{
			alt_printf("boutons = %x\n", a);
			a_prec = a;
		}

		switch (a)
		{
			case 0 :                                 /* les deux boutons appuyes     */
			case 1 :                                 /* KEY1 appuye : remise a 0     */
				compteur = 0;
				ticks = 0;
				break;
			case 2 :                                 /* KEY0 appuye : comptage bloque */
				break;
			case 3 :                                 /* aucun bouton : on compte     */
				ticks++;
				if (ticks >= TICKS_PAR_SEC)
				{
					ticks = 0;
					compteur++;                      /* 255 + 1 = 0 (variable octet) */
				}
				break;
		}

		IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, compteur);

		if (compteur != compteur_prec)
		{
			alt_printf("compteur = 0x%x\n", compteur);
			compteur_prec = compteur;
		}

		usleep(PERIODE_US);
	}

	return 0;
}
