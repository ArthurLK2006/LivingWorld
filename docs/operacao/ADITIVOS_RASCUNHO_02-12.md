# Aditivos em RASCUNHO (02/12/2026): NÃO APROVADOS, NÃO INTEGRAR

> **Respostas de Arthur em 02/12/2026:** D2 (instrutor): favorável a implementar, mas quer **decidir os critérios de quem pode ensinar**; D3 (inventário): **prioridade alta**, avançar assim que a **interface, os comandos e a documentação** estiverem acertados; D4 (combate): **sem aprovação automática**, respeitando os **controles**, a **derrota sem perda de bens** e o **combate híbrido**. Este arquivo reúne as opções e os fatos para ele decidir, item a item.

> **RASCUNHO para a avaliação de Arthur.** Nada aqui vale até ele aprovar por escrito (P18 e P19 em `docs/operacao/PENDENCIAS.md`). Este PR fica em rascunho e **não deve ser integrado**; depois da aprovação o texto aprovado vai para os documentos dos módulos e, onde for arquivo protegido, só com a autorização dele (AGENTS 12.5). Conferido em `origin/main` `59d0fda`.

## Aditivo A: T4 do contrato 4, o instrutor jogável (P18)

**Fatos conferidos.** O ofício `artisan` existe (`data/occupations.json`) e há **32 NPCs** com ele no mundo padrão (A 12, B 8, C 12; `data/population.json`). O `character` já ensina a receita (`request_learn_recipe(actor_id, recipe_id)`, T3): grava em `learned_recipes` e publica `RecipeLearned`. As receitas da armadura trazem o instrutor em dado: leve por **400** e pesada por **1.200**, ofício `artisan` (`data/character/forge_recipes.json`). **Faltam:** o comando na ponte, um motivo do `Ledger` para o pagamento (o conjunto de motivos é fechado: `game_start`, `trade`, `salary`, `contract_*`, `item_sale` e `item_sale_undo`) e qualquer tela. A LW-161 (mentor, "NPC T2") **não existe** no código e **não é necessária**: T2 é o nível de simulação do NPC, e o fluxo do `character.md` E10 funciona com qualquer NPC do ofício.

**O que o aditivo propõe.**
1. **Quem ensina: A DECIDIR POR ARTHUR.** O texto atual (`character.md` E10, `economy.md` 18.11) fixa só o ofício (`artisan`), só dinheiro e a conferência de alcance; deixa em aberto **quem entre os artesãos**, o alcance e se há limite por povoado. Fatos dos dados de hoje: os NPCs têm ofício, povoado, local de trabalho, nível de simulação (comum ou "notável", T2), necessidades, dinheiro (conta `npc`, saldo inicial 60) e relações **entre NPCs**; **não têm** habilidade, idade nem reputação com o jogador. Os 32 artesãos são todos de nível comum; trabalham das 7 às 11 (rotina `artisan`) e a oficina (`poi_workshop_a`) é um ponto separado, a cerca de 42 m do local de trabalho deles. Critérios possíveis (o que os dados de hoje permitem):

| Critério | Dá para fazer com os dados de hoje? | O que falta ou o risco |
|---|---|---|
| (a) qualquer artesão vivo ao alcance | **sim** | 32 candidatos; qualquer artesão serve |
| (b) só dentro da oficina | não | a oficina é um ponto, não um local de trabalho; exige regra e dado novo |
| (c) só em horário de trabalho (7 às 11) | **sim** (a rotina já existe) | o NPC ocupado recusa a conversa |
| (d) só os marcados em uma lista de instrutores (nomeados) | não | dado e leitor novos (pequeno); dá controle e narrativa (um mestre por povoado) |
| (e) só NPC "notável" (T2) | em parte | hoje nenhum artesão é T2; precisa promover cada instrutor (teto de 40 T2) |
| (f) nível mínimo de habilidade do NPC | não | o NPC não tem habilidade; campo novo e salvamento |
| (g) reputação ou conversa prévia | em parte | reputação não existe (contrato 7); a conversa prévia existe |
| (h) um instrutor por povoado e por receita, com preço por povoado | em parte | o preço hoje é por receita; coluna nova e leitor |
| (i) o instrutor fica com o dinheiro (conta do NPC) | modelo existe | saldo inicial do NPC é 60; confirmar o limite da conta antes de receber 400 ou 1.200 |

   **Sugestão do Maestro (a decidir):** começar por (a) + (c), sem código novo no `npc`, e deixar (d) para quando houver mestres nomeados (contrato 7).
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

**Fatos extras (conferidos em `origin/main`).** Há **2 slots** (`weapon` e `armor`); equipar sobre um slot ocupado **troca em silêncio** (a peça de antes volta para a mochila, sem aviso); **não existe** comando de soltar (só o contrato 2 prevê `request_pickup_item` e `GroundItem`); equipar não confere o peso; a peça com durabilidade 0 não equipa; o kit inicial é uma espada e uma armadura leve de qualidade 30 (se nascem equipadas, não verifiquei). A ponte hoje não entrega peso nem o slot da definição na leitura de peças.

