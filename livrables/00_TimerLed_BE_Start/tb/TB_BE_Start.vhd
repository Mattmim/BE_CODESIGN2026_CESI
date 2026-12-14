library ieee;
use ieee.std_logic_1164.all;
entity TB_BE_Start is
end TB_BE_Start;
architecture arch_TB of TB_BE_Start is
  constant T_CLK : time := 20 ns;
  signal clk  : std_logic := '0';
  signal rst  : std_logic := '0';
  signal led  : std_logic;
  signal fin  : boolean := false;
begin
  DUT : entity work.BE_Start
    generic map (max => 5)
    port map (clk => clk, rst => rst, led => led);
  clk <= not clk after T_CLK/2 when not fin else '0';
  process
  begin
    rst <= '0';
    wait for 50 ns;
    rst <= '1';
    wait for 600 ns;
    rst <= '0';
    wait for 60 ns;
    assert led = '0' report "Erreur : led pas a 0 pendant le reset" severity error;
    rst <= '1';
    wait for 300 ns;
    fin <= true;
    report "Fin de simulation";
    wait;
  end process;
end arch_TB;
