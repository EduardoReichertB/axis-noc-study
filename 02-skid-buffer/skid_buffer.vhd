library ieee;
use ieee.std_logic_1164.all;

-- registrador AXI4-Stream de um estágio

entity axis_skid_reg is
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

architecture arch_axis_skid_reg of axis_skid_reg is
  --sinais
  -- sinais reservas
  signal r_tvalid  : std_logic;
  signal r_tlast   : std_logic;
  signal r_tdata   : std_logic_vector(31 downto 0);
  --indicam espaços livres ou nao
  signal w_tready  : std_logic; -- '1' = o MÓDULO pode receber
  signal w_m_livre : std_logic; -- '1' = a vaga PRINCIPAL pode receber

  begin

  w_m_livre <= '1' when o_m_axis_tvalid = '0' or (o_m_axis_tvalid and i_m_axis_tready) = '1' else '0';
  --sempre que o_m_axis_tvalid for LOW quer dizer que o dado não é valido para sair e está aguardando o proximo dado

  w_tready <= '1' when r_tvalid = '0' else '0';
  --a ideia é q o modulo pode receber quando o principal puder ou quando o secundario puder

  process(clk)
  begin
    if(rising_edge(clk)) then
      if rstn = '0' then
        o_m_axis_tvalid <= '0';
        r_tvalid        <= '0';
      elsif w_m_livre = '1' then  -- se o PRINCIPAL tem vaga
        if r_tvalid = '1' then
          -- reserva -> principal
          o_m_axis_tdata  <= r_tdata;
          o_m_axis_tlast  <= r_tlast;
          o_m_axis_tvalid <= '1';
          r_tvalid        <= '0';
        elsif (w_tready and i_e_axis_tvalid) = '1' then -- handshake de entrada
          -- entrada -> principal
          o_m_axis_tdata  <= i_e_axis_tdata;
          o_m_axis_tlast  <= i_e_axis_tlast;
          o_m_axis_tvalid <= '1';
        else
          o_m_axis_tvalid <= '0';      -- ninguém para ocupar a principal
      end if;

      else --PRINCIPAL não tem vaga
        if (w_tready and i_e_axis_tvalid) = '1' then -- handshake de entrada
          -- entrada -> reserva
          r_tdata  <= i_e_axis_tdata;
          r_tlast  <= i_e_axis_tlast;
          r_tvalid <= '1';
        end if;
      end if;
    end if;
  end process;

  o_e_axis_tready <= w_tready;
end architecture;