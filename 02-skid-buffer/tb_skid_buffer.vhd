library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.finish;

entity tb_axis_skid_reg is
end entity;

architecture arch_tb_axis_skid_reg of tb_axis_skid_reg is
  signal clk   : std_logic := '0';
  signal rstn  : std_logic := '0';
  signal i_e_axis_tdata  : std_logic_vector(31 downto 0) := (others => '0');
  signal i_e_axis_tlast  : std_logic := '0';
  signal i_e_axis_tvalid : std_logic := '0';
  signal o_e_axis_tready : std_logic;
  signal o_m_axis_tdata  : std_logic_vector(31 downto 0);
  signal o_m_axis_tlast  : std_logic;
  signal o_m_axis_tvalid : std_logic;
  signal i_m_axis_tready : std_logic := '0';

begin
  clk <= not clk after 5 ns; --inverte o clock a cada 5 ns

  u_axis_skid_reg : entity work.axis_skid_reg
  port map(
    clk   => clk,
    rstn  => rstn,
    i_e_axis_tdata  => i_e_axis_tdata,
    i_e_axis_tlast  => i_e_axis_tlast,
    i_e_axis_tvalid => i_e_axis_tvalid,
    o_e_axis_tready => o_e_axis_tready,
    o_m_axis_tdata  => o_m_axis_tdata,
    o_m_axis_tlast  => o_m_axis_tlast,
    o_m_axis_tvalid => o_m_axis_tvalid,
    i_m_axis_tready => i_m_axis_tready
  );

  process
  begin
    wait until rising_edge(clk);
    wait until falling_edge(clk);   -- 10 ns: solta o reset
    rstn <= '1';

    wait until falling_edge(clk);   -- 20 ns: oferece A (entra na principal em 25 ns)
    i_e_axis_tdata  <= x"0000000A";
    i_e_axis_tvalid <= '1';

    wait until falling_edge(clk);   -- 30 ns: oferece B (entra na reserva em 35 ns)
    i_e_axis_tdata  <= x"0000000B";

    wait until falling_edge(clk);   -- 40 ns: B ja entrou, para de oferecer
    i_e_axis_tvalid <= '0';

    wait until falling_edge(clk);   -- 50 ns: consumidor fica pronto
    i_m_axis_tready <= '1';

    wait until falling_edge(clk);   -- 60 ns: A saiu em 55 ns, B esta na principal
    wait until falling_edge(clk);   -- 70 ns: B saiu em 65 ns
    wait until falling_edge(clk);   -- 80 ns: folga para ver o final na onda

    report "Fim da simulacao";
    finish;
  end process;
end architecture;