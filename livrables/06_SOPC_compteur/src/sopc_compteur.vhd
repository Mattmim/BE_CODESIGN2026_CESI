-- Exercice 6 : top-level du SOPC sopc_compteur
--   Ce fichier joue le role de la feuille graphique sopc_compteur.bdf du sujet :
--   il instancie le systeme mon_sopc genere par Platform Designer
--   (Nios II/e + RAM on-chip 20 ko + PIO boutons + PIO leds + JTAG UART + sysid)
--   et le relie aux broches de la carte.
--
--   Les noms des ports de mon_sopc viennent des noms d'export choisis dans
--   Platform Designer (colonne Export) : clk, reset, boutons, leds.
--   Platform Designer ajoute le nom du signal : clk_clk, reset_reset_n,
--   boutons_export, leds_export (voir mon_sopc/mon_sopc_inst.vhd).
--
--   La DE10-Nano n'a que 2 boutons (KEY0, KEY1), tous les deux utilises par le
--   PIO boutons : le reset du systeme est donc force a '1' (inactif). Le
--   processeur est quand meme remis a zero a chaque telechargement du programme
--   par le JTAG (Run As > Nios II Hardware).
--
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1 + Platform Designer
library ieee;
use ieee.std_logic_1164.all;

entity sopc_compteur is
	port (	clk		: in  std_logic;                      -- horloge 50 MHz (FPGA_CLK1_50)
			boutons	: in  std_logic_vector(1 downto 0);   -- KEY1, KEY0 : actifs bas ('0' = appuye)
			leds	: out std_logic_vector(7 downto 0));  -- LED7..LED0
end sopc_compteur;

architecture arch_sopc_compteur of sopc_compteur is

	-- composant genere par Platform Designer (copie de mon_sopc/mon_sopc_inst.vhd)
	component mon_sopc is
		port (	boutons_export	: in  std_logic_vector(1 downto 0) := (others => '0');
				clk_clk			: in  std_logic                    := '0';
				leds_export		: out std_logic_vector(7 downto 0);
				reset_reset_n	: in  std_logic                    := '0');
	end component mon_sopc;

begin

	u0 : mon_sopc
		port map (	boutons_export	=> boutons,
					clk_clk			=> clk,
					leds_export		=> leds,
					reset_reset_n	=> '1');   -- pas de bouton libre : reset inactif

end arch_sopc_compteur;
