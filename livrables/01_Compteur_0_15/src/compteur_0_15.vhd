-- Exercice 1 : compteur synchrone de 0 a 15
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity compteur_0_15 is
	port (	clk	: in  std_logic;                      -- horloge 50 MHz
			rst	: in  std_logic;                      -- reset asynchrone actif bas (KEY0)
			q	: out std_logic_vector(3 downto 0));  -- valeur du compteur
end compteur_0_15;

architecture arch_compteur_0_15 of compteur_0_15 is
	signal cpt : unsigned(3 downto 0);
begin

	process(clk, rst)
	begin
		if rst = '0' then
			cpt <= (others => '0');
		elsif rising_edge(clk) then
			if cpt = 15 then
				cpt <= (others => '0');      -- retour a 0 apres 15
			else
				cpt <= cpt + 1;
			end if;
		end if;
	end process;

	q <= std_logic_vector(cpt);

end arch_compteur_0_15;
