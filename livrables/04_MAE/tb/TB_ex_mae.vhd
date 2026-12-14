-- Vhdl Test Bench for design : ex_mae
-- Simulation tool : ModelSim-Altera (VHDL)

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_ex_mae IS
END TB_ex_mae;

ARCHITECTURE ex_mae_arch OF TB_ex_mae IS
		-- Constante pour la période d'horloge
					constant clk_period : time := 20 ns;
		-- signals
					SIGNAL clk  : STD_LOGIC;
					SIGNAL rst  : STD_LOGIC;
					SIGNAL in1  : STD_LOGIC;
					SIGNAL in2  : STD_LOGIC;
					SIGNAL out1 : STD_LOGIC;
					SIGNAL etat : INTEGER RANGE 1 TO 2;

COMPONENT ex_mae
	PORT (
				clk  : IN  STD_LOGIC;
				rst  : IN  STD_LOGIC;
				in1  : IN  STD_LOGIC;
				in2  : IN  STD_LOGIC;
				out1 : OUT STD_LOGIC;
				etat : OUT INTEGER RANGE 1 TO 2
	);
END COMPONENT;

BEGIN
i1 : ex_mae
PORT MAP (
clk  => clk,
rst  => rst,
in1  => in1,
in2  => in2,
out1 => out1,
etat => etat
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

-- Reset (actif à '1')
rst_process : process
begin
		rst <= '1';                 -- reset au démarrage : etat1
		wait for 2*clk_period;      -- 40 ns
		rst <= '0';
		wait for 23*clk_period;     -- 500 ns
		rst <= '1';                 -- reset alors que la MAE est en etat2
		wait for 2*clk_period;      -- 540 ns
		rst <= '0';
		wait;
end process;

-- Entrées in1 et in2 (modifiées sur les fronts descendants de clk)
stim_process : process
begin
		in1 <= '0';
		in2 <= '0';
		wait for 5*clk_period;      -- 100 ns
		in1 <= '1';                 -- etat1 -> etat2 au front de 110 ns
		wait for 2*clk_period;      -- 140 ns
		in1 <= '0';                 -- la MAE reste en etat2 (memorisation)
		wait for 3*clk_period;      -- 200 ns
		in2 <= '1';                 -- etat2 -> etat1 au front de 210 ns
		wait for 2*clk_period;      -- 240 ns
		in2 <= '0';
		wait for 3*clk_period;      -- 300 ns
		in2 <= '1';                 -- in2 en etat1 : aucun effet
		wait for 2*clk_period;      -- 340 ns
		in2 <= '0';
		wait for 3*clk_period;      -- 400 ns
		in1 <= '1';                 -- etat1 -> etat2 au front de 410 ns
		wait for 2*clk_period;      -- 440 ns
		in1 <= '0';                 -- etat2 conserve jusqu'au reset de 500 ns
		wait for 8*clk_period;      -- 600 ns
		in1 <= '1';                 -- in1 et in2 a '1' ensemble :
		in2 <= '1';                 -- la MAE change d'etat a chaque front
		wait for 3*clk_period;      -- 660 ns
		in1 <= '0';
		in2 <= '0';
		wait;
end process;

END ex_mae_arch;
