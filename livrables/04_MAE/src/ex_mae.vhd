-- Exercice 4 : machine a etats "ex_mae"
--   etat1 (out1 = '0', etat initial sur rst = '1')
--   etat1 --in1 = '1'--> etat2
--   etat2 (out1 = '1')
--   etat2 --in2 = '1'--> etat1
-- Structure imposee : type state, signaux ep / es, 3 process
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1
library ieee;
use ieee.std_logic_1164.all;

entity ex_mae is
	port (	clk		: in  std_logic;    -- horloge 50 MHz
			rst		: in  std_logic;    -- reset asynchrone actif HAUT (comme dans le cours)
			in1		: in  std_logic;    -- transition etat1 -> etat2
			in2		: in  std_logic;    -- transition etat2 -> etat1
			out1	: out std_logic;    -- sortie
			etat	: out integer range 1 to 2);  -- numero de l'etat present (1 ou 2), pour le chronogramme
end ex_mae;

architecture arch_ex_mae of ex_mae is
	type state is (etat1, etat2);       -- 2 etats
	signal ep, es : state;              -- etat present, etat suivant
begin

	-- process evolution
	-- dans la liste de declenchement, l'etat present et toutes les entrees
	-- on utilise case pour determiner l'etat actif
	-- on utilise if then else pour calculer les transitions
	evolution : process (ep, in1, in2)
	begin
		case ep is
			when etat1 =>	if in1 = '1' then	es <= etat2;
							else				es <= etat1;
							end if;
			when etat2 =>	if in2 = '1' then	es <= etat1;
							else				es <= etat2;
							end if;
			when others =>	es <= etat1;    -- etat initial
		end case;
	end process;

	-- process sequentiel : memorisation de l'etat present
	sequentiel : process (clk, rst)
	begin
		if rst = '1' then
			ep <= etat1;                    -- etat initial
		elsif clk'event and clk = '1' then
			ep <= es;
		end if;
	end process;

	-- process sorties : la sortie ne depend que de l'etat present (machine de Moore)
	sorties : process (ep, in1, in2)
	begin
		case ep is
			when etat1  => out1 <= '0';
			when others => out1 <= '1';
		end case;
	end process;

	-- numero de l'etat present, visible directement sur le chronogramme
	etat <= 1 when ep = etat1 else 2;

end arch_ex_mae;
