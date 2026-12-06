# Régua da economia sustentável e primeiros experimentos (06/12/2026)

## Em linguagem simples (para Arthur)
- **O que é "economia sustentável" para quem joga:** o mundo segue vivo **sem o jogador**. Roceiros, moleiros e padeiros continuam produzindo e vendendo; os mercados sempre têm dinheiro para comprar o que lhes vendem; os funcionários dos postos de serviço recebem; e as pessoas **pagam** pela comida em vez de recebê-la de graça.
- **Nada nasce do nada:** dinheiro e bens só mudam de mão; o total é o do começo do jogo (21.520 moedas) e nenhum "conserto" pode inventar moeda ou material.
- **E o jogador cabe nele:** vende o que produz sem ouvir "o mercado está sem dinheiro", compra o que precisa e vira profissional em 6 a 10 horas de jogo (a sua meta), não em semanas.
- **Como saberemos:** uma **régua de 10 testes** (seção 2); 9 já se medem hoje e o 10º (o jogador) depende de um jogador-robô. Só "passa" quem vence **todos**, por 90 dias, em 3 mundos sorteados diferentes e, no fim, sem a comida grátis provisória. A própria régua foi testada: um mundo artificial montado só para isso passa, e 12 defeitos plantados reprovam cada um o seu teste (seção 2.1).
- **Onde estamos (medido; nada foi rodado de novo):** o jogo de hoje reprova **6 dos 9** testes; a versão experimental (regras A, B, F, G e H) reprova **8**. Não é defeito escondido: o dinheiro **fica parado** em mãos que não o devolvem (hoje, com os moradores; na versão experimental, nos locais de produção) e falta para os mercados e para os postos.
- **O que mudou no jogo:** nada. É medição e proposta; nenhuma regra, dado ou arquivo protegido foi tocado.
- **O que peço a você:** dizer se esta régua descreve o que você chama de "economia que funciona sozinha". Os números (600 moedas, 7 dias, 10% ao dia...) são propostas minhas e você pode mudá-los.

**Estado: PROPOSTA da frente `lw-economia`; o Maestro revisa e Arthur valida.** Nada foi integrado nem simulado de novo: a linha de base vem de rodadas **já preservadas** de 05/12 (ramo `exp-comida-nao-integrar`) e nenhum dado, regra, teste, hash ou arquivo protegido mudou. Base `origin/main` `54d77168` (desde o `3f7b365` da delegação só mudou `docs/operacao/**`); custo adicional zero (Godot só `--headless`; Python da biblioteca padrão). Não repete a delegação (`docs/operacao/DELEGACAO_FRENTE_ECONOMIA.md`): traz só o que a seção 12 dela pede, a régua (P29), a medição que a calcula e a ordem dos primeiros experimentos. **[MEDIDO]** número de uma rodada · **[CONTA]** aritmética sobre números medidos · **[HIP]** hipótese · **[PROPOSTA]** valor que Arthur valida.

## 1. Em poucas linhas
- **A régua** tem 9 itens mensuráveis hoje, em 5 grupos, e um 10º do jogador (precisa do jogador-robô). Só passa se **todos** valerem em 90 dias × sementes 1 a 3; a prova final é **sem** o `FoodStub`.
- **Linha de base [MEDIDO]** (60 dias, sementes 1 a 3, nada novo rodado): o jogo de hoje (V0) reprova **6 dos 9**; as regras A, B, F, G e H (V3), **8 dos 9**; o veredito é o mesmo nas 3 sementes. A régua tem controle do instrumento (seção 2.1): um mundo artificial passa nos 9 itens e 12 defeitos plantados reprovam cada um o seu; **nenhum mundo do jogo passa ainda**.
- **Para onde foi o dinheiro [MEDIDO, a identidade fecha sem resíduo]:** em V0, 11,4 mil acumulam com os moradores (a comida é grátis, então a folha dos postos não volta); em V3, 8,97 mil acumulam nos locais (recebem 24,4 mil dos mercados e devolvem 15,5 mil) e o caixa dos comerciantes cai 1,5 mil. É a parte já medida do experimento 1.
- **Ordem (a da delegação):** E0 reproduzir o medidor no `main` · E1 dinheiro preso · E2 folha dos postos × caixa · E4 metal.
- **Maestro, 06/12:** OK com 3 ajustes, já incorporados (resumo para Arthur, controle positivo, E1 só depois do E0). Abro `eco-regua` (este documento e o script) e `eco-base` (E0); o diff das colunas novas do medidor vai antes do PR. Quem valida a régua (P29) é Arthur.

## 2. A régua (P29)
Passa quem satisfaz **todos** os itens, em 90 dias e nas sementes 1 a 3. Os dados saem de `tools/measure_economy`; os que precisam de coluna nova estão marcados.

