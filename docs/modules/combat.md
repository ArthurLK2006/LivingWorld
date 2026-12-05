# Contrato — combat

Estado: **PLANEJADO (LW-146b, 11/11/2026).** **RASCUNHO do contrato 2 (29/11/2026; aguarda a aprovação de Arthur): a seção 16 (no fim) emenda este contrato com a derrota única (DEC-240), o combate básico do v0.1 (DEC-242), os controles, o HUD e as criaturas; onde as seções 1 a 15 citam os dois modos da DEC-181, o monte no chão, `bound` ou o bloqueio e a esquiva no v0.1, vale a DEC-240 ou a DEC-242 (APROVADAS).** Nenhuma classe, dado, evento ou comando deste arquivo existe no código; é desenho para as LW-150 a LW-158 e para a LW-155a (o teste de tropas). Fontes: arquitetura 14 e 15; GDD 16; roadmap 5.D (LW-150 a LW-158 e a subseção "Tarefas novas propostas da Fase 5"); relatório do SP6 (`docs/decisions/0008-spike-sp6-combate.md`). Rótulos: **decisão** (APROVADA em `DECISIONS.md`, com o número da DEC), **[PROPOSTA]** (DEC PROPOSTA ou desenho deste contrato, ainda não aprovado), **[HIP]** (número de trabalho, não é requisito: vai para `data/`), **[EM ABERTO]** (ninguém decidiu) e **[FUT]**. Os **nomes** de comandos, consultas, eventos e códigos de erro são **[PROPOSTA]**. Os eventos novos **não** estão catalogados: entram em `docs/events.md` na LW-146f. Nomes de armas, habilidades e criaturas são genéricos e provisórios (DEC-100).

- **Responsabilidade:** as **regras do combate** da Fase 5: validar e resolver a **intenção de ataque** (alvo, habilidade, alcance, estamina, preparo e recuperação), calcular o dano pela fórmula do SP6, manter o **estado de encontro** de cada combatente, publicar ferimento e morte, pedir o desgaste do equipamento e dar corpos até o **orçamento de combatentes com corpo**. **Não** faz: decidir o que o NPC quer (é do `npc`, seção 6), guardar a vida e o "ferido" de quem tem `character` (é do `character`, seção 5), física, áreas de contato, animação, crime (DEC-195), política, economia, **bloqueio, esquiva, ferimento por golpe, magia, chefe e comando de tropas** (fora do protótipo, DEC-179 e DEC-182).
- **Entradas:** a intenção de ataque do jogador (pela ponte); a intenção de ataque do NPC e da criatura (por evento, DEC-199); pedidos de encontro do `military` (DEC-194); o avanço do tempo do encontro (seção 3); definições em `data/` (habilidades, armas, armaduras, parâmetros).
- **Saídas:** o resultado de cada intenção (`AttackResult`, uma cópia); consultas `peek_*`; os eventos `CombatantWounded`, `CombatantDied` e `CombatEnded` (catálogo na LW-146f); pedidos ao `character` (desgaste de item, vida).
- **Dependências permitidas:** `core`, `data`, `world` (posição e local), `character/api` (vida, equipamento e durabilidade), `npc/api` (consultas) e `ecology/api` (o tipo da criatura, para o equipamento padrão). `combat` é **camada 4**; as camadas 3 e abaixo são permitidas, só pela `api`. **Não importa** `economy`, `military`, `factions`, `politics` nem `events`. **Quem importa o `combat`:** a ponte e o `military` (pede encontro). **`npc` e `ecology` (camada 3) não o importam**: publicam a intenção de ataque **por evento** (DEC-199); uma camada 3 não importa uma camada 4. O módulo `entities` não existe (DEC-141): os IDs vêm de `ctx.ids`.
- **Dados controlados:** o `CombatantState` e o `Encounter` (seção 5) e o relógio do encontro. Nada mais: vida de quem tem `character`, itens, dinheiro, reputação e crime são de outros donos.
- **Interfaces de comunicação:** seção 12 (`request_*`, `peek_*`) e seção 11 (eventos).
- **Testes necessários:** seção 14, por tarefa.

## 1. O que entra e o que não entra (DEC-179 e DEC-182)

- **Entra:** o combate **testado no SP6** (alvo por clique, ataque automático, habilidades com preparo e recuperação, estamina e posição; DEC-117 e DEC-121), o **inimigo que se posiciona e reage** (DEC-121, item 3), o **ferimento simples** ("ferido", recupera com o tempo) e o **arco** (LW-154, munição como item; **[EM ABERTO]** se é uma habilidade à distância por alvo ou um projétil físico, seção 15).
- **Fica para "depois":** bloqueio e esquiva, ferimento por golpe (sangramento, atordoamento), magias, mais armas e habilidades, chefe, comando de tropas. O que foi cortado não ganha campo, evento nem código "para depois" (AGENTS 5.2, regra 5).
- **Decisão técnica (DEC-192, PROPOSTA):** a ponte leva uma **intenção** (atacante, alvo, habilidade), **não** um `HitReport` por contato. A simulação valida e calcula; ela **nunca confia no cliente para o dano**.

## 2. O laço do SP6 como regra

Os números abaixo são os do SP6 e seguem **[HIP]**: vão para `data/` e o módulo não os escreve no código (AGENTS 4.6).

- **Alvo e ataque automático:** o combatente escolhe um alvo; enquanto houver alvo no alcance, o **ataque automático** sai a cada intervalo fixo (1500 ms no SP6; dano 6; estamina 4). O relógio do intervalo corre sempre e para no limite.
- **Habilidades:** três no SP6, cada uma com **preparo** e **recuperação** (golpe pesado 700 e 900 ms, dano 30, estamina 30; rápido 200 e 400 ms, dano 10, estamina 12; perfurante 400 e 600 ms, dano 16, estamina 20, ignora 50% da redução da armadura). Apertar durante o preparo, ou antes dos últimos 200 ms da recuperação (o *buffer*), é ignorado sem mensagem.
- **Ordem das recusas** (nada é gasto numa recusa): sem alvo, depois sem estamina, depois longe demais (alcance 250 cm, tolerância de 50 cm no golpe). Habilidade durante preparo ou recuperação: "ocupado".
- **Estamina:** máximo 100; regenera 12 por segundo, começando 1000 ms depois do último gasto.
- **Posição:** a posição do atacante em relação ao alvo dá bônus: frente até 60° (100%), lado até 120° (125%), costas (150%).
- **Dano final**, em inteiros: `base × posição% × (100 − redução%) / 10.000`, divisão inteira, **mínimo 1**. Armadura: nenhuma 0%, leve 25%, pesada 50% (SP6).
- **Pausa:** o jogo pausado congela o relógio do encontro.
- **Sem sorteio:** a fórmula é determinística. Se um dia sortear, só por `ctx.rng` em fluxo nomeado (AGENTS 4.9); mesmo golpe, mesma semente, mesmo resultado.

