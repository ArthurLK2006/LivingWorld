# Proposta técnica: progressão profissional híbrida e o ritmo de 6 a 10 h e de 15 a 25 h (02/12/2026)

**Estado: PROPOSTA para o aceite de Arthur. Nenhum dado, regra, teste ou arquivo protegido foi alterado; a recompra segue 5000.** Responde ao item 2 do relatório pedido na orientação de 02/12 (`docs/operacao/ORIENTACAO_ARTHUR_02-12.md`, decisões O-1 a O-8). O cálculo está em `docs/economia/experimentos/progressao-02-12/modelo_progressao.py` (Python, só biblioteca padrão; a saída completa em `saida_modelo.md` na mesma pasta). **O modelo foi revisado por um revisor independente (veredito CONFERE COM AJUSTES; os ajustes foram aplicados):** a réplica da regra de `skill_rule.gd` bate com a dele em 2.709 estados e nos oito números já documentados; os dados (receitas, valores, recompra, relógio) batem com os arquivos reais. **Medido** é a regra, os dados e o relógio; **hipótese a calibrar** é tudo que está marcado como tal (suprimento de metal, renda extra, contratos, instrutor, livros, novidade, marco).

## 1. O que a meta de Arthur quer dizer em números

- 6 a 10 h de dedicação ativa a 1x são **12 a 20 dias de jogo** (1 dia = 30 min reais); 15 a 25 h são **30 a 50 dias**.
- Hoje o Profissional exige **850 pontos** de habilidade e o Mestre mais **3.290**. Para caber nas janelas, o jogo precisa dar de **43 a 71 pontos por dia** na primeira fase e de **66 a 110** na segunda.
- **A fabricação em si ocupa pouco do dia** (a espada leva 25 s reais; 2,5% a 15% do dia, tabela 10 do modelo). O resto das horas é coleta, contratos, deslocamento e exploração. **O ritmo é decidido pelo suprimento de metal por dia, não pelo relógio da forja.**

## 2. Onde o jogo de hoje falha (medido pelo modelo)

| Hoje | Aprendiz>Profissional | Profissional>Mestre |
|---|---|---|
| Só pela prática | 228 espadas, 684 metal (1,2 ponto por metal); **170 das 228 acontecem entre os níveis 20 e 25**, porque a espada (dificuldade 20) só ensina até o nível 20 | cerca de **1.656** fabricações e 5.221 metal (a espada e a armadura leve rendem 1 ponto por uso no piso); a armadura pesada só abre para quem **já** é Mestre |
| Com instrutor sem limite (DEC-243 como está) | **26 fabricações** (104 metal) com a armadura leve comprada por 400 no nível 0: **pagar compra o título quase sem prática** | 152 fabricações com a pesada comprada por 1.200 |

Dois defeitos de desenho: **(1)** as janelas de dificuldade das receitas (20, 45, 70) **não se encadeiam** com os patamares (25 e 60): a receita seguinte só abre quando a anterior já deixou de ensinar; **(2)** o instrutor **não tem limite de competência**: dá o título por dinheiro. Nenhum dos dois é de fórmula.

## 3. O menor conjunto de alterações (5 números, 1 regra do instrutor e o suprimento)

| # | Alteração | Onde | Efeito medido (prática pura) | Custo e risco |
|---|---|---|---|---|
| 1 | **Limiares da habilidade `forging`: Profissional no nível 20 (hoje 25) e Mestre no 45 (hoje 60)** | `data/character/skills.json`, linha `forging` (2 números) | as três receitas passam a se encadear (espada 0 a 20; armadura leve 20 a 45; pesada a partir do 45). Pontos: 850 para 580 e 3.290 para 1.850. Usos: 58 espadas (174 metal) e 152 armaduras leves (608 metal) | os testes que fixam 25 e 60 para o `forging` mudam; as outras cinco habilidades não mudam |
| 2 | **Menos metal por receita: espada 3 para 2, armadura leve 4 para 2, pesada 8 para 4** | `data/character/forge_recipes.json` (3 números) | metal da primeira fase 174 para **116** e da segunda 608 para **304**; a espada custa cerca de 32 e paga 30 ao Aprendiz (perda de 2 em vez de 18): **resolve o prejuízo do Aprendiz sem mexer na recompra de 50%** | muda o custo dos itens (a armadura pesada: 64 de metal contra 70, 140 e 175 pagos por patamar); conferir os testes de forja e de venda |
| 3 | **Suprimento de pelo menos 6 metal por dia para o jogador** | o mundo (E4b mede o que as correções das cadeias sustentam) | com 1 e 2: **Aprendiz>Profissional 10,0 h e Profissional>Mestre 25,5 h**, as bordas de cima das janelas de Arthur | hoje a reposição sustentada de metal medida é **zero** (E3, `docs/economia/balanceamento-venda-02-12.md` seção 8); nos 10 primeiros dias o jogador conseguiu cerca de 3 por dia só gastando o estoque inicial |
| 4 | **Instrutor dentro da competência**: ensina uma receita só se o nível do aluno chegar a 3 níveis do nível em que ela abre | regra do aditivo A (instrutor) | fecha o atalho: a aula antecipa a receita em até 3 níveis e dá mentoria, mas não dá o título | tolerância e mentoria são hipóteses; é a regra de Arthur ("pagar não dá domínio sem prática") |
| 5 | **Alavancas especiais** (contratos de encomenda, mentoria, descobertas, novidade, marco de título) | código pequeno e dados, cada uma em contrato próprio | seção 4 | só entram depois do aceite de cada uma |