| # | Grupo e item | Como se mede | Limiar **[PROPOSTA]** | Dado |
|---|---|---|---|---|
| 1 | Integridade | moeda (21.520) e bens conservados todo dia; mortes; saída idêntica na repetição | 100% dos dias; 0 mortes; idêntica | medidor (`money_ok`, `goods_ok`, `created`, `destroyed`, `dead`) |
| 2 | Solvência: mercados | caixa de cada povoado | ≥ 600 (20% do inicial) do dia 10 em diante **e** inclinação ≥ 0 nos últimos 30 dias | **coluna nova** (3): `peek_balance` do mercado, que o medidor já usa para somar `money_market` |
| 3 | Solvência: postos | horas-posto sem pagamento ÷ 144 (6 postos × 24 h) | ≤ 5% (média dos últimos 30 dias) | **coluna nova**: contar `WagesPaid` dos postos (evento que já existe) |
| 4 | Solvência: comerciantes | lucro realizado dos 6 comerciantes | variação em 90 dias ≥ 0 | medidor (`merchants_*`) |
| 5 | Dinâmica: locais | dias seguidos sem produzir, por local | nenhum > 7 (P29b, de 04/12) | **coluna nova** (2): eventos `ProductionStopped` e `ProductionResumed` (já existem) |
| 6 | Dinâmica: fundição | dias com lote de metal | ≥ 50% dos últimos 30 dias | medidor (`made_metal` por dia) |
| 7 | Dinâmica: circulação | movimentos do livro-razão por dia ÷ 21.520 (sem `game_start`) | ≥ 10% ao dia, média dos últimos 30 dias; **a calibrar no E1** | medidor (`led_*` por dia) |
| 8 | Dinâmica: dinheiro parado | variação de cada classe de dono em 30 dias; parte dos locais | ≤ 5% do total por classe; locais ≤ 25% (o dobro dos 13% da partida); **a calibrar no E1** | medidor (`money_*`) |
| 9 | Moradores | refeições pagas ÷ refeições, com o `FoodStub` ligado | ≥ 90%: sinal de que o `FoodStub` pode sair | hoje só na bancada (ver seção 5) |
| 10 | Jogador | venda recusada por falta de caixa; horas ativas até Profissional | < 5% das tentativas; 6 a 10 h (meta de Arthur), sem espera de semanas | jogador-robô (depois; depende da ponte) |

- **Etapas:** **A** com `FoodStub` (o jogo de hoje): itens 1 a 9. **B** sem `FoodStub` (a prova final): itens 1 a 8 e 10; o 9 passa a ser 0 mortes (item 1). **C** (depois): choques (colheita ruim, bens estragados, rota cortada, fundição fora) e dinheiro inicial diferente; recuperar 90% da tendência em até 15 dias **[HIP: prazo a definir]**.
- **Um item sozinho engana:** um mundo morto e estável passa no 8 (V0). Por isso a régua é um conjunto, e um ajuste que a faça passar sem consumo real aparece nos itens 3, 7 ou 9.
- **Origem dos limiares:** 600 e 7 dias vêm da proposta de 04/12 (`escopo-implementacao-economia-04-12.md`, P29b). Os demais (10%, 5%, 25%, 95%, 50%, 90%) são novos; **10% e 25% se calibram no E1**.

### 2.1 Controle do instrumento (positivo e negativos)
Antes de confiar num "falhou", a régua precisa provar que também sabe ler "passou" e que cada item reprova pelo motivo certo. `regua.py --autoteste` faz isso sem ler arquivo e só sai com código 0 se acertar tudo:
- **Controle positivo (artificial):** um mundo estacionário montado à mão: 21.520 moedas como na partida, circulação em ciclo fechado (16,2% ao dia; cada classe paga exatamente o que recebe), 14 locais com lote em 5 de cada 7 dias, mercados em 3.000, 4 de 144 horas-posto sem fundo e toda refeição paga. Deve passar nos **9 itens** e fechar a identidade de fluxos com **resíduo 0**.
- **Controles negativos:** 12 defeitos plantados, um por condição de cada item (1: conservação quebrada, um morador morto · 2: mercado B com 500, mercado C perdendo 10 por dia · 3: postos sem fundo em 28% das horas · 4: comerciantes −300 · 5: um local 11 dias parado · 6: fundição com lote em 33% dos dias · 7: circulação de 3,2% ao dia · 8: locais com 28% do dinheiro, uma classe derivando 7% em 30 dias · 9: refeições pagas em 80%). Cada um deve reprovar **só** o seu item.
- **Resultado [MEDIDO, 06/12]:** 14 de 14 verificações certas (2 positivas e 12 negativas). Com um limiar sabotado de propósito (piso dos mercados em 3.500), o autoteste acusa o erro e sai com código 1: ele não é vazio.
- **O que isso não é:** o mundo artificial **não é solução**, nem referência de calibragem, nem valor para o jogo; nenhum número dele é usado fora do `--autoteste`. Prova só que o instrumento sabe dizer "passou" e "falhou" pelo motivo certo. Que o jogo tenha um caminho até lá é o que o E2 e os seguintes investigam.

