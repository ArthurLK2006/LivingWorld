# Contrato 18.14 (PROPOSTA): ferramentas por tipo e nível, requisito de coleta e receita do jogador com saída em bem

Estado: proposta da frente Economia (15/12/2026) para a aprovação de Arthur, pelo Maestro, ANTES de ir a `docs/modules/economy.md` e `docs/fase-5/dados.md` (como foi com a 18.13). Nada abaixo muda o jogo enquanto os dados não o ligarem: o código vai em fatias INERTES (E4-1 e E3-1) e a ligação dos dados vai depois (E4-2), em rascunho, até o teste e o "sim" de Arthur.

## 1. Em linguagem simples

1. Cada ferramenta é um bem à parte (picareta de pedra, machado de bronze...), com TIPO e NÍVEL. Compra-se no mercado ou se fabrica.
2. Cada recurso pede um tipo e um nível mínimo (o minério de ferro pede picareta de nível 2). O jogo usa a MELHOR ferramenta da mochila.
3. Ferramenta melhor coleta em menos tempo e, nos níveis altos, rende mais unidades. Ela não se gasta nem se conserta (sem desgaste, como hoje).
4. O bem genérico `tool` continua só para a manutenção dos locais de produção dos NPCs. A economia antiga não muda: só o jogador coleta em nós.
5. A oficina ganha receitas que transformam UM bem em OUTRO bem (fundir minério em metal; forjar uma picareta), na mesma sessão da forja de hoje, e elas também ensinam a perícia de forja.

### 1.1 Os primeiros minutos do jogador (o que muda, em palavras simples)

- **O que o jogador tem ao começar:** 100 moedas e, na mochila, a espada e a armadura leve do kit (10 de peso, de 60). Nenhuma ferramenta.
- **Hoje, no `main`:** a madeira e o minério pedem a mesma `Ferramenta` (28 moedas no mercado do povoado A); uma compra abre os dois.
- **No piloto:** cada recurso pede a sua ferramenta. A madeira (perto do povoado A) pede um machado de nível 1; o minério (no povoado B), uma picareta de nível 1; o minério de ferro (no povoado C), uma picareta de nível 2. Sem a ferramenta certa o jogo recusa a coleta.
- **A primeira ferramenta de cada tipo:** compra-se no mercado do povoado A, logo no começo: machado de pedra por 26 moedas e picareta de pedra por 28 (preço-base 24 e 26, mais a margem de 2 do mercado). As duas custam 54 das 100 moedas. A pedra não se coleta nem se fabrica no piloto (preferência de Arthur): só se compra, e a fabricação inicial pode vir depois.
- **A primeira de bronze:** compra-se pronta (preço-base 64 a picareta e 58 o machado, mais a margem; o estoque é pequeno) ou se faz na oficina: 6 de minério viram 3 de metal (fundição) e 3 de metal viram uma picareta ou um machado. As receitas do bronze já vêm conhecidas desde o começo (a lista inicial do jogador passa de 3 para 4 receitas com o machado: P59, decisão de Arthur).
- **O que custa a mais no começo:** uma ferramenta a mais do que hoje (26 moedas).
- **O que pode confundir (para a UX e os textos):** a `Ferramenta` genérica continua à venda (os NPCs a usam na manutenção) e já não coleta nada para o jogador; e o texto da recusa ("Você precisa de uma ferramenta para coletar aqui") não diz qual ferramenta falta. Sugestão: dizer "um machado" ou "uma picareta" e rotular a genérica como ferramenta de oficina.

## 2. Regras (cada uma vira teste)

**Bem-ferramenta** (`goods.json`, colunas novas OPCIONAIS)
- R1. `tool_kind` (snake_case, não vazio) e `tool_level` (1 a 9) vêm JUNTOS ou nenhum, e só em bem da categoria `tool`. Bem sem os dois (o `tool` de hoje) não serve a nó que pede tipo e nível.
- R2. `work_time_bp` (1 a 10000; padrão 10000): fração do tempo da coleta (10000 = 100%, 8000 = 80%). Nunca acima de 100%.
- R3. `yield_bonus` (0 a 100; padrão 0): unidades somadas ao rendimento do nó ANTES da faixa da perícia. `work_time_bp` e `yield_bonus` só em bem com `tool_kind`.
- R4. Um par (`tool_kind`, `tool_level`) pertence a UM bem só (sem empate na escolha da melhor).

