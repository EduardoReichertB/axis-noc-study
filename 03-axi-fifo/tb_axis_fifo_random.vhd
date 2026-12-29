library ieee;
use ieee.std_logic_1164.all;
use ieee.math_real.all; --usar uniform
use std.env.finish;

entity tb_axis_fifo_random is
end entity;

architecture arch_tb_axis_fifo_random of tb_axis_fifo_random is
  constant PROFUNDIDADE : positive := 4;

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

  -- dados do teste, na ordem em que devem sair
  constant N_DADOS : positive := 6;
  type t_dados is array (0 to N_DADOS - 1) of std_logic_vector(31 downto 0);
  constant DADOS : t_dados := (
    x"0000000A", x"0000000B", x"0000000C",
    x"0000000D", x"0000000E", x"0000000F"
  );

begin
  clk <= not clk after 5 ns; --inverte o clock a cada 5 ns

  u_axis_fifo : entity work.axis_fifo
  generic map(
    PROFUNDIDADE => PROFUNDIDADE
  )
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

  -- envia os dados, trocando so depois que cada um foi aceito
  produtor : process
    --variaveis
    variable p_semente1 : positive := 10;
    variable p_semente2 : positive := 20;
    variable p_sorteio  : real;
  begin
    wait until falling_edge(clk);
    rstn <= '1';
    wait until falling_edge(clk);

    for i in 0 to N_DADOS - 1 loop
      --sorteia pra ver se barra ou não os dados
      uniform(p_semente1, p_semente2, p_sorteio);
      while p_sorteio > 0.3 loop
        i_e_axis_tvalid <= '0';
        wait until falling_edge(clk);

        --sorteia denovo para sair do loop
        uniform(p_semente1, p_semente2, p_sorteio);
      end loop;

      -- se sair do loop começa a enviar dados
      --depois q envia um dado volta para o inicio e verifica se trava
      i_e_axis_tdata  <= DADOS(i);
      i_e_axis_tvalid <= '1';
      if i = N_DADOS - 1 then
        i_e_axis_tlast <= '1';   -- marca o ultimo dado do pacote
      end if;

      wait until rising_edge(clk) and o_e_axis_tready = '1';  -- foi aceito
      wait until falling_edge(clk);                           -- agora pode trocar
    end loop;

    i_e_axis_tvalid <= '0';
    i_e_axis_tlast  <= '0';
    wait;   -- este process terminou
  end process;

  --
  consumidor : process
    -- as três variáveis da demonstração
    variable semente1 : positive := 1;
    variable semente2 : positive := 2;
    variable sorteio  : real;
  begin
    loop
      wait until falling_edge(clk);
      -- sorteia
      uniform(semente1, semente2, sorteio);
      -- se o sorteio for menor que 0.3, i_m_axis_tready recebe '1'
      if sorteio < 0.3 then
        i_m_axis_tready <= '1';
      -- senão, recebe '0'
      else
        i_m_axis_tready <= '0';
      end if;
    end loop;
  end process;

  -- confere sozinho o que entra e o que sai
  confere : process
    variable v_entraram : natural := 0;
    variable v_sairam   : natural := 0;
  begin
    while v_sairam < N_DADOS loop
      wait until rising_edge(clk);

      -- a FIFO so pode recusar quando estiver cheia
      if rstn = '1' and o_e_axis_tready = '0' then
        assert v_entraram - v_sairam = PROFUNDIDADE
          report "tready caiu com a FIFO sem estar cheia" severity failure;
      end if;

      -- handshake de saida
      if (o_m_axis_tvalid and i_m_axis_tready) = '1' then
        assert o_m_axis_tdata = DADOS(v_sairam)
          report "Dado errado na saida: " & to_hstring(o_m_axis_tdata) severity failure;
        assert (o_m_axis_tlast = '1') = (v_sairam = N_DADOS - 1)
          report "tlast no dado errado" severity failure;
        report "Saiu: " & to_hstring(o_m_axis_tdata);
        v_sairam := v_sairam + 1;
      end if;

      -- handshake de entrada
      if rstn = '1' and (i_e_axis_tvalid and o_e_axis_tready) = '1' then
        v_entraram := v_entraram + 1;
      end if;
    end loop;

    wait until falling_edge(clk);
    assert o_m_axis_tvalid = '0'
      report "A FIFO deveria estar vazia" severity failure;
    wait until falling_edge(clk);

    report "Teste passou";
    finish;
  end process;

  -- se algo travar, encerra com erro
  limite : process
  begin
    wait for 1 us;
    report "Tempo esgotado: algum handshake travou" severity failure;
  end process;

end architecture;