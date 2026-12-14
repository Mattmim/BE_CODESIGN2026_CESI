-- Exercice 5 : compteur incremente par un bouton "go", avec anti-rebond
--   Une incrementation par appui, a condition que le bouton reste appuye
--   au moins 20 ms (les rebonds, plus courts, sont ignores).
--
--   Structure (schema du sujet) :
--     go --> synchronisation --> Machine a etats <--> Timer (20 ms)
--                                      |
--                                  go_compte (impulsion de 1 cycle = 20 ns)
--                                      v
--                                  Compteur 4 bits --> dout
--
-- outil materiel : carte DE10 Nano (Cyclone V 5CSEBA6U23I7)
-- outil logiciel : Quartus Prime 18.1
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity compteur_antirebond is
	generic (	duree	: natural := 1000000);          -- 1 000 000 x 20 ns = 20 ms
	port (	clk		: in  std_logic;                      -- horloge 50 MHz
			rst		: in  std_logic;                      -- reset asynchrone actif bas (KEY0)
			go		: in  std_logic;                      -- bouton actif bas (KEY1) : '0' = appuye
			dout	: out std_logic_vector(3 downto 0));  -- valeur du compteur (LED3..LED0)
end compteur_antirebond;

architecture arch_compteur_antirebond of compteur_antirebond is

	-- etats de la machine
	--   etat1 = attente : bouton relache, on attend un appui
	--   etat2 = mesure  : appui en cours, le timer mesure sa duree
	--   etat3 = compte  : appui valide, impulsion go_compte (1 cycle)
	--   etat4 = relache : on attend le relachement du bouton
	type state is (etat1, etat2, etat3, etat4);
	signal ep, es : state;                          -- etat present, etat suivant
	signal etat   : integer range 1 to 4;           -- numero de l'etat (visualisation)

	-- synchronisation du bouton
	signal go_s1, go_s2 : std_logic;                -- 2 bascules de synchronisation
	signal appui        : std_logic;                -- '1' quand le bouton est appuye

	-- timer 20 ms
	signal cpt_tempo    : integer range 0 to duree - 1;
	signal lance_tempo  : std_logic;                -- commande du timer par la MAE
	signal fin_tempo    : std_logic;                -- '1' quand 20 ms sont ecoulees

	-- compteur
	signal go_compte    : std_logic;                -- impulsion d'incrementation (1 cycle)
	signal cpt          : unsigned(3 downto 0);

begin

	------------------------------------------------------------------
	-- Synchronisation du bouton sur l'horloge (2 bascules) et inversion
	-- (KEY1 vaut '0' quand il est appuye)
	------------------------------------------------------------------
	synchro : process (clk, rst)
	begin
		if rst = '0' then
			go_s1 <= '1';
			go_s2 <= '1';
		elsif rising_edge(clk) then
			go_s1 <= go;
			go_s2 <= go_s1;
		end if;
	end process;

	appui <= not go_s2;

	------------------------------------------------------------------
	-- Machine a etats : 3 process (evolution, sequentiel, sorties)
	------------------------------------------------------------------
	-- numero de l'etat present, pour la visualisation dans ModelSim
	-- (1 = etat1, 2 = etat2, 3 = etat3, 4 = etat4)
	etat <= 1 when ep = etat1 else
	        2 when ep = etat2 else
	        3 when ep = etat3 else
	        4;

	-- process evolution
	evolution : process (ep, appui, fin_tempo)
	begin
		case ep is
			when etat1 =>                           -- attente : on attend un appui
				if appui = '1' then	es <= etat2;
				else				es <= etat1;
				end if;
			when etat2 =>                           -- mesure : le timer mesure la duree de l'appui
				if appui = '0' then		es <= etat1;     -- appui trop court (rebond) : ignore
				elsif fin_tempo = '1' then	es <= etat3;     -- appui d'au moins 20 ms : valide
				else					es <= etat2;
				end if;
			when etat3 =>                           -- compte : une seule impulsion go_compte
				es <= etat4;
			when etat4 =>                           -- relache : on attend le relachement du bouton
				if appui = '0' then	es <= etat1;
				else				es <= etat4;
				end if;
			when others =>
				es <= etat1;
		end case;
	end process;

	-- process sequentiel
	sequentiel : process (clk, rst)
	begin
		if rst = '0' then
			ep <= etat1;                            -- etat initial (attente)
		elsif rising_edge(clk) then
			ep <= es;
		end if;
	end process;

	-- process sorties (machine de Moore)
	sorties : process (ep)
	begin
		case ep is
			when etat2 =>                           -- mesure : timer lance
				lance_tempo <= '1';
				go_compte   <= '0';
			when etat3 =>                           -- compte : impulsion d'incrementation
				lance_tempo <= '0';
				go_compte   <= '1';
			when others =>
				lance_tempo <= '0';
				go_compte   <= '0';
		end case;
	end process;

	------------------------------------------------------------------
	-- Timer 20 ms : compte tant que lance_tempo = '1', remis a 0 sinon
	------------------------------------------------------------------
	timer : process (clk, rst)
	begin
		if rst = '0' then
			cpt_tempo <= 0;
		elsif rising_edge(clk) then
			if lance_tempo = '1' then
				if cpt_tempo < duree - 1 then
					cpt_tempo <= cpt_tempo + 1;
				end if;
			else
				cpt_tempo <= 0;
			end if;
		end if;
	end process;

	fin_tempo <= '1' when cpt_tempo = duree - 1 else '0';

	------------------------------------------------------------------
	-- Compteur 4 bits : +1 a chaque impulsion go_compte
	------------------------------------------------------------------
	compteur : process (clk, rst)
	begin
		if rst = '0' then
			cpt <= (others => '0');
		elsif rising_edge(clk) then
			if go_compte = '1' then
				cpt <= cpt + 1;                     -- de 15, repasse naturellement a 0
			end if;
		end if;
	end process;

	dout <= std_logic_vector(cpt);

end arch_compteur_antirebond;
