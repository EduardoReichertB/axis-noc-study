library ieee;
use ieee.std_logic_1164.all;

entity axis_fifo is
  generic (
    LARGURA      : positive := 32;
    PROFUNDIDADE : positive := 8
  );
  port (
    clk   : in  std_logic;
    rstn  : in  std_logic;
    -- entrada: recebe dados (escravo)
    i_e_axis_tdata  : in  std_logic_vector(LARGURA - 1 downto 0);
    i_e_axis_tlast  : in  std_logic;
    i_e_axis_tvalid : in  std_logic;
    o_e_axis_tready : out std_logic;
    -- saída: envia dados (mestre)
    o_m_axis_tdata  : out std_logic_vector(LARGURA - 1 downto 0);
    o_m_axis_tlast  : out std_logic;
    o_m_axis_tvalid : out std_logic;
    i_m_axis_tready : in  std_logic
  );
end entity;

architecture arch_axis_fifo of axis_fifo is

  -- vagas
  type t_mem is array (0 to PROFUNDIDADE - 1) of std_logic_vector(LARGURA - 1 downto 0);
  signal r_tdata : t_mem;
  signal r_tlast : std_logic_vector(0 to PROFUNDIDADE - 1);  -- um bit por vaga

  -- posições
  signal r_escrita : integer range 0 to PROFUNDIDADE - 1;    -- próxima vaga livre
  signal r_leitura : integer range 0 to PROFUNDIDADE - 1;    -- próximo a sair

  -- quantidade guardada
  signal r_qtd     : integer range 0 to PROFUNDIDADE;

  -- decisões
  signal w_tready  : std_logic;  -- cabe mais um
  signal w_tvalid  : std_logic;  -- há algo para entregar

begin

  w_tready <= '1' when r_qtd /= PROFUNDIDADE else '0';

  w_tvalid <= '1' when r_qtd /= 0 else '0'; -- "/= é igual ao != do C"

  process(clk)
  begin
    if rising_edge(clk) then
      if rstn = '0' then
        r_escrita <= 0;
        r_leitura <= 0;
        r_qtd     <= 0;
      else

        -- handshake de entrada
        if (w_tready and i_e_axis_tvalid) = '1' then
          r_tdata(r_escrita)  <= i_e_axis_tdata;
          r_tlast(r_escrita) <= i_e_axis_tlast;
          if r_escrita = PROFUNDIDADE - 1 then
            r_escrita <= 0;
          else
            r_escrita <= r_escrita + 1;
          end if;
        end if;

        --handshake de saída
        if (w_tvalid and i_m_axis_tready) = '1' then
          if r_leitura = PROFUNDIDADE - 1 then
            r_leitura <= 0;
          else
            r_leitura <= r_leitura + 1;
          end if;
        end if;

        --atualiza a quantidade
        if (w_tready and i_e_axis_tvalid) = '1' and (w_tvalid and i_m_axis_tready) = '1' then
          r_qtd <= r_qtd;
        elsif (w_tready and i_e_axis_tvalid) = '0' and (w_tvalid and i_m_axis_tready) = '1' then
          r_qtd <= r_qtd - 1;
        elsif (w_tready and i_e_axis_tvalid) = '1' and (w_tvalid and i_m_axis_tready) = '0' then
          r_qtd <= r_qtd + 1;
        end if;

      end if;
    end if;

  end process;

  o_e_axis_tready <= w_tready;
  o_m_axis_tvalid <= w_tvalid;
  o_m_axis_tdata  <= r_tdata(r_leitura);
  o_m_axis_tlast  <= r_tlast(r_leitura);

end architecture;

