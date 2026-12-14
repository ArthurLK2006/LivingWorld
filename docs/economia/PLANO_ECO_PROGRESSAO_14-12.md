# Economia e progressão: ECO-1 a ECO-8 (PROPOSTA de 14/12)

**Nada aqui está adotado.** Organiza a frente da economia a partir do pedido de Arthur de 14/12; os nomes ECO-1 a ECO-8 não mudam o roadmap oficial. Cada mudança no jogo passa por revisão das decisões, autorização específica de Arthur e integração pelo Maestro. Todos os números de materiais e ferramentas são **[HIP]** e ainda não foram balanceados.

## 1. Onde estamos

| Etapa | No jogo (main) | Pronto em PR | Falta para fechar |
|---|---|---|---|
| ECO-1 economia comercial | mercados com preço por estoque, livro-razão, compra, venda, save | #375 (prova, desligada), #365 (espada; precisa atualizar com o main), #368 (mina; não recomendada agora), #369 (análise) | decidir a adoção e revisar as decisões (seção 3) |
| ECO-2 primeiro ciclo | coleta mais rápida, que guarda a parte feita ao parar (#376), fabricação, instrutor, venda de peça, save/load | telas #371, #372, #377 (rascunhos) | fabricar dar lucro, ritmo de aprendizado, caixa dos mercados, ritmo da coleta (seção 4) |
| ECO-3 materiais | 10 bens genéricos (um "minério" e um "metal") | — | desenho (seção 6) e decisão de escopo |
| ECO-4 ferramentas | uma "ferramenta" sem níveis, exigida na coleta | — | desenho (seção 7) e decisão |
| ECO-5 equipamentos | espada, armadura leve e pesada; 3 faixas de qualidade | — | materiais, armadura média e peça de cabeça |
| ECO-6 profissões | 6 perícias (coleta, forja, comércio e 3 de combate) | — | perícias novas por uso |
| ECO-7 propriedades | casa fora do v0.1 | — | decisão futura |
| ECO-8 automação | emprego de NPC por contrato | — | decisão futura |

## 2. Resultado da prova (#375)

Robôs, 40 dias, moedas por dia de jogo (10 primeiros dias entre parênteses); detalhes no corpo do #375.

| Jogada | Hoje | Só mercado A + #365 | Três mercados + #365 |
|---|---|---|---|
| Coletar e vender | 47 | 47 | 47 |
| Só revender (limite 1/4 do coletor) | 27 (72) | 27 (72) | 27 (68) |
| Só fabricar e vender (limite 3 vezes) | 0 | 48 (148) | 22 (25) |
| Coletar e fabricar sem olhar o preço | −2 | 51 | −2 |

- O mercado A, que hoje chega ao dia 40 com 3 moedas, passa a ter 3.000.
- Sem o #365, fabricar continua dando prejuízo mesmo com a regra.
- Só revender: igual a hoje; ganho único que acaba por volta do dia 20.
- Nos três mercados o abuso de fabricação fica contido, mas o ferreiro atento ganha menos da metade do coletor.

**Recomendação: corrigir pontualmente e então adotar** (regra nos três mercados, junto com o #365, margem da fabricação calibrada até o ferreiro atento ganhar ao menos o mesmo que o coletor, #368 fora). Viabilidade: medida. Diversão: só Arthur jogando.

## 3. ECO-1: o mínimo para encerrar

1. **Decisão de adotar** a economia híbrida: o mercado passa a ter fontes declaradas de moeda (renovação do orçamento e compra externa abstrata) e reposição de estoque com piso, sempre no livro-razão com motivo próprio.
2. **Revisões formais:** DEC-149 (mercado só com o caixa inicial, sem sumidouro), DEC-046 (a economia segue conectada: registrar o comércio externo como fonte), o contrato da economia e os valores de referência da DEC-175 (mudam de propósito). A P29 segue só como diagnóstico, com os critérios da seção 5.
3. **Regra nos três mercados**, não só no A.
4. **Integrar a espada do #365** junto (sem ela fabricar dá prejuízo); ela precisa antes juntar o main, que mudou o mesmo arquivo com os tempos novos.
5. **Testes de ciclo** no PR de adoção: integridade, determinismo, save/load, falta de estoque, falta de caixa e renovação (a prova já traz 10 testes de base).

## 4. ECO-2: bloqueios restantes

| Bloqueio | Evidência (medida) | Saída proposta |
|---|---|---|
| Fabricar dá prejuízo | hoje a espada vende por 30 e o metal dela custa cerca de 60 | #365 (2 metais, valor 100) |
| Aprender é lento demais | profissional em forja só depois de ~230 espadas (60 dias de jogo no robô); a armadura leve ainda pede 400 moedas e a pesada exige mestre e 1.200 | ajustar o ganho da perícia (dado) para um alvo de tempo |
| Mercado sem caixa | sem renovação, o mercado A tem 3 moedas no dia 40 | ECO-1 |
| Telas | oficina e coleta novas em rascunho | teste de Arthur (#371, #372, #377) |
| Coleta ainda lenta e sem ver os itens entrando | teste de Arthur em 14/12 | o Maestro levou a proposta a Arthur (cada unidade cai na mochila, metade do tempo); efeito na economia pequeno |
| Diversão | nenhum robô mede | Arthur jogar um roteiro curto depois da adoção |

## 5. Critérios: o que continua, o que muda, o que fica para depois

- **Continuam:** conservação contábil (toda moeda e bem com origem e destino), determinismo, save/load, nenhuma exploração trivial de dinheiro infinito.
- **Mudam (precisam de decisão escrita):** "quantidade de dinheiro fixa" vira "fontes e destinos declarados"; a régua de sustentabilidade de centenas de dias vira os 10 passos do jogador (começar, comprar ferramenta, coletar, vender, comprar material, fabricar, lucrar, aprender, reinvestir, continuar depois das renovações).
- **Ficam para depois:** equilíbrio financeiro de cada NPC, soak de 1 ano como portão da progressão, propriedades.

## 6. Matriz de materiais

"Pano" (arte) e "tecido" (dados) são o mesmo material. Preço relativo: 1 = o metal de hoje (16 moedas).

| Nº | Material | Classe | Obtenção | Processamento | Requisito | Raridade | Preço rel. | Hoje no jogo |
|---|---|---|---|---|---|---|---|---|
| 1 | Tecido | orgânico | lã (tosquia) | tecelagem: lã → tecido | costura, aprendiz | comum | 0,6 | lã e tecido existem; não há roupa |
| 2 | Couro | orgânico | pele (caça) | curtume: pele → couro | couraria, aprendiz | comum | 0,8 | não |
| 3 | Osso | orgânico | osso (mesma caça) | corte e limpeza | fabricação, aprendiz | comum | 0,5 | não |
| 4 | Cobre | metal | minério de cobre | fundição: minério + madeira | forja, aprendiz | comum | 1 | proposta: o "minério" e o "metal" de hoje viram cobre (só o nome) |
| 5 | Bronze | liga | cobre + estanho | fundição de liga | forja, aprendiz avançado | incomum | 1,6 | não (receita com 2 insumos já existe) |
| 6 | Ferro | metal | minério de ferro, mais longe | fundição | forja, profissional | incomum | 2 | não |
| 7 | Aço | liga | ferro + carvão | forno de refino | forja, profissional | raro | 3,5 | não |
| 8 | Obsidiana | mineral raro | área perigosa | lapidação, sem fundir | forja, profissional | raro | 5 | não |
| 9 | Mithril | metal fantástico | veio raro, exige combate | fundição especial | forja, mestre | muito raro | 10 | não |
| 10 | Cristal | fantástico | masmorra | entalhe sobre base de metal | forja, mestre | excepcional | 12 | não |

**Uma estrutura para os dez:** cada material é um conjunto de dados, sem sistema próprio: bens (bruto e processado), nó ou fonte, receita de processamento, nível de ferramenta para coletar, e receitas de peça com multiplicadores de defesa, ataque, durabilidade e peso. Os carregadores atuais de bens, nós, receitas, itens e forja já leem isso de `data/`; o que pede código é: nível de ferramenta no nó, armadura média, peça de cabeça e espólio de caça.

**Ordem de entrada proposta:** 4 e 5 (cobre, bronze), depois 1, 2 e 3 (tecido, couro, osso, que pedem estação e caça), 6 e 7 (ferro, aço), e por último 8, 9 e 10 (exploração e combate).

## 7. Ferramentas

Hoje: uma "ferramenta" genérica (feita de metal), exigida para madeira e minério, sem níveis e sem desgaste para o jogador.

| Ferramenta | Serve para | Melhora com o nível |
|---|---|---|
| Picareta | minérios, obsidiana, cristal | acessa nó mais difícil, menos tempo, mais rendimento |
| Machado | madeira | menos tempo, mais rendimento |
| Faca de caça | pele e osso | mais rendimento |
| Foice ou enxada | lavoura | mais rendimento |
| Martelo e tenaz | forja | menos tempo, mais qualidade |
| Instrumentos de costura e curtume | tecido e couro | menos tempo, mais qualidade |

- **Níveis:** rústica (a de hoje) → cobre → bronze → ferro → aço → mithril.
- **Regra única:** o nó pede um nível mínimo de ferramenta (acesso); o nível da ferramenta e a faixa da perícia somam em tempo e rendimento; o estoque do nó continua limitando a capacidade.
- **Primeira entrega:** picareta e machado de cobre e de bronze. Sem desgaste na primeira versão.

## 8. Equipamentos e profissões

| Dimensão | O que decide | Estado |
|---|---|---|
| Material | defesa, ataque, durabilidade, peso | a criar (ECO-3) |
| Qualidade | habilidade de fabricação (Comum, Bem-feito, Excelente) | existe |
| Raridade | disponibilidade; afixos depois | tudo "comum" hoje; afixos são da Expansão D |
| Elemento e encantamento | poderes e efeitos | Expansão A, por decisão própria |
| Proficiência | o que se consegue fabricar e usar | existe para forja e combate |

Fabricar, comprar, caçar, combater e explorar dão peças do mesmo catálogo. A arte já tem leve, média, pesada e peça de cabeça; o jogo só tem leve e pesada e não tem espaço de cabeça.

**Profissões sem classe:** cada atividade é uma perícia que sobe com o uso (coleta, forja e comércio existem; mineração, lenha, caça, lavoura, couraria e costura entram como perícias novas ou divisões das atuais). Trocar de atividade é livre.

## 9. Propriedades, funcionários e automação (direção, sem implementar)

O **local de produção** de hoje (conta, estoque, insumos, capacidade, equipe, salário, manutenção, receita) é a base de fazenda, mina, madeireira, forja, oficina e laboratório: falta o dono jogador, comprar o local, contratar (os contratos de trabalho dos NPCs) e aportar ou retirar dinheiro. A loja do jogador vende para uma demanda agregada e limitada, com preço que cai, como na prova. A renovação dos mercados não pode virar dinheiro grátis para a propriedade.

## 10. Mapa para o roadmap oficial

| Etapa | Onde cai | Depende de | Decisão necessária |
|---|---|---|---|
| ECO-1 | emenda à economia dentro da Fase 5 (não está no plano atual) | prova, #365 | DEC-149, DEC-046, DEC-175 |
| ECO-2 | critério de aceite do v0.1 (DEC-245): contratos 3, 4, 5 e 9 (LW-160, 148, 161, 173, 183, 184) | ECO-1, telas | nenhuma nova |
| ECO-3 | escopo novo, depois do v0.1; mais perto da Expansão D | ECO-2 | materiais; emenda à DEC-129 |
| ECO-4 | escopo novo, depois do v0.1 | ECO-3 (cobre, bronze) | ferramentas com nível |
| ECO-5 | base no v0.1 (LW-148); categorias e afixos na Expansão D; encantamento na A | ECO-3, arte, combate | armadura média e cabeça |
| ECO-6 | perícias no v0.1; marcos e talentos na Expansão B; alquimia na A | ECO-3 e 4 | por pacote |
| ECO-7 | compra de casa na Expansão D; estabelecimento do jogador é escopo novo (fora pelo corte da LW-146) | ECO-1 a 4 | nova |
| ECO-8 | não planejado; reaproveita vagas e contratos (DEC-157, DEC-165) | ECO-7 | nova |

## 11. O que anda sem esperar

Este desenho e o catálogo de dados dos materiais; medições em cópia (ritmo da perícia, preço dos materiais); testes de ciclo para o PR de adoção; alinhamento de nomes com a arte e das telas com a UX/UI. **Não anda sozinho:** adotar a economia, criar bens, itens ou níveis de ferramenta, mudar decisão.

## 12. Decisões que dependem de Arthur

| Nº | Pergunta | Recomendação |
|---|---|---|
| 1 | Adotar a economia híbrida, com os ajustes da seção 2? | Sim, depois da calibração e da revisão das decisões (DEC-149, DEC-046, contrato, DEC-175) |
| 2 | O "metal" e o "minério" de hoje viram cobre? (só o nome) | Sim: a primeira forja do jogo passa a ser de cobre e o ferro fica como evolução |
| 3 | Em quanto tempo de jogo o jogador deve chegar à armadura leve? | Algumas horas ativas, não semanas: ajustar o ganho da perícia |
| 4 | Depois do ciclo básico, o próximo escopo é materiais e ferramentas (ECO-3 e ECO-4)? | Sim, começando por cobre e bronze, picareta e machado |
| 5 | Armadura média e peça de cabeça entram na ECO-5? (a arte já tem as duas) | Sim, junto dos materiais |