**Requisito do nó** (`resource_nodes.json`)
- R5. O nó pede OU `tool_good_id` (forma de hoje: um bem exato; segue valendo) OU o par `tool_kind` + `min_tool_level` (1 a 9). Os dois, ou nenhum: dado inválido.
- R6. O tipo pedido existe em algum bem-ferramenta e o nível mínimo não passa do maior nível desse tipo (senão o nó seria impossível): dado inválido, com arquivo, item e campo.

**Coleta** (`Gathering.start`)
- R7. A ferramenta usada é o bem do tipo pedido, com 1 ou mais na mochila, de MAIOR nível. Só serve se o nível for no mínimo o pedido.
- R8. Na etapa da ferramenta (a 4ª recusa, mesma posição de hoje), sem nenhum bem do tipo: `ECON_TOOL_MISSING` (como hoje). Com bem do tipo, mas todos abaixo do pedido: `ECON_TOOL_LEVEL_TOO_LOW` (NOVO; a mensagem diz o nível pedido e o melhor que o dono tem). Nenhuma recusa escreve.
- R9. Tempo: `ends_minute = now + max(1, floor_div(duration_minutes * work_time_bp, 10000))`, com o `work_time_bp` da ferramenta usada (10000 na forma antiga).
- R10. Rendimento: `min(max_stock, max(1, floor_div((yield_units + yield_bonus) * yield_bp_da_faixa, 10000)))` (o `yield_bonus` da ferramenta usada; 0 na forma antiga).
- R11. A linha da coleta guarda a ferramenta usada (chave `tool_good_id`, NOVA e OPCIONAL, só quando o nó pede tipo e nível). O total e as entregas parciais se calculam por ela: vender a ferramenta no meio da coleta NÃO muda o resultado. Bem da linha que sumiu dos dados (build novo): vale o rendimento sem ferramenta, com o piso de hoje.
- R12. A ferramenta NÃO se gasta (sem desgaste nem reparo; v0.1 mantido).

**Save**
- R13. Linha de coleta SEM a chave carrega como hoje (save antigo). Sem uso de tipo e nível o `serialize` NÃO escreve a chave: o save fica byte a byte igual ao de hoje.
- R14. Bem novo no mercado de um save antigo (E3-0): política aprovada pelo Maestro em 15/12: não bloqueia o piloto isolado, mas é pré-condição de QUALQUER integração de bem novo ao `main`. Até lá, recusa clara em pt-BR (texto novo, não a mensagem técnica de hoje), nada alterado em silêncio, e a cópia de teste usa pasta de saves própria (do Maestro). A quem cabe o texto da recusa fica em aberto (item 2 da seção 5).

**Receita do jogador com saída em bem** (E3-1; `forge_recipes.json`, módulo `character`)
- R15. Colunas novas OPCIONAIS `output_good_id` e `output_quantity` (1 ou mais). A receita tem `item_def_id` (item, como hoje) OU `output_good_id` (bem), nunca os dois e nunca nenhum. UMA entrada (`good_id` e `quantity`, como hoje) e UMA saída.
- R16. Mesma sessão `craft` (partida, estação, duração, perícia `forging`, instrutor e marco iguais). A linha da fabricação guarda `output_good_id` e `output_quantity` em chaves opcionais (a de item segue como hoje).
- R17. O `finish` da receita de bem confere, sem escrever: a entrada existe e consta de `forgeable_goods`, a saída é bem conhecido e CABE (peso depois de gastar a entrada e criar a saída). Depois, tudo ou nada: destrói a entrada (motivo `forged`), cria a saída (motivo `produced`) e registra o uso da perícia (dificuldade da receita). Sem item: a porta de entrega ganha dois métodos POR RECEITA (conferir e registrar o uso, que não podem falhar depois da destruição) e os de item seguem como hoje. Falha na conferência: nada mudou e a sessão fica.
- R18. Dinheiro não se cria nem se destrói aqui. Bens: `forged` destrói, `produced` cria, e o medidor de bens os vê pelos motivos de hoje.

