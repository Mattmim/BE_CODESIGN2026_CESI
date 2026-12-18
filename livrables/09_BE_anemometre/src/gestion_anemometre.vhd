--*********************************************
-- module gestion_anemometre
--*********************************************
-- entrees :
--   clk_50M            : horloge 50 MHz
--   raz_n              : reset actif a 0 => initialise le circuit
--   in_freq_anemometre : signal de frequence variable de 0 a 250 Hz
--   continu            : si = 0 mode monocoup, si = 1 mode continu
--                        en mode continu la donnee est rafraichie toutes les secondes
--   start_stop         : en monocoup, si = 1 demarre une acquisition,
--                        si = 0 remet a 0 le signal data_valid
-- sorties :
--   data_valid         : = 1 lorsqu'une mesure est valide,
--                        remis a 0 quand start_stop passe a 0
--   data_anemometre    : vitesse du vent codee sur 8 bits
--                        = nombre de periodes du signal en 1 s = frequence en Hz
--
-- Principe (frequencemetre) : on compte les fronts montants de l'entree
-- pendant une porte de 1 s (N_1S cycles d'horloge). Le nombre de fronts
-- est la frequence en Hz : 0 a 250, sature a 255 (signal anormal).
-- La conversion en km/h depend du capteur : elle est faite par le programme.
--
-- Machine a etats (ep = etat present, es = etat suivant) :
--   etat1 = attente      : on attend le mode continu, ou start_stop (monocoup)
--   etat2 = comptage     : porte de 1 s, on compte les fronts montants
--   etat3 = memorisation : fin de la porte, la frequence est memorisee,
--                          data_valid = 1 (1 cycle). En continu on repart
--                          aussitot en etat2 : une mesure par seconde, sans trou.
--   En monocoup, start_stop = 0 pendant une acquisition l'abandonne.
--
-- generic : N_1S = 50 000 000 cycles (1 s), reduit en simulation.
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity gestion_anemometre is
	generic (	N_1S	: natural := 50000000);             -- cycles de 20 ns pour 1 s (porte)
	port (	clk_50M				: in  std_logic;
			raz_n				: in  std_logic;
			in_freq_anemometre	: in  std_logic;
			continu				: in  std_logic;
			start_stop			: in  std_logic;
			data_valid			: out std_logic;
			data_anemometre		: out std_logic_vector(7 downto 0));
end gestion_anemometre;

architecture arch_gestion_anemometre of gestion_anemometre is

	constant NB_MAX	: natural := 255;                  -- 8 bits : 255 Hz et plus = sature

	type state is (etat1, etat2, etat3);
	signal ep, es	: state;                           -- etat present, etat suivant
	signal etat		: integer range 1 to 3;            -- numero de l'etat (visualisation)

	-- synchronisation de l'entree (signal exterieur, asynchrone)
	signal freq_s1, freq_s2, freq_prec	: std_logic;
	signal front_montant				: std_logic;

	-- detection des fronts de start_stop
	signal ss_prec						: std_logic;
	signal start_monte					: std_logic;
	signal start_descend				: std_logic;

	-- porte de 1 s et comptage des fronts
	signal cpt_porte	: integer range 0 to N_1S - 1;
	signal fin_porte	: std_logic;
	signal nb_fronts	: integer range 0 to NB_MAX;

	-- sorties memorisees
	signal vitesse		: unsigned(7 downto 0);
	signal valid		: std_logic;

begin

	------------------------------------------------------------------
	-- Synchronisation (2 bascules) et detection des fronts
	------------------------------------------------------------------
	synchro : process (clk_50M, raz_n)
	begin
		if raz_n = '0' then
			freq_s1   <= '0';
			freq_s2   <= '0';
			freq_prec <= '0';
			ss_prec   <= '0';
		elsif rising_edge(clk_50M) then
			freq_s1   <= in_freq_anemometre;
			freq_s2   <= freq_s1;
			freq_prec <= freq_s2;
			ss_prec   <= start_stop;
		end if;
	end process;

	front_montant <= freq_s2 and not freq_prec;
	start_monte   <= start_stop and not ss_prec;
	start_descend <= ss_prec and not start_stop;

	fin_porte <= '1' when cpt_porte = N_1S - 1 else '0';

	------------------------------------------------------------------
	-- Machine a etats : registre d'etat
	------------------------------------------------------------------
	registre_etat : process (clk_50M, raz_n)
	begin
		if raz_n = '0' then
			ep <= etat1;
		elsif rising_edge(clk_50M) then
			ep <= es;
		end if;
	end process;

	------------------------------------------------------------------
	-- Machine a etats : etat suivant
	------------------------------------------------------------------
	etat_suivant : process (ep, continu, start_monte, start_stop, fin_porte)
	begin
		case ep is
			when etat1 =>                                           -- attente
				if continu = '1' then
					es <= etat2;                                    -- continu : on mesure sans arret
				elsif start_monte = '1' then
					es <= etat2;                                    -- monocoup : start_stop passe a 1
				else
					es <= etat1;
				end if;
			when etat2 =>                                           -- comptage pendant 1 s
				if continu = '0' and start_stop = '0' then
					es <= etat1;                                    -- abandon (monocoup)
				elsif fin_porte = '1' then
					es <= etat3;
				else
					es <= etat2;
				end if;
			when etat3 =>                                           -- memorisation
				if continu = '1' then
					es <= etat2;                                    -- mesure suivante, sans trou
				else
					es <= etat1;
				end if;
		end case;
	end process;

	with ep select
		etat <=	1 when etat1,
				2 when etat2,
				3 when etat3;

	------------------------------------------------------------------
	-- Porte de 1 s et comptage des fronts montants
	------------------------------------------------------------------
	comptage : process (clk_50M, raz_n)
	begin
		if raz_n = '0' then
			cpt_porte <= 0;
			nb_fronts <= 0;
		elsif rising_edge(clk_50M) then
			case ep is
				when etat1 =>                                       -- pret pour une porte
					cpt_porte <= 0;
					nb_fronts <= 0;
				when etat2 =>                                       -- porte ouverte
					if fin_porte = '0' then
						cpt_porte <= cpt_porte + 1;
					end if;
					if front_montant = '1' and nb_fronts < NB_MAX then
						nb_fronts <= nb_fronts + 1;
					end if;
				when etat3 =>                                       -- ce cycle ouvre deja la porte suivante :
					cpt_porte <= 1;                                 -- porte de N_1S cycles exactement
					if front_montant = '1' then                     -- et aucun front perdu
						nb_fronts <= 1;
					else
						nb_fronts <= 0;
					end if;
			end case;
		end if;
	end process;

	------------------------------------------------------------------
	-- Memorisation de la vitesse et gestion de data_valid
	------------------------------------------------------------------
	resultat : process (clk_50M, raz_n)
	begin
		if raz_n = '0' then
			vitesse <= (others => '0');
			valid   <= '0';
		elsif rising_edge(clk_50M) then
			if ep = etat3 then
				vitesse <= to_unsigned(nb_fronts, 8);               -- frequence en Hz
				valid   <= '1';
			elsif ep = etat1 and continu = '0' and start_monte = '1' then
				valid   <= '0';                                     -- nouvelle mesure monocoup
			end if;
			if start_descend = '1' then
				valid   <= '0';                                     -- start_stop passe a 0
			end if;
		end if;
	end process;

	data_anemometre <= std_logic_vector(vitesse);
	data_valid      <= valid;

end arch_gestion_anemometre;
