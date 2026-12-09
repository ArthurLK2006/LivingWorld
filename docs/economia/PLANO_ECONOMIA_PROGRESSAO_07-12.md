# Economia e Progressão: direção, plano e decisões (07/12/2026)

Frente `lw-economia`. **Direção recebida de Arthur nesta sessão em 07/12/2026.** Isto é proposta: não altera contrato, regra, dado, save, roadmap, fila nem `DECISIONS`, e não amplia o v0.1.
Marcas: **[MEDIDO]** número de uma rodada · **[CÓDIGO]** lido no código · **[HIP]** hipótese · **[PROPOSTA]** depende da sua aprovação.

## Em linguagem simples
- Hoje, sem o jogador, a economia **trava no primeiro mês do jogo**: até o dia 21 as 10 cadeias de produção já fizeram o último lote, e o dinheiro vai quase todo para os moradores. Um dia do jogo dura 30 minutos na velocidade 1x. [MEDIDO]
- Em tempo normal, a maior parte das horas paradas é por **estoque cheio** (64% a 73% no jogo de hoje; quase nada que não seja comida é consumido). Isso sozinho seria só desaceleração. **O colapso é outra coisa:** produtores e mercados ficam sem dinheiro e, quando o estoque some, a produção de comida, lenha e minério não volta. [MEDIDO]
- Para quem joga, três coisas pesam: o **metal não se repõe** (a forja para por volta do nível 13), o **mercado fica sem caixa** e a **coleta quase não vende** depois do início. [MEDIDO em estudos anteriores]
- **Não precisamos de um sistema novo.** Livro-razão, preços, produção, encomendas, comerciantes, coleta, forja, proficiência e salvamento já existem. Falta um conjunto pequeno de regras e de calibração (seção 5).
- Testei jeitos de o dinheiro não ficar preso. Uma **reserva no caixa dos mercados** mantém dinheiro para comprar de você (medido ainda sem jogador) e é uma mudança pequena. Fazer o mundo **se recuperar de um choque** pediu um pacote maior de regras, que ainda quebra os comerciantes: por isso não proponho integrá-lo agora.
- Preciso de 3 decisões suas (seção 9). Enquanto isso a frente segue em cópias: metal e renda inicial do jogador.

## 1. A direção recebida (resumo fiel)
- RPG sandbox com mundo vivo, não simulador econômico: a economia sustenta liberdade, progressão e patrimônio. Profundidade onde o jogador interage, simplicidade onde não.
- Economia híbrida: roda sozinha no tempo simulado; NPCs comuns simples, funcionais com responsabilidades, importantes com memória e autonomia; reaproveitar camadas e níveis de detalhe existentes.
- Moeda com fontes e destinos rastreáveis, sem reposição artificial. Preços dinâmicos e regionais. Comida com preço e consumo coerentes.
- Trajetórias livres e combináveis; evoluir muda o jeito de jogar (menos repetição). Sem teto de riqueza, sem progressão com o jogo fechado. 6 a 10 h até Profissional segue como **hipótese**.
- Estabelecimentos, funcionários e automação: direção futura, sem arquitetura especulativa.
- **P29 aprovada como instrumento inicial de diagnóstico e experimentação, com ressalvas** (valores numéricos seguem hipótese). O registro em `PENDENCIAS.md` é do Maestro.
- **Nenhuma mudança de regra está aprovada:** nada experimental é integrado, não há meta que obrigue toda empresa a produzir sempre, e implementar qualquer mudança econômica pede autorização própria (o Maestro informou que você confirmou isto a ele em 07/12). No resto do mundo, onde o jogador não interage, vale a agregação eficiente.
- O quadro de 24 diretrizes que acompanhou a mensagem é tratado como recomendação de apoio: **não virou DEC**.

## 2. Onde a economia está [MEDIDO]
Rodadas preservadas de 05/12 (bancada, 60 dias, 3 sementes; o V0 reproduz o `main` sem moeda de diferença, E0). **Choque** = no começo do dia 20, pão e grão zerados e lenha e minério cortados pela metade nos três mercados (o que está guardado nos locais não é tocado). Dinheiro por dono e por mercado: semente 1.

