# Proposta de correções para o primeiro ciclo jogável (08/12/2026)

Frente Economia e Progressão. **Proposta: nada abaixo está implementado no jogo.** Evidências em `experimentos/e45-07-12/RESULTADO.md`.

**Já decidido por você e respeitado aqui:** revenda de equipamento mantida em 50% (02/12); progressão híbrida com 6 a 10 horas **ativas** até Profissional como direção (02 e 05/12); sem dinheiro nem recurso artificial; reserva de caixa **não** integrada (08/12); solução localizada quando bastar (08/12).

**Perguntas antigas que esta proposta retoma:** P23 (regras de oferta; só uma, só na fundição, junto com uma fonte de procura), P29 (a fonte de procura voltaria como pergunta nova: é a entrega 2) e P22 (números da forja; condicionados em 04 e 05/12 a metal abastecido e a medir o tempo ativo antes).

## Atualização de 09/12 (noite): fabricação, ferramentas e progressão até Profissional
Pedido de Arthur depois de aprovar o pacote. Tabelas, 3 sementes e reprodução em `experimentos/fabricacao-09-12/RESULTADO.md`. **Medição e proposta; nada foi mudado nos dados nem no jogo.**
- **Ferreiro:** com o pacote termina falido (27, 31 e 1 moedas em 40 dias, nível 23, 135 a 163 espadas); a espada dá −30 por peça ao aprendiz e só falta o metal depois do dia 12. **Menor correção, só dados:** espada com 2 metais em vez de 3 e valor da espada 100 em vez de 60 (R2-B, mantém a revenda em 50% da sua decisão de 02/12) ou recompra de 50% para 80% (R2-A, muda essa decisão). Medido em 3 sementes: v1 (R2-A) 242 a 248 espadas, Profissional no dia 32, 2.806 a 3.006 moedas; v6 (R2-B) 210 a 239 espadas, Profissional no dia 33 em 2 das 3 sementes (a outra termina no nível 24), 2.926 a 3.518 moedas. **Não** baixar a dificuldade da espada (Profissional no dia 3 ou 4, 4.500 a 6.500 moedas).
- **Ferramentas (os 67%):** 24 ferramentas do pacote contra 36 da referência no mundo do ferreiro (24 ÷ 36 = 67%) e contra 46 no do coletor (24 ÷ 46 = 52%); o estoque termina na meta (82 contra 80; hoje 104, e 108 a 111 com a lenha sem a regra). Efeito da regra de rentabilidade da fundição; não há falta.
- **Profissional:** a regra de experiência dá 228 espadas (16 dias de jogo, cerca de 8 horas reais): compatível com 6 a 10 horas; o que impede é dinheiro e metal. Níveis 21 a 25 da espada são um grind (170 usos); não há receita entre a espada (20) e a armadura leve (45).
- **Segue aberto:** metal sustentável (mina de C sem caixa no dia 12), procura de equipamento além do caixa do mercado A, receita intermediária. Perguntas a Arthur na seção 9 do `RESULTADO.md`.