## 3. Linha de base [MEDIDO]
Rodadas preservadas de 05/12 (bancada `medir_comida.gd`; 60 dias; sem jogador, sem choque; `FoodStub` ligado), calculadas por `docs/economia/experimentos/regua-06-12/regua.py` (janelas de 30 dias nos itens 3, 6, 7 e 9). Intervalos = menor e maior das 3 sementes.

| # | Item | V0: jogo de hoje | V3: regras A, B, F, G, H |
|---|---|---|---|
| 1 | Integridade | ok; 0 mortes; repetição da semente 1 idêntica | ok; 0 mortes |
| 2 | Mercados | **falha**: A cai a 1 no dia 10; C chega a 0 até o dia 30; B sobe a cerca de 4 mil no dia 10 e zera entre os dias 30 e 40; no dia 60, 0 a 5 em todos | **falha**: A com mínimo de 521 a 536; B cai 65 a 66 por dia (3.133 a 3.277 no dia 60); C com mínimo de 492 a 600 |
| 3 | Postos pagos | **falha**: 97% a 98% das horas sem pagamento | **falha**: 46% a 47% |
| 4 | Comerciantes | ok: +299 a +327 | **falha**: caixa −1.508 a −1.561 (de 1.800) |
| 5 | Locais | **falha**: 14 de 14 parados mais de 7 dias | **falha**: 10 de 14 |
| 6 | Fundição | **falha**: 0% dos últimos 30 dias (só roda no início) | **falha**: 0% |
| 7 | Circulação | **falha**: 14% ao dia nos dias 1 a 10 e 0,1% nos últimos 30 | **falha**: 22% → 6% |
| 8 | Dinheiro parado | ok na régua, mas 90% do dinheiro (19,3 mil) está com os moradores | **falha**: locais retêm 55% (deriva de 14% em 30 dias) |
| 9 | Refeições pagas | **falha**: 0% | **falha**: 43% |
| | **Reprovados** | **6 de 9** | **8 de 9** |

**Para onde foi o dinheiro** (semente 1, dias 1 a 60; `regua.py --fluxos`; a variação do saldo de cada classe = entradas − saídas, **resíduo 0** nas duas):

| Classe | V0: entradas / saídas / variação | V3: entradas / saídas / variação |
|---|---|---|
| Moradores | 17.065 / 5.627 / **+11.438** | 41.310 / 43.988 / −2.678 |
| Locais | 5.565 / 8.313 / −2.748 | 24.418 / 15.452 / **+8.966** |
| Mercados | 14.240 / 23.237 / −8.997 | 55.060 / 59.840 / −4.780 |
| Comerciantes | 4.177 / 3.870 / +307 | 5.526 / 7.034 / −1.508 |

- **V0:** o dinheiro sai dos mercados e dos locais e **para com os moradores**: eles recebem 17,1 mil de salário (13,5 mil dos postos) e gastam 5,6 mil, porque quase toda refeição é grátis.
- **V3:** a comida paga traz o dinheiro de volta aos mercados (44,0 mil), mas dos 24,4 mil que os mercados pagam aos locais só voltam 15,5 mil (salários 11,4 mil e insumos 4,0 mil): **8,97 mil ficam retidos nos locais**, e nas rodadas nenhum outro fluxo sai deles. O caixa dos comerciantes cai porque compram 7,0 mil e vendem 5,5 mil **[HIP: parte pode estar em mercadoria sem vender; o lucro realizado do medidor oficial separa as duas coisas]**.
- Em V3, A e C não zeram porque a regra F deixa os postos sem pagamento quase metade das horas (item 3); por desenho dela, não por circulação nova.

**Limites:** 60 dias (a régua pede 90); a base do ramo está 46 a 111 commits atrás do `main` (o E0 confere no `main`); só a semente 1 de V0 tem repetição própria (V3 nas 3 sementes dá CSV idêntico nas repetições do J, segundo `consumo-06-12/RESULTADO.md`).

## 4. Os primeiros experimentos (ordem da delegação)
Rito de cada um: hipótese, script, sementes 1 a 3, horizontes 30, 60 e 90 dias, tabela de uma página e recomendação em `RESULTADO.md`; Godot só `--headless < /dev/null`; conservação conferida em toda rodada; `data/**`, hashes e arquivos protegidos intactos; um subagente por vez.