| Cenário | Depois do choque, nos dias 21 a 60 | Por que para |
|---|---|---|
| Jogo de hoje (V0) | **grão, pão, lenha e minério não voltam a ser produzidos** (só alguns lotes de grão e lenha no próprio dia 20; depois, no máximo um lote solto de lã e um de tecido) | produtores sem dinheiro (31 moedas ao todo) e mercados com 2, 2 e 1 |
| Comida paga por quem pode (V2) | **idem; o grão e o pão de A e B já tinham acabado antes do choque, e não voltam** | produtores sem dinheiro (41): pagam equipe para produzir com prejuízo |
| Produz só se compensa, folha do lote, posto pago com o que sobra, manutenção só em uso (V1) | **nenhum lote** | mercados de A e B com 0 e 3: não compram a produção e o estoque do local enche |
| As duas coisas juntas (V3) | **o grão volta** (572 a 675 lotes nas três sementes); o pão volta pouco (6 a 12 lotes; 103 a 137 pães no dia 50, para um alvo de 300). Lenha e minério seguem acima do alvo mesmo cortados: não precisavam ser produzidos | produtores com dinheiro, parados só por estoque cheio; o mercado de C fica com 16 moedas |

**Leitura:** só o cenário com as duas coisas escapou de morrer: o dinheiro voltar aos mercados **e** o produtor não quebrar produzindo com prejuízo (qual das quatro regras do segundo grupo é indispensável não foi isolado). Local parado com estoque cheio e dinheiro em caixa é desaceleração; parado sem dinheiro é colapso.

**Variações medidas hoje (mesmo choque, 3 sementes).** O estoque é o do dia 50, 30 dias depois; o caixa é o do dia 60. Em todas, lenha e minério ficam acima do alvo.

| Arranjo | Pão (% do alvo) | Grão | Mercados A / B / C (moedas) |
|---|---|---|---|
| V3, para comparar | 34% a 46% | 98% a 123% | cerca de 600 / 3.041 a 3.178 / 6 a 20 |
| V3 sem a F | 20% a 30% | 50% a 58% | 0 a 1 / 2.790 a 3.263 / 1 |
| V3 sem a F, posto pago só nas horas de trabalho (K1) | **66% a 73%** | 124% a 128% | 1.022 a 1.289 / 7.070 a 7.675 / 0 a 1 |
| V3 sem a F, excedente do produtor volta ao mercado (L) | 41% a 42% | 104% a 124% | 6 a 23 / 7.762 a 8.353 / 0 a 2 |
| V3 com a K1 (a última medição) | **66% a 76%** | 124% a 135% | 1.027 a 1.290 / 6.884 a 7.689 / 10 a 48 |

**Leitura:** nos arranjos medidos, o pão só volta a metade do alvo ou mais quando o posto é pago apenas nas horas de trabalho, com ou sem a reserva. Mesmo assim o mercado de C fica com poucas moedas depois do choque: o povoado não produz comida, e a reserva só segura a folha, não as compras.

## 3. Por que a moeda fica presa, e o que cada solução faz
**Causas** (jogo de hoje e com as regras experimentais; E1, 90 dias, semente 1):
1. **Os moradores recebem e quase não gastam.** Só compram comida, e hoje boa parte dela é de graça. No jogo de hoje terminam com 19.379 das 21.520 moedas. Entraram, líquido, 7.889 dos mercados (folha dos postos menos a comida que compraram) e 3.570 dos produtores (salários). [MEDIDO]
2. **O mercado só ganha o spread e paga os postos.** A folha dos 6 postos (720 por dia) é a maior saída, e hoje a maior parte não volta. [MEDIDO; estudo de 23/11]
3. **O produtor não tem em que gastar o lucro.** Com a comida paga, o dinheiro volta ao mercado, que paga os produtores; o que passa de salário e manutenção fica com eles (13.798 moedas, 64%, no dia 90). [MEDIDO]
4. **Quase ninguém consome o que não é comida.** O estoque enche, a produção para e os salários param. A folha que o mundo sustenta tem como teto o gasto final: comida mais manutenção (estudo de 23/11). [MEDIDO e HIP]
5. **O povoado C não produz comida** (só minério, metal e ferramenta) e quase nada disso tem comprador. Nos arranjos com comida paga e regras de produção os comerciantes quebram; sem uma reserva o mercado de C acaba, e depois de um choque fica quase vazio mesmo com ela. [MEDIDO o caixa; o caminho do dinheiro é HIP]

