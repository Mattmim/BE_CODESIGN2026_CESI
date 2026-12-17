# BE : affectation des broches de sopc_be sur la DE10-Nano
#   (Cyclone V 5CSEBA6U23I7, d'apres le DE10-Nano User Manual,
#    tableaux 3-6 a 3-8 et 3-10, figure 3-20 pour le connecteur GPIO 0)
#
# Utilisation : projet ouvert dans Quartus, puis
#   Tools > Tcl Scripts... > choisir ce fichier > Run
# Broches de l'exercice 6 et de la partie 3, plus sw0, compas_pwm et gpio_1s.
#
# compas_pwm : GPIO_0[1] = JP1 broche 2, reliee par un fil a gpio_pwm
# (GPIO_0[0] = JP1 broche 1) quand SW0 = 0 (masse : broche 12 ou 30).
# 3,3 V maximum sur cette broche (une vraie CMPS03 en 5 V demanderait un pont diviseur).

set broches {
	clk         PIN_V11
	boutons[0]  PIN_AH17
	boutons[1]  PIN_AH16
	sw0         PIN_Y24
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
}

foreach {port broche} $broches {
	set_location_assignment $broche -to $port
	set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $port
}

# ecrit les affectations dans le .qsf du projet
export_assignments
