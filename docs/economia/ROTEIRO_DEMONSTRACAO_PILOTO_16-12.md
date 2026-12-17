# Demonstração do piloto (cópia J): roteiro e dados (16/12, para o Maestro adaptar)

**Para a versão 0.0.2, o roteiro do ciclo é `ROTEIRO_0.0.2_PILOTO.md`.** Este documento fica como registro da cópia J.

Texto pronto para a entrega da demonstração (J). Não é aceite nem teste obrigatório. A cópia J (ramo local `eco-demo-piloto-j`, sem push) é a cópia de interface do Maestro (`jogar-experiencia-2`: visual B no inventário, na coleta, na oficina com as 12 receitas e no mercado; ícones novos de minério e barras; jazida de bronze em 3D) mais o piloto inteiro (#417) e o ganho 16 da forja, que vale só nela. Partida nova e saves separados (o Maestro monta). A cópia de teste anterior de Arthur continua como está.

## Como começar: a medição de verdade é a COMPLETA

- **Completa (a que vale como medição):** 100 moedas, perícia 0, ganho 16, nenhum dado mudado. É o ciclo que o robô fez até a picareta de aço em 6 dias do jogo (cerca de 3 horas a 1x, 90 minutos a 2x); uma pessoa ainda não foi medida.
- **Rápida (só para olhar ferro, aço e as receitas sem as cerca de 55 espadas; aprovada pelo Maestro só nesta cópia, nunca no `main`):** o lançador troca, só na cópia, `data/economy/owner_kinds.json` (linha `player`): `initial_balance` de 100 para 300; e `data/character/skills.json` (só a linha `forging`): `professional_level` de 25 para 1. O `master_level` fica em 60 (decisão do Maestro, 16/12: Profissional sem Mestre), então a armadura pesada, que pede Mestre, fica fora da demonstração rápida. A primeira espada já dá 96 pontos de perícia com o ganho 16 (a receita é bem mais difícil que o nível 0 e o ganho cresce com a diferença): nível 6 logo na primeira peça. Nunca mexer em `starting_skill_level` de `character_params.json`: ele vale para todas as perícias e a coleta também viraria Profissional (rendimento ×1,5). Tempo e renda da rápida não valem como medição.

## Roteiro para Arthur (palavras simples)

Teclas: W A S D andam, Shift corre, **E interage** (mercado, oficina, coleta, concluir), **I** abre a mochila, Esc fecha, P pausa, - e = mudam a velocidade do tempo (1 a 4 são golpes de combate). Você começa (na completa) com 100 moedas, a Espada e a Armadura leve (**Peso: 10 de 60**).

1. **Mercado do povoado A** (E): compre a **Picareta de pedra** (cerca de 28) e o **Machado de pedra** (cerca de 26). As duas aparecem na mochila (I).
2. **Jazida de minério** (a uns 450 m do mercado A, no sentido +x do mundo; o jogo ainda não tem mapa nem bússola, a seta com a distância foi pedida à UX, e a jazida só aparece a menos de uns 380 m): colete umas 6 vezes, 2 Minérios cada. Entra **Minério** na mochila.
3. **Mercado:** venda um pouco do Minério (botão Vender) e guarde o resto.
4. **Oficina** (marcador violeta perto do mercado A, E): fabrique **Metal** (6 Minérios dão 3 Metais, 15 min) e depois a **Picareta de bronze** (3 Metais, 20 min). Conclua cada uma (botão Concluir, ou E na oficina).
5. **Jazida de ferro** (a uns 410 m do mercado A, no sentido +z do mundo, só com a coluna de marcação): com a Picareta de pedra o jogo **recusa**; com a de bronze entra **Minério de ferro** (2 por coleta).
6. **Oficina:** as receitas de ferro e aço aparecem **"Travada: patamar Profissional"**. Suba a Forja fabricando **Espadas** (2 Metais, 18 min) e vendendo na aba **Vender equipamento** do mercado. Com o ganho 16 são cerca de 55 espadas (uns 20 minutos só de fabricação a 1x, fora a coleta e a fundição do minério). A linha **"Forja: ..., nível ..."** mostra o nível; Profissional é 25.
7. **Já Profissional:** funda ferro (6 Minérios de ferro dão 3 Barras de ferro), faça **Picareta e Machado de ferro**; funda aço (3 Barras de ferro dão 2 Barras de aço), faça **Picareta e Machado de aço**. As quatro ferramentas pedem 30 Minérios de ferro, tudo o que a jazida tem cheia (volta 1 por hora do jogo).
8. **Madeira:** o bosque (uns 90 m a oeste do mercado A) só dá Madeira com machado; sem ele o jogo recusa. Machado melhor gasta menos tempo e rende mais (a melhor ferramenta da mochila é usada sozinha).

**Ainda NÃO existe:** desgaste e conserto; pagar o instrutor pela receita (a regra existe, a tela não); cobre e estanho; carvão no aço (aço = só Barras de ferro); armaduras e espadas de ferro e aço (esperam os números de combate do Maestro); seta ou mapa até as jazidas; animação e ferramenta na mão por tipo de coleta (Arthur aceitou os clipes de cortar e de minerar; a ligação, por bem, madeira = machado e minério = picareta, e as ferramentas em 3D estão só na cópia local do Maestro: a J só as tem se ele as juntar); planta, carcaça, plantio e arar.

**Como contar:** funcionou do começo ao fim? Quanto tempo levou, no relógio de verdade? Algum número, peça ou moeda sumiu ou apareceu sem explicação? Algo estranho na tela (texto cortado, receita fora da janela)?

## O que muda nos dados com o ganho 16 (ramo local `eco-demo-piloto-g16`, junto na cópia J)

- `data/character/skills.json`: o `gain_base` da **forja** vai de 4 para 16 (uma linha; as outras cinco perícias ficam em 4).
- No jogo: o Profissional chega com cerca de 55 espadas em vez de 228. Preços, receitas, nós e mercados são os do #417; nada mais muda.
- Testes: 6 fixam o ganho de hoje e ficam vermelhos, sem serem alterados: `test_skill_defs` e `test_skill_rule` (o valor do arquivo), `test_forged_item`, `test_forge_goods_recipe_use` (2 testes) e `test_forge_delivery_adapter_recipe_use` (o nível depois do primeiro uso: 6 em vez de 2). Se Arthur aprovar o 16 no `main`, os 6 entram em PR de teste alterado ("Aguarda aprovação de Arthur (teste alterado)"), com a tabela antes, depois e motivo; a lista completa vem do CI.
- Os hashes literais (DEC-175) não são regravados nesta cópia, e o valor definitivo do ganho é decisão de Arthur (seção 11 do plano).
- A medição de 90 dias com ganho 16 (seção 7.3 do plano) não mostrou problema no mundo; o valor definitivo espera o conteúdo depois do aço.

## Conferência da cópia J (16/12, sem janela)

- Junção: `jogar-experiencia-2` (820a0da1) + #417 (91eaf3ec) + ganho 16 (2c9aceb8). Dois conflitos, resolvidos sem apagar nada: o total do manifesto de licenças da interface (recalculado da árvore junta: 51 arquivos, 5.422.303 bytes) e o fim do teste de equipar de `test_player_journey` (texto do peso do visual B e 39 moedas do piloto). Fica de fora só a marca-base (#399), que não é da economia.
- Oficina B com saída em bem: a casa mostra a figura e o nome do bem, e a quantidade aparece no detalhe ("Produz: N × nome"); com 12 receitas, a 1152 x 648 são 4 casas por linha, 3 linhas, todas à vista sem rolar; a 900 x 570 são 3 por linha, 4 linhas, 6 à vista e a lista rola dentro da página para as outras (medido sem janela).
- Bateria completa sem janela (19 min): 4279 testes, 4233 passam, 38 falham e 8 ficam pendentes (o modelo da Ice Warrior fica fora do Git). Os 38: 5 de hash (DEC-175), 2 de save gravado pelo main e 1 do painel antigo da mochila (P62), os esperados do #417 (os 3 de imagem passam: os PNG do #419 vieram na cópia); 7 do ganho 16 (`test_skill_defs`, `test_skill_rule`, `test_forged_item`, `test_forge_goods_recipe_use` ×2, `test_forge_delivery_adapter_recipe_use` e `test_player_journey`: a forja sai em nível 6 e não 2 depois da primeira espada); e 23 novos de uma só causa, testes da interface escritos para 10 bens e para o bem genérico `tool`: `test_gather2_view` (15) e `test_demo_activity_clips` (2) começam a coleta do bosque sem machado, que o piloto exige, e `test_market2_view` (6) conta 10 linhas e espera o Pão primeiro, e há 21 bens. Nenhum é defeito do jogo; o ajuste é o mesmo dos 48 testes do #417 (dar o machado ou a picareta e contar 21). Decisão do Maestro (16/12): nenhum PR agora; os 23 entram numa tabela só com os 48 do #417, para a pergunta única a Arthur na integração do piloto, e até lá ninguém mexe nos testes da interface. O ajuste dos 21 que estão em PRs de interface já está pronto, verificado e só em commits locais; a tabela dos 23, por teste, está em `docs/economia/TESTES_UI_ALTERADOS_16-12.md`.
- Para a animação por tipo de coleta: `SimBridge.peek_gather_nodes().nodes[i].tool_kind` (texto, `axe` ou `pickaxe`), vindo do #400. O Maestro a liga por enquanto pelo bem e troca para o `tool_kind` quando a pilha do piloto entrar.
