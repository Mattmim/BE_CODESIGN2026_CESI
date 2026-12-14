-- Vhdl Test Bench for design : compteur_0_9_1s
-- Simulation tool : ModelSim-Altera (VHDL)
-- Le diviseur est reduit a max = 5 : q avance toutes les 5 x 20 ns = 100 ns

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_compteur_0_9_1s IS
END TB_compteur_0_9_1s;

ARCHITECTURE compteur_0_9_1s_arch OF TB_compteur_0_9_1s IS
		-- Constante pour la période d'horloge
					constant clk_period : time := 20 ns;
		-- signals
					SIGNAL clk : STD_LOGIC;
					SIGNAL rst : STD_LOGIC;
					SIGNAL q   : STD_LOGIC_VECTOR(3 downto 0);

COMPONENT compteur_0_9_1s
	GENERIC ( max : natural := 50000000 );
	PORT (
				clk : IN STD_LOGIC;
				rst : IN STD_LOGIC;
				q   : OUT STD_LOGIC_VECTOR(3 downto 0)
	);
END COMPONENT;

BEGIN
i1 : compteur_0_9_1s
GENERIC MAP ( max => 5 )
PORT MAP (
clk => clk,
rst => rst,
q   => q
);

-- Génération de l'horloge
clk_process : process
begin
	while true loop
		clk <= '0';
		wait for clk_period/2;
		clk <= '1';
		wait for clk_period/2;
	end loop;
end process;

-- Stimulus
rst_process : process
begin
		rst <= '0';                 -- reset au démarrage
		wait for 2*clk_period;
		rst <= '1';                 -- comptage 0..9 puis retour à 0
		wait for 62*clk_period;
		rst <= '0';                 -- reset en cours de comptage
		wait for 3*clk_period;
		rst <= '1';                 -- reprise du comptage
		wait;
end process;

END compteur_0_9_1s_arch;