## 3. Tempo do combate [EM ABERTO + PROPOSTA técnica]

**O problema (buraco encontrado no levantamento):** o combate do SP6 corre em milissegundos, mas a simulação avança em **passos de 1 minuto de jogo** (1 minuto = 1,25 s a 1x; DEC-078 e DEC-124). Nenhum documento diz qual relógio o `combat` usa.

- **[PROPOSTA técnica, a confirmar na LW-151]:** o `combat` tem um **relógio de encontro em milissegundos**, que só avança por `request_advance_encounters(dt_ms)`, chamado por quem avança o mundo (hoje o `SimulationHost`, que **não** é editado aqui), em **passos fixos [HIP: 50 ms]** e **só enquanto há encontro**. O relógio é do módulo (AGENTS 4.10: nada de `Time.get_*` em `src/sim/`) e pausa com o jogo. A ponte **não** avança o tempo (decisão de Arthur, 05/11/2026, em `bridge.md`).
- **Encontro em S1 (sem corpo):** a mesma regra, em passos maiores **[HIP]**, sem apresentação (a LW-155 exige que o combate rode em teste sem janela). **[PROPOSTA]**
- **[EM ABERTO]** a **cadência de decisão do NPC em combate** (em ms de encontro): hoje o `npc` pensa em minutos de simulação. É uma extensão do contrato do `npc` (LW-146f); sem ela o inimigo não "reage" em tempo real.

## 4. Intenção de ataque e resolução (DEC-192)

- **`request_attack(attacker_id, target_id, skill_id) -> AttackResult`:** valida, na ordem da seção 2, e aplica. Atacante e alvo precisam estar **vivos** e **no mesmo encontro**; o pedido do jogador vem pela ponte, que repassa **sem regra** e entrega o `actor_id` (nunca "o jogador" no singular; AGENTS 6).
- **`AttackResult`** (cópia): `result` (`Result` da `core`), `skill_id`, `damage`, `target_hp` (vida depois do golpe), `target_died`, `position_zone` (frente, lado ou costas), `phase_ends_ms` (quando o atacante fica livre). A apresentação toca animação e efeito pelo que volta.
- **Atômico:** pedido recusado **não muda nada** (estamina, recarga, alvo).
- **Fila de intenções da ponte [EM ABERTO]:** repasse direto ou fila. O `bridge.md` (extensão da Fase 5, seção B1) **recomenda o repasse direto**: a tela precisa do resultado na hora, e o passo da simulação (1 minuto de jogo) é lento demais para um golpe rápido. A alternativa é uma fila com teto **[HIP]**, consumida a cada passo do combate. A escolha é de Arthur, antes da LW-151.

## 5. Estado, vida e ferimento simples

- **`CombatantState`** (um por combatente em combate; dono: `combat`): `combatant_id`, `target_id`, `stamina`, `stamina_regen_at_ms`, fase (`idle`, `preparing`, `recovering`), `phase_ends_ms`, `auto_next_ms`, `weapon_id` e `armor_id` (por ID, não o objeto) e, **só para quem não tem `character`** (T1 e criaturas), `hp`.
- **`Encounter`** (dono: `combat`): `encounter_id` (de `ctx.ids`), participantes por lado, início, e quem está **com corpo** (seção 8).
- **Quem guarda a vida [PROPOSTA técnica]:** **um dono por entidade.** Para **jogador, T2 e T3** a vida e o estado **"ferido"** são do `character/body` (`BodyState`; contrato na LW-146c); o `combat` os **lê** por consulta e **pede** a mudança por `request_apply_damage(actor_id, amount, cause_id)`. Para **T1 e criaturas** (sem `character`), a vida é do `CombatantState` e o "ferido" não persiste além do encontro. A arquitetura (15.2 e 15.4) pôs vida nos dois lugares; esta regra tira a duplicação.
- **Ferimento simples (DEC-182):** abaixo de um **limiar de vida [HIP]**, em dados, o combatente fica **"ferido"**; a **recuperação por tempo** é do `character/body` (minutos de simulação). Efeito do "ferido" no combate (por exemplo, menos estamina máxima): **[EM ABERTO]**, valor de jogo que ninguém decidiu; entra como **[HIP]** quando Arthur disser qual.

## 6. Inimigo que reage; NPCs e criaturas (DEC-121, item 3; DEC-199)

- **Quem decide:** o **`npc` decide** (lutar, fugir, render-se, pedir ajuda) pelo **mesmo sistema de utilidade** e **publica a intenção**; o **`combat` escuta e resolve**. O `npc` não importa o `combat`; o `combat` só **consulta** o `npc` pela `api`, e a intenção chega **por evento** (AGENTS 4.13).
- **"Reagir e se posicionar" (DEC-121):** o inimigo **não deixa o jogador bater nas costas "sem mais nem menos"**. O `combat` entrega ao `npc` a **posição relativa** (frente, lado, costas) e o bônus que ela dá; quem escolhe virar-se ou recuar é a **utilidade do `npc`**. Critério de aceite da LW-155: em cenário idêntico, o NPC valente luta e o covarde foge, e nenhum NPC fica parado levando golpe pelas costas.
- **Criaturas** (`ecology`): mesma intenção, **publicada por evento como a do `npc`**, mesmas regras; o comportamento (patrulhar, caçar, fugir) é da `ecology` (`docs/modules/ecology.md`).
- **T1 sem `CharacterState`:** arma e armadura vêm de um **equipamento padrão por ofício** (ou por tipo de criatura), **em dados** (DEC-199). Só T2 e T3 têm instâncias (`character`).
- **Evento de intenção do NPC:** o nome e a carga ficam para a LW-146f; precisa de `attacker_id`, `target_id` e `skill_id`.

## 7. Ferimento, morte e durabilidade

