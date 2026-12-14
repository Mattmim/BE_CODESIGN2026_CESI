-- Exercice 3 : compteur synchrone de 0 a 9, +1 toutes les secondes
-- Conception synchrone sur une seule horloge (clk 50 MHz) :
--   un diviseur produit une impulsion d'autorisation "en" d'un cycle
--   toutes les "max" periodes d'horloge, et le compteur n'avance que
--   lorsque en = '1'. Aucune horloge derivee n'est creee.
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity compteur_0_9_1s is
	generic (	max	: natural := 50000000);           -- 50 000 000 x 20 ns = 1 s
	port (	clk	: in  std_logic;                      -- horloge 50 MHz
			rst	: in  std_logic;                      -- reset asynchrone actif bas (KEY0)
			q	: out std_logic_vector(3 downto 0));  -- LED3..LED0
end compteur_0_9_1s;

architecture arch_compteur_0_9_1s of compteur_0_9_1s is
	signal cpt_div : integer range 0 to max - 1;      -- compteur du diviseur
	signal en      : std_logic;                       -- impulsion d'un cycle toutes les secondes
	signal cpt     : unsigned(3 downto 0);            -- compteur 0 a 9
begin

	-- diviseur de frequence : en = '1' pendant 1 cycle tous les max cycles
	diviseur : process(clk, rst)
	begin
		if rst = '0' then
			cpt_div <= 0;
			en      <= '0';
		elsif rising_edge(clk) then
			if cpt_div = max - 1 then
				cpt_div <= 0;
				en      <= '1';
			else
				cpt_div <= cpt_div + 1;
				en      <= '0';
			end if;
		end if;
	end process;

	-- compteur 0 a 9, n'avance que si en = '1'
	compteur : process(clk, rst)
	begin
		if rst = '0' then
			cpt <= (others => '0');
		elsif rising_edge(clk) then
			if en = '1' then
				if cpt = 9 then
					cpt <= (others => '0');
				else
					cpt <= cpt + 1;
				end if;
			end if;
		end if;
	end process;

	q <= std_logic_vector(cpt);

end arch_compteur_0_9_1s;
