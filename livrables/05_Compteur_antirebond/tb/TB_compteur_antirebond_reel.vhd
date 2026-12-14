-- Vhdl Test Bench for design : compteur_antirebond (temps reel)
-- Simulation tool : ModelSim-Altera (VHDL)
-- Le timer garde sa valeur reelle : duree = 1 000 000 cycles = 20 ms.
-- Trois cas seulement : appui court (rebond), appui long, reset.
-- go est actif bas, comme le bouton KEY1.

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_compteur_antirebond_reel IS
END TB_compteur_antirebond_reel;

ARCHITECTURE compteur_antirebond_reel_arch OF TB_compteur_antirebond_reel IS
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
-- pas de GENERIC MAP : duree garde sa valeur reelle (1 000 000 = 20 ms)
i1 : compteur_antirebond
PORT MAP (
clk  => clk,
rst  => rst,
go   => go,
dout => dout
);

-- Génération de l'horloge 50 MHz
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
		wait for 50 ms - 2*clk_period;   -- 50 ms
		rst <= '0';                 -- 3) reset : dout revient à 0
		wait for 1 ms;              -- 51 ms
		rst <= '1';
		wait;
end process;

-- Bouton go (actif à '0' : '0' = appuyé)
go_process : process
begin
		go <= '1';                  -- bouton relâché
		wait for 1 ms;
		-- 1) appui court : 10 ms (< 20 ms) -> considéré comme un rebond, pas de comptage
		go <= '0';
		wait for 10 ms;             -- 1 ms -> 11 ms
		go <= '1';
		wait for 4 ms;              -- 15 ms
		-- 2) appui long : 30 ms (> 20 ms) -> une incrémentation, 20 ms après le début de l'appui
		go <= '0';
		wait for 30 ms;             -- 15 ms -> 45 ms
		go <= '1';
		wait;
end process;

END compteur_antirebond_reel_arch;
