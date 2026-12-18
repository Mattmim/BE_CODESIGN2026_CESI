-- Partie 3.1 : partie fonctionnelle du generateur PWM (code du sujet)
--   - compteur libre "counter" sur 32 bits, pilote par clk ;
--   - comparateur avec FREQ (modulo) : quand counter >= freq, le compteur
--     repart a 0. Une periode dure donc freq + 1 cycles d'horloge ;
--   - comparateur avec DUTY (rapport cyclique) : pwm_on passe a '1' quand
--     counter = 0 et retombe a '0' quand counter >= duty. La sortie reste
--     a '1' pendant duty cycles par periode.
--   Rapport cyclique = duty / (freq + 1) ; frequence = 50 MHz / (freq + 1).
--   Exemple : freq = 1023, duty = 512 -> 48,83 kHz, 50 %.
--   Cas limites : duty = 0 -> sortie toujours a '0' ; duty > freq -> toujours a '1'.
--
-- Le code est celui du sujet, seulement mis en forme et commente.
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_unsigned.all;   -- "+" et ">=" sur des std_logic_vector (non signes)

entity pwm is
	port (	clk, reset_n	: in  std_logic;                       -- horloge 50 MHz, reset actif bas
			freq			: in  std_logic_vector(31 downto 0);   -- modulo du compteur (periode - 1)
			duty			: in  std_logic_vector(31 downto 0);   -- duree a '1', en cycles
			out_pwm			: out std_logic);                      -- signal PWM
end entity;

architecture arch_pwm of pwm is

	signal counter	: std_logic_vector(31 downto 0);
	signal pwm_on	: std_logic;

begin

	-- compteur libre de 0 a freq
	divide : process (clk, reset_n)
	begin
		if reset_n = '0' then
			counter <= (others => '0');
		elsif clk'event and clk = '1' then
			if counter >= freq then
				counter <= (others => '0');
			else
				counter <= counter + 1;
			end if;
		end if;
	end process divide;

	-- comparaison avec duty : '1' en debut de periode, '0' des que counter >= duty
	compare : process (clk, reset_n)
	begin
		if reset_n = '0' then
			pwm_on <= '0';
		elsif clk'event and clk = '1' then
			if counter >= duty then
				pwm_on <= '0';
			elsif counter = 0 then
				pwm_on <= '1';
			end if;
		end if;
	end process compare;

	out_pwm <= pwm_on;

end arch_pwm;
