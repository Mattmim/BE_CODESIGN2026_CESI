-- Vhdl Test Bench for design : avalon_anemometre
-- Simulation tool : ModelSim-Altera (VHDL)
-- Le testbench joue le role du Nios II : il ecrit le registre config et
-- relit le registre code par le bus Avalon.
-- Duree reduite (meme echelle que TB_gestion_anemometre) :
--   N_1S = 25000 : 1 "seconde" = 500 us ; f "Hz" -> periode 500 us / f.
-- Lecture du registre code : readdata = data_valid (bit 9) & '0' (bit 8) & data_anemometre (bits 7..0)
--   100 Hz valide -> 0x264 ; 200 Hz valide -> 0x2C8 ; 200 Hz non valide -> 0x0C8
-- Signaux internes utiles : i1/u_anemometre/etat, i1/config
-- run 1700 us

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_avalon_anemometre IS
END TB_avalon_anemometre;

ARCHITECTURE avalon_anemometre_arch OF TB_avalon_anemometre IS
		-- Constantes
					constant clk_period : time := 20 ns;
					constant seconde    : time := 25000 * clk_period;   -- 1 s = 500 us en simulation
		-- signals
					SIGNAL clk                : STD_LOGIC;
					SIGNAL reset_n            : STD_LOGIC;
					SIGNAL chipselect         : STD_LOGIC;
					SIGNAL write_n            : STD_LOGIC;
					SIGNAL address            : STD_LOGIC_VECTOR(1 downto 0);
					SIGNAL writedata          : STD_LOGIC_VECTOR(31 downto 0);
					SIGNAL readdata           : STD_LOGIC_VECTOR(31 downto 0);
					SIGNAL in_freq_anemometre : STD_LOGIC;
					SIGNAL freq_vent          : integer range 0 to 1000;   -- frequence simulee (Hz)

COMPONENT avalon_anemometre
	GENERIC ( N_1S : natural := 50000000 );
	PORT (
				clk, chipselect, write_n, reset_n : IN  STD_LOGIC;
				writedata          : IN  STD_LOGIC_VECTOR(31 downto 0);
				readdata           : OUT STD_LOGIC_VECTOR(31 downto 0);
				address            : IN  STD_LOGIC_VECTOR(1 downto 0);
				in_freq_anemometre : IN  STD_LOGIC
	);
END COMPONENT;

BEGIN
i1 : avalon_anemometre
GENERIC MAP ( N_1S => 25000 )
PORT MAP (
clk                => clk,
chipselect         => chipselect,
write_n            => write_n,
reset_n            => reset_n,
writedata          => writedata,
readdata           => readdata,
address            => address,
in_freq_anemometre => in_freq_anemometre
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

-- Reset du système (actif à '0') : registre config à 0
rst_process : process
begin
		reset_n <= '0';
		wait for 2*clk_period;      -- 40 ns
		reset_n <= '1';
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

-- Accès du processeur sur le bus Avalon
bus_process : process
begin
		-- bus au repos, anémomètre à 100 Hz
		chipselect <= '0'; write_n <= '1'; address <= "00"; writedata <= X"00000000";
		freq_vent <= 100;
		wait for 3*clk_period;      -- 60 ns

		-- 1) config = 3 : raz_n = 1, mode continu (1re mesure à 500 us)
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000003";
		wait for clk_period;        -- 80 ns
		chipselect <= '0'; write_n <= '1'; writedata <= X"00000000";
		wait for 700 us - 80 ns;    -- 700 us

		-- 2) lecture de code (attendu 0x264 : valid = 1, 100 Hz), puis de config (3)
		chipselect <= '1'; address <= "01";
		wait for 2*clk_period;
		address <= "00";
		wait for 2*clk_period;
		chipselect <= '0';
		wait for 100 us - 80 ns;    -- 800 us

		-- 3) config = 1 : mode monocoup (la porte en cours est abandonnée) ; le vent passe à 200 Hz
		freq_vent <= 200;
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000001";
		wait for clk_period;
		chipselect <= '0'; write_n <= '1'; writedata <= X"00000000";
		wait for 50 us - 20 ns;     -- 850 us

		-- 4) config = 5 : start_stop = 1, une mesure (porte de 850 à 1350 us)
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000005";
		wait for clk_period;
		chipselect <= '0'; write_n <= '1'; writedata <= X"00000000";
		wait for 550 us - 20 ns;    -- 1400 us

		-- 5) lecture de code (attendu 0x2C8 : valid = 1, 200 Hz)
		chipselect <= '1'; address <= "01";
		wait for 2*clk_period;
		chipselect <= '0'; address <= "00";
		wait for 50 us - 40 ns;     -- 1450 us

		-- 6) config = 1 : start_stop = 0, data_valid revient à 0
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000001";
		wait for clk_period;
		chipselect <= '0'; write_n <= '1'; writedata <= X"00000000";
		wait for 50 us - 20 ns;     -- 1500 us

		-- 7) écriture à l'adresse 1 (sans effet), puis lecture (attendu 0x0C8)
		chipselect <= '1'; write_n <= '0'; address <= "01"; writedata <= X"000003FF";
		wait for clk_period;
		write_n <= '1'; writedata <= X"00000000";
		wait for 2*clk_period;
		chipselect <= '0'; address <= "00";
		wait for 100 us - 60 ns;    -- 1600 us

		-- 8) config = 0 : raz_n = 0, le module est remis à zéro (code relu à 0)
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000000";
		wait for clk_period;
		chipselect <= '0'; write_n <= '1';
		wait for 50 us - 20 ns;     -- 1650 us
		chipselect <= '1'; address <= "01";
		wait for 2*clk_period;
		chipselect <= '0'; address <= "00";
		wait;
end process;

END avalon_anemometre_arch;
