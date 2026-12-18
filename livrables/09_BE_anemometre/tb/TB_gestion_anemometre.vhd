-- Vhdl Test Bench for design : gestion_anemometre
-- Simulation tool : ModelSim-Altera (VHDL)
-- Duree reduite pour la simulation :
--   N_1S = 25000 : 1 "seconde" = 25 000 cycles = 500 us (au lieu de 1 s)
-- L'anemometre est simule avec la meme echelle : un signal carre de
-- freq_vent "Hz" a une periode de 500 us / freq_vent
-- (100 Hz -> 5 us, 250 Hz -> 2 us, 40 Hz -> 12,5 us).
-- data_anemometre doit donc valoir freq_vent apres une porte complete.
-- run 3700 us

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_gestion_anemometre IS
END TB_gestion_anemometre;

ARCHITECTURE gestion_anemometre_arch OF TB_gestion_anemometre IS
		-- Constantes
					constant clk_period : time := 20 ns;
					constant seconde    : time := 25000 * clk_period;   -- 1 s = 500 us en simulation
		-- signals
					SIGNAL clk_50M            : STD_LOGIC;
					SIGNAL raz_n              : STD_LOGIC;
					SIGNAL in_freq_anemometre : STD_LOGIC;
					SIGNAL continu            : STD_LOGIC;
					SIGNAL start_stop         : STD_LOGIC;
					SIGNAL data_valid         : STD_LOGIC;
					SIGNAL data_anemometre    : STD_LOGIC_VECTOR(7 downto 0);
					SIGNAL freq_vent          : integer range 0 to 1000;   -- frequence simulee (Hz)

COMPONENT gestion_anemometre
	GENERIC ( N_1S : natural := 50000000 );
	PORT (
				clk_50M            : IN  STD_LOGIC;
				raz_n              : IN  STD_LOGIC;
				in_freq_anemometre : IN  STD_LOGIC;
				continu            : IN  STD_LOGIC;
				start_stop         : IN  STD_LOGIC;
				data_valid         : OUT STD_LOGIC;
				data_anemometre    : OUT STD_LOGIC_VECTOR(7 downto 0)
	);
END COMPONENT;

BEGIN
i1 : gestion_anemometre
GENERIC MAP ( N_1S => 25000 )
PORT MAP (
clk_50M            => clk_50M,
raz_n              => raz_n,
in_freq_anemometre => in_freq_anemometre,
continu            => continu,
start_stop         => start_stop,
data_valid         => data_valid,
data_anemometre    => data_anemometre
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

-- Anémomètre simulé : signal carré de freq_vent "Hz" (0 : signal à '0')
anemometre_process : process
	variable demi_periode : time;
begin
		in_freq_anemometre <= '0';
		wait for 3 us;
		while true loop
			if freq_vent = 0 then
				in_freq_anemometre <= '0';
				wait for 1 us;
			else
				demi_periode := seconde / (2 * freq_vent);   -- fixee pour toute la periode
				in_freq_anemometre <= '1';
				wait for demi_periode;
				in_freq_anemometre <= '0';
				wait for demi_periode;
			end if;
		end loop;
end process;

-- Scénario : fréquence de l'anémomètre, mode et start_stop
scenario_process : process
begin
		-- 1) mode continu, 100 Hz : une mesure par "seconde" (500 us)
		continu <= '1'; start_stop <= '0'; freq_vent <= 100;
		wait for 700 us;
		-- 2) le vent forcit : 250 Hz (la porte en cours mélange 100 et 250 Hz)
		freq_vent <= 250;
		wait for 850 us;            -- 1550 us
		-- 3) mode monocoup, 40 Hz : la porte en cours est abandonnée
		continu <= '0'; freq_vent <= 40;
		wait for 50 us;             -- 1600 us
		start_stop <= '1';          -- une mesure : 40 à 2100 us
		wait for 600 us;            -- 2200 us
		start_stop <= '0';          -- data_valid revient à 0
		-- 4) 500 Hz (hors plage) ; start_stop à 1 puis à 0 avant la fin : abandon
		wait for 50 us;             -- 2250 us
		freq_vent <= 500;
		wait for 50 us;             -- 2300 us
		start_stop <= '1';
		wait for 200 us;            -- 2500 us
		start_stop <= '0';          -- abandon : pas de nouvelle mesure
		wait for 50 us;             -- 2550 us
		start_stop <= '1';          -- nouvelle mesure : saturée à 255 à 3050 us
		wait for 550 us;            -- 3100 us
		start_stop <= '0';          -- data_valid revient à 0
		-- 5) plus de vent (0 Hz), puis retour en mode continu : 0 à 3650 us
		freq_vent <= 0;
		wait for 50 us;             -- 3150 us
		continu <= '1';
		wait;
end process;

END gestion_anemometre_arch;
