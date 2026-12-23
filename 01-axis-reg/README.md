# Registrador AXI4-Stream de um estágio

Módulo em VHDL que guarda um dado de 32 bits e o entrega ao próximo bloco, respeitando o handshake TVALID/TREADY nos dois lados. Se o consumidor pausar, o dado fica guardado e o produtor é avisado para esperar.

![Esquemático do axis_reg](axis_reg.svg)

## Como funciona

O módulo é escravo na entrada (`e`) e mestre na saída (`m`). Uma transferência só acontece quando `tvalid` e `tready` estão em 1 na subida do clock.

O sinal `o_m_axis_tvalid` também indica se o registrador está ocupado:

| `o_m_axis_tvalid` | `i_m_axis_tready` | Situação | `o_e_axis_tready` |
| :---: | :---: | --- | :---: |
| 0 | 0 | vazio | 1 |
| 0 | 1 | vazio | 1 |
| 1 | 0 | ocupado, consumidor parado | 0 |
| 1 | 1 | ocupado, dado saindo | 1 |

Na última linha, um dado sai e outro pode entrar na mesma subida. Por isso, o módulo consegue transferir um dado por ciclo.

A cada subida do clock, vale a primeira condição verdadeira:

1. **Reset** (`rstn = '0'`): o registrador fica vazio.
2. **Entrou um dado:** grava `tdata` e `tlast`, e `o_m_axis_tvalid` vai para 1.
3. **Saiu um dado e nenhum entrou:** `o_m_axis_tvalid` vai para 0.
4. **Nenhuma das anteriores:** tudo mantém o valor.

## Portas

| Porta | Direção | Largura | Descrição |
| --- | --- | :---: | --- |
| `clk` | entrada | 1 | clock |
| `rstn` | entrada | 1 | reset síncrono, ativo em nível baixo |
| `i_e_axis_tdata` | entrada | 32 | dado recebido |
| `i_e_axis_tlast` | entrada | 1 | marca o último dado do pacote |
| `i_e_axis_tvalid` | entrada | 1 | o produtor tem um dado |
| `o_e_axis_tready` | saída | 1 | o registrador pode receber |
| `o_m_axis_tdata` | saída | 32 | dado entregue |
| `o_m_axis_tlast` | saída | 1 | marca o último dado do pacote |
| `o_m_axis_tvalid` | saída | 1 | o registrador tem um dado |
| `i_m_axis_tready` | entrada | 1 | o consumidor pode receber |

## Como simular

Requer GHDL e GTKWave.

```bash
ghdl -a --std=08 axi_reg.vhd tb_axi_reg.vhd
ghdl -e --std=08 tb_axi_reg
ghdl -r --std=08 tb_axi_reg --stop-time=200ns --wave=onda.ghw
gtkwave onda.ghw
```

## O que o teste mostra

O testbench envia os dados A e B com o consumidor parado no início.

| Instante | O que acontece |
| --- | --- |
| 25 ns | A entra e o registrador fica ocupado |
| 30 ns | B é oferecido, mas precisa esperar |
| 50 ns | o consumidor fica pronto e `o_e_axis_tready` sobe |
| 55 ns | A sai e B entra na mesma subida |
| 65 ns | B sai e o registrador fica vazio |

## Limitações

- Guarda apenas um dado.
- O `tready` passa do consumidor ao produtor por lógica combinacional. Vários registradores em série formam um caminho longo, que pode limitar o clock. O skid buffer resolve isso com uma segunda posição.
- O teste é conferido pelas ondas e ainda não verifica os resultados sozinho.