## Atualização de 09/12: resultado do estudo da volta do dinheiro (ler primeiro)
Tabelas, 3 sementes e reprodução em `experimentos/volta-08-12/RESULTADO.md`, seções 2.2 e 2.3. **Nada foi integrado; tudo abaixo está desligado nos dados.**
- **Por que a bancada (coletor 19% a 22% parado) não se repetia no jogo (48%):** na bancada todo morador comprava no mesmo dia; no jogo, cada um num dia (#342). Com o mesmo dia para todos (“dia de feira”), o jogo dá 24%, 22% e 25%.
- **O que mais adia o fim dos mercados:** pagar o posto só nas horas em que trabalha (item 4, candidato (b)), com a mesma 1 moeda por hora de trabalho: guarda e estalajadeiro passam de 24 para 11 moedas por dia; a folha dos mercados em 40 dias cai de 17,1–17,6 mil para 11,3–11,4 mil e B e C ainda pagam no 60º dia. Código no rascunho #354 (desligado).
- **Um pacote só, a decidir:** regra da fundição (entrega 1) + lenha dos moradores (entrega 2, **2 por semana, como a DEC-248**) + dia de feira + folha por horas. Medido em 3 sementes e 40 dias: a fundição passa em 2 de 3 sementes e reprova a ferramenta (67%, igual a hoje); o coletor continua parado 50% a 53% do tempo (critério: menos de 30%), porque os mercados ficam no teto de estoque de minério e de lenha. **Com 3 lenhas por semana** o coletor fica parado 26% a 27% e a fundição passa nas 3 sementes, mas 3 muda o número da DEC-248 (“cerca de 2”): é uma emenda a ela, **decisão sua**.
- **O que o pacote NÃO resolve (pendências que seguem abertas, nada escondido):** (1) sustentabilidade monetária de longo prazo; (2) caixa do povoado A: sem jogador, fica sem caixa do 20º ao 30º dia (**medido**); (3) tendência de esgotamento dos outros mercados: em 60 dias (2 sementes) B e C ainda pagam, mas caem 0,4 a 0,8 mil a cada 10 dias, e, **por projeção linear (não medida)**, zerariam entre o 75º e o 125º dia; (4) rentabilidade da fabricação (o ferreiro termina com 1 a 31 das 100 moedas); (5) produção de ferramentas (67% do jogo de hoje, só nos 10 primeiros dias); (6) validação da progressão até Profissional. Os moradores têm o dinheiro (15 a 16 mil das 21,5 mil) e quase não compram, porque comem de graça. **Não está demonstrado que os impostos da Fase 4 (DEC-164) resolvam isso:** é a direção prevista e só se valida quando chegarmos lá. O aceite do item 4 (mercados pagando em 60 dias, 3 sementes) **não foi atingido por inteiro**.
- **Descartado:** cobrar a refeição (H) deixa os mercados ricos, mas o coletor fica 82% a 95% parado; dia de feira sozinho só adia; a reserva de caixa segue desautorizada.
- **Decidido por Arthur em 09/12 (no chat da Economia):** 3 lenhas por semana (emenda à DEC-248, cujo registro formal é do Maestro), dia de feira, folha por horas de serviço, regra da fundição, dados oficiais e regravação dos valores de referência só para as mudanças do pacote (DEC-175); integração e ativação depois das verificações finais e da coordenação com o Maestro.

## Correção de 08/12, depois do seu aceite (ler primeiro)
- **A entrega 2 contraria duas decisões aprovadas.** A DEC-153 e a DEC-163 dizem que, na Fase 3, o morador **só consome comida**, e queimar lenha é outro consumo. Esta proposta não avisou, e você aceitou sem essa informação. Pelo AGENTS 3.1 a decisão nova precisa ser registrada em `DECISIONS.md` **antes** de eu escrever o código: a entrega 2 está parada, sem nenhuma linha escrita. A demonstração (3) depende dela.
- **Encomendas hoje não existem no jogo:** o postador está desligado (`contract_templates.json` vazio; a ativação, LW-107c3, está em `docs/backlog.md`). Onde esta proposta fala em encomendas, leia como possibilidade futura.
- **Onde a entrega 2 moraria mudou** (alinhado com o Maestro): a compra e a quantidade nos parâmetros do `npc`; bem, preço e mercado continuam na economia. Não há arquivo novo `household_demand.json`.
- **Valores de referência (previsão minha em parte errada):** com a entrega 1 ligada, todos os testes passaram, ou seja, **nenhum valor fixado em teste precisa ser regravado** por ela. As impressões de partida longa com economia que só constam em documentos (`referencias-098h5-18-11.md`) nenhum teste confere e não foram geradas de novo. Para a entrega 2, só se sabe depois de escrita.
- **Resultados do estudo da volta do dinheiro** (item 4) e da fundição: `experimentos/volta-08-12/RESULTADO.md`.

**Minuta da decisão nova** (para você aprovar, ajustar ou recusar):
> **Os moradores também consomem lenha.** Além da comida, o morador compra no mercado do povoado e queima cerca de 2 lenhas por semana, só se continuar com dinheiro para 2 dias de comida. Nenhuma moeda nem bem é criado. Roupa e ferramenta pessoal continuam fora. Os números são hipóteses, guardadas em dados. Ajusta somente este ponto da DEC-153 e da DEC-163.

Se a resposta for não, o coletor continua sem comprador depois dos primeiros dias. Outra saída possível, **não medida**, seria os locais de produção gastarem mais tábua.

## O que muda em relação ao que eu esperava
- As entregas 1 e 2 fazem o ciclo funcionar por **cerca de 30 dias de jogo (15 horas reais)**. Depois os mercados ficam sem dinheiro e a fundição quase para. (Medido em 3 sementes com duas regras na fundição; só com a principal, em 1.)
- O motivo é anterior a elas e o E1 de 06/12 já o apontava: o salário dos postos vai para os moradores, que comem de graça mesmo tendo moedas, e quase não volta. No jogo de hoje, em 40 dias os mercados pagam aos moradores 7,4 a 8,0 mil moedas a mais do que recebem deles, e terminam com 0 a 6 moedas.
- Sem choque, a reserva de caixa adia o efeito para o ferreiro (até pelo menos o 40º dia), mas tira salário de posto e renda do coletor e não resolve o motivo. Não peço para integrá-la.
- Por isso proponho **olhar a volta do dinheiro antes de mexer na forja do jogo**. É uma mudança na ordem das suas prioridades (a sustentabilidade sobe), e a decisão é sua.

## Ordem e dependências
| # | Entrega | Resolve | Muda o mundo sem jogador? | Depende de |
|---|---|---|---|---|
| 1 | Fundição que não quebra | metal | sim | sua autorização; entra junto com a 2; Maestro (fila e valores de referência) |
| 2 | Moradores consomem lenha | renda inicial | sim | **decisão nova (DEC-153 e 163)**; Maestro (fila) |
| 3 | Demonstração jogável do primeiro ciclo | sentir o ciclo | não (ramo próprio) | 1 e 2; sua decisão sobre a forja na demonstração |
| 4 | A volta do dinheiro aos mercados (estudo) | sustentabilidade | — (só bancada) | seu OK |
| 5 | Forja no jogo | prejuízo do aprendiz | não | 4 |
| 6 | Ritmo da coleta | progressão da coleta | não | 3 |
| 7 | Guardar carga (baú da casa) | mochila travada | não | Maestro e UX/UI |

## 1. Fundição que não quebra
- **Problema (comprovado):** no 1º dia a fundição gasta o caixa em salários e nunca mais produz; o metal do jogador acaba.
- **Menor solução:** uma regra **só na fundição**, ligada por um campo nos dados: só produzir na hora em que a venda paga insumos, salários e manutenção.
- **Por que não só dados:** salário menor, mais rendimento, mais lotes, mercado comprando menos metal e fundição sem manutenção foram testados (1 semente cada) e nenhum a sustentou.
- **Evidência:** com a procura por lenha, essa regra deu 93 lotes e metal sem falta nos 40 dias (1 semente); somada à segunda regra testada ("se termina o dia parada, não gasta peças, e o prazo de manutenção e a eficiência ficam congelados"), 95 a 118 lotes (3 sementes). A segunda sozinha não faz nada. Fica de reserva: entra só se a validação em 3 sementes mostrar que a primeira não basta.
- **Arquivos:** `data/economy/recipes.json` (campo novo, opcional); em `src/sim/economy/production/`: `recipe_def.gd`, `production_loader.gd` e `production_book.gd`; `docs/modules/economy.md`; testes.
- **Impacto:** muda a simulação do mundo, então os valores oficiais de referência de partida longa mudam e precisam ser regravados com o seu OK escrito (DEC-175), em PR separado. Saves não mudam (a regra não guarda estado).
- **Aceite (junto com a 2, 3 sementes):** sem o campo, resultado idêntico ao `main` em 30 dias; com o campo, em cada dezena do 11º ao 30º dia a fundição faz em média pelo menos 6 metais por dia, o jogador não fica sem metal em 40 dias, os outros locais não produzem menos de 95% de hoje, dinheiro e bens conservados, mesma semente dá o mesmo resultado, bateria verde. A queda depois do 30º dia fica registrada e é tratada na entrega 4.

## 2. Moradores consomem lenha
- **Problema (comprovado):** ninguém consome lenha nem minério; entre o 2º e o 11º dia os mercados param de comprar e o coletor fica parado 95% do tempo. A espera é toda por falta de comprador: nada de recurso esgotado, mochila ou roteiro (1 semente).
- **Menor solução:** cada morador, se continuar com dinheiro para 2 dias de comida, compra 2 lenhas por semana no mercado do povoado e as queima. O dinheiro volta ao mercado; nada é criado.
- **Evidência (3 sementes, bancada):** o coletor termina com 2.204 a 2.827 moedas (hoje 291) e espera 19% a 22% do tempo. **No código oficial, medido de novo em 08/12 (1 semente), espera de 47% a 55% e termina com 944 a 1.560 moedas: ver `experimentos/volta-08-12/RESULTADO.md`, seção 2.1.** A espera que sobra: estoque no teto nos primeiros dias e mercado sem dinheiro depois do 30º (1 semente).
- **Fora desta solução:** o minério continua só com a fundição como comprador. Encomendas pagam o jogador, mas não consomem nada (o bem fica no mercado): complementam, não substituem.
- **Arquivos:** novo arquivo opcional `data/economy/household_demand.json` e leitor; a compra depois da refeição (a bancada a faz no módulo `npc`, em `npc_trade.gd`; o módulo dono é decisão do Maestro); `docs/modules/economy.md`; testes.
- **Sem estado novo no save:** a cota sai do número do dia e do morador. A bancada acumulava um crédito em memória, então o desenho oficial precisa ser medido de novo.
- **Impacto:** o mesmo da entrega 1 sobre os valores de referência. Os moradores terminam com menos dinheiro (ele passa aos mercados e dali ao jogador que vende lenha).
- **Aceite (3 sementes):** sem o arquivo, idêntico ao `main`; com ele, em 40 dias o coletor espera menos de 30% do tempo, nenhum morador gasta abaixo da reserva de comida, nenhuma morte a mais, conservação, determinismo, bateria verde.

## 3. Demonstração jogável do primeiro ciclo
- **O que você faria:** começar com 100 moedas, coletar, vender, comprar metal, fabricar, vender, aprender e subir de nível, num ramo próprio para abrir e jogar. Não abro janela no seu Mac sem autorização para aquela vez.
- **Com a forja de hoje**, fabricar dá prejuízo (18 a 28 por espada): a demonstração mostraria o ciclo, mas não o lucro.
- **Com os números da P22 só no ramo da demonstração**, o aprendiz perde pouco por espada (a coleta cobre), o Profissional lucra e se chega lá em cerca de 3,5 horas do roteiro; o metal acaba por volta do 15º dia (7,5 horas de jogo), o que basta para demonstrar. É o único caminho viável de fabricação que medi. Não é integrar a P22.
- **Aceite:** uma sessão sua completa o ciclo sem travar; o que você achar chato ou confuso vira a próxima lista.

## 4. A volta do dinheiro aos mercados (estudo na bancada)
- **Problema (comprovado):** mercados em 0 a 6 moedas no 40º dia; os moradores com cerca de 90% das moedas. A saída é o salário dos postos, pago a moradores que depois comem de graça: 9 em cada 10 refeições do fim são de graça para quem podia pagar. É o que derruba o metal, os salários dos postos e as vendas depois do 30º dia.
- **Que decisão o estudo resolve:** qual é a menor regra que mantém os mercados pagando, sem criar moeda.
- **Candidatos, com testes curtos primeiro:**
  - (a) cobrar a refeição de quem pode pagar, junto com as entregas 1 e 2 (no E1, com as quatro regras antigas, o dinheiro passou a parar nos locais de produção; e a padaria também para, no 7º ou 8º dia);
  - (b) pagar o posto só nas horas de trabalho (opção B da P16): sozinho só adia. Com a comida paga e as regras antigas foi o melhor arranjo já medido sem jogador, mas o mercado da fundição só não esvazia com a reserva junto, e depois de um choque quase zera mesmo com ela, com os comerciantes quebrados (`PLANO_ECONOMIA_PROGRESSAO_07-12.md`);
  - (c) a reserva como complemento, já medida.
- **Aceite do estudo:** em 60 dias e 3 sementes, os mercados ainda pagam e os postos ainda recebem, sem moeda criada; ou a conclusão de que nenhum candidato basta.

## 5. Forja no jogo (depois da 4)
- **Problema (comprovado):** a espada do aprendiz leva 48 a 58 moedas de metal e vende por 30; o Profissional (nível 25) pede 228 espadas e, mesmo lá, quase não ganha (2 a 12 por espada).
- **O que foi medido:**
  - Números da P22 completos (Profissional no 20, Mestre no 45; metal 2, 2 e 4): o prejuízo cai a cerca de 3 por espada, mas fica mais rápida que a meta e acelera o fim do metal (2 sementes). **Não recomendo integrar como está.**
  - Só os níveis 20 e 45, mantendo o metal: chegar a 20 leva 7,1 a 7,3 horas ativas (dentro da sua meta), mas o aprendiz continua no prejuízo e quase sem dinheiro (3 a 77 moedas ao chegar).

Por peça, com o metal ao preço normal (cerca de 18 a unidade; conta, não medida; ao preço medido no começo, 16,5, a perda da espada com a P22 é de cerca de 3):

| Peça (quem pode) | Hoje: aprendiz / profissional / mestre | Com a P22 |
|---|---|---|
| Espada (todos) | −24 / +6 / +21 | −6 / +24 / +39 |
| Armadura leve (profissional) | — / −2 / +15 | — / +34 / +51 |
| Armadura pesada (mestre) | — / — / +31 | — / — / +103 |

- **Direção que recomendo:** decidir os números depois da entrega 4. Com a forja lucrativa o jogador passa a tirar 2,6 a 3,3 mil moedas dos mercados, que compram peças sem limite e não têm quem as compre deles. Candidato a medir de novo então: níveis 20 e 45 com a espada a 2 de metal (as armaduras decididas à parte).
- **Arquivos:** `data/character/skills.json` (linha da forja), `data/character/forge_recipes.json` e os testes que fixam os números atuais (`craft_app_game.gd`, `sale_cycle_game.gd`, `test_workshop_view.gd`, `test_bridge_player_crafting.gd`, `test_bridge_player_items.gd`, `test_craft_interruption.gd`, `test_recipe_knowledge.gd` e os que fixam 25 e 60).
- **Impacto:** só o jogador; os valores de referência sem jogador não mudam (confirmar por teste).
- **Aceite (medição com o roteiro, 3 sementes):** com o metal abastecido, o aprendiz perde no máximo 8 moedas por espada; Profissional na forja em 6 a 10 horas ativas; ao chegar lá o ferreiro tem pelo menos as 100 moedas com que começou; do Profissional em diante cada espada rende pelo menos 20; o jogador não fica sem metal nos primeiros 30 dias.

## 6. Ritmo da coleta (decidir depois da demonstração)
- Hoje são 748 coletas de lenha até o nível 25, e os dois pontos repõem no máximo 28 coletas por dia de jogo.
- Opção vista só por conta: Profissional no 20 e os pontos com dificuldade 15 a 18 (hoje 5 e 10): de 78 a 179 coletas, cerca de 5 a 11 horas ao ritmo medido.
- Entre o nível 0 e o Profissional **nada se desbloqueia** hoje (nem rendimento, nem receita). Recompensas no meio do caminho seriam desenho novo e ficam fora desta proposta.

## 7. Mochila, baú e interface
- O jogo não deixa largar nem guardar mercadoria: só vender ou entregar encomenda.
- Já há decisão aprovada para guardar: **a casa do jogador com baú** (DEC-241). Proponho usá-la, sem criar um comando de largar: um dono novo na economia, depositar e retirar pela ponte, e a tela (UX/UI). Fila e posição no mundo: Maestro.
- UX/UI: mostrar quando nenhum mercado compra a carga, e por quê (cheio ou sem dinheiro).
- O jogador roteirizado usa só os comandos que o jogador tem; ele passou a não coletar o que ninguém compra.

## O que posso fazer já e o que depende de quê
- **Sem nova autorização:** documentos e medições curtas do que já está proposto. Nenhuma mudança no jogo.
- **Depende de você:** as decisões abaixo; depois, regravar os valores de referência (1 e 2).
- **Depende do Maestro:** ordem em relação à Prova 1, módulo dono do consumo de lenha, `docs/modules/economy.md`, integração e o baú.

## Decisões que peço (de uma vez)
1. Autoriza preparar as entregas 1 (regra só na fundição) e 2 (moradores consumindo lenha), em ramo isolado, sem integrar ainda?
2. Autoriza o estudo da entrega 4 (a volta do dinheiro) antes de mexer na forja do jogo?
3. Na demonstração, posso usar os números da P22 **só no ramo da demonstração**?
4. A demonstração deve incluir o baú, ou ele fica para depois?
