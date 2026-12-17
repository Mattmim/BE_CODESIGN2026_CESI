-- Vhdl Test Bench for design : pwm
-- Simulation tool : ModelSim-Altera (VHDL)
-- Valeurs reduites pour la simulation : freq = 9 -> periode de 10 cycles = 200 ns
-- (sur la carte : freq = 1023 -> 1024 cycles = 20,48 us).
-- run 2800 ns

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_pwm IS
END TB_pwm;

ARCHITECTURE pwm_arch OF TB_pwm IS
		-- Constante pour la période d'horloge
					constant clk_period : time := 20 ns;
		-- signals
					SIGNAL clk     : STD_LOGIC;
					SIGNAL reset_n : STD_LOGIC;
					SIGNAL freq    : STD_LOGIC_VECTOR(31 downto 0);
					SIGNAL duty    : STD_LOGIC_VECTOR(31 downto 0);
					SIGNAL out_pwm : STD_LOGIC;

COMPONENT pwm
	PORT (
				clk, reset_n : IN  STD_LOGIC;
				freq         : IN  STD_LOGIC_VECTOR(31 downto 0);
				duty         : IN  STD_LOGIC_VECTOR(31 downto 0);
				out_pwm      : OUT STD_LOGIC
	);
END COMPONENT;

BEGIN
i1 : pwm
PORT MAP (
clk     => clk,
reset_n => reset_n,
freq    => freq,
duty    => duty,
out_pwm => out_pwm
);

-- Génération de l'horloge (fronts montants à 10, 30, 50... ns)
clk_process : process
begin
	while true loop
		clk <= '0';
		wait for clk_period/2;
		clk <= '1';
		wait for clk_period/2;
	end loop;
end process;

-- Reset (actif à '0')
rst_process : process
begin
		reset_n <= '0';             -- reset au démarrage
		wait for 2*clk_period;      -- 40 ns
		reset_n <= '1';
		wait;
end process;

-- Réglages freq et duty (valeurs entières sur 32 bits)
reglages_process : process
begin
		-- 1) période 10 cycles (200 ns), '1' pendant 3 cycles (60 ns) : 30 %
		freq <= X"00000009";
		duty <= X"00000003";
		wait for 50*clk_period;     -- 1000 ns
		-- 2) '1' pendant 7 cycles (140 ns) : 70 %
		duty <= X"00000007";
		wait for 30*clk_period;     -- 1600 ns
		-- 3) duty = 0 : sortie toujours à '0' (0 %)
		duty <= X"00000000";
		wait for 20*clk_period;     -- 2000 ns
		-- 4) duty > freq : sortie toujours à '1' (100 %)
		duty <= X"0000000C";
		wait for 20*clk_period;     -- 2400 ns
		-- 5) période 5 cycles (100 ns), '1' pendant 2 cycles (40 ns) : 40 %
		freq <= X"00000004";
		duty <= X"00000002";
		wait;
end process;

END pwm_arch;
