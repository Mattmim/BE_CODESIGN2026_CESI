-- Testbench de l'exercice 1 : compteur de 0 a 15
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity TB_compteur_0_15 is
end TB_compteur_0_15;

architecture arch_TB of TB_compteur_0_15 is
	constant T_CLK : time := 20 ns;
	signal clk : std_logic := '0';
	signal rst : std_logic := '0';
	signal q   : std_logic_vector(3 downto 0);
	signal fin : boolean := false;
begin

	DUT : entity work.compteur_0_15
		port map (clk => clk, rst => rst, q => q);

	-- horloge 50 MHz, arretee a la fin de la simulation
	clk <= not clk after T_CLK/2 when not fin else '0';

	-- stimuli
	stimuli : process
	begin
		rst <= '0';                 -- reset au demarrage
		wait for 45 ns;
		rst <= '1';                 -- comptage : 15 atteint a 330 ns, retour a 0 a 350 ns
		wait for 460 ns;
		rst <= '0';                 -- reset en cours de comptage (505 ns, q = 7)
		wait for 60 ns;
		assert q = "0000" report "Erreur : q pas a 0 pendant le reset" severity error;
		rst <= '1';                 -- reprise du comptage a partir de 0
		wait for 385 ns;
		fin <= true;
		report "Fin de simulation";
		wait;
	end process;

	-- verification automatique : q doit suivre un modele de reference
	verif : process
		variable attendu : integer range 0 to 15 := 0;
	begin
		wait until rising_edge(clk) or fin;
		if fin then
			wait;
		end if;
		if rst = '0' then
			attendu := 0;
		else
			attendu := (attendu + 1) mod 16;
		end if;
		wait for 1 ns;
		assert to_integer(unsigned(q)) = attendu
			report "Erreur : q = " & integer'image(to_integer(unsigned(q)))
			     & ", attendu " & integer'image(attendu)
			severity error;
	end process;

end arch_TB;
