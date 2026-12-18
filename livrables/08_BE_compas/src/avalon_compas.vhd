-- BE : composant avalon_compas (acquisition du cap, esclave du bus Avalon)
--   Meme structure que avalon_pwm (partie 3) :
--   1) interface avec le bus Avalon : ports clk, reset_n, address,
--      chipselect, write_n, writedata, readdata (noms reconnus par
--      Platform Designer) ;
--   2) registres :
--        address "00" (octet +0) : config  (R/W) b2 = start_stop, b1 = continu, b0 = raz_n
--        address "01" (octet +4) : compas  (R)   b9 = data_valid, b8..b0 = data_compas
--      Le cahier des charges indique compas en R/W, mais son contenu vient
--      de la boussole : une ecriture a l'adresse 1 est sans effet ;
--   3) partie fonctionnelle : le module gestion_compas, dont les entrees
--      raz_n, continu et start_stop viennent du registre config.
--   Au reset du systeme (reset_n = 0), config = 0 : raz_n = 0, le module est
--   a l'arret tant que le programme n'a pas ecrit b0 = 1.
--   Signaux vers l'exterieur (conduit) : in_pwm_compas (entree PWM de la
--   boussole) et out_1s (top seconde).
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1 + Platform Designer
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity avalon_compas is
	generic (	N_100US	: natural := 5000;              -- cycles de 20 ns pour 100 us (1 degre)
				N_1S	: natural := 50000000);         -- cycles de 20 ns pour 1 s
	port (	clk, chipselect, write_n, reset_n	: in  std_logic;
			writedata		: in  std_logic_vector(31 downto 0);
			readdata		: out std_logic_vector(31 downto 0);
			address			: in  std_logic_vector(1 downto 0);
			in_pwm_compas	: in  std_logic;               -- signal PWM de la boussole
			out_1s			: out std_logic);              -- top seconde
end avalon_compas;

architecture arch_avalon_compas of avalon_compas is

	component gestion_compas is
		generic (	N_100US	: natural := 5000;
					N_1S	: natural := 50000000);
		port (	clk_50M			: in  std_logic;
				raz_n			: in  std_logic;
				in_pwm_compas	: in  std_logic;
				continu			: in  std_logic;
				start_stop		: in  std_logic;
				data_valid		: out std_logic;
				out_1s			: out std_logic;
				data_compas		: out std_logic_vector(8 downto 0));
	end component;

	signal config		: std_logic_vector(2 downto 0);    -- b2 start_stop, b1 continu, b0 raz_n
	signal data_valid	: std_logic;
	signal data_compas	: std_logic_vector(8 downto 0);

begin

	------------------------------------------------------------------
	-- partie fonctionnelle
	------------------------------------------------------------------
	u_compas : gestion_compas
		generic map (	N_100US	=> N_100US,
						N_1S	=> N_1S)
		port map (	clk_50M			=> clk,
					raz_n			=> config(0),
					in_pwm_compas	=> in_pwm_compas,
					continu			=> config(1),
					start_stop		=> config(2),
					data_valid		=> data_valid,
					out_1s			=> out_1s,
					data_compas		=> data_compas);

	------------------------------------------------------------------
	-- interface Avalon : ecriture du registre config
	------------------------------------------------------------------
	process_write : process (clk, reset_n)
	begin
		if reset_n = '0' then
			config <= (others => '0');
		elsif rising_edge(clk) then
			if chipselect = '1' and write_n = '0' then
				if address = "00" then
					config <= writedata(2 downto 0);
				end if;
				-- address "01" (compas) : lecture seule, ecriture ignoree
			end if;
		end if;
	end process process_write;

	------------------------------------------------------------------
	-- interface Avalon : lecture des registres (combinatoire)
	------------------------------------------------------------------
	process_read : process (address, config, data_valid, data_compas)
	begin
		case address is
			when "00"   => readdata <= X"0000000" & '0' & config;                       -- 28 + 1 + 3 bits
			when "01"   => readdata <= X"00000" & "00" & data_valid & data_compas;      -- 20 + 2 + 1 + 9 bits
			when others => readdata <= (others => '0');
		end case;
	end process process_read;

end arch_avalon_compas;