**O que NÃO muda:** a fórmula de custo (10 + 2 por nível) e a de ganho (4 pontos, +25% por nível de dificuldade acima, -20% abaixo, piso de 1), a recompra, os bônus de qualidade por patamar, o catálogo de 3 receitas (a DEC-243 permite até 4). Alternativas medidas e não escolhidas: **só aumentar a dificuldade da espada** (24 a 26) leva a primeira fase a 69 a 88 usos, mas deixa o Mestre inalcançável pela prática; **só os limiares** (alteração 1 sem a 2) exigem 8,7 e 12,2 metal por dia para as duas janelas, contra 5,8 e 6,1 com as duas (tabelas 6 e 9 do modelo).

## 4. Rotas comparadas (desenho com 1 e 2, 6 metal por dia, 40 moedas por dia de outra renda; o tamanho das alavancas é HIPÓTESE)

| Rota | Aprendiz>Profissional | Profissional>Mestre |
|---|---|---|
| Prática convencional | 10,0 h (58 fabricações) | 25,5 h (152 fabricações) |
| + contratos de encomenda (1 a cada 2 dias; o cliente dá o material e paga uma taxa de 40%) | 8,5 h (-15%) | 22,0 h (-14%) |
| + instrutor (aula 3 níveis antes do marco; mentoria de 6 usos com +25%) | 7,0 h (-30%) | 20,5 h (-20%) |
| + descobertas ou livros (1 a cada 10 dias; valem 1 nível; até 3) | 9,0 h (-10%) | 21,5 h (-16%) |
| + bônus de novidade (+20 pontos na 1ª fabricação de cada receita) | 9,5 h (-5%) | 25,5 h (0%) |
| + marco de título (aos 95% do nível, com 1 descoberta e uma obra difícil) | 8,5 h (-15%) | 18,0 h (-29%) |
| **Tudo junto (quem planeja bem)** | **5,5 h (-45%)** | **13,5 h (-47%)** |

- **A aceleração de quem planeja bem cai na faixa de 30% a 50%** que Arthur definiu, e **cada alavanca sozinha fica entre 0% e 30%**.
- **Nenhuma rota é obrigatória:** tirar UMA alavanca por vez da combinação completa nunca muda o resultado por mais de 10 pontos percentuais (tabela 8 do modelo); só a prática, sem nenhuma alavanca, já cabe nas janelas, nas bordas de cima (10,0 h e 25,5 h contra 10 h e 25 h).
- **Nenhuma alavanca dá nível:** todas somam pontos, abrem acesso ou encurtam o último trecho; o marco de título exige estar a 5% do nível e uma obra difícil com material raro.
- **A repetição cai:** de 58 e 152 fabricações (só prática) para 37 e 91 (tudo junto); o piso de 1 ponto da regra continua tornando a repetição de receita fácil pouco útil, sem teto artificial.

## 5. O ritmo é um botão de suprimento (só a prática, desenho com 1 e 2)

| Metal por dia ao jogador | Aprendiz>Profissional | Profissional>Mestre | Fabricação no dia |
|---|---|---|---|
| 3 (cerca de 1,5 espada) | 19,5 h | 51,0 h | 3,8% |
| 4 | 14,5 h | 38,0 h | 5,0% |
| **6** | **10,0 h** | **25,5 h** | 7,5% |
| 9 | 6,5 h | 17,0 h | 11,2% |
| 12 | 5,0 h | 13,0 h | 15,0% |
| ilimitado | 1,5 h | 5,0 h | só o tempo de oficina |