- **`CombatantWounded`:** publicado quando um golpe causa dano (carga: `attacker_id`, `target_id`, `damage`, `place_id`, `skill_id`). **É a partir dele (e do `CombatantDied`) que a `politics` decide se houve crime** (DEC-195): um **adaptador da `politics`** o ouve e produz o `ActReported` (`politics.md` seção 4; decisão de 11/11/2026, LW-146g); o `combat` **só informa o fato** e **não** publica `ActReported` nem `CrimeCommitted`.
- **`CombatantDied`:** **uma única vez** por combatente (teste obrigatório). O `character` decide o que acontece com o jogador (**RASCUNHO do contrato 2:** a **derrota única** da DEC-240, executada em `request_apply_damage`, seção 16.7; os dois modos da DEC-181 **saíram**); a `ecology` trata a criatura; o `military` baixa a `Force` (seção 8).
- **Morte de NPC: um caminho só (decisão de 11/11/2026, LW-146g; PROPOSTA técnica).** Ao publicar o `CombatantDied` de um **NPC**, o `combat` pede ao `npc` **`request_apply_casualty(npc_id, "combat")`** (`npc.md` 16.8; o motivo `combat` é o da morte em combate corpóreo, `battle` é o da baixa abstrata do `military`). **O `npc` não ouve o `CombatantDied` por nome** e o `military` **não** chama `request_apply_casualty` para o que o `combat` resolveu. Como o `combat` age no seu passo, e não dentro do tratamento de um evento, ele passa o `id` do `CombatantDied` como **`cause_id` opcional** do pedido (extensão pedida a `npc.md` 16.8, como a do `request_set_route_state`, DEC-229), para a cadeia "Por quê?" ligar o `NpcDied` à morte em combate. Criatura e jogador não passam por aqui (são da `ecology` e do `character`).
- **`CombatEnded`:** o encontro acaba quando um lado não tem mais ninguém em condições de lutar, ou quando todos se afastam além de uma distância **[HIP]**.
- **Durabilidade:** o `combat` **pede** o desgaste (`request_wear_item(actor_id, item_id, amount)` no `character`); a durabilidade e o `ItemBroken` são do `character`. Item quebrado deixa de valer; **reparo** fica para "depois" (DEC-193).

## 8. Corpos, orçamento e baixas (DEC-194, LW-158)

- **Um sentido só:** o **`military` pede o encontro** (`request_start_encounter`) e o **`combat` devolve as baixas por evento**. O `combat` **não** importa o `military`; o `military` importa só a `api` do `combat` (camada 4 para camada 4, mão única).
- **Orçamento:** `max_embodied_combatants`, em dados, **cerca de 20 [HIP]**. Quem ganha corpo é escolhido por distância ao foco e, no empate, por ID crescente (determinístico). O **excedente** é resolvido de forma **abstrata** pelo `military/resolution` (LW-137); o `combat` **nunca excede** o orçamento (teste).
- **Baixas:** cada `CombatantDied` volta à `Force` pelo evento; a soma das baixas individuais é a da força (teste da LW-158). A morte do NPC em si vem pelo comando da seção 7 (um caminho só), nunca por um segundo `request_apply_casualty` do `military`.
- **[EM ABERTO]** a **batalha em blocos** (parte em S0, parte abstrata, na mesma batalha; TA 14.3) **não tem fórmula**, e "compatível em média" (LW-158) não diz a **tolerância**. Ficam para a LW-158 e para o teste de tropas.

## 9. Teste descartável de tropas, o SP9 (DEC-187)

- **O que é:** um **spike novo**, **descartável como o SP6**, para Arthur jogar e decidir se comandar um **grupo pequeno** vira sistema. **Não** faz parte do módulo `combat`.
- **Quando e onde:** tarefa **LW-155a** [PROPOSTA], depois da LW-158 e antes da LW-159, no fim do bloco de combate. O código fica em `tests/soak/sp9/` (como o SP6) ou é apagado; não usa os módulos definitivos nem entra no `state_hash`; constantes em arquivo próprio, **[HIP]**.
- **O que decide:** as DEC-053 (escala das batalhas) e DEC-029 (profundidade do comando), que **seguem PENDENTES até o teste**.
- **[EM ABERTO] (escolha de Arthur):** quais **ordens** o jogador dá e **quantos** soldados entram. A visão registrada (Mount & Blade Bannerlord, Total War Warhammer 3, magias em sequência) é **referência**, **não** requisito do teste. O contrato do teste sai quando Arthur disser isso.

## 10. Dados que o módulo lê (formato na LW-146f)

`data/` (nomes [PROPOSTA]): habilidades (`skills`: preparo, recuperação, dano, estamina, alcance, bônus de armadura), `weapons.json`, `armors.json`, **equipamento padrão** por ofício e por criatura, e os parâmetros do módulo (intervalo do ataque automático, regeneração de estamina, *buffer*, limiar de "ferido", passo do encontro, orçamento de corpóreos). **Tudo [HIP].** Tabelas planas, sem lista aninhada, validadas com arquivo, item e campo; ids de outro módulo como texto livre e conferência de dados entre módulos (como no contrato da `economy`).

## 11. Eventos planejados (a catalogar em `docs/events.md`, LW-146f)

| Evento | Publica | Ouvem (previstos) | Carga |
|---|---|---|---|
| `CombatantWounded` | `combat` | adaptador do crime da `politics`, ponte (a reação do NPC vem por `request_think_in_combat`, `npc.md` 15.4, não por evento) | atacante, alvo, dano, local, habilidade |
| `CombatantDied` | `combat` | `character` (derrota), `ecology`, `military`, adaptador do crime da `politics`, `events` (o `npc` **não** ouve: a morte dele chega por `request_apply_casualty`, seção 7) | combatente, causa (atacante), local |
| `CombatEnded` | `combat` | `military`, ponte | encontro, vencedor |

Nenhum evento por golpe em laço quente fora desses (AGENTS 4.14): o ataque automático e as habilidades **não** publicam evento próprio; o `CombatantWounded` é **agregado por encontro** quando o ritmo for alto **[HIP]**.

## 12. API (nomes [PROPOSTA])

| Nome | Tarefa | O que faz |
|---|---|---|
| `request_attack(attacker_id, target_id, skill_id)` | 150, 151 | seção 4; atômico |
| `request_select_target(actor_id, target_id)` | 151, 153 | escolhe ou solta o alvo; valida que existe e está vivo |
| `request_start_encounter(participants)` / `request_end_encounter(encounter_id)` | 155, 158 | cria e encerra encontros; o `military` usa; para NPC e criatura o `combat` **abre o encontro ao receber a primeira intenção** entre dois combatentes **[PROPOSTA]** |
| `request_advance_encounters(dt_ms)` | 151 | avança o relógio do encontro em passos fixos (seção 3) |
| `peek_combatant(id)` / `peek_encounter(id)` | 150 | estado (cópia): fase, estamina, alvo, vida, corpóreo ou não |
| `peek_embodied(encounter_id)` | 158 | quem tem corpo agora, em ordem crescente de ID |

