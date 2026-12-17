-- BE : top-level du SOPC avec l'acquisition du cap (boussole CMPS03 / CMPS10)
--   Systeme mon_sopc = exercice 6 (Nios II/e, RAM 20 ko, PIO boutons et leds,
--   JTAG UART, sysid) + avalon_pwm_0 (partie 3) + avalon_compas_0 (BE).
--   Exports de Platform Designer (voir mon_sopc/mon_sopc_inst.vhd) :
--     pwm    -> pwm_export                      (sortie PWM)
--     compas -> compas_in_pwm, compas_out_1s    (conduit de avalon_compas_0 :
--               Signal Types in_pwm et out_1s)
--
--   Entree de la boussole sur GPIO_0[1] (JP1 broche 2).
--   ATTENTION : la CMPS03 est alimentee en 5 V, sa sortie PWM monte a 5 V.
--   Les broches du FPGA sont en 3,3 V : passer par un pont diviseur
--   (par exemple 1 kohm en serie et 2,2 kohm vers la masse) ou un adaptateur
--   de niveau. La CMPS10 alimentee en 3,3 V se branche directement.
--
--   Mode test (SW0 = 1) : l'entree du module compas est reliee, dans le FPGA,
--   a la sortie du generateur PWM. Le programme peut ainsi simuler une
--   boussole avec avalon_pwm_0 (impulsion de 1 ms + cap x 100 us) et verifier
--   la mesure sans boussole branchee. SW0 = 0 : boussole sur GPIO_0[1].
--
--   Sorties d'observation : PWM sur GPIO_0[0], top seconde sur GPIO_0[2].
--   Les 8 LEDs sont rendues au PIO leds (rose des vents du programme C).
--
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1 + Platform Designer
library ieee;
use ieee.std_logic_1164.all;

entity sopc_be is
	port (	clk			: in  std_logic;                      -- horloge 50 MHz (FPGA_CLK1_50)
			boutons		: in  std_logic_vector(1 downto 0);   -- KEY1, KEY0 : actifs bas
			sw0			: in  std_logic;                      -- SW0 : 1 = mode test (PWM rebouclee)
			compas_pwm	: in  std_logic;                      -- GPIO_0[1] : sortie PWM de la boussole
			leds		: out std_logic_vector(7 downto 0);   -- LED7..LED0 (PIO leds)
			gpio_pwm	: out std_logic;                      -- GPIO_0[0] : sortie PWM (oscilloscope)
			gpio_1s		: out std_logic);                     -- GPIO_0[2] : top seconde (oscilloscope)
end sopc_be;

architecture arch_sopc_be of sopc_be is

	-- composant genere par Platform Designer (copie de mon_sopc/mon_sopc_inst.vhd)
	component mon_sopc is
		port (	boutons_export	: in  std_logic_vector(1 downto 0) := (others => '0');
				clk_clk			: in  std_logic                    := '0';
				compas_in_pwm	: in  std_logic                    := '0';
				compas_out_1s	: out std_logic;
				leds_export		: out std_logic_vector(7 downto 0);
				pwm_export		: out std_logic;
				reset_reset_n	: in  std_logic                    := '0');
	end component mon_sopc;

	signal pwm			: std_logic;   -- sortie du generateur avalon_pwm_0
	signal entree_cap	: std_logic;   -- entree du module avalon_compas_0

begin

	u0 : mon_sopc
		port map (	boutons_export	=> boutons,
					clk_clk			=> clk,
					compas_in_pwm	=> entree_cap,
					compas_out_1s	=> gpio_1s,
					leds_export		=> leds,
					pwm_export		=> pwm,
					reset_reset_n	=> '1');   -- pas de bouton libre : reset inactif

	-- SW0 = 1 : la PWM du FPGA remplace la boussole (test sans boussole)
	entree_cap <= pwm when sw0 = '1' else compas_pwm;

	gpio_pwm <= pwm;

end arch_sopc_be;
