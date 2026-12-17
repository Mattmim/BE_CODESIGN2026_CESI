/*
 * Exercice 6 : premier programme de test du SOPC sopc_compteur
 *
 * But : verifier le materiel (PIO boutons, PIO leds, liaison JTAG UART)
 * avant d'ecrire le compteur. Les boutons allument directement les LEDs :
 *
 *   aucun bouton    : toutes les LEDs eteintes
 *   KEY0 appuye     : LED0 a LED3 allumees (0x0F)
 *   KEY1 appuye     : LED4 a LED7 allumees (0xF0)
 *   les deux        : les 8 LEDs allumees  (0xFF)
 *
 * Les boutons sont actifs a 0 (bit a 0 = bouton appuye) : on inverse la
 * lecture pour obtenir appuis (bit a 1 = bouton appuye).
 *
 * Projet Nios II SBT : test_boutons (modele "Hello World Small"),
 * BSP test_boutons_bsp genere depuis mon_sopc.sopcinfo.
 */

#include "sys/alt_stdio.h"           /* alt_putstr, alt_printf                      */
#include "system.h"                  /* BOUTONS_BASE, LEDS_BASE (Platform Designer) */
#include "altera_avalon_pio_regs.h"  /* IORD/IOWR_ALTERA_AVALON_PIO_DATA            */

int main(void)
{
	unsigned int boutons;            /* lecture brute du PIO : bit a 0 = appuye    */
	unsigned int appuis;             /* bit a 1 = bouton appuye                    */
	unsigned int leds;
	unsigned int appuis_prec = 4;    /* 4 : valeur impossible, force le 1er affichage */

	alt_putstr("Test boutons -> LEDs\n");     /* test de la liaison JTAG UART */

	while (1)
	{
		boutons = IORD_ALTERA_AVALON_PIO_DATA(BOUTONS_BASE) & 3;
		appuis  = ~boutons & 3;

		leds = 0;
		if (appuis & 1) leds |= 0x0F;        /* KEY0 : LED0 a LED3 */
		if (appuis & 2) leds |= 0xF0;        /* KEY1 : LED4 a LED7 */
		IOWR_ALTERA_AVALON_PIO_DATA(LEDS_BASE, leds);

		if (appuis != appuis_prec)           /* message a chaque changement */
		{
			alt_printf("boutons = %x, leds = 0x%x\n", boutons, leds);
			appuis_prec = appuis;
		}
	}

	return 0;
}