**Soluções comparadas** (nenhuma cria moeda; nenhuma está no jogo):

| Solução | Ataca | O que a medição mostrou |
|---|---|---|
| Pagar o posto só nas horas de trabalho (K1, opção B da P16) | 2 | adia, não resolve: o mercado esvazia mais devagar (A ainda fica abaixo de 100 moedas em 81% dos dias) e as 10 produções param do mesmo jeito |
| Pagar o posto só com o que sobra no caixa (F) | 2 | **mantém o caixa para a venda do jogador** (medido sem jogador): nenhum mercado ficou abaixo de 293 moedas em 90 dias (hoje: abaixo de 100 em 66% a 91% dos dias). Não mexe na produção, que para igual |
| Comida paga por quem pode (H) | 1 | depois do choque nada volta: os produtores quebram produzindo no prejuízo |
| Produzir só se compensa, folha do lote, manutenção só em uso (A, B, G, com F) | produtor no prejuízo | depois do choque nada volta: os mercados ficam sem dinheiro |
| H junto com A, B, F, G (V3) | 1 e prejuízo | o grão se recupera, o pão pouco (34% a 46%); o dinheiro se acumula nos produtores e os comerciantes quebram |
| **V3 com a K1** (A, B, F, G, H, K1; última medição) | 1, 2 e prejuízo | o melhor medido: pão e grão voltam e, em tempo normal, os três mercados seguem com dinheiro; depois do choque C fica com poucas moedas, os comerciantes quebram e os moradores terminam com pouco dinheiro |
| Consumo de bens que não são comida (experimentos já feitos) | 4 | não criou procura estável; a 6ª necessidade foi descartada por ora |
| **O excedente do produtor volta ao mercado (L, nova medição)** | 3 | não fecha o circuito: o excedente volta, mas se junta no mercado de B e nos moradores; A e C continuam sem caixa e os comerciantes quebram |
| Obras do povoado e contratos de entrega (C3 e C2 do estudo de 23/11) | 2 e 4 | não medidos; pela conta do estudo são ponte, não fonte |
| Impostos e tesouro (Fase 4, DEC-222 proposta) | 2 e 3 | não medido; fora da Fase 3 |

**Recomendação:** **não integrar o pacote maior agora.** O V3 com a K1 é o melhor arranjo medido e o candidato ao pacote da economia base (seção 7, linha 6). Antes de virar proposta de regra faltam: o mercado de C depois de um choque; os comerciantes quebrados; o dinheiro parado nos produtores (cerca de metade do total); os moradores quase sem dinheiro (cerca de 300 moedas somados no dia 90); e o teste com o jogador, que a sua condição de 05/12 pede. A única mudança que proponho antes disso é a reserva sozinha, para a sua venda (o caixa de A acaba por volta do dia 9): decisão 1.

### O E2 em resumo (folha dos postos)
Detalhe, tabelas e reprodução em `experimentos/e2-06-12/RESULTADO.md`.

