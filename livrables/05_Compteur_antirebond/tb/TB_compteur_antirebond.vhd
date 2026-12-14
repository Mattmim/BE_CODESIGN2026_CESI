-- Vhdl Test Bench for design : compteur_antirebond
-- Simulation tool : ModelSim-Altera (VHDL)
-- Le timer est reduit a duree = 5 : un appui doit durer au moins 5 x 20 ns = 100 ns
-- (au lieu de 20 ms sur la carte). go est actif bas, comme le bouton KEY1.

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_compteur_antirebond IS
END TB_compteur_antirebond;

ARCHITECTURE compteur_antirebond_arch OF TB_compteur_antirebond IS
		-- Constante pour la période d'horloge
					constant clk_period : time := 20 ns;
		-- signals
					SIGNAL clk  : STD_LOGIC;
					SIGNAL rst  : STD_LOGIC;
					SIGNAL go   : STD_LOGIC;
					SIGNAL dout : STD_LOGIC_VECTOR(3 downto 0);

COMPONENT compteur_antirebond
	GENERIC ( duree : natural := 1000000 );
	PORT (
				clk  : IN  STD_LOGIC;
				rst  : IN  STD_LOGIC;
				go   : IN  STD_LOGIC;
				dout : OUT STD_LOGIC_VECTOR(3 downto 0)
	);
END COMPONENT;

BEGIN
i1 : compteur_antirebond
GENERIC MAP ( duree => 5 )
PORT MAP (
clk  => clk,
rst  => rst,
go   => go,
dout => dout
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

-- Reset (actif à '0', comme KEY0)
rst_process : process
begin
		rst <= '0';                 -- reset au démarrage
		wait for 2*clk_period;      -- 40 ns
		rst <= '1';
		wait for 118*clk_period;    -- 2400 ns
		rst <= '0';                 -- reset en fin de test : dout revient à 0
		wait for 2*clk_period;      -- 2440 ns
		rst <= '1';
		wait;
end process;

-- Bouton go (actif à '0' : '0' = appuyé)
go_process : process
begin
		go <= '1';                  -- bouton relâché
		wait for 5*clk_period;      -- 100 ns
		-- 1) rebonds : appuis trop courts (< 100 ns) -> aucun comptage
		go <= '0'; wait for 2*clk_period;   -- 100 -> 140 ns
		go <= '1'; wait for 1*clk_period;   -- 140 -> 160 ns
		go <= '0'; wait for 3*clk_period;   -- 160 -> 220 ns
		go <= '1'; wait for 1*clk_period;   -- 220 -> 240 ns
		go <= '0'; wait for 1*clk_period;   -- 240 -> 260 ns
		go <= '1'; wait for 2*clk_period;   -- 300 ns
		-- 2) appui long (300 ns) -> dout = 1
		go <= '0'; wait for 15*clk_period;  -- 300 -> 600 ns
		-- rebond au relâchement -> aucun comptage
		go <= '1'; wait for 1*clk_period;   -- 600 -> 620 ns
		go <= '0'; wait for 1*clk_period;   -- 620 -> 640 ns
		go <= '1'; wait for 8*clk_period;   -- 800 ns
		-- 3) appui maintenu très longtemps (600 ns) -> une seule incrémentation : dout = 2
		go <= '0'; wait for 30*clk_period;  -- 800 -> 1400 ns
		go <= '1'; wait for 5*clk_period;   -- 1500 ns
		-- 4) appuis valides successifs (200 ns chacun) -> dout = 3, 4 puis 5
		go <= '0'; wait for 10*clk_period;  -- 1500 -> 1700 ns : dout = 3
		go <= '1'; wait for 5*clk_period;   -- 1800 ns
		go <= '0'; wait for 10*clk_period;  -- 1800 -> 2000 ns : dout = 4
		go <= '1'; wait for 5*clk_period;   -- 2100 ns
		go <= '0'; wait for 10*clk_period;  -- 2100 -> 2300 ns : dout = 5
		go <= '1';                  -- 5) reset à 2400 ns : dout = 0
		wait;
end process;

END compteur_antirebond_arch;
