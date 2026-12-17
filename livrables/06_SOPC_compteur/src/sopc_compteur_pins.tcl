# Exercice 6 : affectation des broches de sopc_compteur sur la DE10-Nano
#   (Cyclone V 5CSEBA6U23I7, d'apres le DE10-Nano User Manual, tableaux 3-6 a 3-8)
#
# Utilisation : projet sopc_compteur ouvert dans Quartus, puis
#   Tools > Tcl Scripts... > choisir ce fichier > Run
# Les noms (clk, boutons[..], leds[..]) sont ceux des ports du top-level,
# en VHDL (sopc_compteur.vhd) comme en schema (sopc_compteur.bdf).
# On peut aussi saisir les memes broches a la main dans le Pin Planner.

set broches {
	clk         PIN_V11
	boutons[0]  PIN_AH17
	boutons[1]  PIN_AH16
	leds[0]     PIN_W15
	leds[1]     PIN_AA24
	leds[2]     PIN_V16
	leds[3]     PIN_V15
	leds[4]     PIN_AF26
	leds[5]     PIN_AE26
	leds[6]     PIN_Y16
	leds[7]     PIN_AA23
}

foreach {port broche} $broches {
	set_location_assignment $broche -to $port
	set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $port
}

# ecrit les affectations dans sopc_compteur.qsf
export_assignments
