# Exercice 6 : contrainte d'horloge (facultative) pour le Timing Analyzer
#   Sans ce fichier, Quartus suppose une horloge a 1 GHz et signale des
#   chemins non respectes. A ajouter au projet : Project > Add/Remove Files.
create_clock -name clk -period 20.000 [get_ports clk]
derive_clock_uncertainty