**Códigos de erro** (`Result.code`, prefixo `COMBAT_`): `COMBAT_UNKNOWN_ACTOR`, `COMBAT_DEAD`, `COMBAT_NO_TARGET`, `COMBAT_NO_STAMINA`, `COMBAT_OUT_OF_RANGE`, `COMBAT_BUSY`, `COMBAT_NOT_IN_ENCOUNTER`, `COMBAT_BUDGET_FULL` (corpo recusado por orçamento) e `COMBAT_DATA_INVALID`. ID inexistente nunca derruba o jogo (AGENTS 13.1).

## 13. Save, validação e determinismo

- **`serialize`/`on_load`/`validate`/`debug_summary`** (AGENTS 4.15): o save guarda encontros e `CombatantState` em ordem crescente de ID; **não** guarda animação nem corpos. `validate()` aponta combatente morto em encontro, alvo inexistente e estamina fora da faixa. `on_load` valida tudo antes de mudar o estado.
- **Determinismo:** só inteiros; sem `Dictionary` na ordem natural; mesmo estado e mesma sequência de passos, mesmo `state_hash`.
- **Save antigo:** rejeitado com mensagem clara (DEC-186); o `save_version` segue como a DEC-127 diz.

## 14. Testes necessários, por tarefa

- **LW-150** (`rules`): mesmo golpe e mesma semente, mesmo resultado; **armadura** reduz dano pela tabela; **estamina esgotada** impede a ação; dano mínimo 1; recusa **não gasta** nada.
- **LW-151** (ponte): intenção válida gera resultado; fora de alcance é recusada; a simulação **não aceita dano vindo do cliente**; ordem das recusas; fila de intenções com teto e consumo.
- **LW-153** (jogador): sequência scriptada de golpes reduz a vida do alvo como previsto; estamina limita as ações; posição (frente, lado, costas) muda o dano.
- **LW-154** (arco): um projétil que acerta gera **um único** pedido; sem munição não dispara.
- **LW-155** (NPC e inimigo que reage): covarde foge e valente luta no mesmo cenário; NPC gravemente ferido tende a fugir; **ninguém leva golpe pelas costas parado**; roda **sem apresentação**.
- **LW-156** (ferimento e morte): morte dispara **uma só vez**; "ferido" e recuperação por tempo; item quebrado deixa de valer; save preserva os ferimentos.
- **LW-158** (militar): baixas individuais somam as da força; orçamento de corpóreos **nunca excedido**; resultado em S0 e abstrato compatíveis dentro da tolerância **[EM ABERTO]**.

## 15. Extensões pendentes e pontos em aberto

- **Extensões de outros módulos (LW-146f):** `npc` (cadência de decisão em combate; evento de intenção; memória de testemunha); `economy` (itens no chão, motivo de destruição do metal); `docs/events.md` (os três eventos acima e os de intenção). Este contrato **não** edita esses arquivos.
- **Em aberto:** o **arco** (a LW-154 diz "projétil na apresentação, pedido ao acertar", mas as DEC-117 e DEC-182 só falam de alvo e habilidades: ou o arco é uma habilidade à distância por alvo, ou o projétil físico volta a ser contato, o que contraria a DEC-192); relógio do encontro (seção 3); efeito do "ferido" no combate (seção 5); batalha em blocos e tolerância (seção 8); ordens e tamanho do grupo do SP9 (seção 9).
- **Fora (depois):** bloqueio e esquiva, ferimento por golpe, magia, chefe, comando de tropas, reparo de equipamento (DEC-179, DEC-182 e DEC-193).

## 16. Contrato 2: combate básico, controles, HUD, derrota única e criaturas

### 16.0 Versão para decisão (05/12/2026)

**Direção reafirmada por Arthur em 05/12 (não precisa decidir de novo):** combate em tempo real; o 1º clique seleciona e o 2º inicia o ataque automático, interrompível; habilidades ativas manuais nas teclas 1 a 4; botão direito é ação especial; sem bloqueio básico universal obrigatório; armas, equipamentos, criaturas e ferimentos coerentes; derrota sem perda de dinheiro, equipamentos e materiais. **A esquiva na v0.1 segue a confirmar.** Nada aqui aprova número nem autoriza implementar.

**Escolhas que faltam** (itens E1 e E2 de `docs/operacao/ESTADO_DO_LIVING_WORLD.md`; os pontos C2 estão na 16.3):

| Escolha | Pontos | Recomendação |
|---|---|---|
| E1a Esquiva na v0.1 | C2-17, P20, 16.11 | Expansão C |
| E1b Fraqueza ao reaparecer | C2-2, C2-3, P27 | reaparecer "ferido", sem estado novo |
| E1c Ação especial e gesto do botão direito | C2-16 | uma por arma, sem número ainda; toque = especial, arrastar = câmera |
| E1d Teclas da velocidade | C2-5 | `-` e `=` |
| E1e Bloco técnico | C2-1, 4, 6, 7 e 9 a 15 | aprovar em bloco; números (C2-8, munição) por PR de dados |
| E2 Portão de fase | P32 | exceção para LW-150, 151, 153 e 153b; depois 155 a 157 |

**Divergências identificadas:** (1) a DEC-240 diz fraqueza "leve" e a orientação de 02/12 falava em "moderada" (E1b decide); (2) a DEC-242 põe a esquiva na Expansão C e a lista de controles de 02/12 citava Espaço = esquiva (E1a); (3) 1 e 2 são hoje as teclas de velocidade e a direção pede 1 a 4 para habilidades (E1d); (4) a regra de portão do roadmap impede a Fase 5 antes de fechar as Fases 3 e 4 (E2).

**Caminho até a primeira prova jogável (depois de E1 e E2):** LW-150 (regras sem tela), LW-151 (intenção pela ponte), LW-153 (ataque do jogador contra um alvo de treino, com o diff do `project.godot` mostrado antes) e LW-153b (HUD). A segunda prova junta a criatura que reage (LW-155 e 157) e o ferimento e a derrota (LW-156).

### 16.1 Origem, estado e escopo

