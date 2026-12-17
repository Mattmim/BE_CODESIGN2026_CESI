--*********************************************
-- module gestion_compas pour boussole CMPS03 ou CMPS10
--*********************************************
-- entrees :
--   clk_50M       : horloge 50 MHz
--   raz_n         : reset actif a 0 => initialise le circuit
--   in_pwm_compas : signal PWM de la boussole, duree a '1' de 1 ms (0 degre)
--                   a 36,9 ms (359,9 degres) : 100 us par degre + 1 ms
--                   (puis '0' pendant 65 ms entre deux impulsions)
--   continu       : si = 0 mode monocoup, si = 1 mode continu
--                   en mode continu la donnee est rafraichie toutes les secondes
--   start_stop    : en monocoup, si = 1 demarre une acquisition,
--                   si = 0 remet a 0 le signal data_valid
-- sorties :
--   data_valid    : = 1 lorsqu'une mesure est valide,
--                   remis a 0 quand start_stop passe a 0
--   out_1s        : top seconde (impulsion d'un cycle, normalement pas utilise)
--   data_compas   : cap en degres (0 a 359) code sur 9 bits
--
-- Principe : on compte la duree a '1' de l'impulsion par pas de 100 us
-- (N_100US cycles d'horloge = 1 degre). Le pre-diviseur part de N_100US/2
-- au front montant : le nombre de pas est ainsi arrondi au plus proche.
-- cap = nombre de pas - 10 (on retire le decalage de 1 ms).
--
-- Machine a etats (ep = etat present, es = etat suivant) :
--   etat1 = attente      : on attend le top seconde (continu) ou start_stop (monocoup)
--   etat2 = attente front: on attend le front montant de in_pwm_compas
--                          (pour ne jamais mesurer une impulsion deja commencee)
--   etat3 = mesure       : on compte les pas de 100 us tant que l'entree est a '1'
--   etat4 = fin          : memorisation du cap, data_valid = 1 (1 cycle)
--   En monocoup, start_stop = 0 pendant une acquisition l'abandonne.
--   Une impulsion de plus de 51,1 ms (511 pas) est rejetee (signal anormal).
--
-- generic : N_100US = 5000 cycles (100 us) et N_1S = 50 000 000 cycles (1 s),
--           reduits en simulation.
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity gestion_compas is
	generic (	N_100US	: natural := 5000;              -- cycles de 20 ns pour 100 us (1 degre)
				N_1S	: natural := 50000000);         -- cycles de 20 ns pour 1 s
	port (	clk_50M			: in  std_logic;
			raz_n			: in  std_logic;
			in_pwm_compas	: in  std_logic;
			continu			: in  std_logic;
			start_stop		: in  std_logic;
			data_valid		: out std_logic;
			out_1s			: out std_logic;
			data_compas		: out std_logic_vector(8 downto 0));
end gestion_compas;

architecture arch_gestion_compas of gestion_compas is

	constant NB_MAX	: natural := 511;                  -- 511 pas = 51,1 ms : impulsion rejetee

	type state is (etat1, etat2, etat3, etat4);
	signal ep, es	: state;                           -- etat present, etat suivant
	signal etat		: integer range 1 to 4;            -- numero de l'etat (visualisation)

	-- synchronisation de l'entree PWM (signal exterieur, asynchrone)
	signal pwm_s1, pwm_s2, pwm_prec	: std_logic;
	signal front_montant			: std_logic;

	-- detection des fronts de start_stop
	signal ss_prec					: std_logic;
	signal start_monte				: std_logic;
	signal start_descend			: std_logic;

	-- top seconde
	signal cpt_1s	: integer range 0 to N_1S - 1;
	signal top_1s	: std_logic;

	-- mesure de la duree de l'impulsion
	signal prediv	: integer range 0 to N_100US - 1;  -- pre-diviseur 100 us
	signal nb_pas	: integer range 0 to NB_MAX;       -- nombre de pas de 100 us

	-- sorties memorisees
	signal cap		: unsigned(8 downto 0);
	signal valid	: std_logic;

begin

	------------------------------------------------------------------
	-- Synchronisation (2 bascules) et detection des fronts
	------------------------------------------------------------------
	synchro : process (clk_50M, raz_n)
	begin
		if raz_n = '0' then
			pwm_s1   <= '0';
			pwm_s2   <= '0';
			pwm_prec <= '0';
			ss_prec  <= '0';
		elsif rising_edge(clk_50M) then
			pwm_s1   <= in_pwm_compas;
			pwm_s2   <= pwm_s1;
			pwm_prec <= pwm_s2;
			ss_prec  <= start_stop;
		end if;
	end process;

	front_montant <= pwm_s2 and not pwm_prec;
	start_monte   <= start_stop and not ss_prec;
	start_descend <= ss_prec and not start_stop;

	------------------------------------------------------------------
	-- Top seconde : impulsion d'un cycle toutes les N_1S periodes
	------------------------------------------------------------------
	seconde : process (clk_50M, raz_n)
	begin
		if raz_n = '0' then
			cpt_1s <= 0;
			top_1s <= '0';
		elsif rising_edge(clk_50M) then
			if cpt_1s = N_1S - 1 then
				cpt_1s <= 0;
				top_1s <= '1';
			else
				cpt_1s <= cpt_1s + 1;
				top_1s <= '0';
			end if;
		end if;
	end process;

	out_1s <= top_1s;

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
	etat_suivant : process (ep, continu, top_1s, start_monte, start_stop, front_montant, pwm_s2, nb_pas)
	begin
		case ep is
			when etat1 =>                                           -- attente
				if continu = '1' and top_1s = '1' then
					es <= etat2;
				elsif continu = '0' and start_monte = '1' then
					es <= etat2;
				else
					es <= etat1;
				end if;
			when etat2 =>                                           -- attente du front montant
				if continu = '0' and start_stop = '0' then
					es <= etat1;                                    -- abandon (monocoup)
				elsif front_montant = '1' then
					es <= etat3;
				else
					es <= etat2;
				end if;
			when etat3 =>                                           -- mesure
				if continu = '0' and start_stop = '0' then
					es <= etat1;                                    -- abandon (monocoup)
				elsif nb_pas = NB_MAX then
					es <= etat1;                                    -- impulsion trop longue
				elsif pwm_s2 = '0' then
					es <= etat4;                                    -- fin de l'impulsion
				else
					es <= etat3;
				end if;
			when etat4 =>                                           -- memorisation
				es <= etat1;
		end case;
	end process;

	with ep select
		etat <=	1 when etat1,
				2 when etat2,
				3 when etat3,
				4 when etat4;

	------------------------------------------------------------------
	-- Mesure : nombre de pas de 100 us pendant l'impulsion
	------------------------------------------------------------------
	mesure : process (clk_50M, raz_n)
	begin
		if raz_n = '0' then
			prediv <= 0;
			nb_pas <= 0;
		elsif rising_edge(clk_50M) then
			if ep = etat2 then
				prediv <= N_100US / 2;                              -- arrondi au pas le plus proche
				nb_pas <= 0;
			elsif ep = etat3 and pwm_s2 = '1' then
				if prediv = N_100US - 1 then
					prediv <= 0;
					if nb_pas < NB_MAX then
						nb_pas <= nb_pas + 1;
					end if;
				else
					prediv <= prediv + 1;
				end if;
			end if;
		end if;
	end process;

	------------------------------------------------------------------
	-- Memorisation du cap et gestion de data_valid
	------------------------------------------------------------------
	resultat : process (clk_50M, raz_n)
	begin
		if raz_n = '0' then
			cap   <= (others => '0');
			valid <= '0';
		elsif rising_edge(clk_50M) then
			if ep = etat4 then
				if nb_pas < 10 then
					cap <= to_unsigned(0, 9);                       -- impulsion < 1 ms
				elsif nb_pas > 369 then
					cap <= to_unsigned(359, 9);                     -- impulsion > 36,9 ms
				else
					cap <= to_unsigned(nb_pas - 10, 9);             -- on retire la 1 ms de decalage
				end if;
				valid <= '1';
			elsif ep = etat1 and continu = '0' and start_monte = '1' then
				valid <= '0';                                       -- nouvelle mesure monocoup
			end if;
			if start_descend = '1' then
				valid <= '0';                                       -- start_stop passe a 0
			end if;
		end if;
	end process;

	data_compas <= std_logic_vector(cap);
	data_valid  <= valid;

end arch_gestion_compas;
