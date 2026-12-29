# FIFO AXI4-Stream

Fila com interface AXI4-Stream: o primeiro dado que entra é o primeiro que sai. Ela absorve pausas mais longas do consumidor do que o [skid buffer](../02-skid-buffer), porque tem quantas vagas forem configuradas.

![Esquemático da FIFO](axis_fifo.svg)

## Parâmetros

| Generic | Padrão | Descrição |
| --- | :---: | --- |
| `LARGURA` | 32 | bits do `tdata` |
| `PROFUNDIDADE` | 8 | número de vagas |

## Como funciona

Os dados ficam parados nas vagas, e quem anda são dois ponteiros. Ao passar da última vaga, cada ponteiro volta para a vaga 0. Essa organização se chama buffer circular.

| Sinal | O que guarda |
| --- | --- |
| `r_tdata`, `r_tlast` | os dados e a marca de fim de pacote de cada vaga |
| `r_escrita` | posição da próxima vaga livre |
| `r_leitura` | posição do próximo dado a sair |
| `r_qtd` | quantos dados estão guardados |

Quando os dois ponteiros são iguais, a FIFO pode estar cheia ou vazia. O `r_qtd` diferencia os dois casos e define as saídas de controle:

- `o_e_axis_tready` vale 1 quando `r_qtd` é diferente de `PROFUNDIDADE` (não está cheia).
- `o_m_axis_tvalid` vale 1 quando `r_qtd` é diferente de 0 (não está vazia).

O que muda a cada subida do clock:

| Handshake | Escrita | Leitura | Quantidade |
| --- | :---: | :---: | :---: |
| só entra | avança | fica | +1 |
| só sai | fica | avança | −1 |
| entra e sai | avança | avança | igual |
| nenhum | fica | fica | igual |

Entrada e saída são blocos independentes, então podem agir na mesma subida. A quantidade é atualizada em um bloco separado, que olha os dois handshakes juntos.

## Como simular

Requer GHDL e GTKWave.

```bash
ghdl -a --std=08 axis_fifo.vhd tb_axis_fifo.vhd
ghdl -e --std=08 tb_axis_fifo
ghdl -r --std=08 tb_axis_fifo --wave=onda.ghw
gtkwave onda.ghw
```
Para simular usando o produtor/consumidor randômicos utilize
```bash
tb_axis_fifo_random.vhd
```

## O teste

O testbench usa 4 vagas e envia seis dados, de A a F, com `tlast` em 1 só no último. Ele se confere sozinho: verifica a ordem dos dados, a posição do `tlast` e se o `tready` cai apenas com a FIFO cheia. No fim, mostra "Teste passou" ou encerra com erro.

| Instante | O que acontece | `r_escrita` | `r_leitura` | `r_qtd` |
| --- | --- | :---: | :---: | :---: |
| 25 a 45 ns | entram A, B e C | 3 | 0 | 3 |
| 55 ns | entra D, a FIFO enche e o `tready` cai | 0 | 0 | 4 |
| 85 ns | sai A | 0 | 1 | 3 |
| 95 ns | sai B e entra E | 1 | 2 | 3 |
| 105 ns | sai C e entra F | 2 | 3 | 3 |
| 115 a 135 ns | saem D, E e F, e a FIFO esvazia | 2 | 2 | 0 |

A captura mostra a FIFO enchendo. Cada dado vai para uma vaga, e o `o_e_axis_tready` cai em 55 ns, quando a quarta é ocupada. O dado E fica esperando na entrada.

![FIFO enchendo, no GTKWave](ondas-fifo.png)

## Limitações

- Entrada e saída usam o mesmo clock.
- Um dado leva pelo menos uma subida do clock para aparecer na saída.
- O teste usa uma sequência fixa. Dados e pausas aleatórias são o próximo passo.