**RASCUNHO do contrato 2 (29/11/2026; aguarda a aprovação de Arthur).** **Revisto em 04/12/2026** para a direção já aprovada: o segundo clique no alvo liga o ataque automático; as habilidades são manuais (teclas 1 a 4); **não há bloqueio básico universal obrigatório**; o botão direito é a **ação especial** (conteúdo: C2-16); a **esquiva** segue aberta (C2-17, P20); a derrota mantém dinheiro, equipamentos e recursos; o inventário (tecla I) já está implementado. Números continuam sem aprovação. Origem: decisões 05, 08, 17, 18 e 21 do dossiê de 28/11/2026; D2 e D4 de Arthur; DEC-240 (derrota única, **substitui a DEC-181**), DEC-242 (combate híbrido básico; bloqueio, esquiva e combate avançado na Expansão C), DEC-246 (adaptador do `app`; sem exceção à regra 4.17), DEC-175; registro `docs/decisions/0018-integracao-das-38-decisoes.md` (seções 2, 6.2 e 7, verificação 1). Arquivos: esta seção (regras), `ecology.md` 15 (criaturas), `presentation.md` P8a (controles e HUD), `character.md` E3 e E12 (derrota), `economy.md` 18.2 (o monte sai), `dados.md` 1.1 e `events.md`. Rótulos como no início deste arquivo; nomes de API, evento, teste e dado são **[PROPOSTA]**; números só **[HIP]** quando a fonte (SP6, `dados.md`) já os dá. **Onde as seções 1 a 15 citam os dois modos da DEC-181, o monte no chão, `bound` ou o bloqueio e a esquiva no v0.1, vale a DEC-240 ou a DEC-242 (APROVADAS).**

**RASCUNHO do contrato 2.** Tarefas e o que cada uma entrega (dependências do roadmap entre parênteses):

| Tarefa | Entrega | Depende de |
|---|---|---|
| LW-150 | `combat/rules`: `CombatantState`, `resolve_hit` determinístico, estamina, tabelas de dados; catálogo do v0.1: espada, machado e arco; armadura nenhuma, leve, **média** e pesada; sem apresentação | LW-146, 147, 148 |
| LW-151 | ponte de combate: intenção de ataque (DEC-192), resultado de volta, a simulação nunca confia no cliente para o dano | LW-150, 036, 045 |
| LW-153 | jogador: alvo por clique, **ataque automático com início e interrupção** (16.5), habilidades nas teclas 1 a 4, estamina, posição, animações provisórias | LW-151, 152, 046, 044 |
| LW-153b | HUD de combate (`presentation.md` P8a; DEC-200 **PROPOSTA**) | LW-153, 051 |
| LW-154 | arco: **bloqueada por C2-6 e C2-7**; o resto do contrato não depende dela | LW-153 |
| LW-155 | combate dos NPCs: o `npc` decide e publica `AttackIntended`, o `combat` resolve (DEC-199 **PROPOSTA**); inimigo se posiciona e reage; T1 com equipamento padrão por ofício | LW-152, 063 |
| LW-156 | ferimento simples, `CombatantDied` uma vez, desgaste, **derrota única** (16.7; a parte da derrota espera C2-1 a C2-3) | LW-150, 148, 153, 155 |
| LW-157 | criaturas (`ecology.md` 15) | LW-155, 118 (estado conferido em `ROADMAP_STATUS.md` ao iniciar) |

**RASCUNHO do contrato 2. Saem** (DEC-240; o roadmap já as retirou em 28/11/2026): LW-148a, 156a, 156c, 156d e 156e (item no chão, monte, ponto de renascimento, modo de morte, memória de quem pegou). **Fora de escopo:** Expansão C (bloqueio, esquiva, combos, aparadas, besta, arremesso, escudo, reações; Espaço e botão direito ficam reservados, C2-5), magia (Expansão A), criaturas fantásticas e chefes (Expansão D), mais categorias de armas, reparo (Expansão D), LW-158 (`military` e `combat`) e LW-164 e 165 (crime e justiça), ambas da Fase 4; teste de tropas (seção 9); prisão, dívida, morte permanente e sucessor; LW-156b (saque de NPC morto, EXTENSÃO, C2-13). **Dependências:** contrato 1 aprovado (`character`: instâncias, `request_wear_item`, `request_use_skill`); `npc` (`request_think_in_combat`, `request_apply_casualty` com `cause_id`, `AttackIntended`; `npc.md` 15); `world` (extensão: local seguro, C2-1; **não escrita aqui**); `bridge` (B1 e B4); `app` (aviso de derrota). **Nada do contrato 2 depende da conclusão da Fase 4.**

### 16.2 O que muda nas seções 1 a 15

**RASCUNHO do contrato 2.** Em ordem de seção:

| Seção | Muda |
|---|---|
| Responsabilidade e 1 | "fora do protótipo" de bloqueio e esquiva passa a "Expansão C" (DEC-242); magia = Expansão A; chefe = Expansão D |
| 2 | as teclas do SP6 (Q, R e F) viram **teclas 1 a 4** (DEC-242); o ataque automático ganha o **marcador ligado ou desligado** (16.5); os números do SP6 **não mudam** |
| 3 e 4 | relógio do encontro e fila: C2-9 e C2-10; `AttackResult` de golpe que derrota o jogador traz `target_hp` = 0 (a vida do golpe, não a do reaparecimento) |
| 5 | `CombatantState` ganha `auto_attack_on` (0 ou 1); `request_apply_damage` devolve `defeated` (16.7); efeito de "ferido": C2-2 |
| 6 | o evento de intenção chama-se `AttackIntended` (`events.md`); criaturas: `ecology.md` 15 |
| 7 | `CombatantDied` do jogador = derrota única, **não** morte; morte de NPC, `CombatEnded` e durabilidade não mudam |
| 8 e 9 | **fora** (LW-158 e SP9) |
| 11 | o `character` **deixa de ouvir** `CombatantDied` (a derrota nasce em `request_apply_damage`); ouvem `ecology`, `military`, adaptador do crime e `events` |
| 12 | `request_select_target` **não liga** o ataque automático; entra `request_set_auto_attack` (16.5) |
| 14 | os testes da LW-153 e da LW-156 passam a ser os de 16.9 |

### 16.3 Pontos em aberto, opções e recomendação

**RASCUNHO do contrato 2.** Nenhum é inventado: cada um espera Arthur. Os **[EM ABERTO]** que só bloqueiam uma tarefa estão na coluna da direita.