- Nenhum braço passa no aceite do E2 (mercado com caixa **e** postos pagos), em nenhuma das 3 sementes.
- Hoje o mercado deve 720 moedas de salário de posto por dia (30 pessoas × 24 horas × 1 moeda) por um serviço que existe em 330 horas de trabalhador (o guarda segue a rotina, pago ou não); do 2º mês em diante quase não paga mais.
- Pagar só as horas de trabalho (opção B da P16) adia o problema. Segurar uma reserva de 600 (F) não passa no aceite, mas deixa os três mercados com dinheiro o tempo todo.
- Com as regras de produção e o posto pago só nas horas de trabalho, sem a reserva (V3 sem F + K1), os postos recebem 330, 311 e 242 moedas por dia nos três meses (100%, 94% e 73% do devido), e o mercado de C termina com 0 ou 1 moeda. Com a reserva junto (V3 com a K1): 330, 278 e 242 (o 2º mês piora), e C não esvazia em tempo normal (menor caixa: 508). Em moedas, o que mais pagou os postos entre esses foi o V3 sem F com a L (694, 526 e 447), que deixa A e C sem caixa.

## 4. A direção frente às decisões oficiais
| Tema da direção | O que já está decidido | Situação | Mexer quando |
|---|---|---|---|
| Mundo funciona sem o jogador; nada com o jogo fechado | DEC-002; decisão 35 das 38 (`decisions/0018`) | alinhado | não mexer |
| Híbrido: comuns simples, importantes profundos | DEC-035, 037; DEC-038 (proposta); no código, LOD S0/S1 e notáveis com memória e relações [CÓDIGO] | alinhado: "funcional" é um **papel** (ofício, serviço), não uma camada nova | não mexer |
| Consumo/população agregados | DEC-041: população agregada fora até necessidade medida | alinhado: contas agregadas por povoado cabem sem mexer nela (os NPCs continuam existindo); trocar indivíduos por população agregada **não recomendo** | só se o teste de carga (LW-179) pedir |
| Preço dinâmico e regional, sem venda ilimitada ao mesmo preço | DEC-150 (estoque sobre alvo, spread, profundidade), DEC-177 (teto de compra) | já atende [CÓDIGO] | não mexer |
| Alvo de estoque que reage à demanda | DEC-139: alvo é dado fixo na Fase 3 | suficiente para o v0.1 | com eventos (LW-162) |
| Moeda rastreável, sem reposição | DEC-047, DEC-133 | atende. O `FoodStub` não cria moeda, mas dá a refeição de graça, fora do mercado, e tira a procura | LW-094 |
| Consumo básico e secundário | DEC-153 e DEC-163 (na Fase 3 o NPC só come); a 6ª necessidade foi descartada por ora (23/11) | secundário fica para depois | versão que pedir |
| Produção por demanda, custo e rentabilidade | LW-103 (pendente); em 05/12: **não integrar** A+B+F+G | os arranjos que se recuperam usam produtor sem prejuízo (A, B, G); nenhum está aprovado | quando o pacote da seção 3 estiver pronto |
| Impostos e administração territorial | DEC-138; Fase 4 (LW-123, LW-129); DEC-214, 215 e 222 (propostas: o tesouro paga os guardas) | alinhado | Fase 4 |
| Guerra, doença, escassez | LW-104 (escassez), LW-133 (guerra), LW-162 (8 eventos); doença não está no roadmap | alinhado; doença seria um tipo de evento novo | Fase 4 e 5 |
| Profissões livres e combináveis | DEC-064, DEC-180, DEC-243, DEC-244 | alinhado: os 5 eixos de experiência não substituem os 4 da DEC-064 | não mexer |
| Prática e instrutores; 6 a 10 h até Profissional | DEC-243 (marco e instrutor); LW-147, LW-161; P22 aberta | hoje **inviável**: falta metal e o instrutor exige nível perto de 17 | E4 e P22 |
| Ferramenta melhor aumenta a eficiência | não está no roadmap; hoje o que sobe é o rendimento por proficiência (1,5x e 2x) e a qualidade da peça [CÓDIGO] | lacuna | decisão 2 |
| Estabelecimentos, funcionários, automação | DEC-179 e DEC-241 (só a casa, sem compra); backlog | alinhado | depois do v0.1 |
| Riqueza sem teto | não há teto no jogo | o item 8 da régua vira diagnóstico | seção 6 |

**Nenhum conflito exige rever DEC agora.** Os pontos que pedem a sua decisão estão na seção 9.

