-- Vhdl Test Bench for design : avalon_pwm
-- Simulation tool : ModelSim-Altera (VHDL)
-- Le testbench joue le role du processeur Nios II : il ecrit et relit les
-- registres par le bus Avalon (chipselect, write_n, address, writedata).
-- Une ecriture dure un cycle : les signaux sont poses entre deux fronts et
-- le composant les prend au front montant suivant.
-- Valeurs reduites pour la simulation : freq = 9 -> periode de 10 cycles = 200 ns
-- (sur la carte : freq = 1023 -> 1024 cycles = 20,48 us).
-- run 2200 ns

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_avalon_pwm IS
END TB_avalon_pwm;

ARCHITECTURE avalon_pwm_arch OF TB_avalon_pwm IS
		-- Constante pour la période d'horloge
					constant clk_period : time := 20 ns;
		-- signals
					SIGNAL clk        : STD_LOGIC;
					SIGNAL reset_n    : STD_LOGIC;
					SIGNAL chipselect : STD_LOGIC;
					SIGNAL write_n    : STD_LOGIC;
					SIGNAL address    : STD_LOGIC_VECTOR(1 downto 0);
					SIGNAL writedata  : STD_LOGIC_VECTOR(31 downto 0);
					SIGNAL readdata   : STD_LOGIC_VECTOR(31 downto 0);
					SIGNAL out_pwm    : STD_LOGIC;

COMPONENT avalon_pwm
	PORT (
				clk, chipselect, write_n, reset_n : IN  STD_LOGIC;
				writedata : IN  STD_LOGIC_VECTOR(31 downto 0);
				readdata  : OUT STD_LOGIC_VECTOR(31 downto 0);
				address   : IN  STD_LOGIC_VECTOR(1 downto 0);
				out_pwm   : OUT STD_LOGIC
	);
END COMPONENT;

BEGIN
i1 : avalon_pwm
PORT MAP (
clk        => clk,
chipselect => chipselect,
write_n    => write_n,
reset_n    => reset_n,
writedata  => writedata,
readdata   => readdata,
address    => address,
out_pwm    => out_pwm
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
		reset_n <= '0';             -- reset au démarrage : registres à 0
		wait for 2*clk_period;      -- 40 ns
		reset_n <= '1';
		wait;
end process;

-- Accès du processeur sur le bus Avalon
bus_process : process
begin
		-- bus au repos
		chipselect <= '0'; write_n <= '1'; address <= "00"; writedata <= X"00000000";
		wait for 2*clk_period;      -- 40 ns

		-- 1) *freq = 9 : période de 10 cycles (200 ns)
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000009";
		wait for clk_period;        -- 60 ns
		-- 2) *duty = 5 : '1' pendant 5 cycles (100 ns), soit 50 %
		address <= "01"; writedata <= X"00000005";
		wait for clk_period;        -- 80 ns
		-- 3) *control = 3 : marche (bit 0) et comptage (bit 1)
		address <= "10"; writedata <= X"00000003";
		wait for clk_period;        -- 100 ns
		chipselect <= '0'; write_n <= '1'; writedata <= X"00000000";
		wait for 30*clk_period;     -- 700 ns

		-- 4) relecture des 3 registres (readdata = 9, puis 5, puis 3)
		chipselect <= '1'; address <= "00";
		wait for 2*clk_period;      -- 740 ns
		address <= "01";
		wait for 2*clk_period;      -- 780 ns
		address <= "10";
		wait for 2*clk_period;      -- 820 ns
		chipselect <= '0'; address <= "00";
		wait for 4*clk_period;      -- 900 ns

		-- 5) *duty = 7 : '1' pendant 7 cycles (140 ns), soit 70 %
		chipselect <= '1'; write_n <= '0'; address <= "01"; writedata <= X"00000007";
		wait for clk_period;        -- 920 ns
		chipselect <= '0'; write_n <= '1'; address <= "00"; writedata <= X"00000000";
		wait for 29*clk_period;     -- 1500 ns

		-- 6) *control = 1 : pause, le compteur est figé, la sortie ne change plus
		chipselect <= '1'; write_n <= '0'; address <= "10"; writedata <= X"00000001";
		wait for clk_period;        -- 1520 ns
		chipselect <= '0'; write_n <= '1'; address <= "00"; writedata <= X"00000000";
		wait for 9*clk_period;      -- 1700 ns

		-- 7) *control = 3 : reprise du comptage
		chipselect <= '1'; write_n <= '0'; address <= "10"; writedata <= X"00000003";
		wait for clk_period;        -- 1720 ns
		chipselect <= '0'; write_n <= '1'; address <= "00"; writedata <= X"00000000";
		wait for 14*clk_period;     -- 2000 ns

		-- 8) *control = 0 : arrêt, sortie à '0' et compteur à 0
		chipselect <= '1'; write_n <= '0'; address <= "10"; writedata <= X"00000000";
		wait for clk_period;        -- 2020 ns
		chipselect <= '0'; write_n <= '1'; address <= "00"; writedata <= X"00000000";
		wait;
end process;

END avalon_pwm_arch;
