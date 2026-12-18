# BE : affectation des broches de sopc_be_anemometre sur la DE10-Nano
#   (Cyclone V 5CSEBA6U23I7, d'apres le DE10-Nano User Manual,
#    tableaux 3-6 a 3-8 et 3-10, figure 3-20 pour le connecteur GPIO 0)
#
# Utilisation : projet ouvert dans Quartus, puis
#   Tools > Tcl Scripts... > choisir ce fichier > Run
# Broches de sopc_be (boussole), plus sw1, vent_freq et gpio_vent.
#
# vent_freq : GPIO_0[5] = JP1 broche 6, reliee par un fil a gpio_vent
# (GPIO_0[4] = JP1 broche 5) quand SW1 = 0 (masse : broche 12 ou 30).
# Entree en 3,3 V : 3,6 V maximum en fonctionnement (VIH max du 3.3-V LVTTL),
# 3,8 V maximum absolu. Un anemometre qui sort du 5 V ou du 12 V demande
# une adaptation (voir README, Niveau de tension du signal).

set broches {
	clk         PIN_V11
	boutons[0]  PIN_AH17
	boutons[1]  PIN_AH16
	sw0         PIN_Y24
	sw1         PIN_W24
	leds[0]     PIN_W15
	leds[1]     PIN_AA24
	leds[2]     PIN_V16
	leds[3]     PIN_V15
	leds[4]     PIN_AF26
	leds[5]     PIN_AE26
	leds[6]     PIN_Y16
	leds[7]     PIN_AA23
	gpio_pwm    PIN_V12
	compas_pwm  PIN_E8
	gpio_1s     PIN_W12
	gpio_vent   PIN_D8
	vent_freq   PIN_AH13
}

foreach {port broche} $broches {
	set_location_assignment $broche -to $port
	set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $port
}

# ecrit les affectations dans le .qsf du projet
export_assignments