## 5. A estrutura mais simples que sustenta a visão
**Preservar integralmente [CÓDIGO]:** livro-razão e conservação · inventários e donos com capacidade · preço por estoque e alvo, com teto de compra · locais de produção (receita, equipe, folha, manutenção, eficiência) · encomendas e quadro (com custódia) · comerciantes reais e caravanas · nós de coleta com rendimento por proficiência · forja do jogador, receitas aprendidas e perícias · qualidade e desgaste de peças · venda e recompra · LOD S0/S1, memória e relações dos notáveis · salvamento por módulo · medidores (`measure_economy`, `regua.py`).

**O mínimo que falta** (cada um medido em cópia antes de qualquer integração):
1. **Dinheiro volta ao mercado** e **produtor não quebra** (seções 2 e 3; a decisão 1 cobre só o caixa).
2. **Metal para o jogador** (experimento E4; ver o fim da seção 9): sem isso não há progressão de forja.
3. **Procura para o que o jogador coleta e fabrica:** quadro de encomendas com trabalho e mercado que compra (experimento E5, ainda sem decisão).
4. **Calibração** em dados (LW-112) e soak de 1 ano (LW-110).

**Complexidades que não precisamos agora:** histórico financeiro de NPC (o saldo simples fica) · consumo individual de bens que não são comida (os experimentos já feitos não criaram procura estável) · fluxo comercial agregado (LW-100 integrada e desligada; o SP7 reprovou) · população agregada (DEC-041) · impostos antes da Fase 4 · propriedade do jogador · economia de guerra e doença.
Não precisamos que todas as 10 produções rodem o tempo todo. Precisamos que **voltem quando houver procura** e que o jogador ache material e comprador.

**Estabelecimentos no futuro:** o local de produção já tem conta, estoque, receita, equipe, salário, custo de manutenção e eficiência. Falta dono (jogador ou NPC), contratar e demitir por esse dono, retirar e aportar dinheiro e comprar o local. É extensão do que existe; **não recomendo preparar nada agora** (DEC-096).

## 6. Evolução proposta da régua [PROPOSTA]
A régua de 06/12 continua rodando. Muda **o que reprova**.

**Obrigatórios.** "Reprovar" quer dizer que o arranjo não pode ser chamado de economia sustentável. Continua sendo diagnóstico, como você aprovou: não bloqueia PR nem versão.

| | Critério | Como medir | Já se mede? |
|---|---|---|---|
| O1 | Integridade: moedas e bens conservados, toda fonte e destino com motivo | livro-razão, todo dia | sim (item 1) |
| O2 | Determinismo: mesma semente, mesmo estado | hash | sim |
| O3 | Sem mortes: 90 dias sem jogador, nenhuma morte por falta econômica (não mede produção; isso é o O4) | população | sim |
| O4 | **Recupera:** 30 dias depois do choque, o estoque de cada bem atingido está em 50% do alvo ou mais, e o que ficou abaixo do alvo voltou a ser produzido [HIP] | rodada com choque | choque sim; o limite é novo |
| O5 | Mercado funcionalmente solvente: cada mercado tem as 30 moedas que paga por uma espada comum em 90% dos dias de cada mês, nas rodadas normais e, a partir de 30 dias depois do choque, nas com choque [HIP] | caixa por mercado | caixa sim (`--solvency`); o limite é novo |
| O6 | Progressão viável: material das receitas obtível, comprador com dinheiro e Profissional em 6 a 10 h ativas [HIP] | jogador roteirizado | **não: a construir** |
| O7 | Comerciantes não quebram: não terminam com menos moedas do que começaram [HIP; rígido, porque parte pode estar em mercadoria] | caixa dos comerciantes | sim (item 4) |

**Diagnósticos (avisam, não reprovam sozinhos):** caixa mínimo e tendência dos mercados (antigo item 2) · horas de posto devidas, pagas e disponíveis (3) · dias de local parado **com o motivo**: estoque cheio, sem dinheiro ou sem insumo (5) · frequência da fundição (6) · circulação (7) · concentração por classe (8) · refeições pagas (9).