| Ponto | Opções | Recomendação | Bloqueia |
|---|---|---|---|
| **C2-1** "último local seguro" (DEC-240 não diz o que é) | (a) o último local seguro **visitado** (`last_safe_place_id` no `character`, atualizado dentro de um raio [HIP, dados] de local marcado como seguro no `world`; começa no local de partida da origem); (b) o local seguro **mais próximo** do ponto da derrota; (c) sempre a **casa** (DEC-241) | **(a)**, leitura literal; "seguro" = povoado, casa e ponto de descanso, marcados em dados do `world` | LW-156 (derrota) |
| **C2-2** "fraqueza temporária leve": o que é e o efeito | (a) reaparecer **"ferido"** (vida abaixo de `wounded_below_permille`, 300 [HIP]), recuperando por tempo (`recover_hp_per_hour`, 4 [HIP]; DEC-182), **sem estado novo**; (b) **estado novo** de fraqueza com duração e efeito próprios em dados; (c) as duas. **Efeito** de "ferido" no combate (seção 5): menos estamina máxima (o único exemplo já escrito), menos dano, ou nenhum no v0.1 | **(a)**, o menor acréscimo (reaproveita o mecanismo aprovado); efeito: menos estamina máxima, **valor de Arthur** (sem número em fonte) | LW-156 |
| **C2-3** vida ao reaparecer e duração | (a) abaixo do limiar de "ferido" (a duração sai de (limiar menos vida) ÷ `recover_hp_per_hour`, sem número novo); (b) metade da vida; (c) cheia (a fraqueza vira só o estado novo de C2-2 b, com duração em horas de jogo) | **(a)**, junto de C2-2 (a); o número é de Arthur | LW-156 |
| **C2-4** interromper o ataque automático | (a) o **mesmo comando** (e o segundo clique no mesmo alvo) **alterna**; clicar no vazio ou soltar o alvo por tecla desliga (como no SP6); **trocar de alvo desliga**; (b) um comando próprio para interromper; (c) trocar de alvo mantém ligado | **(a)** | LW-153 |
| **C2-5** controles | (i) as **teclas 1 e 2 são hoje `speed_normal` e `speed_double`** (`project.godot`): conflito com "habilidades nas teclas 1 a 4": (a) mover a velocidade para outras teclas (escolha de Arthur), (b) 1 a 4 = habilidades **com alvo** e velocidade **sem alvo**, (c) habilidades em outras teclas (contraria a DEC-242); (ii) o **botão direito é hoje `camera_orbit`** (`button_index` 2): (a) segue orbitando a câmera e **nenhuma ação de combate o usa**, a Expansão C resolve com o remapeamento da LW-175, (b) mover a órbita já (outra entrada); (iii) **Espaço** segue "pular"; (iv) **tecla do comando** de ataque automático e **tecla de soltar o alvo** (Esc no SP6); (v) ordem 1 a 3 = pesado, rápido, perfurante (ordem do roadmap, [HIP]) e **tecla 4** (vazia reservada ou disparo do arco) | (i) **(a)**, a DEC-242 vale; (ii) **(a)**; (iv) a tecla livre que Arthur escolher ao jogar a LW-153 (conferida por `tools/check_input_keys`); (v) 4 **vazia e reservada** | LW-153 |
| **C2-6** arco: forma | (a) habilidade **à distância por alvo** (mesma intenção, alcance em `weapons.json`; projétil só visual); (b) projétil físico com pedido ao acertar (texto atual do roadmap; contraria a DEC-192 PROPOSTA) | **(a)** | LW-154 |
| **C2-7** arco: munição | (a) **bem em quantidade** da economia (consumo por motivo de destruição novo; origem por receita, contrato 4); (b) instância no `character` (não empilha); (c) arco **sem** munição no v0.1 (muda o critério "sem munição não dispara") | **(a)** | LW-154 |
| **C2-8** números do machado, do arco e da armadura média (nenhuma fonte dá) | (a) o implementador da LW-150 propõe num PR de dados e Arthur aprova (valem **[HIP]** até o playtest); (b) Arthur dita antes | **(a)**; regra de teste **sem número**: média **maior que a leve (25) e menor que a pesada (50)** | LW-150 (só essas linhas) |
| **C2-9** fila de intenções da ponte | (a) **repasse direto** (`bridge.md` B1); (b) fila com teto [HIP] consumida a cada passo | **(a)** | LW-151 |
| **C2-10** velocidade do jogo (2x) e relógio do encontro | (a) o relógio do encontro **ignora** a velocidade (tempo real, pausa congela); (b) acompanha a velocidade; (c) ao abrir encontro a velocidade volta a 1x | **(a)** (decisão técnica da LW-151; a de jogo é de Arthur) | LW-151 |
| **C2-11** drops de criatura (a regra "todo bem nasce de uma receita" pede exceção formal só se houver) | (a) **sem drops** no v0.1 (`ecology.md` seção 1 já deixa troféu e saque de criatura para "depois"); (b) exceção "fonte natural" (contrato 3) estendida às criaturas; (c) receita de extração própria | **(a)** | LW-157 |
| **C2-12** criaturas: quem é alvo, repovoar, vida entre encontros, orçamento, criatura contra NPC fora do foco, mapa de perigo | as recomendações já escritas em `ecology.md` seções 2, 3, 6 e 7 | aprovar **em bloco** (`ecology.md` 15) | LW-157 |
| **C2-13** saque de NPC morto (LW-156b, EXTENSÃO; saque é roubo, DEC-183; direto à mochila, DEC-240; a DEC-146 mantém fechado o inventário do morto) | (a) **fora** do contrato 2, contrato próprio depois; (b) só instâncias (`request_transfer_item(..., loot)`) | **(a)** | LW-156b |
| **C2-14** decisões **PROPOSTA** que o contrato usa: DEC-192 (intenção de ataque), DEC-199 (o `npc` decide, o `combat` resolve) e DEC-200 (HUD); a DEC-194 só vale na LW-158 (fora) | aprovar junto com o contrato, ou reabrir | aprovar a 192, a 199 e a 200 com o contrato | LW-151, 153b, 155 |
| **C2-15** `difficulty` de `request_use_skill` chamado pelo `combat` (nenhuma fonte dá) e quando chamar | (a) uma constante em `combat_params.json`, uma chamada por golpe **que causa dano**; (b) por arma; (c) por alvo | **(a)** (no v0.1 corpo a corpo e arco só **registram**, `character.md` E6) | LW-150 e 153 |
| **C2-16** a "ação especial" do botão direito (aprovado: o botão direito é a ação especial; falta o conteúdo) | (a) uma por arma (por exemplo, golpe forte que custa mais estamina), **sem número** até o playtest; (b) uma só para todas as armas; (c) botão sem ação no v0.1 | **(a)** | LW-153 |
| **C2-17** a esquiva entra no v0.1? (P20) | (a) v0.1: emenda à DEC-242 (EP4) e Espaço = esquiva com alvo hostil selecionado ou logo depois de dar ou levar dano, pulo fora disso (`CONTROLES_E_CONTRATO2_02-12.md` 3.2 A; mecânica na 16.11); (b) Expansão C, como hoje (nenhum controle muda) | **decisão de Arthur** | LW-153 (controles) |

