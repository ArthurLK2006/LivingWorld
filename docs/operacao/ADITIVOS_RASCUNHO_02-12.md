# Aditivos em RASCUNHO (02/12/2026): NÃO APROVADOS, NÃO INTEGRAR

> **RASCUNHO para a avaliação de Arthur.** Nada aqui vale até ele aprovar por escrito (P18 e P19 em `docs/operacao/PENDENCIAS.md`). Este PR fica em rascunho e **não deve ser integrado**; depois da aprovação o texto aprovado vai para os documentos dos módulos e, onde for arquivo protegido, só com a autorização dele (AGENTS 12.5). Conferido em `origin/main` `59d0fda`.

## Aditivo A: T4 do contrato 4, o instrutor jogável (P18)

**Fatos conferidos.** O ofício `artisan` existe (`data/occupations.json`) e há **32 NPCs** com ele no mundo padrão (A 12, B 8, C 12; `data/population.json`). O `character` já ensina a receita (`request_learn_recipe(actor_id, recipe_id)`, T3): grava em `learned_recipes` e publica `RecipeLearned`. As receitas da armadura trazem o instrutor em dado: leve por **400** e pesada por **1.200**, ofício `artisan` (`data/character/forge_recipes.json`). **Faltam:** o comando na ponte, um motivo do `Ledger` para o pagamento (o conjunto de motivos é fechado: `game_start`, `trade`, `salary`, `contract_*`, `item_sale` e `item_sale_undo`) e qualquer tela. A LW-161 (mentor, "NPC T2") **não existe** no código e **não é necessária**: T2 é o nível de simulação do NPC, e o fluxo do `character.md` E10 funciona com qualquer NPC do ofício.

**O que o aditivo propõe.**
1. **Quem ensina:** qualquer NPC **vivo** com o ofício da receita (`instructor_occupation_id`) dentro do alcance de conversa (a mesma conferência da conversa; posição GUARDADA no `character`), no lugar de "NPC T2, o mentor da LW-161". Quando a LW-161 existir, o mentor passa a ser uma segunda forma de ensinar, sem remover esta.
2. **Formato por porta (o terceiro uso do formato aprovado em P10, DEC-246):** a economia define a porta `InstructorPort` (`can_teach(owner_id, recipe_id)` devolve o preço; `teach(owner_id, recipe_id)` ensina) e o comando `request_pay_instructor`: verifica tudo, **paga** (jogador para o NPC, motivo novo `instruction`), **ensina por último** (o ponto sem volta) e, se o ensino falhar, **estorna uma vez** (`instruction_undo`); dupla falha ou resultado nulo = **falha de integridade**, a mesma da fabricação e da venda (bloqueia venda, fabricação e instrutor, o `validate()` acusa, o jogo se recusa a salvar). Um adaptador fino do `app` cumpre a porta chamando só `character.peek_recipes` e `character.request_learn_recipe`. A alternativa do contrato 4 ("a ponte orquestra") **não** tem como pedir a falha de integridade, que é da economia.
3. **Ponte:** `request_learn_from_instructor(actor_id, npc_id, recipe_id)` confere ator, receita ensinável e ainda não conhecida, NPC vivo com o ofício, alcance e saldo, e chama a economia; as falhas voltam sem reescrever, com chave de texto `instructor.*`.
4. **Painel mínimo:** [E] em um NPC artesão abre "Aprender {receita} por {preço} moedas?" com a mesma confirmação da venda (a compra não se desfaz); sem diálogo, sem reputação e sem tarefa no lugar do dinheiro (isso é o contrato 7).
5. **Testes:** os do fluxo do instrutor do contrato 4, a conservação do dinheiro, a falha de integridade com F5 e F9, o jogo novo sem mudança (DEC-175) e a tela sem janela; cerca de **4 PRs** (economia e motivo; adaptador e ligação; ponte; painel), cada um com revisão independente.

**Arthur decide (P18):** (a) qualquer artesão ensina; (b) formato por porta com motivo novo no `Ledger`; (c) painel mínimo sem diálogo. **Não precisa** do aceite da LW-147 (P5): o AGENTS 14.2 diz que o aceite pendente da anterior não impede a seguinte.

## Aditivo B: inventário e equipamento, a LW-148b (P19)

**Fatos conferidos.** O `character` já tem `request_equip`, `request_unequip`, `request_wear_item`, `peek_inventory` (com peso e capacidade) e a regra de slots; a ponte só tem a leitura `peek_player_items` (T6). **Faltam na ponte** `request_equip`, `request_unequip` e `peek_inventory_view` (o `bridge.md` já descreve esta); **falta a tela**. Hoje o jogador não consegue equipar nada, então a recusa de venda por "peça equipada" só existe em teste. O desenho existe e está como **PROPOSTA**: DEC-200 e a seção P8 do `presentation.md` (instâncias com qualidade e durabilidade, bens, peso e capacidade, equipar e soltar). A LW-148b "vem depois da LW-172" (pilha de contextos de entrada), que depende da LW-171 (camadas do mapa): **só de ordem**, sem razão técnica escrita; as telas de hoje (mercado, oficina) tratam a entrada com `_input` + `is_open()` + `set_input_as_handled`.

**O que o aditivo propõe.**
1. **Tarefas (3 PRs):** (1) a ponte: `request_equip`, `request_unequip` e `peek_inventory_view`, repasses finos sem regra de jogo, com testes; (2) o `ViewModel` e a tela do inventário no padrão da oficina, aberta por `inventory_toggle`: peças (nome, qualidade, peso, durabilidade, slot), botões Equipar e Desequipar, peso e capacidade, tudo por chave de texto; (3) o roteiro 5 (equipar e tentar vender a peça equipada) e a ligação com a aba de venda.
2. **O que o aditivo NÃO traz:** baú e casa, soltar no chão, arrastar e soltar, combate.
3. **Autorizações (arquivos protegidos):** aprovar DEC-200 e P8; a **emenda do roadmap** que tira a dependência da LW-148b em relação à LW-172 e à LW-171 (a LW-172 migra as telas para a pilha de contextos quando existir); a ação **`inventory_toggle` no `project.godot`** (uma tecla; recomendo **I**).

**Arthur decide (P19):** os três itens do 3. **Desbloqueia:** o inventário jogável e o combate básico (que precisa de arma equipada, contrato 2).

## Contrato 2 (combate) em uma linha

As 15 decisões C2-1 a C2-15 estão em `docs/modules/combat.md` do PR #207 (P1). **Só Arthur** decide C2-1 a C2-8 e C2-11 a C2-14 (inclui aprovar DEC-192, 199 e 200 e corrigir a contradição da DEC-240 sobre o dinheiro); **o Maestro** decide e registra C2-9 e C2-15. O combate vem **depois** do inventário (precisa de equipamento utilizável) e mexe em `project.godot` (C2-5: as teclas 1 e 2 e o botão direito já estão em uso).
