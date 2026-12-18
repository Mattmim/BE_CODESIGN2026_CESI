# Simulation de TB_gestion_compas dans ModelSim
# Mettre gestion_compas.vhd, TB_gestion_compas.vhd et ce fichier dans le meme dossier,
# puis dans ModelSim : File > Change Directory (ce dossier) et, dans le Transcript :
#   do sim_gestion_compas.do

vlib work
vcom -93 gestion_compas.vhd TB_gestion_compas.vhd
vsim work.TB_gestion_compas

# entrees
add wave -divider Entrees
add wave /tb_gestion_compas/clk_50M /tb_gestion_compas/raz_n /tb_gestion_compas/continu /tb_gestion_compas/start_stop
add wave -radix unsigned /tb_gestion_compas/cap_boussole
add wave /tb_gestion_compas/in_pwm_compas
# machine a etats et signaux internes
add wave -divider MAE
add wave /tb_gestion_compas/i1/top_1s /tb_gestion_compas/i1/front_montant
add wave /tb_gestion_compas/i1/ep
add wave -radix unsigned /tb_gestion_compas/i1/etat
# pre-diviseur 100 us (10 kHz) : 0 a N_100US-1 = 9 en simulation (200 ns), nb_pas + 1 a chaque tour
add wave -radix unsigned /tb_gestion_compas/i1/prediv /tb_gestion_compas/i1/nb_pas
# sorties
add wave -divider Sorties
add wave /tb_gestion_compas/out_1s /tb_gestion_compas/data_valid
add wave -radix unsigned /tb_gestion_compas/data_compas

run 2800 us
wave zoom full
