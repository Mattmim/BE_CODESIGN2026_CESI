-- Vhdl Test Bench for design : gestion_compas
-- Simulation tool : ModelSim-Altera (VHDL)
-- Durees reduites pour la simulation :
--   N_100US = 10 : 1 degre = 10 cycles = 200 ns (au lieu de 100 us)
--   N_1S = 25000 : 1 "seconde" = 25 000 cycles = 500 us (au lieu de 1 s)
-- La boussole est simulee avec la meme echelle : impulsion a '1' pendant
-- (10 + cap) x 200 ns, puis '0' pendant 650 x 200 ns = 130 us (65 ms reels).
-- run 2800 us

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_gestion_compas IS
END TB_gestion_compas;

ARCHITECTURE gestion_compas_arch OF TB_gestion_compas IS
		-- Constantes
					constant clk_period : time := 20 ns;
					constant pas        : time := 10 * clk_period;   -- 1 degre = 200 ns en simulation
		-- signals
					SIGNAL clk_50M       : STD_LOGIC;
					SIGNAL raz_n         : STD_LOGIC;
					SIGNAL in_pwm_compas : STD_LOGIC;
					SIGNAL continu       : STD_LOGIC;
					SIGNAL start_stop    : STD_LOGIC;
					SIGNAL data_valid    : STD_LOGIC;
					SIGNAL out_1s        : STD_LOGIC;
					SIGNAL data_compas   : STD_LOGIC_VECTOR(8 downto 0);
					SIGNAL cap_boussole  : integer range 0 to 359;   -- cap simule de la boussole

COMPONENT gestion_compas
	GENERIC ( N_100US : natural := 5000;
	          N_1S    : natural := 50000000 );
	PORT (
				clk_50M       : IN  STD_LOGIC;
				raz_n         : IN  STD_LOGIC;
				in_pwm_compas : IN  STD_LOGIC;
				continu       : IN  STD_LOGIC;
				start_stop    : IN  STD_LOGIC;
				data_valid    : OUT STD_LOGIC;
				out_1s        : OUT STD_LOGIC;
				data_compas   : OUT STD_LOGIC_VECTOR(8 downto 0)
	);
END COMPONENT;

BEGIN
i1 : gestion_compas
GENERIC MAP ( N_100US => 10, N_1S => 25000 )
PORT MAP (
clk_50M       => clk_50M,
raz_n         => raz_n,
in_pwm_compas => in_pwm_compas,
continu       => continu,
start_stop    => start_stop,
data_valid    => data_valid,
out_1s        => out_1s,
data_compas   => data_compas
);

-- Génération de l'horloge (fronts montants à 10, 30, 50... ns)
clk_process : process
begin
	while true loop
		clk_50M <= '0';
		wait for clk_period/2;
		clk_50M <= '1';
		wait for clk_period/2;
	end loop;
end process;

-- Reset (actif à '0')
rst_process : process
begin
		raz_n <= '0';
		wait for 5*clk_period;      -- 100 ns
		raz_n <= '1';
		wait;
end process;

-- Boussole simulée : impulsion de (10 + cap) pas, puis 650 pas à '0'
boussole_process : process
begin
		in_pwm_compas <= '0';
		wait for 3 us;
		while true loop
			in_pwm_compas <= '1';
			wait for (10 + cap_boussole) * pas;
			in_pwm_compas <= '0';
			wait for 650 * pas;
		end loop;
end process;

-- Scénario : cap de la boussole, mode et start_stop
scenario_process : process
begin
		-- 1) mode continu, cap = 90 : mesure après le top seconde de 500 us
		continu <= '1'; start_stop <= '0'; cap_boussole <= 90;
		wait for 700 us;
		-- 2) cap = 270 : mesure après le top de 1000 us
		cap_boussole <= 270;
		wait for 550 us;            -- 1250 us
		-- 3) mode monocoup, cap = 45 : start_stop à 1 à 1350 us, à 0 à 1650 us
		continu <= '0'; cap_boussole <= 45;
		wait for 100 us;            -- 1350 us
		start_stop <= '1';
		wait for 300 us;            -- 1650 us
		start_stop <= '0';          -- data_valid revient à 0
		-- 4) monocoup, cap = 359 : start_stop à 1 à 1750 us, à 0 à 2050 us
		wait for 50 us;             -- 1700 us
		cap_boussole <= 359;
		wait for 50 us;             -- 1750 us
		start_stop <= '1';
		wait for 300 us;            -- 2050 us
		start_stop <= '0';
		-- 5) retour en mode continu, cap = 0 : mesure après le top de 2500 us
		wait for 50 us;             -- 2100 us
		cap_boussole <= 0;
		continu <= '1';
		wait;
end process;

END gestion_compas_arch;