**Como ficam os arranjos já medidos no O4:** V0, V1 e V2 reprovam por larga margem; V3, V3 sem a F e V3 sem a F com a L reprovam pelo pão (20% a 46% do alvo). Passam o V3 sem a F com a K1 (pão em 66% a 73%) e o V3 com a K1 (66% a 76%).
**No O5**, em tempo normal (90 dias sem jogador), passam o jogo de hoje com a F, o V3 e o V3 com a K1; reprovam o jogo de hoje, o jogo de hoje com a K1 e o V3 sem a F (puro, com a K1 ou com a L). Depois do choque, nenhum arranjo medido com choque passa (o V3 com a K1 só em uma das três sementes); a reserva sozinha não foi medida com choque.
**No O7** passa o jogo de hoje (puro, com a K1 ou com a F) e reprovam todos os arranjos com comida paga e regras de produção.
**Assim, nenhum arranjo medido passa em tudo.** O V3 com a K1 é o que chega mais perto: passa no O4 e no O5 em tempo normal; reprova no O7 e no O5 depois do choque.
**O que a régua nova deixa de reprovar:** pela régua de hoje o V3 com a K1 reprova 8 dos 9 itens e o jogo de hoje reprova 6. A proposta passa a só avisar sobre o item 8 (dinheiro parado), que ele reprova e o jogo de hoje passa, porque a sua direção aceita riqueza concentrada. O item 4 (comerciantes), que está no mesmo caso, continua obrigatório (O7): o povoado C depende deles para comer.
Com dinheiro caindo, 90 dias não provam ausência de colapso: o portão oficial continua sendo o soak de 1 ano (LW-110).

## 7. Plano da frente dentro do roadmap
O aceite do v0.1 continua sendo o ciclo jogável (DEC-245). A frente não muda a ordem oficial; organiza o que é dela.

| Ordem | Entrega da frente | Ligada a | Depende de |
|---|---|---|---|
| 1 | E2 concluído, colunas do medidor e este plano | P16, P29 | nada |
| 1b | Reserva de caixa dos mercados | P16 | decisão 1; contrato do Maestro |
| 2 | **E4 metal:** caixa de C, valor da hora da fundição e comprador, um de cada vez; em comparação, o jogador fundindo à mão | LW-148, P1, P22, P23 | nada para medir; integrar pede decisão |
| 3 | **E5 renda inicial do jogador:** vender coleta e quadro de encomendas | DEC-243, DEC-245 | nada para medir |
| 4 | Jogador roteirizado: horas ativas até Profissional e o critério O6 | LW-147, LW-161, P18, P22 | fim da LW-148 e a forja (P1) |
| 5 | Régua evoluída no script, com O4, O5 e O7 | P29 | decisão 3 |
| 6 | Pacote da economia base (regra, contrato e rito de hash) | LW-103, LW-094 | resolver o que falta na seção 3; sua aprovação; contrato do Maestro |
| 7 | Calibração e soak | LW-112, LW-110 | 6 |
| depois | Ferramentas melhores, consumo secundário, impostos, eventos, estabelecimentos | Fase 4, Fase 5, backlog | aprovação de roadmap |

## 8. O que anda em paralelo ao Maestro
- **Em paralelo, sem colisão** (cópias, `docs/economia/**`, `tools/measure*`): E4, E5, régua evoluída, jogador roteirizado (parte de medição).
- **Depende do Maestro:** contratos das regras escolhidas, ponte para consultas novas, integração, rito de hash (DEC-175), fim da LW-148 e a forja (P1), coleta (LW-160b a 160e) e salvamento (LW-111, LW-174).
- **Depende de outras frentes:** telas de mercado, fabricação e aprendizado (`lw-uxui`); ferramentas, produtos e estabelecimentos (`lw-arte`). Nada pedido a elas agora.

