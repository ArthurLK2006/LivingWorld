# Economia e progressão: ECO-1 a ECO-8 (atualizado em 16/12)

**Aprovado por Arthur em 14/12:** a coleta unidade a unidade (#383, já no `main`), a direção do #375 e o #365 como base da espada. **Autorizado por Arthur em 15/12 (por escrito, no chat da Economia e no do Maestro):** materiais e ferramentas começam já, em ramo isolado, sem esperar o aceite da primeira experiência jogável; mercado novo e espada nova seguem em rascunho até o teste e o "sim" dele; nada vai ao `main` antes da validação. **O restante é proposta.** Números de materiais e ferramentas são **[HIP]**. Os nomes ECO-1 a ECO-8 não mudam o roadmap oficial.

## 1. Onde estamos

| Etapa | Estado | Falta |
|---|---|---|
| ECO-1 economia comercial | direção e emendas aprovadas (E1-0, #386); E1-1 a E1-3 juntadas no `main` (#387 a #389; não mudam o jogo) | E1-4 e E1-5, que Arthur testa antes |
| ECO-2 primeiro ciclo | coleta nova no `main`; comprar, fabricar, vender e aprender funcionam | seção 4 |
| ECO-3 materiais | piloto autorizado (15/12): bronze, ferro e aço (seções 5 e 7); a pedra é o material das ferramentas | S3a e S3b em construção; ferro, aço e a medição no robô depois (seção 8) |
| ECO-4 ferramentas | picareta e machado por tipo e nível, autorizados (15/12); contrato 18.14 em `CONTRATO_18-14_PROPOSTA_15-12.md` | código inerte aberto em rascunho: #395, #396, #397, #400, #401 e #403; dados na S3 |
| ECO-5 equipamentos | espada e duas armaduras; a arte tem a pesada aceita em bronze, ferro e aço | armadura média e peça de cabeça |
| ECO-6 a 8 | direção registrada (seção 9) | decisões futuras |

## 2. ECO-1: adoção oficial

| Fatia | O quê | Ramo | Muda o jogo? |
|---|---|---|---|
| E1-0 | emendas à DEC-149 e DEC-046 e contrato 18.13, autorizados por Arthur em 14/12 | #386, juntada | não |
| E1-1 | renovação do caixa e reposição do estoque | #387, juntada | não (sem tabelas) |
| E1-2 | memória de vendas e preço que cai | #388, juntada | não |
| E1-3 | o tipo da peça na cotação | #389, juntada | não |
| E1-4 | espada: 2 metais e valor 100 | #365 | sim |
| E1-5 | tabelas nos três mercados, 5 verificações ao comportamento novo, contrato | #392, rascunho; vai primeiro à versão de teste de Arthur | sim |

**ECO-1 fecha quando:** as fatias estiverem juntadas; um save antigo carregar e passar a renovar (já testado em E1-1 e E1-2); e Arthur testar a ativação (2.1) e aprovar. O #368 fica fora, guardado.

### 2.1 O que a ativação (E1-5) muda (Arthur testa antes de ir ao `main`)

| Item | Antes | Depois |
|---|---|---|
| Caixa dos 3 mercados | só entra com o comércio do mundo (A chega a 2 a 4 moedas em 40 dias) | volta a 3.000 a cada 2 dias |
| Metal no mercado de A | só o que a produção entrega | volta a 10 a cada 2 dias |
| Preço pago por peça | fixo | 10% menor a cada compra recente do mesmo tipo, nunca abaixo de 30% do preço; 2 compras esquecidas por dia |
| Espada (E1-4) | 3 de metal, paga 30 | 2 de metal, paga 50 |
| Valores de referência (DEC-175) | | nenhum hash muda |
| Verificações que esperam o comportamento antigo (5) | a 2ª espada Comum paga 50; nenhuma moeda nasce, e o medidor exige dinheiro total constante | paga 45 (a 3ª, 40); o comércio de fora aparece no livro-razão (1.219 moedas num ensaio de 3 dias com venda, 844 sem); o medidor aceita o total mudar só nos dias de renovação, e só pelo que foi criado |

Os números são [HIP] e ficam em dois arquivos de dados (`market_renewal.json` e `market_restock.json`), fáceis de ajustar.

## 3. Balanço medido (coleta nova)

Robô de 40 dias no jogo real, sem tela. Ele conhece os preços e anda a 4 m/s; não mede diversão nem erro de jogador. **Hoje** = `main` com o #383. **Mercado novo** = E1-1 a E1-3 ligadas nos três mercados (caixa de 3.000 a cada 2 dias, piso de 10 de metal em A, peça 10% mais barata a cada compra recente, nunca abaixo de 30% do preço, 2 compras esquecidas por dia) com a espada do #365. Uma rodada por jogada (semente 1).

| Caminho | Hoje: moedas por dia | Mercado novo: moedas por dia | Mercado novo: moedas por hora ativa |
|---|---|---|---|
| Coletar e vender | 47 | 47 | 170 |
| Comprar metal, forjar e vender | 0 (a conta não fecha) | 24 (30 nos 10 primeiros dias) | 235 |
| Coletar, comprar e forjar sem olhar o preço | perde um pouco (92 moedas no dia 40) | empata (107 moedas) | cerca de 0 |
| Revender entre mercados | 27 (72 nos 10 primeiros dias) | 27 (72 nos 10 primeiros dias) | 204 |

- **Fabricar passa a ser opção de verdade para quem olha o preço:** por hora ativa rende mais que coletar. Pede capital (3.836 moedas em metal para 4.730 em vendas; 96 espadas, forja 22 no dia 40), é limitado pelo metal e pelo preço que cai e tem muita espera.
- **Forjar sem olhar o preço é o custo do treino:** cada espada dá prejuízo (vende por 29 em média, o metal custa 46), a coleta paga a conta e a forja chega a Profissional no dia 36, com 233 espadas.
- **Coletar continua sendo a renda sem capital e sem risco.**
- **Revender segue acima do limite experimental** (até 1/4 do que se ganha coletando): o mercado novo não muda nada nisso. São cerca de 1.100 moedas de lucro, quase todas nos primeiros 20 dias, das diferenças de preço com que o mundo começa; depois não sobra diferença que pague a viagem. Não recomendo mexer antes da primeira experiência jogável.
- **Fabricar fica dentro do limite** (até 3 vezes o coletor).

## 4. ECO-2: o que ainda falta

| Ponto | Evidência | Saída |
|---|---|---|
| Fabricar precisa valer a pena | seção 3 | #365 junto da E1-5 |
| Aprender é lento demais | Profissional em forja pede cerca de 228 espadas (86 minutos reais só de bigorna) e o mercado não absorve tanto | depois: subir o ganho da perícia de forja (dado): 4 → 16 dá cerca de 55 peças |
| Mercado fica sem caixa | o mercado A chega ao dia 40 com 2 a 4 moedas; com a renovação, fica em 3.000 | E1 |
| Telas | oficina e coleta novas em rascunho (#371, #372, #377) | UX/UI e teste de Arthur, que não bloqueia o resto |
| Diversão | nenhum robô mede | Arthur jogar um roteiro curto depois da E1-5 |

## 5. Matriz de materiais (proposta, para depois)

Classes: coletáveis (madeira, lã, pele, osso), minérios (cobre, estanho, ferro), metais refinados (cobre, ferro), ligas (bronze, aço), orgânicos (tecido, couro, osso) e raros ou fantásticos (obsidiana, mithril, cristal).

| Material | Origem e processamento | Ferramenta | Perícia | Disponibilidade | Preço relativo |
|---|---|---|---|---|---|
| Tecido | tosquia → lã → tecelagem | tesoura, tear | aprendiz | comum | 0,6 |
| Couro | caça → pele → curtume | faca de caça | aprendiz | comum | 0,8 |
| Osso | caça → osso → limpeza | faca de caça | aprendiz | comum | 0,5 |
| Cobre | nó de cobre → fundição com madeira | picareta rústica | aprendiz | comum | 0,8 |
| Bronze | cobre + estanho; no piloto, o "minério" e o "metal" de hoje | picareta rústica | aprendiz | comum | 1 (16 moedas) |
| Ferro | nó de ferro, mais longe → fundição | picareta de bronze | profissional | incomum | 2 |
| Aço | ferro + carvão (madeira) no forno | usa o ferro | profissional | raro | 3,5 |
| Obsidiana | área perigosa → lapidação, sem fundir | picareta de aço | profissional | raro | 5 |
| Mithril | veio raro, com combate → fundição especial | picareta de aço | mestre | muito raro | 10 |
| Cristal | masmorra → entalhe sobre base de metal | picareta de aço | mestre | excepcional | 12 |

| Material | Receitas e equipamentos | Relação com os outros | Arte (14/12) |
|---|---|---|---|
| Tecido | roupa e forro; armadura leve | base das leves | confirmar |
| Couro | leve e média; tiras e cabos | depois do tecido | confirmar |
| Osso | armas simples; leve e média | degrau antes do metal | confirmar |
| Cobre | ferramentas e peças simples | matéria do bronze | sem aceite |
| Bronze | espada, leve, pesada (piloto) | primeiro metal do piloto | leve, média e pesada aceitas (a leve masculina ainda com o corte feminino) |
| Ferro | espada, leve, pesada de ferro | sucede o bronze; base do aço | pesada aceita |
| Aço | espada e pesada de aço | sucede o ferro | pesada aceita |
| Obsidiana | armas cortantes e armaduras | depois do aço | confirmar |
| Mithril | armas e armaduras de elite | último metal | confirmar |
| Cristal | peças de magia sobre metal | com encantamento | confirmar |

**Uma estrutura só:** cada material é um conjunto de linhas de dados (bem bruto, bem processado, nó, receita, item, defesa de combate). Nenhum código por material, ferramenta ou arma.

## 6. Ferramentas (contrato 18.14 proposto; piloto autorizado em 15/12)

Hoje há uma "ferramenta" genérica, exigida na coleta, sem níveis.

**Decisão de Arthur (15/12):** ferramentas com níveis de aprimoramento, como as armaduras: picareta e machado de pedra, bronze, ferro e aço; cada ferramenta é um item separado (não um conjunto "Ferramenta"), comprada ou fabricada, e cada nível pede minérios novos. Resolvido neste plano: (1) o tipo (picareta, machado) entra desde o nível 1, e o bem genérico `tool` fica só nas manutenções dos locais dos NPCs, porque só o jogador coleta em nós (a economia antiga não muda); (2) o nível 1 é de pedra e se compra no mercado inicial, com reposição controlada, sem cadeia de produção de pedra; (3) a lista e as receitas de cada nível seguem sendo dados, sem código por ferramenta; (4) sem desgaste nem reparo agora.

| Nível | Picareta e machado | Abre | Tempo da coleta | Unidades por coleta | Como se consegue |
|---|---|---|---|---|---|
| 1 pedra | picareta de pedra e machado de pedra, itens separados | madeira e minério de hoje | 100% (5 e 7 min) | 3 e 2 | mercado inicial, cerca de 28 |
| 2 bronze | separadas | minério de ferro | 80% (4 e 5 min) | 3 e 2 | comprar ou fabricar (3 barras) |
| 3 ferro | separadas | (reservado para o raro) | 80% | 4 e 3 | fabricar ou comprar |
| 4 aço | separadas | obsidiana, mithril, cristal | 65% | 4 e 3 | fabricar |

- **Acesso:** o nó pede um tipo e um nível mínimo; o jogo usa a melhor ferramenta da mochila.
- **Rendimento:** soma ao da faixa da perícia. O nó continua se renovando no mesmo ritmo (48 madeiras e 24 minérios por dia), então ferramenta melhor poupa tempo e abre material, mas não multiplica a produção do mesmo nó.
- **Primeira versão:** sem desgaste e sem peça única; ferramenta é um bem comum, como hoje.

## 7. Primeiro piloto de progressão: o ciclo de dez passos (autorizado em 15/12, em ramo isolado)

Proposta: **bronze → ferro → aço**, porque as três têm armadura pesada aceita e ferro e aço se distinguem à primeira vista; o cobre não tem arte aceita. (A sugestão inicial de Arthur era cobre → ferro → aço: a decisão é dele.)

| Passo | Hoje | O que falta |
|---|---|---|
| 1 ferramenta inicial | compra no mercado (o robô pagou 28 das 100 moedas) | nada |
| 2 coletar | madeira e minério, unidade a unidade | nada |
| 3 vender ou processar | vender | fundição pelo jogador: receita da oficina com uma entrada e saída em bem (várias entradas, depois) |
| 4 fabricar | espada, armadura | nada |
| 5 ganhar dinheiro | vender a peça | mercado com caixa (E1) |
| 6 ferramenta melhor | — | níveis de ferramenta; picareta de bronze |
| 7 mais eficiência | — | tempo de 80% |
| 8 material novo | — | nó de ferro, que pede picareta de bronze |
| 9 equipamento superior | — | peças de ferro (dados e atributos de combate) |
| 10 repetir | — | aço = ferro + carvão; picareta de ferro |

### 7.1 O que se usa para fazer cada coisa (mapa do piloto, 16/12)

Tudo se fabrica na oficina e cada receita tem UMA entrada e UMA saída (receita com várias entradas, como o carvão do aço, fica para depois: contrato 18.14, ponto 3). Bronze, ferro, aço e machados já estão em dados nos ramos do piloto (#409, #412, #413 e #417); os valores valem como hipótese [HIP] até o balanço aprovado por Arthur (a medição no robô, S7, está na seção 7.2).

**Como o jogador consegue cada ferramenta** (a picareta e o machado de um mesmo nível têm a mesma receita e o mesmo ganho)

| Nível | Compra no mercado | Fabricação na oficina | Quem fabrica | Ganho (tempo / rendimento) | O que abre |
|---|---|---|---|---|---|
| 1 pedra | sim (cerca de 28 moedas) | não, só compra por enquanto | n/a | 100% / +0 | madeira e minério de hoje |
| 2 bronze | sim | 3 `metal`, 20 min | Aprendiz | 80% / +0 | o nó de minério de ferro |
| 3 ferro | sim | 3 `iron_bar`, 30 min | Profissional (forja 25) ou instrutor por 400 | 80% / +1 | reservado para um recurso raro |
| 4 aço [HIP] | sim | 3 `steel_bar`, 40 min | Profissional ou instrutor por 600 | 65% / +1 | obsidiana, mithril e cristal (depois do piloto) |

**Do minério à barra**

| Bem | De onde vem | Serve para |
|---|---|---|
| `ore` (minério) | nó `node_ore_b`, picareta de nível 1 | fundir bronze |
| `metal` (barra de bronze) | 6 `ore` viram 3 `metal`, 15 min, Aprendiz | picareta e machado de bronze, espada (2), armadura leve (4), pesada (8) |
| `iron_ore` | nó `node_iron_c`, junto do assentamento C, picareta de nível 2 | fundir ferro |
| `iron_bar` | 6 `iron_ore` viram 3 `iron_bar`, 20 min, Profissional ou instrutor por 300 | picareta e machado de ferro; fundir aço |
| `steel_bar` [HIP] | 3 `iron_bar` viram 2 `steel_bar`, 30 min, Profissional ou instrutor por 500 | picareta e machado de aço |

Contas: a picareta de bronze custa 6 `ore`; a de ferro, 6 `iron_ore`; a de aço, 12 `iron_ore` (6 `iron_bar`, 4 `steel_bar`, das quais 3 vão para a picareta e 1 sobra). `iron_ore`, `iron_bar` e `steel_bar` não têm produtor entre os NPCs (marca `player_sourced`, R21 ampliada): quem os produz é o jogador, e os mercados os compram e vendem. O bronze segue sem barra própria (`ore` e `metal` fazem esse papel no piloto) e o cobre e o estanho ficam para a cadeia completa; o desenho de longo prazo do aço (ferro mais carvão da madeira, no forno) está na matriz da seção 5.

### 7.2 Resultado da medição no robô (S7, 16/12)

O robô joga o ciclo do piloto com os dados do #417: compra a picareta de pedra, coleta minério, vende, funde bronze, fabrica a picareta de bronze, coleta o primeiro minério de ferro e persegue a picareta de aço. Rodadas de 30 dias (e uma de 60 no ganho 4): sementes 1 a 3 nos ganhos 4, 8 e 16, sementes 1 e 2 nos ganhos 10 e 12. Em todas, nenhum problema de mundo ou de medição e nenhuma moeda ou peça sem explicação. O robô não usa madeira nem machados, então os machados não mudam o resultado (a S6 deu o mesmo, conferido).

| Ganho da forja por uso | Espadas até o Profissional | Profissional (perícia 25) | Barra e picareta de aço | Perícia no dia 30 | Renda em 30 dias | Receitas diferentes feitas | Esperando / andando |
|---|---|---|---|---|---|---|---|
| 4 (hoje) | 228 (modelo) | não chega (22; igual aos 60 dias) | não chega | 22 | cerca de 3,2 mil | 3 | 55% / 36 a 37% |
| 8 | 133 (modelo) | não chega (para em 24) | não chega | 24 | cerca de 3,2 mil | 3 | 55% / 36 a 37% |
| 10 | 85 | dia 11 | dia 12 | 31 a 32 | cerca de 8,1 mil | 6 | 0% / 82% |
| 12 | 77 | dia 10 | dia 10 | 33 | cerca de 8,5 mil | 6 | 0% / 82% |
| 16 | 55 | dia 6 | dia 6 | 34 a 35 | 9,3 a 9,5 mil | 6 | 0% / 82% |

**O que a tabela mostra**

- **Com 4 e com 8 o ferro e o aço ficam fora de alcance, e o motivo é um número: 96.** O robô só consegue vender 96 espadas (o mesmo número aos 30 e aos 60 dias) e o Profissional pede 228 (ganho 4) ou 133 (ganho 8) pelo modelo da perícia; com 85, 77 e 55 (ganhos 10, 12 e 16, medidos no robô) cabe. Preso nas 96, o robô fica na perícia 22 ou 24, com cerca de 30 moedas e 55% do tempo esperando; com 10 a 16 chega a 198 a 208 espadas em 30 dias. A espada vende por cerca de 28 em média no ganho 4 e por 36 a 38 nos ganhos 12 e 16 (a qualidade da peça depende da perícia). O robô coleta o primeiro minério de ferro no dia 6 em todas as rodadas, mas sem a perícia 25 não o funde. O corte está entre os ganhos 8 e 10 e anda junto com o quanto os mercados compram de espada.
- **De 10 a 16 muda o dia, não o desfecho.** Tudo o que o Profissional abre (fundir ferro, fundir aço, picareta de aço) acontece no mesmo dia ou no dia seguinte, porque o robô já tem o minério à espera. A picareta de aço não abre nó novo, e o ferro e o aço não têm consumo entre os NPCs: os mercados compram só até o teto (o minério de ferro vendeu 21 unidades, perto do teto de cerca de 22; a barra de aço, 1). A renda depois do Profissional continua sendo da espada (198 a 208 espadas em 30 dias).
- **É o risco que Arthur apontou:** com 16 o nível chega rápido e o que o piloto acrescenta a ele acaba na picareta de aço (a armadura leve, dificuldade 45, já era do Profissional e o robô não a fabrica). O que faz o nível valer a pena é o conteúdo depois dele (receitas em dificuldades intermediárias, as outras armaduras e os outros materiais da seção 5), que ainda não existe em dados.
- **Coleta e tempo:** nos ganhos 10 a 16 o robô passa 82% do tempo andando (mercados e minério ficam longe) e 1% coletando; a coleta é de 14 a 18% da renda (o minério vende a cerca de 2 a 5 cada) e o resto vem da espada. O reinvestimento (compra de metal) é praticamente igual à renda em todas as rodadas, então não distingue os ganhos.
- **Peso:** na cadeia do aço (ganhos 10 a 16) a mochila chega a 59 de 60 e o robô foi barrado uma única vez por mochila cheia em 30 dias: aperta, mas não trava o ciclo (insumo da P63).
- **O que a medição não diz:** o robô não é o jogador (não fabrica machados, não explora, não escolhe por gosto); mede se o ciclo se sustenta, não se é divertido.

**Opções (a decisão é de Arthur; nada mudou no jogo):** (a) manter 4 ou 8: o Profissional pede 228 ou 133 espadas, mais do que os mercados compram; o ferro e o aço só se alcançariam por outro caminho, como pagar o instrutor (as receitas já trazem o preço, 300 a 600 moedas), que existe na regra do `character` mas não está ligado à tela do jogador (a oficina só mostra "Travada: patamar profissional"); (b) 10 a 12: 85 a 77 espadas, Profissional por volta do dia 10 ou 11, depois de uma semana e meia de jogo; (c) 16: 55 espadas, tudo no dia 6. **Sugestão da Economia:** usar 16 só na cópia de demonstração, para o ciclo inteiro caber numa sessão de teste; decidir o valor definitivo (entre 10 e 16) quando houver conteúdo depois do aço; 4 e 8 não servem ao piloto como está.

### 7.3 Escolhas da Economia sobre as pendências e a regra "uma receita por peça" (16/12)

Em 16/12 Arthur respondeu, na caixa da frente de Economia, que a Economia pode resolver as pendências do jeito que achar melhor (relato da `lw-economia`; o Maestro confirma direto com ele antes de registrar). Abaixo, o que a Economia escolheu. O que exige autorização específica dele (valores de referência, painel antigo, teste alterado, ritmo no `main` e qualquer mudança de save) só acontece na integração, com o aval do Maestro; nada disso entrou no `main`.

| Pergunta | Escolha da Economia | O que acontece, e quando |
|---|---|---|
| P59, receitas conhecidas no começo | lista fixa e curta: espada, fundir bronze, picareta de bronze e machado de bronze, cada uma com a sua receita | já é assim nos dados (o Aprendiz tem estas 4 e o teste `test_forge_recipe_data` fixa a lista exata); o caminho por instrutor não serve hoje: a regra existe no `character`, mas nenhuma tela a chama |
| P60, valores de referência e save antigo | regravar os cinco valores uma só vez, no estado final, com o antes e o depois; save antigo só recusado, com mensagem clara, sem migração | na integração, com o Maestro (DEC-175); a recusa é o que a DEC-127 e o AGENTS 4.15 já mandam; os dois testes "save gravado pelo `main` carrega" têm a gravação refeita com o estado final no mesmo momento |
| P62, painel antigo da mochila | aposentar depois do teste dele do inventário novo (opção B); até lá o teste fica vermelho de propósito | a UX/UI executa depois do teste; a Economia não mexe em `src/presentation` |
| P63, capacidade 60 | mudar o apoio do teste e manter a capacidade | em rascunho no #417 (tabela antes, depois e motivo no corpo do PR), marcado "Aguarda aprovação de Arthur (teste alterado)" |
| Ritmo da forja | 16 só na demonstração; o valor definitivo só depois do conteúdo que vem depois do aço | o ramo local da demonstração (uma linha de dados) está pronto; a medição de 90 dias com 16 foi feita e não mostrou problema (abaixo) |

**Medição de 90 dias (16/12, local, sobre o #417; o robô de medição fica fora do repositório).** Ganho 16, sementes 1 e 2: Profissional, barra e picareta de aço no dia 6, como nos 30 dias; perícia 36 e 37 no dia 90; renda de 23,8 mil moedas em 90 dias (peças 22 mil, recursos 1,7 e 1,8 mil), ou seja, cerca de 7 mil por mês depois do primeiro mês (que rendeu 9,3 a 9,5 mil): a renda não dispara, estabiliza; seis receitas diferentes; 43 a 45% do tempo andando e 45 a 47% esperando; pico de peso 59 de 60 e um único bloqueio por mochila cheia; nenhum problema de mundo e nenhuma moeda ou peça sem explicação em nenhum dia. Ganho 4, semente 1: nunca chega ao Profissional (perícia 22, igual aos 30 e aos 60 dias), renda de 3,2 mil, três receitas e 85% do tempo esperando. **O que isso diz:** o ganho 16 não desequilibra o mundo em 90 dias, mas depois do dia 6 o robô só repete espadas; o ritmo certo depende do conteúdo depois do aço, que ainda não existe.

**Regra: uma receita por peça.** Cada ferramenta é um bem só dela, com a sua receita: picareta, machado, enxada e as que vierem, cada uma separada das outras, nunca "uma ferramenta" nem um conjunto delas (pedido de Arthur, 16/12). A mesma regra vale para as armaduras (uma receita por parte) e para as armas (uma receita por tipo). Nas ferramentas já é assim nos dados: o tipo vem em `tool_kind`, o nível em `tool_level`, e o nó pede tipo e nível mínimo; uma ferramenta nova é uma linha de bem, uma de receita e um recurso que a peça, sem código novo. Partes de armadura e tipos de arma pedem encaixes e definições de combate novos, que são decisão de design do `character` e de Arthur; sem a lista dele a Economia não inventa encaixes nem ids.

| Peça | Bem ou item | Receita | Situação |
|---|---|---|---|
| Picareta (pedra, bronze, ferro, aço) | `pickaxe_stone`, `pickaxe_bronze`, `pickaxe_iron`, `pickaxe_steel` | a de pedra se compra; as outras três têm receita própria | feito (#417) |
| Machado (pedra, bronze, ferro, aço) | `axe_stone`, `axe_bronze`, `axe_iron`, `axe_steel` | o de pedra se compra; os outros três têm receita própria | feito (#417) |
| Enxada | ainda sem id | ainda sem receita | só em dados, quando existir um recurso que a peça (lavoura) |
| Partes da armadura | a lista de Arthur está pendente | uma por parte | aguarda a lista |
| Armas por tipo | a lista de Arthur está pendente (hoje só `item_sword`) | uma por tipo | aguarda a lista |

## 8. O que precisa de código (e os saves)

Fatias do piloto (Arthur autorizou em 15/12; o Maestro aprovou a ordem; tudo em rascunho e INERTE até os dados ligarem; o contrato está em `CONTRATO_18-14_PROPOSTA_15-12.md`). Tamanho: P até 150 linhas, M até ~450, contando testes.

| Fatia | O que é | Tamanho | Depende de |
|---|---|---|---|
| S0 | texto do contrato 18.14 (proposta; vai a Arthur antes de `docs/modules`) | P | nada |
| S1a, S1b, S1c | E4-1, ferramenta por tipo e nível: carregadores do bem e do nó (#396); a coleta pela melhor da mochila, com a recusa "ferramenta fraca", o tempo e o rendimento (#400); e a exceção da regra de produção, para a ferramenta por nível existir sem receita de NPC (#403, regra R21) | M + M + P | S0 |
| S1d | E4-1, o bem só do jogador: coluna opcional `player_sourced`; o bem marcado (o minério e a barra de ferro) fica fora da regra "uma receita de NPC por bem" e nenhuma receita de NPC pode produzi-lo (#410, R21 ampliada; achado ao montar a S5b) | P | S1c |
| S2a, S2b | E3-1, receita do jogador com saída em bem (uma entrada): receita e leitura no `character` (#397); sessão da oficina, porta de entrega e save na economia (#401; 88% do tamanho é teste, acima do teto e registrado) | M + M | S1b |
| S3a, S3b | ligação dos dados: pedra e bronze. S3a: os dois bens, o mercado, o nó de minério que pede picareta, fundir e forjar a picareta de bronze e o teste do ciclo. S3b: a oficina antiga mostra a receita de bem (4 pontos de texto) | M + P | S1, S2, S1c |
| S4a | recusa clara em pt-BR de save antigo quando o mercado ganha bem novo (código próprio, frase fixa na tela, arquivo do slot e jogo em andamento intactos; #395) | P | nada (entra antes da S3) |
| S4b | E3-0, o save antigo ABRE com o bem novo (precondição de integrar QUALQUER bem novo ao `main`; precisa da aprovação de Arthur) | M | S3 |
| S5a, S5b | ferro. S5a: só o ponto do nó, em PR próprio de `pois.json` para o Maestro (#402; tipo `ore_node`, a 88 m do assentamento C). S5b: minério e barra de ferro (bens `player_sourced`, S1d), o nó novo (pede picareta nível 2), a picareta de ferro, as receitas de fundir e forjar e o teste de ponta a ponta (#412) | P + M | S3, S1d |
| S6, S6b | só dados. S6: o aço, com a barra de aço (`player_sourced`), a picareta de aço (nível 4) e as receitas de fundir (3 barras de ferro em 2) e forjar (3 barras de aço), sem nó novo (#413). S6b (#417): os quatro machados (pedra, bronze, ferro e aço) e o nó da madeira por tipo e nível: a madeira passa a pedir machado de nível 1 e o `tool` genérico fica só para os NPCs (o que o jogador tem no começo e como obtém a primeira ferramenta está na seção 1.1 do contrato 18.14); abre a P63 (capacidade 60) e o requisito de a oficina nova caber 12 receitas | P | S5 |
| S7 | medição do ciclo inteiro no robô, com a economia nova: feita em 16/12 sobre o #417, resultados na seção 7.2 (o robô de medição fica fora do repositório) | M | S6b |
| S7b | a mesma medição por 90 dias: ganho 16 (duas sementes) e ganho 4 (uma), feita em 16/12; resultados na seção 7.3 | P | S7 |

**Saves (política aprovada pelo Maestro em 15/12):** o piloto isolado não espera a E3-0, mas ela é pré-condição de integrar QUALQUER bem novo ao `main`. Até lá: recusa clara em pt-BR de save antigo (S4a: texto novo, não a mensagem técnica), nada alterado em silêncio, e a cópia de teste grava em pasta própria (do Maestro). Os códigos `ore` e `metal` **não mudam** (só o nome mostrado). O bem genérico `tool` fica para a manutenção dos locais dos NPCs: só o jogador coleta em nós.

**O que a S3a encontrou ao ligar os dados (15/12):** (1) a regra de dados "todo bem é produzido por exatamente uma receita de NPC" recusava a picareta; virou a regra R21 (zero ou uma receita para o bem com `tool_kind`) e a S1c a implementa; (2) um teste exige uma linha de aparência de caravana (`cargo` em `data/presentation/caravan_routes.json`, cor e forma) para todo bem da economia: cada bem novo ganha a sua, só apresentação, nenhum dado de NPC; (3) três testes de tela exigem uma imagem em `assets/ui/itens/` para todo bem: a Arte tem os ícones das quatro picaretas em rascunho e a UX/UI os integra depois do aceite do padrão por Arthur, então esses três ficam vermelhos de propósito até lá; (4) o estado inicial do jogo muda (dois bens e seis linhas de mercado novos), então cinco testes de hash literal ficam vermelhos de propósito: nenhum valor é regravado sem a autorização específica de Arthur (DEC-175).

## 9. Equipamento, profissões, propriedades e automação

- **Material** dá defesa, ataque, durabilidade e peso. **Qualidade** (Comum, Bem-feito, Excelente) vem da perícia de quem fabrica. **Raridade** é disponibilidade. **Elemento e encantamento** são poderes adicionais, em dados separados do material.
- **Profissões sem classe:** cada atividade é uma perícia que sobe com o uso.
- **Futuro:** minas, fazendas, forjas e lojas próprias partem do local de produção que já existe (conta, estoque, equipe, salário). Nós, receitas e ferramentas não dependem de quem usa, então empregados poderão usá-los. Nada disso se constrói agora. A renovação dos mercados não pode virar dinheiro grátis para uma propriedade.

## 10. Dependências

| Frente | O que o piloto precisa |
|---|---|
| Maestro | juntar o #386 e as fatias em ordem (pilha do #396 ao #417); registrar ECO-3 e ECO-4 como proposta na fila; atributos de combate por material; levar a Arthur, depois do teste dele, o texto do 18.14, as perguntas P59, P60, P62 e P63 (seção 11) e a pergunta nova da regra "uma receita por peça" (quais partes de armadura e quais tipos de arma, seção 7.3) |
| Arte | ids combinados e sem mudança: `pickaxe_*` e `axe_*` (pedra, bronze, ferro e aço, níveis 1 a 4); os ícones das picaretas e dos machados estão versionados (#404) e entregues à UX/UI com SHA-256; os ícones de `ore`, `metal`, `iron_ore`, `iron_bar` e `steel_bar` e as três jazidas foram aceitos por Arthur em 16/12, com os PNG já entregues à UX/UI e os GLB ao Maestro; a pedra da jazida segue só cenário (não é minerável) |
| UX/UI | integrar os PNG da Arte (os três testes de imagem de bem esperam por isso); o texto da oficina para receita de bem (S3b, na oficina antiga) e, no visual B, o nível da ferramenta, o requisito do nó e as receitas com saída em bem; **a oficina nova (visual B) tem de caber 12 receitas a 1152x648 sem cortar o "Fabricar"** (a UX/UI prova com 21 receitas sintéticas, ramo `ux-oficina-b`); a recusa de coleta não diz qual ferramenta falta; o bem genérico `tool` (Ferramenta) continua à venda e não coleta nada para o jogador, então o nome pede um rótulo. A oferta de venda já chega da leitura com a queda (E1) |

## 11. Decisões que dependem de Arthur

**Agora (o Maestro leva a Arthur depois do teste dele):** a ativação (E1-4 e E1-5, valores da seção 2.1) vai primeiro à versão de teste dele e só entra no `main` depois do teste e da aprovação dele; as emendas já foram autorizadas em 14/12 (#386). Além do texto do contrato 18.14 (com a regra R21 ampliada e os primeiros minutos, seção 1.1), o piloto abriu quatro perguntas, cujo texto está em `docs/operacao/PENDENCIAS.md` (do Maestro): **P59**, as receitas que o jogador já conhece no começo (a lista do Aprendiz vai de 3 para 4 com o machado de bronze); **P60**, regravar os cinco valores de hash no estado final do piloto e abrir o save antigo (E3-0/S4b), só na integração e só com a autorização específica dele (DEC-175); **P62**, se o painel clássico do inventário ainda precisa existir; **P63**, a mochila de 60 de capacidade não comporta uma unidade de cada um dos 21 bens (67 de peso): o suporte do teste muda já e a capacidade só depois da medição do robô, que mostrou pico de 59 de 60 e um único bloqueio por mochila cheia em 30 dias (seção 7.2).

**Depois da resposta de Arthur de 16/12 (relato da `lw-economia`):** as escolhas da Economia para P59, P60, P62, P63 e o ritmo estão na seção 7.3. No registro do Maestro, P59, P60, P62 e o ritmo seguem abertos até a confirmação direta dele; a pergunta nova (partes de armadura e tipos de arma) é de design do `character` e vem depois do piloto de ferramentas e da primeira experiência jogável.

**Decididas por Arthur em 15/12:** a ordem dos metais (bronze → ferro → aço); materiais e ferramentas começam já, em ramo isolado; as ferramentas são itens separados por tipo e nível (picareta e machado de pedra, bronze, ferro e aço); a pedra se compra no mercado inicial; sem desgaste nem reparo agora.

**Em aberto (só dele): o ritmo de aprendizado da forja.** Teste isolado de 15/12 (modelo analítico da perícia, que reproduz os 228 de hoje; nada mudou no jogo): com ganho por uso 4, o Profissional pede 228 espadas (456 de metal); com 8, 133; com 16, 55 (110 de metal, cerca de 20 minutos de oficina a 1x). O trecho Profissional → Mestre quase não muda (de 1.656 para 1.304 armaduras leves; a pesada cai de 124 para 31), porque o ganho mínimo domina acima do nível 45. Leitura: 16 acelera o começo, mas o meio só deixa de ser repetição com receitas novas em dificuldades intermediárias, que é o que a fundição e as ferramentas trazem. **Medição no robô (S7, 16/12, seção 7.2):** com 4 e com 8 o ferro e o aço ficam fora de alcance (o robô para na perícia 22 e 24, com cerca de 30 moedas e 55% do tempo esperando, e não muda nos 60 dias); com 10, 12 e 16 o Profissional chega nos dias 11, 10 e 6 e a renda em 30 dias vai de 8,1 a 9,5 mil; em todos o que o nível destrava acaba na picareta de aço. Leitura: o piso é o 10, e entre 10 e 16 o que muda é o dia, não o desfecho; o valor definitivo depende de haver conteúdo depois do aço. Sugestão: 16 só na cópia de demonstração (autorizado por Arthur para teste isolado), valor definitivo depois da próxima leva de conteúdo. A decisão é dele.
