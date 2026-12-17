-- Partie 3 : top-level du SOPC avec le composant proprietaire avalon_pwm
--   Le systeme mon_sopc de l'exercice 6 (Nios II/e + RAM on-chip 20 ko + PIO
--   boutons + PIO leds + JTAG UART + sysid) recoit en plus le composant
--   avalon_pwm_0, dont la sortie out_pwm est exportee sous le nom "pwm".
--   Platform Designer ajoute le nom du signal : port pwm_export
--   (voir mon_sopc/mon_sopc_inst.vhd apres la generation).
--
--   Sortie PWM :
--     - sur LED7 : la luminosite de la LED suit le rapport cyclique ;
--     - sur GPIO_0[0] (connecteur JP1, broche 1 ; masse sur la broche 12)
--       pour l'observer a l'oscilloscope.
--   LED0 a LED6 restent commandees par le PIO leds (bits 6..0) ;
--   le bit 7 du PIO n'est plus relie a rien.
--
--   Comme a l'exercice 6, les 2 boutons sont pris par le PIO boutons :
--   le reset du systeme est force a '1' (inactif).
--
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1 + Platform Designer
library ieee;
use ieee.std_logic_1164.all;

entity sopc_pwm is
	port (	clk			: in  std_logic;                      -- horloge 50 MHz (FPGA_CLK1_50)
			boutons		: in  std_logic_vector(1 downto 0);   -- KEY1, KEY0 : actifs bas ('0' = appuye)
			leds		: out std_logic_vector(7 downto 0);   -- LED7 = PWM, LED6..LED0 = PIO leds
			gpio_pwm	: out std_logic);                     -- GPIO_0[0] : PWM pour l'oscilloscope
end sopc_pwm;

architecture arch_sopc_pwm of sopc_pwm is

	-- composant genere par Platform Designer (copie de mon_sopc/mon_sopc_inst.vhd)
	component mon_sopc is
		port (	boutons_export	: in  std_logic_vector(1 downto 0) := (others => '0');
				clk_clk			: in  std_logic                    := '0';
				leds_export		: out std_logic_vector(7 downto 0);
				pwm_export		: out std_logic;
				reset_reset_n	: in  std_logic                    := '0');
	end component mon_sopc;

	signal leds_pio	: std_logic_vector(7 downto 0);   -- sorties du PIO leds
	signal pwm		: std_logic;                      -- sortie du composant avalon_pwm_0

begin

	u0 : mon_sopc
		port map (	boutons_export	=> boutons,
					clk_clk			=> clk,
					leds_export		=> leds_pio,
					pwm_export		=> pwm,
					reset_reset_n	=> '1');   -- pas de bouton libre : reset inactif

	leds(6 downto 0)	<= leds_pio(6 downto 0);
	leds(7)				<= pwm;
	gpio_pwm			<= pwm;

end arch_sopc_pwm;
