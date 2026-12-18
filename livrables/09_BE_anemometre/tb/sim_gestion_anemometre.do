# Simulation de TB_gestion_anemometre dans ModelSim
# Mettre gestion_anemometre.vhd, TB_gestion_anemometre.vhd et ce fichier dans le meme dossier,
# puis dans ModelSim : File > Change Directory (ce dossier) et, dans le Transcript :
#   do sim_gestion_anemometre.do

vlib work
vcom -93 gestion_anemometre.vhd TB_gestion_anemometre.vhd
vsim work.TB_gestion_anemometre

# entrees
add wave -divider Entrees
add wave /tb_gestion_anemometre/clk_50M /tb_gestion_anemometre/raz_n /tb_gestion_anemometre/continu /tb_gestion_anemometre/start_stop
add wave -radix unsigned /tb_gestion_anemometre/freq_vent
add wave /tb_gestion_anemometre/in_freq_anemometre
# machine a etats et signaux internes
add wave -divider MAE
add wave /tb_gestion_anemometre/i1/front_montant
add wave /tb_gestion_anemometre/i1/ep
add wave -radix unsigned /tb_gestion_anemometre/i1/etat
# porte de 1 s : 0 a N_1S-1 = 24 999 en simulation (500 us), puis fronts comptes
add wave -radix unsigned /tb_gestion_anemometre/i1/cpt_porte /tb_gestion_anemometre/i1/nb_fronts
add wave /tb_gestion_anemometre/i1/fin_porte
# sorties
add wave -divider Sorties
add wave /tb_gestion_anemometre/data_valid
add wave -radix unsigned /tb_gestion_anemometre/data_anemometre

run 3700 us
wave zoom full
