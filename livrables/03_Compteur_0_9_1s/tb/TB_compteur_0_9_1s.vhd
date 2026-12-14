-- Testbench de l'exercice 3 : compteur 0 a 9 cadence par un diviseur
-- Le diviseur est reduit a max = 5 : q avance toutes les 5 x 20 ns = 100 ns
-- (au lieu de 1 s sur la carte).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity TB_compteur_0_9_1s is
end TB_compteur_0_9_1s;

architecture arch_TB of TB_compteur_0_9_1s is
	constant T_CLK : time    := 20 ns;
	constant MAX_TB: natural := 5;
	signal clk : std_logic := '0';
	signal rst : std_logic := '0';
	signal q   : std_logic_vector(3 downto 0);
	signal fin : boolean := false;
begin

	DUT : entity work.compteur_0_9_1s
		generic map (max => MAX_TB)
		port map (clk => clk, rst => rst, q => q);

	-- horloge 50 MHz, arretee a la fin de la simulation
	clk <= not clk after T_CLK/2 when not fin else '0';

	-- stimuli
	stimuli : process
	begin
		rst <= '0';                 -- reset au demarrage
		wait for 45 ns;
		rst <= '1';                 -- q = 1 a 150 ns, 9 a 950 ns, retour a 0 a 1050 ns
		wait for 1250 ns;
		rst <= '0';                 -- reset en cours de comptage (1295 ns, q = 2)
		wait for 60 ns;
		assert q = "0000" report "Erreur : q pas a 0 pendant le reset" severity error;
		rst <= '1';                 -- reprise : q = 1 a 1470 ns
		wait for 345 ns;
		fin <= true;
		report "Fin de simulation";
		wait;
	end process;

	-- verification automatique : chaque changement de q (hors reset)
	-- doit etre un +1 modulo 10, espace de MAX_TB periodes d'horloge
	verif : process
		variable ancien      : integer range 0 to 15 := 0;
		variable nouveau     : integer range 0 to 15;
		variable dernier     : time := 0 ns;
		variable premier     : boolean := true;
	begin
		wait on q, rst;
		if rst = '0' then
			ancien  := 0;
			premier := true;
		elsif q'event then
			nouveau := to_integer(unsigned(q));
			assert nouveau = (ancien + 1) mod 10
				report "Erreur : q passe de " & integer'image(ancien)
				     & " a " & integer'image(nouveau) severity error;
			if not premier then
				assert now - dernier = MAX_TB * T_CLK
					report "Erreur : ecart entre deux increments = "
					     & time'image(now - dernier) severity error;
			end if;
			ancien  := nouveau;
			dernier := now;
			premier := false;
		end if;
	end process;

end arch_TB;