- **E0, reproduzir o medidor no `main`** (passo 2 da delegação). Worktree `eco-base` de `origin/main`, `godot --headless --import`, `tools/measure_economy --days 60 --seed 1`. *Aceite:* reproduz a seção 2 da delegação (caixa de A em 1 por volta do dia 10; cerca de 19,3 mil com os moradores; 0 de 14 locais produzindo no dia 60) com diferença ≤ 5%; se diferir, parar e explicar antes do E1. Custo: 1 rodada mais a importação.
- **E1, onde o dinheiro fica preso** (hipótese 1; só medição). **Portão:** só começa depois que o E0 reproduzir o resultado preservado de 05/12 (≤ 5%); se não reproduzir, paro e explico a diferença antes. Mapa de fluxos por par de donos e motivo, dia a dia, de 0 a 90, em V0 e V3, sementes 1 a 3. **Os dias 0 a 60 da semente 1 já estão na seção 3**; faltam as sementes 2 e 3 (saem dos CSV preservados, sem rodar nada) e os dias 61 a 90 (6 rodadas: V0 no `main`, V3 no ramo da bancada, onde as regras existem). *Pergunta:* qual classe acumula, quando e por qual fluxo, e qual fluxo **não tem volta**. *Aceite:* identidade fecha (±2 moedas) e toda moeda parada tem origem e destino nomeados; calibra os limiares de 10% e 25%. Nenhuma regra muda.
- **E2, folha dos postos × caixa dos mercados** (hipótese 2, P16). Braços: hoje · K1 (só as horas de serviço) · F (só o excedente acima de 600) · "outra fonte" (definida pelo E1: só pode vir da classe que acumula, e isso é decisão de Arthur: tributo, dono do lucro ou fim do `FoodStub`); × V0 e V3 × 3 sementes × 90 dias. Mede os itens 2, 3, 4, 7 e 8 e **que parte da folha volta pelas compras de comida**. *Aceite:* um braço só "passa" se cumprir os itens 2 **e** 3 juntos; F cumpre o 2 reprovando o 3, e isso fica escrito, para o ajuste não esconder o problema.
- **E4, metal** (hipótese 4), depois do E2. A fundição de C só roda nos primeiros dias (V0 e V3) e o caixa de C fica em cerca de 0 (V0) ou 500 (V3). Separar três causas **[HIP]**: (a) caixa do mercado de C, (b) valor da hora (em V3 o metal vale 2 contra salário 6) e (c) falta de comprador (só o jogador forja; não há ofício de ferreiro). Uma por vez, em cópia; mede o item 6 e alimenta a progressão (P22).
- **Depois dos três:** V0 com o consumo J (lacuna: o J só rodou em V3; 12 rodadas) · fluxo agregado (P7 e P9, com moradores gastando e o caixa dos mercados corrigido) · progressão (P22) com o jogador-robô · etapa C (choques).

## 5. O que entrego e como
- **Entrega 1:** este documento, `regua.py` (com o `--autoteste`) e o `RESULTADO.md` da linha de base, em `eco-regua` (só `docs/economia/**`; PR de documentos, classe 1: o Maestro confere o CI e integra).
- **Colunas novas no fim do `tools/measure_economy`** (aditivas; o teste do medidor ganha asserts e nenhum é afrouxado; o diff vai antes do PR; sem mexer em `src/` nem em hash): caixa por povoado (3), locais parados por dias (2) e horas de posto sem pagamento (1), pelos eventos `ProductionStopped`, `ProductionResumed` e `WagesPaid` (padrão do `MerchantCells`).
- **Fora desse PR:** refeições pagas × grátis (item 9). A bancada obtém isso com contadores `ExpFlags` em 11 arquivos de `src/sim/{economy,npc}`; o medidor oficial precisaria de um contador mínimo em `src/sim/npc` (área do Maestro). Proponho manter o item 9 só na bancada até o Maestro decidir.

## 6. Riscos e o que não foi verificado
- **Nenhum mundo do jogo passa a régua** (o artificial do controle passa por construção e só prova o instrumento). Se depois do E2 nenhum braço passar, o resultado é um **achado estrutural**, não uma falha (delegação: mostrar o problema como ele é); a saída pode ser decisão de projeto de Arthur (dimensionar vagas, dono ou tributo do lucro, fim do `FoodStub`).
- Os limiares novos são propostas; 10% e 25% dependem do E1. A linha de base é de 60 dias e de uma base antiga; a régua pede 90 dias no `main`.
- O item 10 depende do jogador-robô (ponte, área do Maestro). O fim do `FoodStub` pede o código do ramo `lw-094a-fim-do-foodstub-codigo`, fora do `main`.
- **Não rodei o Godot nesta entrega:** os números vêm das rodadas preservadas e das contas do `regua.py`. Do ramo `exp-renda-oportunidades` só li a lista de arquivos.