Para as janelas de Arthur o mundo precisa entregar ao jogador **de 6 a 9 metais por dia** de forma sustentável. **Quanto o mundo consegue** é a pergunta do estudo das cadeias (`docs/economia/proposta-cadeias-sustentaveis-02-12.md`).

## 6. Decisões e hipóteses (o que depende de Arthur)

1. **Limiares 20 e 45 para o `forging`** (alteração 1): aprova? É a menor mudança que encadeia as receitas; muda o que significa "Profissional" e "Mestre" só para a forja.
2. **Metal por receita 2, 2 e 4** (alteração 2): aprova? Fecha o prejuízo do Aprendiz sem mexer em 50%.
3. **Tolerância do instrutor** (3 níveis) e a ideia de mentoria: aprova como ponto de partida?
4. **Hipóteses a calibrar com dados reais depois da implementação:** tamanho de cada alavanca (contratos 1 a cada 2 dias com 40% de taxa; mentoria; livros; novidade; marco), `overhead` de 20 s por fabricação, metade do dia em oficina, preço do metal fixo em 16, renda extra de 40 por dia. O modelo avalia o dia inteiro (conservador em até 0,5 h por fase).
5. **Não medido:** o jogo real (o modelo é analítico), as armaduras com instrutor no mundo (o instrutor ainda não existe), contratos ligados, e o efeito de preço do metal quando o jogador compra 6 por dia (E4b).

## 7. Verificações previstas na implementação

- Os testes que leem `skills.json` e `forge_recipes.json` reais (limiares 25 e 60 do `forging`, 3 metais da espada) mudam de forma declarada; **nenhum teste é enfraquecido**.
- Os valores de referência de partida longa (DEC-175) não mudam: a forja é do jogador e o mundo sem jogador não a usa; confirmar por teste.
- Medir de novo, no jogo, o ciclo do Aprendiz (perda por espada), o do Profissional e o do Mestre com o desenho aprovado, e a conservação do dinheiro.

## 8. Confirmação na simulação real (04/12/2026): o ritmo hoje depende da economia

Experimento descartável no jogo real, sem janela (semente 1, limiares 20 e 45, metal 2 / 2 / 4, jogador-robô comprando até 6 metais por dia e vendendo o que fabrica). O harness (`exp_progressao.gd.txt`) e os dois CSV de saída (sem cabeçalho; as colunas estão nas chamadas `_csv` do harness) estão em `experimentos/progressao-02-12/simulacao-real-04-12/`. Para repetir: o patch e o `ExpFlags` de `experimentos/venda-balanceamento-02-12/`, `LW_FLAGS=A,B,F,G`, e os dados 20/45 e metal 2/2/4 numa cópia. **Nada foi alterado no jogo.**

| | Economia de hoje | Com as quatro regras (ABFG) | Modelo |
|---|---|---|---|
| Chegar a 20 (Profissional) | **não chegou em 120 dias** (nível 16: 31 fabricações) | 58 fabricações, **dia 20** | 58 fabricações, dia 20 |
| Chegar a 45 (Mestre) | não | **não chegou em 120 dias** (nível 39: mais 76 fabricações) | mais 152 fabricações, dia 71 |
| Metal obtido por dia (média) | 0,52 (acaba no dia 11) | 2,23 (falta do dia 28 ao 100) | 6 sempre |

- **Antes de consolidar:** a simulação confirma o modelo até Profissional **só com as quatro regras**; com a economia de hoje o metal dos mercados acaba no dia 11. Para Mestre, mesmo com elas, o **caixa dos três mercados se esgota** (dias 12 a 28): as peças não vendem, a mochila enche (limite de peso) e a compra de metal para do dia 28 ao 100; nos dias 118 a 120 os mercados ficam sem metal. No cenário de hoje o robô recebeu 335 moedas de teste. Os valores não devem ser fixados antes de a economia sustentar o suprimento.
- **O que "10 h" quer dizer:** são **dias de jogo** (30 minutos reais cada) limitados pelo suprimento de 6 metais por dia, não tempo na forja (o tempo gasto fabricando até Profissional é de menos de 1 hora). Se o seu alvo é "horas de jogo", o suprimento é o botão do ritmo; se for "horas fabricando", os números seriam outros. **Diga qual métrica vale.**
- Não medido: Mestre completo, outras sementes, regras isoladas, deslocamento e tempo de um humano. Testes e apoios fixam a espada em 3 metais (`craft_app_game.gd`, `sale_cycle_game.gd`, `test_workshop_view.gd`, `test_bridge_player_crafting.gd`, `test_bridge_player_items.gd` e contas à mão em `test_craft_interruption.gd`): mudar a receita pede atualizá-los.
