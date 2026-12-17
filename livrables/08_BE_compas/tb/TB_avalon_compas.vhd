-- Vhdl Test Bench for design : avalon_compas
-- Simulation tool : ModelSim-Altera (VHDL)
-- Le testbench joue le role du Nios II : il ecrit le registre config et
-- relit le registre compas par le bus Avalon.
-- Durees reduites (meme echelle que TB_gestion_compas) :
--   N_100US = 10 : 1 degre = 200 ns ; N_1S = 25000 : 1 "seconde" = 500 us.
-- Lecture du registre compas : readdata = data_valid (bit 9) & data_compas (bits 8..0)
--   cap 123 valide -> 0x27B ; cap 200 valide -> 0x2C8 ; cap 200 non valide -> 0x0C8
-- Signaux internes utiles : i1/u_compas/etat, i1/config
-- run 1400 us

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY TB_avalon_compas IS
END TB_avalon_compas;

ARCHITECTURE avalon_compas_arch OF TB_avalon_compas IS
		-- Constantes
					constant clk_period : time := 20 ns;
					constant pas        : time := 10 * clk_period;   -- 1 degre = 200 ns en simulation
		-- signals
					SIGNAL clk           : STD_LOGIC;
					SIGNAL reset_n       : STD_LOGIC;
					SIGNAL chipselect    : STD_LOGIC;
					SIGNAL write_n       : STD_LOGIC;
					SIGNAL address       : STD_LOGIC_VECTOR(1 downto 0);
					SIGNAL writedata     : STD_LOGIC_VECTOR(31 downto 0);
					SIGNAL readdata      : STD_LOGIC_VECTOR(31 downto 0);
					SIGNAL in_pwm_compas : STD_LOGIC;
					SIGNAL out_1s        : STD_LOGIC;
					SIGNAL cap_boussole  : integer range 0 to 359;   -- cap simule de la boussole

COMPONENT avalon_compas
	GENERIC ( N_100US : natural := 5000;
	          N_1S    : natural := 50000000 );
	PORT (
				clk, chipselect, write_n, reset_n : IN  STD_LOGIC;
				writedata     : IN  STD_LOGIC_VECTOR(31 downto 0);
				readdata      : OUT STD_LOGIC_VECTOR(31 downto 0);
				address       : IN  STD_LOGIC_VECTOR(1 downto 0);
				in_pwm_compas : IN  STD_LOGIC;
				out_1s        : OUT STD_LOGIC
	);
END COMPONENT;

BEGIN
i1 : avalon_compas
GENERIC MAP ( N_100US => 10, N_1S => 25000 )
PORT MAP (
clk           => clk,
chipselect    => chipselect,
write_n       => write_n,
reset_n       => reset_n,
writedata     => writedata,
readdata      => readdata,
address       => address,
in_pwm_compas => in_pwm_compas,
out_1s        => out_1s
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

-- Accès du processeur sur le bus Avalon
bus_process : process
begin
		-- bus au repos, boussole à 123 degrés
		chipselect <= '0'; write_n <= '1'; address <= "00"; writedata <= X"00000000";
		cap_boussole <= 123;
		wait for 3*clk_period;      -- 60 ns

		-- 1) config = 3 : raz_n = 1, mode continu (mesure après le top de 500 us)
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000003";
		wait for clk_period;        -- 80 ns
		chipselect <= '0'; write_n <= '1'; writedata <= X"00000000";
		wait for 700 us - 80 ns;    -- 700 us

		-- 2) lecture de compas (attendu 0x27B : valid = 1, cap = 123), puis de config (3)
		chipselect <= '1'; address <= "01";
		wait for 2*clk_period;
		address <= "00";
		wait for 2*clk_period;
		chipselect <= '0';
		wait for 100 us - 80 ns;    -- 800 us

		-- 3) config = 1 : mode monocoup ; la boussole passe à 200 degrés
		cap_boussole <= 200;
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000001";
		wait for clk_period;
		chipselect <= '0'; write_n <= '1'; writedata <= X"00000000";
		wait for 50 us - 20 ns;     -- 850 us

		-- 4) config = 5 : start_stop = 1, une mesure
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000005";
		wait for clk_period;
		chipselect <= '0'; write_n <= '1'; writedata <= X"00000000";
		wait for 250 us - 20 ns;    -- 1100 us

		-- 5) lecture de compas (attendu 0x2C8 : valid = 1, cap = 200)
		chipselect <= '1'; address <= "01";
		wait for 2*clk_period;
		chipselect <= '0'; address <= "00";
		wait for 50 us - 40 ns;     -- 1150 us

		-- 6) config = 1 : start_stop = 0, data_valid revient à 0
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000001";
		wait for clk_period;
		chipselect <= '0'; write_n <= '1'; writedata <= X"00000000";
		wait for 50 us - 20 ns;     -- 1200 us

		-- 7) écriture à l'adresse 1 (sans effet), puis lecture (attendu 0x0C8)
		chipselect <= '1'; write_n <= '0'; address <= "01"; writedata <= X"000003FF";
		wait for clk_period;
		write_n <= '1'; writedata <= X"00000000";
		wait for 2*clk_period;
		chipselect <= '0'; address <= "00";
		wait for 100 us - 60 ns;    -- 1300 us

		-- 8) config = 0 : raz_n = 0, le module est remis à zéro (compas relu à 0)
		chipselect <= '1'; write_n <= '0'; address <= "00"; writedata <= X"00000000";
		wait for clk_period;
		chipselect <= '0'; write_n <= '1';
		wait for 50 us - 20 ns;     -- 1350 us
		chipselect <= '1'; address <= "01";
		wait for 2*clk_period;
		chipselect <= '0'; address <= "00";
		wait;
end process;

END avalon_compas_arch;