**RASCUNHO do contrato 2. Fechado por decisão aprovada, sem opção:** o **dinheiro, os equipamentos e os recursos ficam** na derrota (DEC-240); **não há** item no chão, monte, `bound`, "itens de missão", escolha de modo, nem carga de autosave por derrota. *(Nota: a seção "Consequências" da DEC-240 diz que o dinheiro entra no contrato 2, mas a "Decisão" já diz que ele fica; este rascunho segue a "Decisão".)*

### 16.4 Dados, comandos, consultas, eventos e erros

**RASCUNHO do contrato 2.** **Dados** (`dados.md` 1.1; nenhum arquivo é criado aqui): novas linhas `weapon_axe`, `weapon_bow` (se C2-6 e C2-7 fecharem) e `armor_medium`, com números por C2-8; `combat_skills.json` não muda; `combat_params.json` ganha só o que C2-15 e C2-2 pedirem. **Comandos:** `request_set_auto_attack(actor_id, enabled)` (liga ou desliga o marcador; sem alvo vivo no encontro: `COMBAT_NO_TARGET`); `request_select_target` (**não** liga o marcador); `request_apply_damage(actor_id, amount, cause_id) -> DamageResult` no `character`, com `hp_after_hit`, `wounded` e `defeated`. **Consultas:** `peek_combatant` ganha `auto_attack_on`; o HUD lê `peek_combatant` e `peek_body` por `ViewModel` (a UI nunca lê a simulação). **Eventos:** já catalogados e **sem mudança de carga**: `AttackIntended`, `CombatantWounded`, `CombatantDied`, `CombatEnded`, `ItemBroken`; **muda** `PlayerDefeated` (sem `mode`, com o local de reaparecimento); **saem** `ItemDropped` e `ItemTaken`; `PlayerRespawned` **não** é criado. **Erros:** os `COMBAT_*` da seção 12 bastam; `CHARACTER_MODE_INVALID` sai; local seguro ausente nos dados é **dado inválido ao iniciar** (AGENTS 13.1.7).

### 16.5 Ataque automático: início e interrupção (verificação 1 do registro)

**RASCUNHO do contrato 2.** No SP6 o ataque automático **começa ao selecionar o alvo** e para ao soltá-lo (Esc ou clique no vazio), ao sair do alcance, durante preparo e recuperação e sem estamina; **não há segundo clique nem comando** (registro 0018, seção 7). A DEC-242 muda: **o primeiro clique seleciona; o segundo clique ou um comando inicia o ataque automático, que pode ser interrompido.** Regras [PROPOSTA]:
- **R1.** Selecionar o alvo **não** liga o marcador (`auto_attack_on` = 0).
- **R2.** Ligar: segundo clique no alvo selecionado ou o comando (tecla: C2-5). Recusado sem alvo vivo (`COMBAT_NO_TARGET`).
- **R3.** Desligar: o mesmo comando ou clique (C2-4), soltar o alvo, trocar de alvo, alvo morto ou fora do encontro, derrota do atacante, fim do encontro.
- **R4.** **Suspensão sem desligar** (como no SP6): fora do alcance, preparo ou recuperação de habilidade, intervalo não cumprido e estamina insuficiente só **impedem o disparo**; o marcador continua e o disparo volta sozinho quando as condições voltam. Os números do SP6 (intervalo 1500 ms, dano 6, estamina 4) **não mudam**.
- **R5.** Pausa congela o relógio; recusa **não gasta nada**; sem sorteio.

### 16.6 Controles e HUD

**RASCUNHO do contrato 2.** Controles, HUD e texto: `presentation.md` P8a (a simulação **não conhece teclas**). Mexer em `project.godot` (ações novas, C2-5) é **arquivo protegido**: só na LW-153, com **autorização específica de Arthur**.

### 16.7 Derrota única (DEC-240; LW-156)

**RASCUNHO do contrato 2.** **Regra aprovada:** com vida zero, o jogador **reaparece no último local seguro** (C2-1), **mantém equipamentos, dinheiro e recursos** e sofre só uma **fraqueza temporária leve** (C2-2 e C2-3). Sem cadáver, sem item solto, sem escolha de modo. **Como [PROPOSTA técnica]:**
1. **Quem executa:** o `character`, **dentro** de `request_apply_damage`, quando a vida de um personagem **jogador** (criado por `request_spawn`; campo `is_player`) chega a zero. Não depende de ouvir `CombatantDied` por nome (DEC-246): um só ponto de transição, o que garante a derrota **uma vez**.
2. **Sequência (um passo):** o `combat` calcula o golpe (seção 4) e chama `request_apply_damage`; o `character` abate a vida e, se zerou e é jogador, **na mesma chamada** aplica vida e fraqueza de reaparecimento, grava a posição do local seguro, publica `PlayerDefeated` **uma vez** e devolve `defeated`; o `combat` publica `CombatantDied` **uma vez** e tira o ator do encontro (o **ator não é removido**). A apresentação move o corpo ao receber o aviso e só então volta a relatar posição.
3. **T2 e T3** (têm `character`): vida zero é **morte**, como hoje (seção 7: `request_apply_casualty(npc_id, "combat", cause_id)`); **sem** reaparecimento. T1 e criatura: vida do `CombatantState`.
4. **Nada se perde:** a derrota **não** chama a economia nem `request_transfer_item`; instâncias, dinheiro e bens em quantidade são **idênticos** antes e depois. O autosave segue o salvamento robusto (LW-176), **sem** carga forçada.

### 16.8 Criaturas e arco

**RASCUNHO do contrato 2.** Criaturas: `ecology.md` seção 15 (mesma intenção `AttackIntended` do `npc`; sem drops, C2-11). Arco: regras de combate iguais às da espada (mesma fórmula; alcance e dano em `weapons.json`); **sem linha de dado até C2-6 e C2-7**.

### 16.9 Testes, mutantes, integração e guarda (DEC-175)

