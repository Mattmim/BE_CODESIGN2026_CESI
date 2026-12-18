-- BE : composant avalon_anemometre (vitesse du vent, esclave du bus Avalon)
--   Meme structure que avalon_compas :
--   1) interface avec le bus Avalon : ports clk, reset_n, address,
--      chipselect, write_n, writedata, readdata (noms reconnus par
--      Platform Designer) ;
--   2) registres :
--        address "00" (octet +0) : config (R/W) b2 = start_stop, b1 = continu, b0 = raz_n
--        address "01" (octet +4) : code   (R)   b9 = data_valid, b7..b0 = data_anemometre
--                                                (b8 = 0, comme dans le cahier des charges)
--      Le cahier des charges indique code en R/W, mais son contenu vient
--      de l'anemometre : une ecriture a l'adresse 1 est sans effet ;
--   3) partie fonctionnelle : le module gestion_anemometre, dont les entrees
--      raz_n, continu et start_stop viennent du registre config.
--   Au reset du systeme (reset_n = 0), config = 0 : raz_n = 0, le module est
--   a l'arret tant que le programme n'a pas ecrit b0 = 1.
--   Signal vers l'exterieur (conduit) : in_freq_anemometre (signal de l'anemometre).
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1 + Platform Designer
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity avalon_anemometre is
	generic (	N_1S	: natural := 50000000);             -- cycles de 20 ns pour 1 s
	port (	clk, chipselect, write_n, reset_n	: in  std_logic;
			writedata			: in  std_logic_vector(31 downto 0);
			readdata			: out std_logic_vector(31 downto 0);
			address				: in  std_logic_vector(1 downto 0);
			in_freq_anemometre	: in  std_logic);              -- signal de l'anemometre (0 a 250 Hz)
end avalon_anemometre;

architecture arch_avalon_anemometre of avalon_anemometre is

	component gestion_anemometre is
		generic (	N_1S	: natural := 50000000);
		port (	clk_50M				: in  std_logic;
				raz_n				: in  std_logic;
				in_freq_anemometre	: in  std_logic;
				continu				: in  std_logic;
				start_stop			: in  std_logic;
				data_valid			: out std_logic;
				data_anemometre		: out std_logic_vector(7 downto 0));
	end component;

	signal config			: std_logic_vector(2 downto 0);    -- b2 start_stop, b1 continu, b0 raz_n
	signal data_valid		: std_logic;
	signal data_anemometre	: std_logic_vector(7 downto 0);

begin

	------------------------------------------------------------------
	-- partie fonctionnelle
	------------------------------------------------------------------
	u_anemometre : gestion_anemometre
		generic map (	N_1S	=> N_1S)
		port map (	clk_50M				=> clk,
					raz_n				=> config(0),
					in_freq_anemometre	=> in_freq_anemometre,
					continu				=> config(1),
					start_stop			=> config(2),
					data_valid			=> data_valid,
					data_anemometre		=> data_anemometre);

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
				-- address "01" (code) : lecture seule, ecriture ignoree
			end if;
		end if;
	end process process_write;

	------------------------------------------------------------------
	-- interface Avalon : lecture des registres (combinatoire)
	------------------------------------------------------------------
	process_read : process (address, config, data_valid, data_anemometre)
	begin
		case address is
			when "00"   => readdata <= X"0000000" & '0' & config;                             -- 28 + 1 + 3 bits
			when "01"   => readdata <= X"00000" & "00" & data_valid & '0' & data_anemometre;  -- 20 + 2 + 1 + 1 + 8 bits
			when others => readdata <= (others => '0');
		end case;
	end process process_read;

end arch_avalon_anemometre;
