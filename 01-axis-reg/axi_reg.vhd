library ieee;
use ieee.std_logic_1164.all;

-- registrador AXI4-Stream de um estágio

entity axis_reg is
  port (
    clk   : in  std_logic;
    rstn  : in  std_logic;  --reset em LOW como diz o protocolo
    -- entrada: recebe dados
    -- escravo
    i_e_axis_tdata  : in  std_logic_vector(31 downto 0);
    i_e_axis_tlast  : in  std_logic;
    i_e_axis_tvalid : in  std_logic;
    o_e_axis_tready : out std_logic;
    -- saída: envia dados
    o_m_axis_tdata  : out std_logic_vector(31 downto 0);
    o_m_axis_tlast  : out std_logic;
    o_m_axis_tvalid : out std_logic;
    i_m_axis_tready : in  std_logic
  );
end entity;

architecture arch_axis_reg of axis_reg is
  --sinais
  signal w_tready  : std_logic; --para usar com o escravo

  begin

  w_tready <= '1' when o_m_axis_tvalid = '0' or (o_m_axis_tvalid and i_m_axis_tready) = '1' else '0';
  --sempre que o_m_axis_tvalid for LOW quer dizer que o dado não é valido para sair e está aguardando o proximo dado

  process(clk)
  begin
    if(rising_edge(clk)) then
      if rstn = '0' then
        o_m_axis_tvalid <= '0';
      elsif (w_tready and i_e_axis_tvalid) = '1' then --handshake de entrada
        o_m_axis_tdata  <= i_e_axis_tdata;
        o_m_axis_tlast  <= i_e_axis_tlast;
        o_m_axis_tvalid <= '1';
      elsif (o_m_axis_tvalid and i_m_axis_tready) = '1' then --handshake da saida
        o_m_axis_tvalid <= '0';
      end if;
    end if;
  end process;

  o_e_axis_tready <= w_tready;
end architecture;
