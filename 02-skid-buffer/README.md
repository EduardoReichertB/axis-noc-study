# Skid buffer AXI4-Stream

Registrador AXI4-Stream com duas posições. A segunda posição, chamada de reserva, guarda o dado que chega quando o consumidor acabou de parar. Com isso, o `tready` da entrada não depende do consumidor no mesmo ciclo.

![Esquemático do skid buffer](skid_buffer.svg)

## Por que usar

No [registrador de um estágio](../01-axis-reg), o `tready` passa do consumidor ao produtor por lógica combinacional. Com vários módulos em série, isso forma um caminho longo, que pode limitar o clock.

Aqui, o `tready` depende só de um registrador interno. Em troca, o aviso de parada chega ao produtor um ciclo depois, e a reserva guarda o dado que entra nesse intervalo.

## Como funciona

Dois sinais controlam o módulo:

| Sinal | Vale 1 quando | Serve para |
| --- | --- | --- |
| `w_tready` | a reserva está vazia | aceitar ou não um dado |
| `w_m_livre` | a principal está vazia ou o dado dela está saindo | escolher para onde o dado vai |

A cada subida do clock, fora do reset, acontece no máximo um destes movimentos:

| Principal pode receber? | Situação | Movimento |
| :---: | --- | --- |
| sim | há dado na reserva | reserva → principal |
| sim | reserva vazia e chega um dado | entrada → principal |
| sim | reserva vazia e nada chega | a principal fica vazia |
| não | reserva vazia e chega um dado | entrada → reserva |
| não | nas demais situações | nada muda |

A reserva tem prioridade sobre a entrada para manter a ordem dos dados.

## Como simular

As portas são as mesmas do registrador de um estágio. Requer GHDL e GTKWave.

```bash
ghdl -a --std=08 skid_buffer.vhd tb_skid_buffer.vhd
ghdl -e --std=08 tb_axis_skid_reg
ghdl -r --std=08 tb_axis_skid_reg --stop-time=200ns --wave=onda.ghw
gtkwave onda.ghw
```

## O que o teste mostra

O testbench envia os dados A e B com o consumidor parado no início.

| Instante | O que acontece |
| --- | --- |
| 25 ns | A entra na principal |
| 35 ns | B entra na reserva e `o_e_axis_tready` desce |
| 50 ns | o consumidor fica pronto, e `o_e_axis_tready` não muda |
| 55 ns | A sai, B passa para a principal e `o_e_axis_tready` sobe |
| 65 ns | B sai e o módulo fica vazio |

![Simulação no GTKWave](ondas.png)

## Comparação

| | Registrador de um estágio | Skid buffer |
| --- | --- | --- |
| Posições | 1 | 2 |
| `tready` da entrada | combinacional | depende só de um registrador |
| B entra em | 55 ns | 35 ns |

## Próximos testes

- [ ] Fluxo contínuo de A, B, C e D com uma pausa no meio
- [ ] `tlast` em 1 no último dado
- [ ] Verificação automática com `assert`
