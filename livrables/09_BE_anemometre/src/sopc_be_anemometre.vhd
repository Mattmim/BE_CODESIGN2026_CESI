-- BE : top-level du SOPC avec l'acquisition du cap ET de la vitesse du vent
--   Systeme mon_sopc = exercice 6 (Nios II/e, RAM 20 ko, PIO boutons et leds,
--   JTAG UART, sysid) + avalon_pwm_0 (boussole simulee) + avalon_compas_0
--   + avalon_pwm_1 (anemometre simule) + avalon_anemometre_0.
--   Exports de Platform Designer (voir mon_sopc/mon_sopc_inst.vhd) :
--     pwm        -> pwm_export                      (boussole simulee)
--     compas     -> compas_in_pwm, compas_out_1s    (conduit de avalon_compas_0)
--     pwm_vent   -> pwm_vent_export                 (anemometre simule)
--     anemometre -> anemometre_in_freq              (conduit de avalon_anemometre_0 :
--                   Signal Type in_freq)
--
--   Pas d'anemometre : il est simule par avalon_pwm_1, regle par le programme
--   en signal carre de 0 a 250 Hz (periode = 50 000 000 / f cycles).
--   SW1 = 1 : l'entree du module anemometre est reliee, dans le FPGA, a la
--             sortie de avalon_pwm_1 (rien a brancher).
--   SW1 = 0 : l'entree du module anemometre vient de GPIO_0[5] (JP1 broche 6) :
--             fil entre JP1 broche 5 (GPIO_0[4], anemometre simule) et JP1 broche 6.
--   La boussole garde son branchement : SW0, GPIO_0[0] -> GPIO_0[1], top seconde sur GPIO_0[2].
--   Les 8 LEDs sont au PIO leds (le programme y affiche la mesure en binaire).
--
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1 + Platform Designer
library ieee;
use ieee.std_logic_1164.all;

entity sopc_be_anemometre is
	port (	clk			: in  std_logic;                      -- horloge 50 MHz (FPGA_CLK1_50)
			boutons		: in  std_logic_vector(1 downto 0);   -- KEY1, KEY0 : actifs bas
			sw0			: in  std_logic;                      -- SW0 : 1 = boussole simulee reliee en interne
			sw1			: in  std_logic;                      -- SW1 : 1 = anemometre simule relie en interne
			compas_pwm	: in  std_logic;                      -- GPIO_0[1] : entree cap (fil depuis GPIO_0[0])
			vent_freq	: in  std_logic;                      -- GPIO_0[5] : entree anemometre (fil depuis GPIO_0[4])
			leds		: out std_logic_vector(7 downto 0);   -- LED7..LED0 (PIO leds)
			gpio_pwm	: out std_logic;                      -- GPIO_0[0] : boussole simulee (oscilloscope)
			gpio_1s		: out std_logic;                      -- GPIO_0[2] : top seconde de la boussole
			gpio_vent	: out std_logic);                     -- GPIO_0[4] : anemometre simule (oscilloscope)
end sopc_be_anemometre;

architecture arch_sopc_be_anemometre of sopc_be_anemometre is

	-- composant genere par Platform Designer (copie de mon_sopc/mon_sopc_inst.vhd)
	component mon_sopc is
		port (	anemometre_in_freq	: in  std_logic                    := '0';
				boutons_export		: in  std_logic_vector(1 downto 0) := (others => '0');
				clk_clk				: in  std_logic                    := '0';
				compas_in_pwm		: in  std_logic                    := '0';
				compas_out_1s		: out std_logic;
				leds_export			: out std_logic_vector(7 downto 0);
				pwm_export			: out std_logic;
				pwm_vent_export		: out std_logic;
				reset_reset_n		: in  std_logic                    := '0');
	end component mon_sopc;

	signal pwm			: std_logic;   -- sortie de avalon_pwm_0 (boussole simulee)
	signal entree_cap	: std_logic;   -- entree de avalon_compas_0
	signal pwm_vent		: std_logic;   -- sortie de avalon_pwm_1 (anemometre simule)
	signal entree_vent	: std_logic;   -- entree de avalon_anemometre_0

begin

	u0 : mon_sopc
		port map (	anemometre_in_freq	=> entree_vent,
					boutons_export		=> boutons,
					clk_clk				=> clk,
					compas_in_pwm		=> entree_cap,
					compas_out_1s		=> gpio_1s,
					leds_export			=> leds,
					pwm_export			=> pwm,
					pwm_vent_export		=> pwm_vent,
					reset_reset_n		=> '1');   -- pas de bouton libre : reset inactif

	-- SW0 = 1 : la PWM du FPGA remplace la boussole (test sans boussole)
	entree_cap <= pwm when sw0 = '1' else compas_pwm;

	-- SW1 = 1 : la 2e PWM du FPGA remplace l'anemometre (test sans anemometre)
	entree_vent <= pwm_vent when sw1 = '1' else vent_freq;

	gpio_pwm  <= pwm;
	gpio_vent <= pwm_vent;

end arch_sopc_be_anemometre;