**RASCUNHO do contrato 2.** Cada teste roda em `--headless`, sem janela. **Unitários:** **LW-150**: mesmo golpe e mesma semente, mesmo resultado; armadura reduz pela tabela; **média entre a leve e a pesada**; estamina esgotada impede a ação; dano mínimo 1; recusa não gasta nada; toda arma e armadura de `items.json` aponta para uma linha de `weapons.json` ou `armors.json`. **LW-151**: intenção válida gera resultado; fora de alcance é recusada; **dano vindo do cliente é recusado**; ordem das recusas; fila só se C2-9 (b). **LW-153 (verificação 1)**: (a) selecionar o alvo no alcance **não ataca**, mesmo depois do intervalo; (b) ligar (comando e segundo clique) gera o primeiro ataque e o seguinte só após o intervalo; (c) desligar interrompe, mesmo cumpridas as condições; (d) fora do alcance suspende e **retoma sem novo comando**; (e) soltar o alvo, trocar de alvo e alvo morto desligam; (f) sem estamina não ataca nem gasta; (g) durante preparo e recuperação não ataca; (h) pausa congela. **LW-153b**: o `ViewModel` reflete vida, estamina, "ferido", alvo, recarga e o marcador; sem texto literal. **LW-155**: covarde foge e valente luta; ferido tende a fugir; ninguém leva golpe pelas costas parado; **sem apresentação**. **LW-156**: morte **uma vez**; "ferido" e recuperação por tempo; item quebrado deixa de valer; **derrota única**: (d1) vida zero do jogador reaparece no local seguro de C2-1 com a vida e a fraqueza de C2-2 e C2-3; (d2) **dinheiro, bens e instâncias idênticos antes e depois**; (d3) **nenhum** item no chão e **nenhum** monte; (d4) `PlayerDefeated` **uma vez** por derrota, e duas derrotas seguidas dão dois; (d5) ida e volta de save com o jogador fraco devolve o mesmo estado e o mesmo hash; (d6) derrota de T2 ou T3 é morte, sem reaparecer; (d7) local seguro ausente nos dados reprova a validação.

**RASCUNHO do contrato 2. Mutantes** (cada um deve reprovar um teste):

| Mutante | Teste que o reprova |
|---|---|
| derrota que tira ou solta item, dinheiro ou bem | d2 e d3 |
| derrota que não devolve vida, posição ou fraqueza | d1 |
| `PlayerDefeated` ou `CombatantDied` duas vezes (golpe no caído) | d4 e "morte uma vez" |
| selecionar o alvo liga o ataque automático (como no SP6) | (a) |
| desligar não interrompe | (c) |
| fora do alcance desliga o marcador (ou dispara) | (d) |
| recusa que gasta estamina | "recusa não gasta nada" |
| armadura média fora do intervalo entre a leve e a pesada | média entre a leve e a pesada |
| simulação aceita dano do cliente | dano vindo do cliente |
| T2 ou T3 reaparece como o jogador | d6 |

**Integração** (`--headless`): (1) do clique à vitória: selecionar, ligar, usar a habilidade 1, o alvo cai, `CombatEnded`; (2) a derrota pela criatura (predador) e o reaparecimento, com ida e volta de save; (3) a criatura e o NPC sem janela. **Guarda DEC-175:** nenhuma tarefa deste contrato toca produção, preços, folha, mercados ou NPCs da economia; os valores de referência do mundo **sem jogador** não mudam. Registrar `combat` e `ecology` em `GameModules.register` muda o conteúdo do save do jogo (e o hash, se algum valor de referência incluir o conjunto de módulos): **a regravação só com autorização específica de Arthur**, na tarefa de código, com valor antigo, novo e causa; **nunca** neste contrato.

### 16.10 Critérios de aceite, riscos e custo

**RASCUNHO do contrato 2.** **Aceite (objetivo), por tarefa:** os testes de 16.9 daquela tarefa passam em `--headless`; `check_all` verde (rodado pelo Maestro); revisão independente; guarda sem mudança de valor de referência; "APROVADO" de Arthur (classe 3). Os [EM ABERTO] de uma tarefa precisam estar respondidos **antes** dela começar. **Riscos:** (1) `project.godot` é protegido e as teclas 1 e 2 e o botão direito já têm dono (C2-5); (2) o corpo do jogador é da apresentação: corrida entre o relato antigo de posição e o reaparecimento (o teste d1 cobre); (3) o formato de save do `character` ganha `is_player` e, conforme C2-1 e C2-2, `last_safe_place_id` ou um estado de fraqueza; save antigo é **rejeitado** (DEC-186); (4) DEC-192, 199 e 200 são PROPOSTA (C2-14); (5) LW-153 e LW-156 podem passar de 300 linhas: dividir ao abrir a tarefa; (6) `npc.md` 15.5 e 15.6, `app.md` A4, `bridge.md` e `world.md` ainda falam do modo de morte ou do item no chão: ficam desatualizados até o PR do contrato aprovado. **Custo:** zero; nenhum serviço, API, asset nem dependência; este rascunho é só documento (nenhum Godot rodado).

### 16.11 Esquiva: proposta técnica (depende da P20 e da C2-17; nada aprovado)

**Se a esquiva entrar no v0.1**, o desenho mais simples e testável é uma **janela de evasão**, sem deslocamento na simulação:

- **Comando** `request_dodge(actor_id)` [PROPOSTA], aceito parado, em recuperação ou durante o **próprio** preparo (cancela o preparo, sem devolver estamina [HIP]); recusado sem estamina, em recarga ou derrotado, **sem gastar nada** (a ordem de recusas da seção 4).
- **Efeito:** gasta estamina (20 [HIP]), abre uma janela `evading_until_ms` (400 ms [HIP]) em que um golpe que **resolve** contra o ator não causa dano, e entra em recarga (1500 ms [HIP]). Ataque automático, alvo e relógio do inimigo não mudam.
- **Determinismo e save:** sem sorte; tudo pelo relógio do encontro (ms), como preparo e recuperação; dois campos novos em `CombatantState` (a janela e a recarga), salvos como os demais.
- **Limite do desenho:** só faz sentido contra golpe com **preparo visível** (o golpe pesado tem 700 ms); o ataque automático, sem preparo, não dá para ler. A animação provisória (DEC-117) precisa mostrar o preparo do inimigo.
- **Testes:** golpe resolvendo no limite exato da janela (dentro e fora), recusa por estamina e por recarga sem gastar, derrotado não esquiva, mesmo resultado na repetição.
- **Alternativa B** (deslocamento real de cerca de 2 m, saindo do alcance): depende da movimentação e das colisões; mais trabalho e mais risco, sem ganho para o primeiro teste. **Alternativa C:** fica na Expansão C (como a DEC-242 hoje); nenhum controle muda.
- **Controle** (só se entrar): ver `docs/operacao/CONTROLES_E_CONTRATO2_02-12.md` 3.2 (Espaço esquiva com alvo hostil ou logo depois de dano; pulo fora disso), que pede indicador de combate na tela e a emenda EP4 à DEC-242.
