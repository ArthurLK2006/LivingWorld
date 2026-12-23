# Pacote integrado de economia: mina, lenha e espada (11/12/2026)

> **Nota de 11/12, depois deste texto:** Arthur redirecionou a economia para um modelo mais simples. A regra e a espada viraram **candidatas**: nenhuma das duas deve ser integrada antes de avaliada no modelo novo. Os vereditos abaixo valem para o modelo atual.

Resposta ao pedido de Arthur de 10/12 (aprovações e consolidação do ciclo econômico). Este PR leva a regra de rentabilidade à mina e ao corte de madeira. A espada ([PR #365](https://github.com/ArthurLK2006/LivingWorld/pull/365): 2 de metal e valor 100) continua separada e **segura**. Dá sequência à [proposta de 10/12](PROPOSTA_METAL_E_MERCADOS_10-12.md). Tudo o que é "teste" abaixo foi medido em cópia descartável e **não está no repositório**.

## 1. Veredito

**Regra na mina e no corte de madeira (este PR): recomendo integrar.** Em 3 sementes e 60 dias, sem regressão grave: a madeira volta a ser cortada quando falta, o prejuízo acumulado do ferreiro cai (de 8,7 a 9,7 mil para 4,9 a 5,7 mil no dia 60), o metal não falta, o coletor ganha mais e ninguém morre. Efeitos a saber: com o ferreiro, o mercado de C termina o dia 60 com 1,5 a 1,9 mil (hoje, 3,0 a 3,4 mil); o estoque de ferramentas cai mais depressa (47 a 49 no dia 60, contra 78 a 79), porque o local parado continua comprando manutenção; com o coletor, a padaria produz menos antes de parar. **Sozinha, ela não torna a fabricação rentável.**

**Regra junto com a espada nova (#365): não recomendo integrar a espada ainda.** Ela resolve a fabricação (de prejuízo para lucro, Profissional entre os dias 25 e 27), mas cria duas **regressões graves**:
1. Com o ferreiro, os três mercados ficam sem dinheiro: A no dia 4 ou 5, C entre os dias 19 e 22, B no dia 35 ou 36. Hoje B e C chegam ao dia 40 com 3,4 a 5,0 mil. Com mercado seco, guardas e estalajadeiros deixam de receber (na semente 1, 31% a menos em 40 dias).
2. O metal volta a faltar depois do dia 47 em 2 das 3 sementes. Hoje não falta.

**A causa de fundo:** o mercado compra a peça e ela some do jogo (contrato aprovado em 01/12, seção 18.12 de `economy`). Ninguém a recompra, então cada venda tira do mercado um dinheiro que não volta.

## 2. O que este PR muda e como foi conferido

- `data/economy/recipes.json`: `only_if_profitable` em `cut_wood` e `mine_ore` (já valia para `smelt_metal`). Nenhum código novo. Nenhuma outra receita recebe a regra.
- Documentação do módulo atualizada e um teste novo que trava quais receitas têm a regra.
- Suíte completa verde com a mudança de dados (3.712 testes; as 8 pendentes já existiam), testes de referência e de economia (233 de 233), o teste novo à parte (o CI roda tudo no PR) e o soak de 90 dias com economia (semente 11): 138 vivos, comida nunca zerou, mesmo estado depois de salvar e recarregar.
- **Valores de referência (DEC-175): nenhum mudou**, então a autorização de regravação não foi usada. Os cenários gravados são curtos ou não têm economia de produção, e a regra não os alcança.
- Revisão independente: aprovada com a ressalva do cortador de madeira de A (seção 5).

O estado final das corridas do medidor muda, como esperado: com a regra, muda quem produz e quem recebe desde os primeiros dias; com a espada, o preço da peça e o consumo de metal.

| Corrida (60 dias) | Hoje | Só a regra | Regra + espada |
|---|---|---|---|
| ferreiro, semente 1 | `a16184f9f986` | `f6fb2187d98e` | `07abe98cef73` |
| ferreiro, semente 2 | `1ce4e93f0902` | `2580ef124ad7` | `42bb6c79ab00` |
| ferreiro, semente 3 | `f3a82d53ab65` | `9dd033d100d0` | `74f7a6f5c1eb` |
| coletor, semente 1 | `29c54c315c11` | não rodado em 60 dias | `14d80dc12317` |
| coletor, semente 2 | `6bcad468ce04` | não rodado em 60 dias | `1b7b3257b6ff` |
| coletor, semente 3 | `1eeeb3ffaa64` | não rodado em 60 dias | `4c44e5a70940` |

## 3. O jogador: fabricação separada da coleta

Três jogadores automáticos, sem interface, 3 sementes, 60 dias de jogo (a 1x, 1 dia = 30 minutos reais). **Ferreiro**: forja espadas, compra metal sempre que tem dinheiro para uma peça (mesmo sem lucro) e só coleta quando não tem. **Coletor**: corta e minera para vender. **Ferreiro estrito**: nunca coleta e só fabrica se a venda da peça pagar o metal naquele momento.

| Semente | Cenário | Ofício acumulado (d40 / d60) | Coleta acumulada (d40 / d60) | Metal comprado até d60 | Pior momento do ofício | Caixa (d40 / d60) | Em estoque no d60 | Profissional |
|---|---|---|---|---|---|---|---|---|
| 1 | hoje | −5.013 / −9.471 | +4.940 / +9.442 | 16.491 | −9.471 | 27 / 71 | 117 | dia 60: 29,0 h ativas (76% andando), 1,0 h esperando |
| 1 | só a regra | −3.403 / −4.879 | +3.335 / +4.790 | 12.859 | −4.879 | 32 / 11 | 210 | dia 58: 29,0 h ativas (75% andando), 0,0 h esperando |
| 1 | regra + espada | +2.900 / +3.468 | +138 / +552 | 14.632 | −96 | 3.138 / 4.120 | 129 | dia 27: 13,5 h ativas (81% andando), 0,0 h esperando |
| 2 | hoje | −4.926 / −9.722 | +4.857 / +9.641 | 15.872 | −9.722 | 31 / 19 | 165 | não chega em 60 dias (nível 24) |
| 2 | só a regra | −3.782 / −5.665 | +3.716 / +5.666 | 13.885 | −5.665 | 34 / 101 | 83 | dia 56: 28,0 h ativas (75% andando), 0,0 h esperando |
| 2 | regra + espada | +3.622 / +3.981 | +139 / +760 | 15.319 | −96 | 3.861 / 4.841 | 69 | dia 27: 13,5 h ativas (81% andando), 0,0 h esperando |
| 3 | hoje | −4.814 / −8.666 | +4.715 / +8.578 | 15.296 | −8.666 | 1 / 12 | 102 | não chega em 60 dias (nível 24) |
| 3 | só a regra | −3.459 / −5.197 | +3.390 / +5.169 | 13.117 | −5.197 | 31 / 72 | 99 | dia 57: 28,5 h ativas (75% andando), 0,0 h esperando |
| 3 | regra + espada | +3.801 / +4.190 | +184 / +602 | 14.010 | −96 | 4.085 / 4.892 | 357 | dia 25: 12,5 h ativas (80% andando), 0,0 h esperando |

Com o pacote, o ferreiro faz uma única coleta no primeiro dia (138 moedas, 28 gastas em ferramenta) e depois vive da fabricação até depois do dia 30. O pior momento acumulado do ofício é de 96 moedas, menos do que as 100 iniciais. Hoje a coleta sustenta o prejuízo da fabricação o tempo todo.

O **ferreiro estrito** não se sustenta: hoje não fabrica nada, com o pacote faz 3 espadas (+28) e para, porque o metal fica caro demais para o preço da espada comum. O caminho viável exige aceitar fabricar perto do zero a zero no começo.

| Semente | Hoje: caixa (d40 / d60) | Com a regra: caixa (d40 / d60) |
|---|---|---|
| 1 | 1.975 / 2.426 | 2.279 / 2.643 |
| 2 | 1.982 / 2.427 | 2.253 / 2.617 |
| 3 | 1.956 / 2.387 | 2.314 / 2.660 |

A espada não muda nada para o coletor, então a coluna "com a regra" vale para os dois PRs. Coletar é viável desde o primeiro dia, sem capital, hoje e com a regra.

## 4. O mundo

Faixas entre as 3 sementes. Com o ferreiro:

| Medida | hoje: d40 | regra: d40 | regra+espada: d40 | hoje: d60 | regra: d60 | regra+espada: d60 |
|---|---|---|---|---|---|---|
| Caixa do mercado A | 3 a 5 | 0 a 1 | 1 a 5 | 0 a 3 | 23 a 71 | 1 a 8 |
| Caixa do mercado B | 3.392 a 4.018 | 3.677 a 3.863 | 0 a 3 | 2.061 a 2.782 | 2.501 a 2.721 | 49 a 52 |
| Caixa do mercado C | 4.711 a 5.043 | 3.443 a 3.553 | 0 a 2 | 2.951 a 3.397 | 1.510 a 1.945 | 2 a 78 |
| Dias sem nenhum metal à venda | 0 | 0 | 0 | 0 | 0 | 0 a 14 |
| Lenha produzida (acumulado) | 228 | 576 a 726 | 762 a 930 | 228 | 816 a 876 | 882 a 1.146 |
| Minério produzido (acumulado) | 156 a 196 | 36 a 60 | 732 a 760 | 156 a 196 | 36 a 60 | 740 a 772 |
| Metal produzido (acumulado) | 399 a 486 | 498 a 510 | 555 a 573 | 612 a 687 | 732 a 747 | 558 a 588 |
| Ferramentas à venda | 84 | 60 a 62 | 55 a 56 | 78 a 79 | 47 a 49 | 37 a 40 |
| Pão produzido (acumulado) | 432 a 456 | 408 a 456 | 426 a 516 | 432 a 456 | 408 a 456 | 426 a 516 |
| Pão à venda | 126 a 148 | 135 a 146 | 138 a 268 | 126 a 148 | 135 a 146 | 138 a 268 |
| Menor estoque de pão no período | 126 a 148 | 135 a 146 | 138 a 228 | 126 a 148 | 135 a 146 | 138 a 228 |
| Mortes | 0 | 0 | 0 | 0 | 0 | 0 |
| Locais de produção com menos de 10 moedas (de 14) | 12 | 10 | 9 | 13 | 11 | 10 a 11 |
| Moedas com os moradores | 9.671 a 10.136 | 10.315 a 10.967 | 10.793 a 12.748 | 11.921 a 12.540 | 13.581 a 13.765 | 10.280 a 12.486 |

Primeiro dia em que cada mercado fica com menos de 50 moedas (até o dia 60): hoje: A no dia 15 a 17; regra: A no dia 14; regra+espada: A no dia 4 a 5, B no dia 35 a 36, C no dia 19 a 22.

Com o coletor:

| Medida | hoje: d40 | com a regra: d40 | hoje: d60 | com a regra: d60 |
|---|---|---|---|---|
| Caixa do mercado A | 2 a 16 | 4 a 5 | 8 a 21 | 11 a 19 |
| Caixa do mercado B | 3.506 a 3.665 | 3.092 a 3.224 | 2.108 a 2.393 | 1.684 a 1.779 |
| Caixa do mercado C | 1.854 a 2.028 | 1.972 a 2.019 | 366 a 484 | 331 a 380 |
| Dias sem nenhum metal à venda | 0 | 0 | 0 | 0 |
| Lenha produzida (acumulado) | 222 | 72 | 222 | 72 |
| Minério produzido (acumulado) | 108 | 28 | 108 | 28 |
| Metal produzido (acumulado) | 36 | 30 | 36 | 30 |
| Ferramentas à venda | 82 | 64 a 65 | 80 a 81 | 63 a 64 |
| Pão produzido (acumulado) | 414 a 432 | 318 a 366 | 414 a 432 | 318 a 366 |
| Pão à venda | 145 a 154 | 147 a 151 | 135 a 145 | 147 a 151 |
| Menor estoque de pão no período | 145 a 154 | 147 a 151 | 135 a 145 | 147 a 151 |
| Mortes | 0 | 0 | 0 | 0 |
| Locais de produção com menos de 10 moedas (de 14) | 13 | 12 a 13 | 13 a 14 | 14 |
| Moedas com os moradores | 11.976 a 12.104 | 11.984 a 12.242 | 14.383 a 14.585 | 14.782 a 15.001 |

Primeiro dia em que cada mercado fica com menos de 50 moedas (até o dia 60): hoje: A no dia 26 a 28; com a regra: A no dia 29 a 31.

## 5. Os pontos pedidos

- **Alimentos.** A padaria fica sem caixa perto do dia 10 **em todos os cenários, hoje incluído**, e não volta; dali em diante o pão vem do estoque e a comida, também da refeição de reserva. O pão à venda nunca zerou e ninguém morreu. Antes de a padaria parar, o total produzido muda com o cenário: menor com o coletor (318 a 366, contra 414 a 432 hoje, com o mesmo estoque à venda no dia 40) e sem direção fixa com o ferreiro. Não há recuperação do pão em nenhum cenário: é um problema anterior a este pacote e continua aberto.
- **Ferramentas.** A ferramentaria para nos primeiros dias em todos os cenários e as ferramentas vêm do estoque. Com a regra ele cai mais depressa (no dia 60, 47 a 49 com o ferreiro e 63 a 64 com o coletor, contra cerca de 80 hoje), porque o local parado continua comprando e gastando manutenção. No ritmo medido, a ferramenta pode faltar depois do dia 100 (estimativa, não medido).
- **Lenha e minério.** Hoje os cortadores e a mina quebram cedo e não voltam. Com a regra, esperam quando o mercado está cheio e produzem quando falta. Teste direto: o coletor vende até o dia 20 e para; os cortadores, parados enquanto ele abastecia, voltam a cortar (72 no dia 20, 588 no dia 40, 972 no dia 60). Hoje, no mesmo teste, a produção fica parada em 222 desde o dia 10.
- **Metal.** Com a espada nova o metal volta a faltar depois do dia 47 em 2 das 3 sementes. O mercado de C fica sem dinheiro, a fundição (que só produz quando a venda paga) para perto do dia 40 e o estoque acaba. Só com a regra não falta metal.
- **Salários.** Ferreiro, semente 1, dias 1 a 40: os locais pagam 9.806 com o pacote (5.538 hoje) e os postos de guarda e estalagem recebem 7.074 (10.286 hoje), porque mercado sem dinheiro não paga a folha. Coletor: 2.450 nos locais (3.364 hoje) e 12.326 nos postos (12.144 hoje). Local parado pela regra não paga ninguém.
- **Solvência.** A maioria dos 14 locais continua sem caixa em todos os cenários (tabelas da seção 4). A regra adia a quebra da mina e dos cortadores, mas não a impede se a demanda sumir.
- **Capacidade de recuperação.** Comprovada para a lenha. A mina produz enquanto há ferreiro; sem demanda por algumas semanas (no teste, o caixa zera antes do dia 40), gasta o caixa em manutenção parada e, **com o caixa zerado, não paga a folha para voltar**.
- **Manutenção dos locais parados: é preciso corrigir.** Menor solução: local parado por não compensar não compra nem consome manutenção (duas condições em `production_book.gd`). Medido em cópia (com a espada): mina, cortadores e fundição guardam o caixa e a eficiência alta, e o estoque de ferramentas do ferreiro termina o dia 60 em 82, contra 40. Custo: o ferreiro termina o dia 40 com 300 a 500 moedas a menos e, com o coletor, o mercado de C termina o dia 60 mais baixo (69 contra 365), porque o local deixa de comprar. **Não está neste PR**: muda o comportamento da regra e precisa de autorização.
- **Limite do corte de madeira de A** (revisão independente): são 10 trabalhadores para 1 lote por hora (folha 20) e o mercado paga 18 pelo lote ao valor-base. Só volta a cortar com a madeira mais cara e, na eficiência mínima, não compensa a preço nenhum. A correção da manutenção evita que ele chegue à eficiência mínima parado.

## 6. Dinheiro

### 6.1 Por onde anda

| Caminho do dinheiro (ferreiro, semente 1, dias 1 a 40) | Hoje | Regra + espada |
|---|---|---|
| Mercados → locais (compra da produção) | 12.477 | 22.486 |
| Mercados → moradores (folha dos postos) | 10.286 | 7.074 |
| Mercados → jogador (peças) | 4.860 | 16.500 |
| Mercados → jogador (material) | 4.968 | 166 |
| Mercados → comerciantes | 6.397 | 6.651 |
| Moradores → mercados (lenha e pão) | 14.073 | 12.052 |
| Jogador → mercados (material) | 9.901 | 13.628 |
| Locais → mercados (insumo e manutenção) | 8.954 | 12.540 |
| Comerciantes → mercados | 6.124 | 5.660 |
| Locais → moradores (salário) | 5.538 | 9.806 |

O dinheiro sai dos mercados para os locais (o que não volta em insumo vira salário), para os postos e para o jogador, e volta pouco: os moradores recebem mais do que gastam e o jogador não tem em que gastar. Caminhos previstos e ainda sem efeito: instrutor (preço nos dados, nada cobra), contratos de encomenda (desligados), conserto e desgaste (sem combate, nada desgasta; a ferramenta não gasta), impostos (não existem).

### 6.2 O que foi testado contra o esgotamento

| Ferreiro, semente 1, dia 60 | Mercados A / B / C | Dias sem metal | Dias sem pão à venda | Peças vendidas | Ofício acumulado | Caixa do jogador | Profissional |
|---|---|---|---|---|---|---|---|
| Regra + espada, sem mais nada | 1 / 49 / 78 | 14 | 0 | 295 | +3.468 | 4.120 | dia 27 |
| + moradores compram tecido | 8 / 4.842 / 12 | 34 | 0 | 248 | +1.598 | 4.114 | dia 24 |
| + moradores pagam a refeição | 0 / 18 / 54 | 0 | 37 | 427 | +8.603 | 9.042 | dia 19 |
| + manutenção parada não cobra | 1 / 45 / 2 | 0 | 0 | 283 | +2.927 | 3.445 | dia 27 |
| + contribuição de 1 moeda/dia | 14 / 50 / 11 | 0 | 0 | 334 | +5.656 | 6.649 | dia 24 |
| + contribuição de 2 moedas/dia | 57 / 54 / 71 | 0 | 0 | 368 | +6.989 | 7.667 | dia 23 |
| + procura de 2 peças/dia por mercado | 38 / 21 / 30 | 0 | 0 | 253 | +1.207 | 2.744 | dia 47 |
| + procura 2 e contribuição 1 | 55 / 30 / 41 | 0 | 0 | 279 | +2.107 | 3.307 | dia 42 |
| + procura 1 e contribuição 1 | 15 / 1.067 / 2.925 | 0 | 0 | 170 | −539 | 746 | não |

**Nenhum teste deu as duas coisas ao mesmo tempo:** fabricação rentável e os três mercados com dinheiro até o dia 60.

- **Tecido** e **refeição paga:** descartados. No primeiro o metal passa a faltar; no segundo o pão some das prateleiras.
- **Manutenção parada:** não segura o dinheiro (serve aos produtores, seção 5).
- **Contribuição dos moradores:** só adia. O que volta ao mercado vira venda do jogador.
- **Procura limitada de peças:** com 2 por mercado por dia, adia (B no dia 41, C no 57) e o ferreiro só chega a Profissional no dia 47. Com 1 por dia (e a contribuição), B e C aguentam, mas o ferreiro passa a perder dinheiro.

### 6.3 Proposta mínima

O dinheiro do jogo é fixo: nada é criado. Se o jogador só junta, os mercados secam, mais cedo ou mais tarde, e os ajustes acima só mudam a velocidade. Para o ciclo continuar, o jogador precisa **gastar de forma recorrente** uma parte parecida com o que ganha. Com o pacote, o ferreiro junta de 67 a 80 moedas por dia de jogo (o coletor, cerca de 40), e o instrutor devolve no máximo 1.600, uma vez.

Em ordem:
1. Integrar a regra da mina e da lenha (este PR) e corrigir a manutenção dos locais parados.
2. Implementar o instrutor pela P26 (cobrança aprovada; detalhes na seção 7).
3. Escolher o primeiro gasto recorrente do jogador. Sugestão: a ferramenta de coleta e de forja gastar e ser recomprada no mercado. Arthur adiou as ferramentas em 07/12 até fechar o primeiro ciclo; estas medições mostram que, sem um gasto recorrente, o ciclo não fecha. **Ainda não medido.**
4. Só então juntar a espada, medindo o conjunto, com ou sem a contribuição dos moradores (um imposto simples, do tipo que a DEC-164 deixa para a Fase 4).

Mais adiante, a peça precisa de um comprador final (a loja que guarda e revende já está no backlog).

## 7. Instrutor: aditivo para revisão (P26), nada implementado

**Hoje.** Cada receita de armadura se aprende de dois jeitos (DEC-243): de graça ao chegar ao patamar (leve no Profissional, nível 25; pesada no Mestre, nível 60) ou antes, com um instrutor (400 e 1.200 moedas, já nos dados). A regra de aprender existe no módulo do personagem, mas nada a chama: não há botão, ela não cobra e não pede nível.

**O que a aula entrega.** Ela antecipa a receita, e a receita mais difícil ensina muito mais:

| Caminho até Profissional | Peças fabricadas | Metal (com a espada de 2) |
|---|---|---|
| Só espada | 228 | 456 |
| Aula da leve no nível 22 (limite de 3 níveis) | 87 espadas + 7 armaduras = 94 | 202 |
| Aula da leve no nível 0 (sem limite, como os dados permitem hoje) | 26 armaduras | 104 |

Sem limite de nível, pagar compra o título quase sem prática.

| Item | Proposta |
|---|---|
| Requisito | Ensina só quem está a até 3 níveis do patamar da receita (leve: nível 22; pesada: 57). Receita já conhecida é recusada (regra atual). |
| Quem ensina | Artesão em horário de trabalho (escopo da P26). |
| Quem recebe | A oficina (local de produção) onde o artesão trabalha, e não a pessoa: o morador quase não gasta o que acumula. |
| Registro | Motivo novo `instruction` no livro-caixa; transferência do jogador para a oficina junto com o aprendizado (os dois ou nenhum). Nada é criado nem destruído. |
| Como volta a circular | A oficina compra insumo e manutenção no mercado do povoado e paga salário. |
| Preço | 400 e 1.200 (aprovados; sujeitos à calibração). |
| Quando o jogador pode pagar | Com o pacote, o ferreiro passa de 400 no dia 3 e de 1.200 entre os dias 14 e 16: o limite é o nível, não o dinheiro. Hoje o ferreiro nunca chega a 400. |
| Tela | Painel mínimo no artesão ("Aprender X por Y moedas?"), da frente de interface. |

**Dois problemas que a cobrança não resolve:**
1. **Armadura dá prejuízo.** A leve vende por 35 (comum) ou 70 (bem feita) e gasta 4 de metal (cerca de 96 moedas). Ela também não protege: o combate não está no jogo principal. A ideia aberta na P22 (leve com 2 de metal, pesada com 4) daria +22 e +79 por peça; não foi medida nem alterada.
2. **A aula da pesada fica fora de alcance.** Com o limite de 3 níveis ela pede o nível 57, e a leve só ensina de verdade até perto do 45. A P22 propõe Mestre no 45. Não precisa decidir para o primeiro ciclo.

O instrutor devolve no máximo 1.600 moedas por jogador, uma vez. **Não resolve o dinheiro dos mercados.**

## 8. Os oito critérios do ciclo, com a regra e a espada juntas

| Critério | Até o dia 40 | Até o dia 60 |
|---|---|---|
| 1. Coleta viável | Atingido | Atingido |
| 2. Produção de matéria-prima | Atingido: mina e cortadores produzem quando há procura | Atingido com ressalva: a mina quebra se a procura sumir (manutenção) |
| 3. Metal disponível | Atingido | **Regressão:** falta em 2 de 3 sementes a partir do dia 47 |
| 4. Fabricação rentável | Atingido | No acumulado sim, mas quase para: só 11 a 13 espadas entre os dias 40 e 60 |
| 5. Mercados compram e vendem | **Não** (regressão) | **Não** |
| 6. Aprendizado e progressão | Profissional nos dias 25 a 27; instrutor sem ação nem tela | Igual |
| 7. Reinvestimento | Não: o jogador não tem em que gastar | Não |
| 8. Continuar além do estoque e do dinheiro iniciais | Não comprovado: pão e ferramenta vivem de estoque | Não |

## 9. O que falta para o primeiro ciclo jogável

1. **Dinheiro dos mercados** (o principal): peça sem comprador final e jogador sem gasto.
2. **Instrutor:** nada cobra, nada ensina e não há tela (P26).
3. **Armadura:** dá prejuízo e ainda não protege (o combate não está no jogo principal).
4. **Manutenção dos locais parados:** quebra a mina quando a procura some.
5. **Padaria e ferramentaria** param nos primeiros dias (anterior a este pacote).
6. **Metal** depois do dia 47 com a espada nova (decorre do item 1).

## 10. Decisões que dependem de Arthur

1. **Espada (#365):** continuar segura até existir um gasto recorrente (recomendado) ou entrar agora como etapa. O caminho até Profissional cabe antes de os mercados secarem (dia 25 a 27, contra o dia 35 de B), mas o esgotamento e a falta de metal vêm em seguida.
2. **Manutenção dos locais parados:** autorizar a correção em PR próprio, com a regravação de referências se alguma mudar (recomendado).
3. **Ferramentas:** antecipar a medição do desgaste e da recompra, adiados em 07/12 (recomendado: só medir primeiro).
4. **Instrutor:** aprovar o limite de 3 níveis e a oficina como quem recebe (seção 7).

A integração da regra deste PR segue o pedido de 10/12: com o Maestro, depois da validação.

## Limites desta medição

Jogadores automáticos, que andam, coletam, fabricam e vendem por regra fixa: não substituem um teste humano. Três sementes e no máximo 60 dias: **a sustentabilidade de longo prazo não está comprovada**. Os testes da seção 6.2 usam uma semente.