**Proposta de interface (para Arthur decidir; mock-up em página privada).**
- **Comandos da ponte:** `request_equip(actor_id, item_id)`, `request_unequip(actor_id, slot)` e `peek_inventory_view(actor_id)` (peças com nome, nível de qualidade, durabilidade, peso, slot onde estão equipadas, mais os bens da mochila com o peso, o total e a capacidade). Respostas com chave de texto (`inventory.equipped`, `inventory.swapped`, `inventory.unequipped`, e as recusas peça quebrada, sem peça e slot inválido); a ponte só repassa, sem regra de jogo.
- **Tela "Mochila e equipamento":** em cima, dois cartões (Arma e Armadura) com a peça equipada (nome, nível de qualidade, durabilidade) ou "vazio" e o botão Desequipar; embaixo, a lista das peças da mochila (nome, nível, durabilidade, peso, botão Equipar); no rodapé o peso e a capacidade e os bens por quantidade (só leitura). Abre e fecha pela tecla do inventário e por Esc, no padrão das telas de hoje (`_input` + `is_open()`), com Tab e mouse. Sem diálogo de confirmação (equipar e desequipar se desfazem).
- **Perguntas de interface:** Q1 a tecla (recomendo **I**); Q2 equipar sobre slot ocupado troca e o texto avisa que a outra voltou para a mochila (recomendo sim); Q3 sem confirmação ao equipar (recomendo sim); Q4 mostrar os bens na mesma tela, só leitura (recomendo sim); Q5 "soltar" fica fora da primeira versão, porque não há comando (recomendo fora); Q6 peça quebrada aparece e pode ser desequipada, mas não equipada (recomendo); Q7 a tela segue o comportamento de pausa das outras telas (recomendo); **Q8 aprovar só a metade de inventário da DEC-200** (o HUD de combate da mesma decisão segue com o contrato 2), para não aprovar o HUD sem querer.
- **Documentos que mudam depois da aprovação:** `DECISIONS.md` (DEC-200, protegido), `presentation.md` (P8), `bridge.md` (B4, hoje PLANEJADA), `character.md` (E2, E7), `app.md` (A6), `project.godot` `[input]` (protegido) e `input_actions.gd`, `data/text/pt_br.json` e o roteiro 5 de `TESTES_MANUAIS.md`.

**Arthur decide (P19):** os três itens do 3. **Desbloqueia:** o inventário jogável e o combate básico (que precisa de arma equipada, contrato 2).

## Contrato 2 (combate): o rascunho contra as suas decisões (P1)

Arthur (02/12): **sem aprovação automática**; respeitar os **controles**, a **derrota sem perda de bens** e o **combate híbrido**. O rascunho (PR #207, `combat.md` seção 16) foi conferido contra as decisões anteriores:

| Decisão anterior (status) | O que o rascunho faz | Respeita? | O que Arthur decide de novo |
|---|---|---|---|
| **DEC-240 derrota única sem perda** (APROVADA, chat de 28/11, "D2 Opção A": reaparece no último local seguro, mantém equipamento, dinheiro e recursos, fraqueza temporária leve) | fecha "nada se perde"; mutantes testam isso | **sim** | o que é "local seguro" (C2-1) e o efeito e a duração da fraqueza (C2-2 e C2-3; o efeito proposto, menos estamina máxima, está marcado como valor seu) |
| **DEC-242 combate híbrido básico** (APROVADA, chat de 28/11, "D4 Opção A": o 1º clique seleciona, o 2º clique ou o comando inicia o ataque automático interrompível; habilidades nas teclas 1 a 4; Espaço e botão direito reservados; bloqueio, esquiva e combos ficam para a Expansão C) | R1 a R5 seguem a decisão | **sim** | a tecla do comando de ataque e a de soltar, e se o mesmo comando alterna (C2-4 e C2-5); **confirmar que isso muda o SP6 que você jogou** (lá o ataque ligava ao selecionar o alvo) |
| **Controles já em uso** (`project.godot`: 1 e 2 = velocidade, botão direito = órbita da câmera, Espaço = pular) | usa 1 a 4 para habilidades | **conflito real:** 1 e 2 já são `speed_normal` e `speed_double` | para onde vão as velocidades 1x e 2x (C2-5); a mudança no `project.godot` só com a sua autorização |
| DEC-117, DEC-121, DEC-182 (APROVADAS: direção por alvo e habilidades, ponto de partida do SP6, inimigo que reage e ferimento simples) | seguem o SP6 | sim | os números do machado, do arco e da armadura média (C2-8), sem fonte hoje |
| **DEC-192, DEC-199, DEC-200** (só PROPOSTA, nunca aprovadas) | o rascunho as usa | não aprovadas | aprovar ou reabrir (C2-14); a DEC-200 também cobre o inventário (ver o Q8 acima) |
| DEC-181 dois modos de morte | substituída pela DEC-240 | sim | nada |
| GDD (seção D2) ainda lista o "modo B" com perda de itens e dívida | desatualizado frente à DEC-240 | conflito antigo, não tratado | autorizar a correção do texto (arquivo protegido) |

**Quem decide o quê (das 15 decisões C2-1 a C2-15):** só Arthur decide C2-1 a C2-8 e C2-11 a C2-14; o Maestro decide e registra C2-9 e C2-15. O combate vem **depois** do inventário (precisa de equipamento utilizável).
