-- Partie 3.2 : composant avalon_pwm (generateur PWM esclave du bus Avalon)
--   Trois parties, comme sur le synoptique du sujet :
--   1) interface avec le bus Avalon : les noms des ports (clk, reset_n,
--      address, chipselect, write_n, writedata, readdata) sont reconnus par
--      Platform Designer, qui les range seul dans les bonnes interfaces ;
--   2) registres ecrits et relus par le processeur :
--        address "00" (octet +0) : freq    modulo du compteur (periode = freq + 1 cycles)
--        address "01" (octet +4) : duty    duree a '1' en cycles (rapport = duty / (freq + 1))
--        address "10" (octet +8) : control bit 0 = marche (0 : compteur a 0, sortie a '0')
--                                          bit 1 = comptage (0 : compteur fige)
--   3) partie fonctionnelle : compteur + 2 comparateurs, comme pwm.vhd.
--   L'adresse est en mots de 32 bits : le processeur voit les registres a
--   AVALON_PWM_0_BASE + 0, + 4 et + 8.
--
-- Code du sujet, avec deux corrections (voir README.md, tableau des corrections) :
--   - mode "in" ecrit pour le port address (c'est le mode par defaut, mais
--     le sujet l'a oublie : on l'ecrit pour la lisibilite) ;
--   - dans divide et compare, le sujet utilisait control(0) comme reset
--     asynchrone sans le mettre dans la liste de sensibilite (Quartus :
--     warning 10492, et ModelSim ne reagit qu'au front d'horloge suivant).
--     Ici reset_n est le reset asynchrone et control(0) agit au front
--     d'horloge (synchrone) : meme fonctionnement, a un cycle (20 ns) pres.
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1 + Platform Designer
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_unsigned.all;   -- "+" et ">=" sur des std_logic_vector (non signes)
use IEEE.std_logic_arith.all;

entity avalon_pwm is
	port (	clk, chipselect, write_n, reset_n	: in  std_logic;
			writedata	: in  std_logic_vector(31 downto 0);
			readdata	: out std_logic_vector(31 downto 0);
			address		: in  std_logic_vector(1 downto 0);
			out_pwm		: out std_logic);
end entity;

architecture arch_avalon_pwm of avalon_pwm is

	signal freq		: std_logic_vector(31 downto 0);
	signal duty		: std_logic_vector(31 downto 0);
	signal counter	: std_logic_vector(31 downto 0);
	signal control	: std_logic_vector(1 downto 0);
	signal pwm_on	: std_logic;

begin

	------------------------------------------------------------------
	-- partie fonctionnelle
	------------------------------------------------------------------

	-- compteur de 0 a freq ; remis a 0 si control(0) = '0', fige si control(1) = '0'
	divide : process (clk, reset_n)
	begin
		if reset_n = '0' then
			counter <= (others => '0');
		elsif clk'event and clk = '1' then
			if control(0) = '0' then
				counter <= (others => '0');
			elsif control(1) = '1' then
				if counter >= freq then
					counter <= (others => '0');
				else
					counter <= counter + 1;
				end if;
			end if;
		end if;
	end process divide;

	-- comparaison avec duty : '1' en debut de periode, '0' des que counter >= duty
	compare : process (clk, reset_n)
	begin
		if reset_n = '0' then
			pwm_on <= '0';
		elsif clk'event and clk = '1' then
			if control(0) = '0' then
				pwm_on <= '0';
			elsif counter >= duty then
				pwm_on <= '0';
			elsif counter = 0 then
				pwm_on <= '1';
			end if;
		end if;
	end process compare;

	out_pwm <= pwm_on and control(0);   -- sortie a '0' a l'arret

	------------------------------------------------------------------
	-- interface Avalon : ecriture des registres
	------------------------------------------------------------------
	process_write : process (clk, reset_n)
	begin
		if reset_n = '0' then
			freq    <= (others => '0');
			duty    <= (others => '0');
			control <= (others => '0');
		elsif clk'event and clk = '1' then
			if chipselect = '1' and write_n = '0' then
				if address = "00" then
					freq <= writedata;
				end if;
				if address = "01" then
					duty <= writedata;
				end if;
				if address = "10" then
					control <= writedata(1 downto 0);
				end if;
			end if;
		end if;
	end process process_write;

	------------------------------------------------------------------
	-- interface Avalon : lecture des registres (combinatoire)
	------------------------------------------------------------------
	process_read : process (address, freq, duty, control)
	begin
		case address is
			when "00"   => readdata <= freq;
			when "01"   => readdata <= duty;
			when "10"   => readdata <= X"0000000" & "00" & control;   -- 28 + 2 + 2 = 32 bits
			when others => readdata <= (others => '0');
		end case;
	end process process_read;

end arch_avalon_pwm;
