# Demonstração do piloto: roteiro e dados (rascunho de 16/12 para o Maestro adaptar)

Texto pronto para quando o Maestro pedir a demonstração (J). Não é aceite nem teste obrigatório. Cópia isolada, partida nova, sobre a cópia da interface de Arthur; o ganho 16 da forja vale só nela. A cópia de teste de Arthur continua sem o piloto.

## Roteiro para Arthur (palavras simples)

Teclas: W A S D andam, Shift corre, **E interage** (mercado, oficina, coleta, concluir), **I** abre a mochila, Esc fecha, P pausa, 1 e 2 mudam a velocidade do tempo. Você começa com 100 moedas, a Espada e a Armadura leve (**Peso: 10 de 60**).

1. **Mercado do povoado A** (perto de (313, 556), E): compre a **Picareta de pedra** (cerca de 28) e o **Machado de pedra** (cerca de 26). As duas aparecem na mochila (I).
2. **Jazida de minério** (povoado B, perto de (760, 625), E; cerca de 450 m a pé): colete umas 6 vezes, 2 Minérios cada. Entra **Minério** na mochila.
3. **Mercado:** venda um pouco do Minério (botão Vender) e guarde o resto.
4. **Oficina** (marcador violeta perto de (306, 564), E): fabrique **Metal** (6 Minérios dão 3 Metais, 15 min) e depois a **Picareta de bronze** (3 Metais, 20 min). Conclua cada uma com E.
5. **Jazida de ferro** (perto de (500, 925), E; cerca de 410 m do povoado A): com a Picareta de pedra o jogo **recusa**; com a de bronze entra **Minério de ferro** (2 por coleta).
6. **Oficina:** as receitas de ferro e aço aparecem **"Travada: patamar Profissional"**. Suba a Forja fabricando **Espadas** (2 Metais, 18 min) e vendendo na aba de vender equipamento do mercado. Com o ganho 16 são cerca de 55 espadas (uns 20 minutos de fabricação a 1x). A linha **"Forja: ..., nível ..."** mostra o nível; Profissional é 25.
7. **Já Profissional:** funda ferro (6 Minérios de ferro dão 3 Barras de ferro), faça **Picareta e Machado de ferro**; funda aço (3 Barras de ferro dão 2 Barras de aço), faça **Picareta e Machado de aço**. As quatro ferramentas pedem 30 Minérios de ferro, tudo o que a jazida tem cheia (volta 1 por hora do jogo).
8. **Madeira:** o bosque (perto de (225, 575)) só dá Madeira com machado; sem ele o jogo recusa. Machado melhor gasta menos tempo e rende mais (a melhor ferramenta da mochila é usada sozinha).

**Ainda NÃO existe:** desgaste e conserto; pagar o instrutor pela receita (a regra existe, a tela não); cobre e estanho; carvão no aço (aço = só Barras de ferro); armaduras de ferro e aço; os ícones novos de minério e barras e a oficina nova com 12 receitas dependem da UX/UI.

**Como contar:** funcionou do começo ao fim? Algum número, peça ou moeda sumiu ou apareceu sem explicação? Algo estranho na tela (texto cortado, receita fora da janela)?

## O que muda nos dados com o ganho 16 (ramo local `eco-demo-piloto-g16`, sobre a ponta do #417)

- `data/character/skills.json`: o `gain_base` da **forja** vai de 4 para 16 (uma linha; as outras cinco perícias ficam em 4).
- No jogo: o Profissional chega com cerca de 55 espadas em vez de 228. Preços, receitas, nós e mercados são os do #417; nada mais muda.
- Testes (lista local parcial: 37 arquivos que tocam a perícia da forja, 314 testes): 6 fixam o ganho de hoje e ficam vermelhos, sem serem alterados: `test_skill_defs` e `test_skill_rule` (o valor do arquivo), `test_forged_item`, `test_forge_goods_recipe_use` (2 testes) e `test_forge_delivery_adapter_recipe_use` (o nível depois do primeiro uso: 6 em vez de 2). O sétimo vermelho, `test_player_journey`, já é da oficina antiga (UX). Se Arthur aprovar o 16 no `main`, os 6 entram em PR de teste alterado ("Aguarda aprovação de Arthur (teste alterado)"), com a tabela antes, depois e motivo; a lista completa vem do CI.
- Duração: o robô fez o ciclo até a picareta de aço em 6 dias do jogo (3 horas a 1x, 90 minutos a 2x); uma pessoa não foi medida.
- Os hashes literais (DEC-175) não são regravados nesta cópia, e o valor definitivo do ganho é decisão de Arthur (seção 11 do plano).
- Opcional, não feito: atalhos para encurtar a demonstração (perícia de forja inicial mais alta, mais moedas): decisão do Maestro.