## 9. Decisões que precisam de você
**1. O mercado sem dinheiro para comprar de você** (é a P16).
Problema: hoje, mesmo sem o jogador, cada mercado fica abaixo de 100 moedas em 66% a 91% dos dias. Uma espada vendida por você paga de 30 a 75, e mercado sem caixa recusa a venda.
Opções: (a) **reserva de 600**: o posto só é pago com o que passar disso (regra F). Em 90 dias sem jogador nenhum mercado ficou abaixo de 293 moedas; no primeiro mês guardas e estalajadeiros recebem um pouco menos (402 contra 446 moedas de salário de posto por dia) e depois quase nada, como hoje; (b) pagar só as horas de trabalho (opção B da P16): os dias com menos de 100 moedas caem em B (66% para 29%) e em C (74% para 33%), mas A segue em 81%, e a renda das 30 pessoas dos postos cai de 24 para 11 moedas por dia; (c) deixar como está até haver um pacote que também faça a produção voltar (a opção recomendada hoje na P16): o caixa de A dura cerca de 4,5 horas reais, o de C cerca de 11 e o de B cerca de 16; o primeiro ciclo jogável cabe nisso, e dá para vender em B ou C.
**Atenção:** em 05/12 você mandou não integrar A, B, F e G e pôs uma condição: antes de propor essas quatro regras, demonstrar melhora de caixa, produção, consumo, renda, oferta de bens e recuperação, com e sem o jogador. A F sozinha melhora só o caixa. Escolher (a) é abrir uma exceção.
Recomendação: **(a)**, como exceção, num pacote pequeno e separado: contrato, teste com o jogador vendendo e a sua autorização antes de entrar. Motivo: mercado sem caixa trava a venda do jogador, e as outras regras ainda não estão prontas.
Impacto: muda valores de referência dos testes longos (só com a sua ordem, DEC-175). A reserva só segura a folha: as compras do mercado e as suas vendas continuam gastando esse dinheiro. Ela não foi medida sozinha com o choque nem com o jogador vendendo.

**2. "Ferramentas melhores" no v0.1.**
Problema: está na sua lista de prioridades, mas não há tarefa no roadmap.
Opções: (a) no v0.1 vale o que já está aprovado (rendimento por proficiência e qualidade da peça), e ferramenta melhor entra depois; (b) incluir agora ferramenta forjada pelo jogador que aumenta o rendimento da coleta.
Recomendação: **(a)**; é o primeiro candidato depois que o ciclo fechar.
Impacto: (b) amplia o v0.1 (item novo, desgaste, tela e testes).

**3. Régua evoluída.**
Problema: a régua atual reprova coisas que podem ser saudáveis (riqueza concentrada, local ocioso).
Opções: (a) adotar a divisão da seção 6 como escrita, com o O5 cobrindo também o choque e os comerciantes obrigatórios (O7); (b) manter os 9 itens como estão.
Recomendação: **(a)**, com os limites marcados como hipótese.
Impacto: só medição; nenhuma regra do jogo muda.

**Não é decisão agora, mas pode virar uma: metal para o jogador.**
A fundição dos NPCs só produz nos primeiros dias, em todos os cenários, e o metal que existe leva a forja só até perto do nível 13 (Profissional é 25). Você aprovou no contrato 4 (P1) que "o metal vem do comércio; a fundição fica como ampliação futura". Vou medir primeiro, no E4, se o comércio consegue entregar o metal (P23). Se não conseguir, volto pedindo para o jogador fundir minério à mão, o que reabre esse ponto.

## 10. Limites do que foi verificado
- Sem jogador em quase todas as rodadas; as com jogador de 05/12 não foram usadas aqui.
- Choque e V1/V2 vêm de rodadas de 60 dias da bancada (flags experimentais que não existem no `main`).
- O inventário dos sistemas e o mapa do roadmap foram levantados por busca e trechos, não por leitura integral.
- As rodadas de 07/12 não têm jogador e usam cópias com regras que não existem no `main`. Das medições novas, só as que partem do V3 entraram no choque (um único tipo, 60 dias); a reserva sozinha e a K1 sozinha não.
- A reserva de 600 (F), a sobra de 200 (L) e os limites do O4 e do O5 não foram calibrados. Não foi isolado qual das regras A, B e G é indispensável, nem por que a K1 ajuda o pão a voltar.