**Leituras e texto**
- R19. A leitura dos nós traz `tool_kind`, `min_tool_level` e `tool_good_id` (os que houver); a dos bens, `tool_kind`, `tool_level`, `work_time_bp` e `yield_bonus`; a das receitas, a saída em bem. A tela (UX/UI) só lê.
- R20. Texto novo `gather.tool_level_too_low` (o texto final é da UX/UI).

**Produção de NPC e consequências de dados de todo bem novo**
- R21. O bem com `tool_kind` fica fora da regra "todo bem é produzido por exatamente uma receita de NPC": zero ou uma receita é válido; duas ou mais, dado inválido (arquivo, item e campo). O bem sem `tool_kind` (o `tool` genérico incluso) segue exigindo exatamente uma. Sem R21 a picareta nem carrega, porque o jogador a compra ou a fabrica e nenhum NPC precisa produzi-la. O bem que só o jogador obtém leva a coluna opcional `player_sourced` (verdadeiro/falso, padrão falso; S1d, #410): fica fora da mesma regra com o SINAL TROCADO, isto é, nenhuma receita de NPC pode produzi-lo (uma ou mais, dado inválido, com arquivo, item e campo); o bem sem a marca segue exigindo exatamente uma. A marca é uma declaração que a carga confere, não uma isenção solta. Sem essa extensão o minério e a barra de ferro nem carregam, porque o ferro do piloto não tem cadeia de NPC (o jogador coleta o minério e funde a barra, e a reposição do mercado os supre).
- R22. Todo bem novo pede, nos testes de hoje, uma linha de aparência em `cargo` de `data/presentation/caravan_routes.json` (cor e forma, só apresentação; não é dado de NPC) e uma imagem em `assets/ui/itens/` (da Arte, integrada pela UX/UI).

## 3. O que NÃO muda
Desgaste e reparo (fora do piloto); o bem `tool` e tudo que o usa nos NPCs (`site_upkeep`, `forge_tool`, mercados e rotas); a regra de dinheiro (só nascem `game_start` e `external_trade`); o contrato 18.13; a perícia de coleta (faixas de `gather_tiers.json`); qualquer código por material ou por ferramenta (tudo é dado).

## 4. Valores do piloto (HIP; ficam em dados na ligação e a S7 mede no robô)

| Nível | Material | `work_time_bp` | `yield_bonus` (picareta e machado) | Como se consegue |
|---|---|---|---|---|
| 1 | pedra | 10000 | 0 | mercado inicial (reposição controlada) |
| 2 | bronze | 8000 | 0 | comprar ou forjar com 3 de `metal` |
| 3 | ferro | 8000 | 1 | forjar com barras de ferro, ou comprar |
| 4 | aço | 6500 | 1 | forjar com barras de aço |

Nós: `node_wood_a` pede machado nível 1; `node_ore_b`, picareta nível 1; o nó de ferro (novo, S5) pede picareta nível 2. No piloto, `ore` e `metal` de hoje fazem o papel do minério e da barra de bronze (só muda o nome mostrado). Fundir: `ore` vira `metal` na oficina, uma entrada e uma saída (sem a madeira da fundição dos NPCs).

## 5. Em aberto
1. Ponto de interesse do nó de ferro: PR próprio em `data/world/pois.json`, revisado pelo Maestro (S5).
2. Quem mostra a recusa de save antigo em pt-BR (R14): a economia dá o código e o texto-chave; a tela é do Maestro.
3. Receita com mais de uma entrada (madeira na fundição, carvão no aço): fora do piloto; entra depois sem quebrar R15.
4. Ritmo de aprendizado da forja: decisão de Arthur; a medição isolada (4 para 16) só informa.
5. Ícones e modelos: ids combinados com a Arte (`pickaxe_stone`, `pickaxe_bronze`, `pickaxe_iron`, `pickaxe_steel`; depois `axe_*`); os PNG entram pela UX/UI depois do aceite do padrão por Arthur.
