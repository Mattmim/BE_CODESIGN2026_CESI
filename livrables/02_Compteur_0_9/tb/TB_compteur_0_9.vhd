-- Testbench de l'exercice 2 : compteur de 0 a 9
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity TB_compteur_0_9 is
end TB_compteur_0_9;

architecture arch_TB of TB_compteur_0_9 is
	constant T_CLK : time := 20 ns;
	signal clk : std_logic := '0';
	signal rst : std_logic := '0';
	signal q   : std_logic_vector(3 downto 0);
	signal fin : boolean := false;
begin

	DUT : entity work.compteur_0_9
		port map (clk => clk, rst => rst, q => q);

	-- horloge 50 MHz, arretee a la fin de la simulation
	clk <= not clk after T_CLK/2 when not fin else '0';

	-- stimuli
	stimuli : process
	begin
		rst <= '0';                 -- reset au demarrage
		wait for 45 ns;
		rst <= '1';                 -- 9 a 210 ns, retour a 0 a 230 ns, puis 0 a 430 ns
		wait for 460 ns;
		rst <= '0';                 -- reset en cours de comptage (505 ns, q = 3)
		wait for 60 ns;
		assert q = "0000" report "Erreur : q pas a 0 pendant le reset" severity error;
		rst <= '1';                 -- reprise : 9 a 730 ns, 0 a 750 ns, 0 a 950 ns
		wait for 425 ns;
		fin <= true;
		report "Fin de simulation";
		wait;
	end process;

	-- verification automatique : q doit suivre un modele de reference
	verif : process
		variable attendu : integer range 0 to 9 := 0;
	begin
		wait until rising_edge(clk) or fin;
		if fin then
			wait;
		end if;
		if rst = '0' then
			attendu := 0;
		else
			attendu := (attendu + 1) mod 10;
		end if;
		wait for 1 ns;
		assert to_integer(unsigned(q)) = attendu
			report "Erreur : q = " & integer'image(to_integer(unsigned(q)))
			     & ", attendu " & integer'image(attendu)
			severity error;
		assert to_integer(unsigned(q)) <= 9
			report "Erreur : q depasse 9" severity error;
	end process;

end arch_TB;
