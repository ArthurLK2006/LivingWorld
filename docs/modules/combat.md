# Contrato — combat

Estado: **PLANEJADO (LW-146b, 11/11/2026).** **CONTRATO 2 (versão final de 05/12/2026; aguarda o "APROVADO" de Arthur): a seção 16 (no fim) emenda este contrato; onde as seções 1 a 15 divergirem dela, vale a seção 16.** Nenhuma classe, dado, evento ou comando deste arquivo existe no código; é desenho para as LW-150 a LW-158 e para a LW-155a (o teste de tropas). Fontes: arquitetura 14 e 15; GDD 16; roadmap 5.D (LW-150 a LW-158 e a subseção "Tarefas novas propostas da Fase 5"); relatório do SP6 (`docs/decisions/0008-spike-sp6-combate.md`). Rótulos: **decisão** (APROVADA em `DECISIONS.md`, com o número da DEC), **[PROPOSTA]** (DEC PROPOSTA ou desenho deste contrato, ainda não aprovado), **[HIP]** (número de trabalho, não é requisito: vai para `data/`), **[EM ABERTO]** (ninguém decidiu) e **[FUT]**. Os **nomes** de comandos, consultas, eventos e códigos de erro são **[PROPOSTA]**. Os eventos novos **não** estão catalogados: entram em `docs/events.md` na LW-146f. Nomes de armas, habilidades e criaturas são genéricos e provisórios (DEC-100).

- **Responsabilidade:** as **regras do combate** da Fase 5: validar e resolver a **intenção de ataque** (alvo, habilidade, alcance, estamina, preparo e recuperação), calcular o dano pela fórmula do SP6, manter o **estado de encontro** de cada combatente, publicar ferimento e morte, pedir o desgaste do equipamento e dar corpos até o **orçamento de combatentes com corpo**. **Não** faz: decidir o que o NPC quer (é do `npc`, seção 6), guardar a vida e o "ferido" de quem tem `character` (é do `character`, seção 5), física, áreas de contato, animação, crime (DEC-195), política, economia, **bloqueio, ferimento por golpe, magia, chefe e comando de tropas** (fora do protótipo, DEC-179 e DEC-182; a **esquiva entra no v0.1**, seção 16.6).
- **Entradas:** a intenção de ataque do jogador (pela ponte); a intenção de ataque do NPC e da criatura (por evento, DEC-199); pedidos de encontro do `military` (DEC-194); o avanço do tempo do encontro (seção 3); definições em `data/` (habilidades, armas, armaduras, parâmetros).
- **Saídas:** o resultado de cada intenção (`AttackResult`, uma cópia); consultas `peek_*`; os eventos `CombatantWounded`, `CombatantDied` e `CombatEnded` (catálogo na LW-146f); pedidos ao `character` (desgaste de item, vida).
- **Dependências permitidas:** `core`, `data`, `world` (posição e local), `character/api` (vida, equipamento e durabilidade), `npc/api` (consultas) e `ecology/api` (o tipo da criatura, para o equipamento padrão). `combat` é **camada 4**; as camadas 3 e abaixo são permitidas, só pela `api`. **Não importa** `economy`, `military`, `factions`, `politics` nem `events`. **Quem importa o `combat`:** a ponte e o `military` (pede encontro). **`npc` e `ecology` (camada 3) não o importam**: publicam a intenção de ataque **por evento** (DEC-199); uma camada 3 não importa uma camada 4. O módulo `entities` não existe (DEC-141): os IDs vêm de `ctx.ids`.
- **Dados controlados:** o `CombatantState` e o `Encounter` (seção 5) e o relógio do encontro. Nada mais: vida de quem tem `character`, itens, dinheiro, reputação e crime são de outros donos.
- **Interfaces de comunicação:** seção 12 (`request_*`, `peek_*`) e seção 11 (eventos).
- **Testes necessários:** seção 14, por tarefa.

## 1. O que entra e o que não entra (DEC-179 e DEC-182)

- **Entra:** o combate **testado no SP6** (alvo por clique, ataque automático, habilidades com preparo e recuperação, estamina e posição; DEC-117 e DEC-121), o **inimigo que se posiciona e reage** (DEC-121, item 3), o **ferimento simples** ("ferido", recupera com o tempo) e o **arco** (LW-154: ataque à distância **por alvo**, sem projétil físico; munição como **itens existentes**; Arthur, 05/12/2026).
- **Fica para "depois":** bloqueio, ferimento por golpe (sangramento, atordoamento), magias, mais armas e habilidades, chefe, comando de tropas (a **esquiva entra no v0.1**, depois da primeira prova: seção 16.6). O que foi cortado não ganha campo, evento nem código "para depois" (AGENTS 5.2, regra 5).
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

- **[PROPOSTA técnica, a confirmar na LW-151]:** o `combat` tem um **relógio de encontro em milissegundos**, que só avança por `request_advance_encounters(dt_ms)`, chamado por quem avança o mundo (hoje o `SimulationHost`, que **não** é editado aqui), em **passos fixos [HIP: 50 ms]** e **só enquanto há estado no bloco** (encontro, combatente ou alvo: o alvo caído precisa voltar mesmo sem luta; `CombatModule.has_state()`). O host entrega no máximo 250 ms por quadro e guarda a fração de milissegundo de um quadro para o outro (implementado na C-3a). O relógio é do módulo (AGENTS 4.10: nada de `Time.get_*` em `src/sim/`) e pausa com o jogo. A ponte **não** avança o tempo (decisão de Arthur, 05/11/2026, em `bridge.md`).
- **Encontro em S1 (sem corpo):** a mesma regra, em passos maiores **[HIP]**, sem apresentação (a LW-155 exige que o combate rode em teste sem janela). **[PROPOSTA]**
- **[EM ABERTO]** a **cadência de decisão do NPC em combate** (em ms de encontro): hoje o `npc` pensa em minutos de simulação. É uma extensão do contrato do `npc` (LW-146f); sem ela o inimigo não "reage" em tempo real.

## 4. Intenção de ataque e resolução (DEC-192)

- **`request_attack(attacker_id, target_id, skill_id) -> AttackResult`:** valida, na ordem da seção 2, e aplica. Atacante e alvo precisam estar **vivos** e **no mesmo encontro**; o pedido do jogador vem pela ponte, que repassa **sem regra** e entrega o `actor_id` (nunca "o jogador" no singular; AGENTS 6).
- **`AttackResult`** (cópia): `result` (`Result` da `core`), `skill_id`, `damage`, `target_hp` (vida depois do golpe), `target_died`, `position_zone` (frente, lado ou costas), `phase_ends_ms` (quando o atacante fica livre), `attacker_id` (preenchido no que sai do avanço do encontro) e `target_id` (quem apanhou; vale com acerto), para a apresentação saber de quem é cada golpe quando há mais de um lutador (acréscimo da C-2a3). A apresentação toca animação e efeito pelo que volta.
- **Atômico:** pedido recusado **não muda nada** (estamina, recarga, alvo).
- **Fila de intenções da ponte (fechado: repasse direto, 16.3 C2-9):** as opções eram repasse direto ou fila. O `bridge.md` (extensão da Fase 5, seção B1) **recomenda o repasse direto**: a tela precisa do resultado na hora, e o passo da simulação (1 minuto de jogo) é lento demais para um golpe rápido. A alternativa (fila com teto) não foi escolhida.

## 5. Estado, vida e ferimento simples

- **`CombatantState`** (um por combatente em combate; dono: `combat`): `combatant_id`, `target_id`, `stamina`, `stamina_regen_at_ms`, fase (`idle`, `preparing`, `recovering`), `phase_ends_ms`, `auto_next_ms`, `weapon_id` e `armor_id` (por ID, não o objeto) e, **só para quem não tem `character`** (T1 e criaturas), `hp`.
- **`Encounter`** (dono: `combat`): `encounter_id` (de `ctx.ids`), participantes por lado, início, e quem está **com corpo** (seção 8).
- **Quem guarda a vida [PROPOSTA técnica]:** **um dono por entidade.** Para **jogador, T2 e T3** a vida e o estado **"ferido"** são do `character/body` (`BodyState`; contrato na LW-146c); o `combat` os **lê** por consulta e **pede** a mudança por `request_apply_damage(actor_id, amount, cause_id)`. Para **T1 e criaturas** (sem `character`), a vida é do `CombatantState` e o "ferido" não persiste além do encontro. A arquitetura (15.2 e 15.4) pôs vida nos dois lugares; esta regra tira a duplicação.
- **Ferimento simples (DEC-182):** abaixo de um **limiar de vida [HIP]**, em dados, o combatente fica **"ferido"**; a **recuperação por tempo** é do `character/body` (minutos de simulação). Efeito do "ferido" no combate: menos estamina máxima, com o número em 16.10 (proposta, ainda não aprovada).

## 6. Inimigo que reage; NPCs e criaturas (DEC-121, item 3; DEC-199)

- **Quem decide:** o **`npc` decide** (lutar, fugir, render-se, pedir ajuda) pelo **mesmo sistema de utilidade** e **publica a intenção**; o **`combat` escuta e resolve**. O `npc` não importa o `combat`; o `combat` só **consulta** o `npc` pela `api`, e a intenção chega **por evento** (AGENTS 4.13).
- **"Reagir e se posicionar" (DEC-121):** o inimigo **não deixa o jogador bater nas costas "sem mais nem menos"**. O `combat` entrega ao `npc` a **posição relativa** (frente, lado, costas) e o bônus que ela dá; quem escolhe virar-se ou recuar é a **utilidade do `npc`**. Critério de aceite da LW-155: em cenário idêntico, o NPC valente luta e o covarde foge, e nenhum NPC fica parado levando golpe pelas costas.
- **Criaturas** (`ecology`): mesma intenção, **publicada por evento como a do `npc`**, mesmas regras; o comportamento (patrulhar, caçar, fugir) é da `ecology` (`docs/modules/ecology.md`).
- **T1 sem `CharacterState`:** arma e armadura vêm de um **equipamento padrão por ofício** (ou por tipo de criatura), **em dados** (DEC-199). Só T2 e T3 têm instâncias (`character`).
- **Evento de intenção do NPC:** o nome e a carga ficam para a LW-146f; precisa de `attacker_id`, `target_id` e `skill_id`.

## 7. Ferimento, morte e durabilidade

- **`CombatantWounded`:** publicado quando um golpe causa dano (carga: `attacker_id`, `target_id`, `damage`, `place_id`, `skill_id`). **É a partir dele (e do `CombatantDied`) que a `politics` decide se houve crime** (DEC-195): um **adaptador da `politics`** o ouve e produz o `ActReported` (`politics.md` seção 4; decisão de 11/11/2026, LW-146g); o `combat` **só informa o fato** e **não** publica `ActReported` nem `CrimeCommitted`.
- **`CombatantDied`:** **uma única vez** por combatente (teste obrigatório). O `character` decide o que acontece com o jogador (a **derrota única** da DEC-240, executada em `request_apply_damage`, seção 16.9; os dois modos da DEC-181 **saíram**); a `ecology` trata a criatura; o `military` baixa a `Force` (seção 8).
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
- **Save antigo:** rejeitado com mensagem clara (DEC-186); o `save_version` segue como a DEC-127 diz. **Contrato 2 (16.7):** proposta de exceção para o módulo novo e vazio, que carrega (P39, aguarda Arthur).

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
- **Em aberto:** (o arco é habilidade à distância por alvo, o relógio e o efeito do "ferido" estão na seção 16); batalha em blocos e tolerância (seção 8); ordens e tamanho do grupo do SP9 (seção 9).
- **Fora (depois):** bloqueio, ferimento por golpe, magia, chefe, comando de tropas, reparo de equipamento (DEC-179, DEC-182 e DEC-193).

## 16. Contrato 2: combate básico, esquiva, controles, HUD, derrota e criaturas (versão final de 05/12/2026)

**Estado: versão final para a aprovação de Arthur.** Ele aprovou a **direção** em 05/12/2026 ("Aprovo a direção técnica do Contrato 2, condicionada à correção dos conflitos documentais, à revisão das dependências e à apresentação separada dos parâmetros ainda não definidos"; registro `docs/operacao/DECISOES_ARTHUR_05-12.md`). Este texto cumpre as três condições: conflitos resolvidos (16.2 e 16.3), dependências revistas (16.12) e números sem fonte separados (16.10). **Não vale como código** até o "APROVADO" dele; os arquivos protegidos só mudam pelas emendas de `docs/operacao/EMENDAS_PROTEGIDAS_PROPOSTAS_05-12.md`, cada uma com autorização própria. Rótulos como no início do arquivo. As marcas "RASCUNHO do contrato 2" que restam nos outros arquivos deste PR viram "contrato 2 aprovado" quando ele aprovar.

**Exceção ao portão (Arthur, 05/12/2026):** LW-150, LW-151, LW-153 e LW-153b e, depois da validação da primeira prova **e das dependências**, LW-155 a LW-157 podem começar antes de fechar as Fases 3 e 4. Não dispensa contrato, testes, revisão independente, CI nem autorização de arquivo protegido; não libera combate militar, facções, crime, política nem nada fora dessa lista. A **LW-153c** (esquiva) nasce da EP8 e a sua inclusão nesta exceção é proposta na EP13: só vale com a sua autorização.

### 16.1 Três provas jogáveis

| Prova | O que se joga | Tarefas |
|---|---|---|
| **1. Combate básico** | jogador contra um **alvo de treino**: selecionar, ligar e interromper o ataque automático, alcance, estamina, habilidades 1 a 4, ação especial da arma, vida, estamina e alvo na tela, arma equipada, pausa e salvar/carregar | LW-150, LW-151, LW-153, LW-153b |
| **2. Inimigo que reage** | criatura ou NPC hostil que percebe, aproxima-se, posiciona-se, ataca, é ferido, o confronto acaba; derrota e retorno ao local seguro sem perder bens | LW-155, LW-156, LW-157 |
| **3. Esquiva** | esquivar com o Espaço em combate: resposta, custo, distância, interrupções, abuso, leitura visual | **LW-153c** [PROPOSTA: tarefa nova, fora da contagem de 192] |

**Fora do v0.1 e deste contrato:** bloqueio, aparadas, combos e escudo (Expansão C); magia (A); chefes e criaturas fantásticas (D); mais categorias de armas e reparo (D); comando de tropas e `military` (LW-158); crime e justiça (LW-164 e 165); saque de NPC morto (LW-156b); prisão, dívida, morte permanente e sucessor. **O alvo de treino e a primeira prova usam as figuras provisórias** (cápsulas): a apresentação visual **não** é definitiva.

### 16.2 O que muda nas seções 1 a 15

| Seção | Muda |
|---|---|
| Responsabilidade e 1 | a **esquiva entra no v0.1** (Arthur, 05/12/2026; emenda da DEC-242); bloqueio continua na Expansão C |
| 2 | as teclas Q, R e F do SP6 viram **1 a 4**; ataque automático ganha o marcador ligado/desligado (16.4); os números do SP6 não mudam |
| 3 e 4 | relógio e intenções fechados em 16.7 |
| 5 | `CombatantState` ganha `auto_attack_on` e, na Prova 3, as duas marcas de tempo da esquiva; "ferido" na derrota: 16.9 |
| 5 (da implementação da C-2a) | `CombatantState` guarda também o golpe em andamento (`skill_id`), o alvo travado desse golpe (`strike_target_id`) e o pedido na fila (`buffered_skill_id`); `combat_params.json` ganha `unarmed_weapon_id` e `no_armor_id`; código de erro novo `COMBAT_UNKNOWN_SKILL` (habilidade inexistente, ou a especial pedida pela barra) |
| 6 | o evento de intenção do NPC e da criatura é `AttackIntended` (`events.md`); o jogador entra pela ponte, não por evento |
| 7 | `CombatantDied` do jogador = derrota, não morte; desgaste de equipamento só a partir da LW-156 |
| 8 e 9 | fora (LW-158 e teste de tropas) |
| 11 | o `character` deixa de ouvir `CombatantDied` (a derrota nasce em `request_apply_damage`) |
| 12 | `request_select_target` não liga o ataque automático; entram `request_set_auto_attack`, `request_use_skill_in_combat`, `request_use_special` e, na Prova 3, `request_dodge` |
| 14 | os testes da LW-150 em diante são os de 16.13 |

### 16.3 Pontos fechados

| Ponto | Decisão | Origem |
|---|---|---|
| C2-1 local seguro | o último local seguro **visitado** (povoado, casa, ponto de descanso marcados em dados do `world`; começa no local de partida) | leitura literal de "retorna ao último local seguro" (Arthur, 05/12); detalhe técnico do Maestro |
| C2-2 e C2-3 fraqueza | o estado **"ferido"** existente, sem estado novo; recupera aos poucos; valores em dados | Arthur, 05/12 |
| C2-4 interromper | segundo clique no mesmo alvo alterna; clicar no vazio ou Esc solta o alvo; trocar de alvo desliga | direção aprovada, 05/12 |
| C2-5 controles | habilidades **1 a 4**; velocidade da simulação em **`-` e `=`**; botão direito: **só a câmera** (arrasto); nenhum clique ou arrasto dele ativa golpe; ação especial sem tecla por enquanto; Espaço: pulo fora de combate, esquiva em combate; rolagem: zoom; I: inventário | Arthur, 05/12 (revista no mesmo dia: 6ª mensagem) |
| C2-6 e C2-7 arco | ataque **à distância por alvo** (projétil só visual); munição como **itens existentes** (a forma e a linha da flecha em `data/` entram antes da LW-154; hoje não há flecha) | direção aprovada, 05/12; entra depois das provas |
| C2-8 números novos | machado, arco e armadura média por PR de dados, com aprovação; **não bloqueiam** as provas | Arthur, 05/12 |
| C2-9 intenções | repasse direto pela ponte (DEC-192) | direção aprovada, 05/12 |
| C2-10 velocidade do jogo | o relógio do encontro **ignora** a velocidade (tempo real); a pausa congela | técnico (Maestro) |
| C2-11 drops | **sem drops** no v0.1 | recomendação adotada pelo Maestro (nenhum bem fora de receita); Arthur pode contrariar |
| C2-12 criaturas | o catálogo compacto de `ecology.md` 15; as escolhas de comportamento são **confirmadas antes da LW-155** | Arthur, 05/12 (o catálogo) |
| C2-13 saque de NPC morto | fora do escopo inicial | Arthur, 05/12 |
| C2-14 DEC-192 e DEC-199 | direção aprovada (formalizar o status é emenda protegida); a **DEC-247 (HUD) segue PROPOSTA** e é uma decisão à parte | Arthur, 05/12 |
| C2-15 habilidade que o combate treina | uma `difficulty` em dados, uma chamada por golpe que causa dano; **o alvo de treino não treina** (senão bater no boneco vira progressão sem risco) | técnico (Maestro); Arthur pode contrariar |
| C2-16 ação especial | **uma por categoria de arma**, começando pelo menor conjunto que prove o mecanismo (16.5) **Sem tecla nem botão por enquanto** (Arthur, 05/12): existe na simulação e pode entrar depois entre as habilidades 1 a 4. | Arthur, 05/12 |
| C2-17 e P20 esquiva | **no v0.1**, depois da Prova 1 (16.6) | Arthur, 05/12 |

**Divergências resolvidas:** a fraqueza é a "leve" da DEC-240 e usa o "ferido" (a menção a "moderada" cai); a esquiva sai da Expansão C (emenda da DEC-242, EP9); as teclas 1 e 2 deixam de ser velocidade; o HUD de combate é a **DEC-247** (a DEC-200 vale só para o inventário); a DEC-182 ganha a nota correspondente.

### 16.4 Alvo, ataque automático e habilidades

- **R1.** O primeiro clique esquerdo num alvo vivo **seleciona** (`request_select_target`); não ataca.
- **R2.** O segundo clique no alvo selecionado **liga** o ataque automático (`request_set_auto_attack`). Sem alvo vivo: `COMBAT_NO_TARGET`.
- **R3.** Desligam: novo clique no mesmo alvo; clique no vazio ou Esc (soltam o alvo; o Esc só quando nenhum painel está aberto); trocar de alvo; alvo caído ou fora do encontro; derrota do atacante; fim do encontro.
- **R4.** **Suspendem sem desligar** (como no SP6): fora do alcance, preparo ou recuperação de habilidade, intervalo não cumprido, estamina insuficiente. Voltando as condições, o golpe volta sozinho.
- **R5.** Habilidades 1 a 4 (1 golpe pesado, 2 rápido, 3 perfurante [HIP, ordem do roadmap]; a **4 vazia e reservada**), com preparo, recuperação e o *buffer* de 200 ms do SP6.
- **R6.** Durante um golpe fora da fila, a recusa é "ocupado" (como no SP6: apertar não faz nada); livre, a ordem é sem alvo, sem estamina, longe demais. **Recusa não gasta nada.** Pausa congela o relógio; sem sorteio.
- **Como a C-2b implementou (rascunhos #293 a #295, a confirmar):** `request_select_target(actor_id, target_def_id)`, porque o alvo de treino só ganha ID na primeira interação; `request_clear_target(actor_id)` separado para soltar (R3); trocar a arma no meio de um golpe cancela o golpe.

### 16.5 Ação especial da arma

- **Dado:** `weapons.json` ganha a coluna `special_skill_id` (referência a `combat_skills.json`; **vazio = sem ação especial**). A especial é um golpe como os outros (preparo, recuperação, estamina, dano, perfuração), com a mesma ordem de recusas; arma sem especial recusa com `COMBAT_NO_SPECIAL`, sem gastar nada.
- **Comando:** `request_use_special(actor_id)`. **A simulação** escolhe o golpe pela arma equipada; o cliente nunca informa qual golpe nem o dano.
- **Primeira prova:** a espada tem uma especial (um golpe forte que custa mais estamina; números em 16.10); os punhos não têm. Um teste com uma segunda arma **só nos dados de teste** prova que outra especial funciona sem mudar código.
- **Entrada:** **nenhuma por enquanto** (Arthur, 05/12): o botão direito é só da câmera. A especial fica na simulação (`request_use_special`) e pode entrar depois entre as habilidades 1 a 4 (16.8).

### 16.6 Esquiva (Prova 3; LW-153c)

- **Quando:** "em combate" = o jogador tem um **encontro ativo** (ou levou ou deu dano há poucos segundos, número em 16.10). A tela mostra o indicador de combate. Fora dele o Espaço **pula**; em combate o Espaço **esquiva** (sem pulo).
- **Comando:** `request_dodge(actor_id)` [PROPOSTA]. Aceito parado, em recuperação ou durante o próprio preparo (cancela o preparo, sem devolver estamina). Recusado sem estamina, em recarga ou derrotado, **sem gastar nada**.
- **Efeito na simulação:** gasta estamina, abre uma **janela de evasão** (golpe que **resolve** dentro dela não causa dano), entra em recarga e reinicia a espera da regeneração. Alvo, ataque automático e relógio do inimigo não mudam.
- **Deslocamento:** o resultado devolve distância e duração; **a apresentação** faz o deslocamento curto, respeitando colisões, na direção do movimento (sem direção: para trás). As posições continuam chegando pela ponte, como hoje.
- **Contra o abuso:** custo maior que a regeneração entre duas esquivas, recarga e janela **menor** que o deslocamento (200 ms dentro de 250 ms nos números propostos). Com os números propostos, de estamina cheia cabem 4 seguidas; em regime contínuo, **no máximo uma a cada 3,1 s**, contra um ataque automático a cada 1,5 s: não se evita tudo para sempre (teste de invariante). A estamina é a mesma dos golpes: esquivar custa dano.
- **Medir na prova:** resposta ao comando, consumo, distância, interrupções, interação com os ataques, abuso e leitura visual (o preparo do inimigo precisa ser visível).

### 16.7 Intenções, ponte, relógio e save

- **Pela ponte, sem regra:** `request_select_target`, `request_set_auto_attack`, `request_use_skill_in_combat(actor_id, skill_id)`, `request_use_special`, `request_dodge`. Resultado em cópia (`AttackResult`), para a apresentação animar o que **aconteceu**.
- **A simulação lê** a posição e a orientação do jogador de `character.peek_character` (relatadas pela apresentação, como hoje) e as do alvo do dono do alvo; o cliente **nunca** envia dano, distância ou zona.
- **Relógio do encontro:** `request_advance_encounters(dt_ms)`, passos fixos de 50 ms [HIP], só enquanto há estado no bloco (encontro, combatente ou alvo caído que ainda volta), chamado pelo `SimulationHost` (feito na C-3a, com teto de 250 ms por quadro). Pausa congela; velocidade não altera.
- **Save:** encontros e `CombatantState` entram no save em ordem de ID; salvar e carregar no meio do combate devolve o mesmo estado e o mesmo hash. **Sem encontro e sem alvo de treino caído, o módulo não grava nada.** No jogo novo o `combat` não pede ID nem publica evento. Hoje o `World.serialize` grava uma chave por módulo registrado, mesmo vazia (o `state_hash` mudaria só por registrar o `combat`); por isso a tarefa C-2 inclui uma mudança pequena no núcleo (`core/world`), **parte do que este contrato pede para aprovar** (e que muda a interface fixada em `TECHNICAL_ARCHITECTURE.md`, arquivo protegido: emenda EP14): `SimModule` (`src/core/sim_module.gd`) ganha `omits_empty_state()` (padrão **falso**, então os módulos de hoje não mudam); o `World` (`src/core/world/world.gd`) deixa fora do save o módulo que responde verdadeiro e devolve `{}`, e a carga entrega `{}` ao módulo omitido. Isso vale para o bloco `world`, o que entra no `state_hash`. O **agendador** (`core/scheduler`) passa a **preencher** a entrada que falta quando o módulo omite estado e está vazio (`last_run` = minuto carregado, `next_due` pela periodicidade): assim um save de **antes** do registro **continua carregando**, sem mudar o hash nem o arquivo (proposta revisada: EP14 e EP15, protótipo no PR #284; **aguarda Arthur, P39**). Continuam recusados com mensagem: módulo comum ausente, módulo desconhecido, estado do `combat` sem a entrada no agendador, dado inválido e arquivo corrompido. A tarefa testa o save antigo e essas recusas. Sem a EP14, a alternativa é registrar o módulo normalmente e regravar uma vez os valores de referência (autorização específica, DEC-175). Teste: com o `combat` registrado, o oráculo do `npc` e os outros valores de referência fixos ficam **idênticos**. Os campos novos do `character` (`character.md` E3) também só são gravados quando saem do padrão; se **qualquer** valor de referência mudar, a tarefa **para** e Arthur decide (DEC-175).

### 16.8 Controles e HUD

- `presentation.md` P8a. **Botão direito:** só a câmera, como hoje (sem limiar de toque); nenhum clique curto, longo ou arrasto dele ataca ou ativa habilidade (Arthur, 05/12).
- `project.godot` (protegido): `speed_normal` e `speed_double` passam para `-` e `=`; entram `combat_skill_1` a `combat_skill_4` (teclas 1 a 4) e `combat_select` (botão esquerdo). O botão direito continua a ação `camera_orbit` (só a câmera) e o Espaço continua `jump` (em combate, esquiva): **um botão, uma ação**, como o teste exige. Diff em EP11.
- **HUD (DEC-247, PROPOSTA):** vida, estamina, "ferido", nome e vida do alvo, recarga de cada habilidade e da especial, marcador do ataque automático, indicador "em combate" e aviso de derrota; tudo por `ViewModel` e chave de texto.

### 16.9 Ferimento e derrota (Prova 2; LW-156)

Com vida zero, o **jogador** reaparece no último local seguro (C2-1), **mantém dinheiro, equipamentos e materiais**, **não perde proficiência**, não ganha dívida, prisão nem penalidade econômica, e volta **"ferido"**, recuperando aos poucos. Quem executa é o `character`, dentro de `request_apply_damage` (uma vez por derrota; `PlayerDefeated`; `character.md` E3). Vida de reaparecimento, recuperação e efeito do "ferido" são **dados** (16.10) e testados. T2 e T3 com vida zero **morrem** (seção 7); T1 e criatura usam a vida do `CombatantState`.

### 16.10 Números

**Com fonte (jogados no SP6, [HIP]), usados como estão:** ataque automático 1500 ms, dano 6, estamina 4; pesado 700/900 ms, 30, 30; rápido 200/400 ms, 10, 12; perfurante 400/600 ms, 16, 20, ignora 50% da armadura; estamina 100, 12 por segundo depois de 1000 ms; alcance 250 cm, tolerância 50; frente 100%, lado 125%, costas 150%; armadura nenhuma 0, leve 25, pesada 50; alvo de treino com 200 de vida, de volta em 3000 ms, a uns 8 m do nascimento.

**Sem fonte: valores de trabalho propostos, que Arthur aprova (como [HIP]) ou troca**

| Número | Proposta | Preciso na |
|---|---|---|
| especial da espada | preparo 900 ms, recuperação 1100 ms, dano 40, estamina 40, perfura 0 | Prova 1 |
| dificuldade de uso por golpe (`skill_use_difficulty`, C2-15) | 10 em todos os golpes que causam dano (nunca jogado; só pesa quando o combate treinar habilidade) | Prova 2 |
| vida máxima do jogador | 100 (`dados.md`, nunca jogada) | Prova 1 |
| armadura do alvo de treino | leve (para o perfurante ter o que furar) | Prova 1 |
| derrota | reaparece com 25% da vida (abaixo dos 30% do "ferido"); recupera 4 por hora de jogo (`dados.md`); "ferido" = estamina máxima a 75% | Prova 2 |
| esquiva | custo 25; janela 200 ms; deslocamento 2 m em 250 ms; recarga 1500 ms; "em combate" até 5 s depois do último dano | Prova 3 |
| machado, arco, armadura média | PR de dados próprio | depois |

### 16.11 Alvo de treino e criaturas

- **Alvo de treino** (`data/combat/training_targets.json`: id, posição, frente, vida, armadura, tempo de volta): não é NPC nem criatura: **não reage, não é crime, não solta nada, não treina habilidade, não desgasta equipamento**. Ao cair, o encontro acaba e ele volta depois de 3 s (a contagem é estado do `combat` e é gravada até ele voltar); é preciso clicar de novo (como no SP6).
- **Criaturas:** `ecology.md` 15 (mesmas regras, sem drops). **Arco:** mesma fórmula, alcance em `weapons.json`; sem linha de dado antes de C2-8.

### 16.12 Tarefas, dependências e plano de PRs

**Dependências técnicas conferidas no `main` (05/12/2026):**

| Tarefa | Depende no roadmap | Situação real |
|---|---|---|
| LW-150 | LW-146, 147, 148 | **146:** falta só este contrato. **147:** integrada, sem aceite (o aceite pendente não trava, AGENTS 14.2). **148:** parcial; o que o combate usa (itens, instâncias, equipar, durabilidade, peso) está no `main`; falta o **instrutor**, que o combate **não usa**. Dependência documental: emenda **EP7** |
| LW-151 | LW-150, 036, 045 | 036 e 045 concluídas |
| LW-153 | LW-151, 152, 046, 044 | 152, 046 e 044 concluídas |
| LW-153b | LW-153, 051 | 051 concluída; **precisa da DEC-247** |
| LW-155 | LW-152, 063 (e, na prática, 150 e 151) | concluídas |
| LW-156 | LW-150, 148, 153, 155 | como acima |
| LW-157 | LW-155, 118 | 118 integrada, sem aceite |
| LW-153c | LW-153b, 155 [PROPOSTA] | a esquiva só se mede contra quem ataca |

**PRs da primeira prova** (cada um até 300 linhas de código mais teste, revisão independente e CI; classe 3):

1. **C-1 dados** (LW-150): `data/combat/` (parâmetros, golpes com a especial, armas, armaduras, zonas, alvo de treino), carregadores e validação com arquivo, item e campo.
2. **C-2 regras** (LW-150): módulo `combat` (`CombatantState`, `resolve_hit`, estamina, recusas, especial, relógio do encontro) sem tela, com os casos do SP6 como prova de igualdade; save e `validate`; a mudança no núcleo de 16.7 (EP14 e EP15, P39) com o teste de que o save anterior carrega; registro no jogo com a guarda de hash.
3. **C-3 ponte** (LW-151): intenções, respostas, `SimulationHost` avançando o encontro, alvo de treino no mundo, pausa e salvar/carregar no meio do golpe.
4. **C-4 jogador** (LW-153): `project.godot` (EP11), clique, alternar, 1 a 4, botão direito só câmera (a especial fica sem entrada), figura e animação provisórias.
5. **C-5 HUD** (LW-153b, depois da DEC-247).
6. **C-6 roteiro** da Prova 1 para Arthur jogar.

Prova 2 (LW-155, 157, 156) e Prova 3 (LW-153c) ganham o plano de PRs depois do aceite da anterior.

### 16.13 Testes, mutantes e guarda

Todos em `--headless`. **LW-150:** mesmo golpe, mesmo resultado; armadura pela tabela; média entre leve e pesada (quando existir); estamina esgotada impede; dano mínimo 1; recusa não gasta; especial pela arma equipada; arma sem especial recusa; toda arma e armadura de `items.json` aponta para uma linha do combate. **LW-151:** intenção válida gera resultado; fora de alcance recusa; o cliente não envia dano nem escolhe a especial; relógio parado na pausa; salvar e carregar no meio do preparo; jogo sem combate mantém o hash. **LW-153:** selecionar não ataca; o segundo clique liga e o próximo desliga; fora do alcance suspende e retoma; Esc, vazio, troca e queda desligam; 1 a 3 acertam os golpes certos e 4 não faz nada; **arrastar nunca dispara a especial e tocar nunca gira a câmera** (nos limites de 250 ms e 8 px); as teclas novas não colidem. **LW-153b:** o `ViewModel` reflete cada campo; nenhum texto literal. **Alvo de treino:** não treina, não desgasta, volta no tempo. **LW-155:** covarde foge e valente luta; ferido tende a fugir; ninguém leva golpe pelas costas parado; sem apresentação. **LW-156:** morte uma vez; derrota: reaparece no local seguro com a vida dos dados; **dinheiro, bens, instâncias e proficiência idênticos**; nada no chão; `PlayerDefeated` uma vez por derrota; save fraco volta igual; T2 não reaparece. **LW-153c:** golpe no limite da janela (dentro e fora); recusas não gastam; derrotado não esquiva; **esquivando sem parar, a estamina acaba** (invariante); mesmo resultado ao repetir.

**Mutantes** (cada um reprova um teste): derrota que tira item, dinheiro ou proficiência; evento de derrota ou morte em dobro; selecionar liga o ataque; desligar não interrompe; fora do alcance desliga; recusa que gasta; cliente escolhe a especial ou o dano; botão direito que dispara golpe ou habilidade; esquiva sem custo, sem recarga ou com janela infinita; alvo de treino que treina.

**Integração:** (1) do clique à queda do alvo, com habilidade (a especial só pela simulação); (2) derrota pela criatura e reaparecimento com ida e volta de save; (3) criatura e NPC sem janela.

**Guarda DEC-175:** nenhuma tarefa daqui mexe em produção, preços, folha, mercados ou rotina econômica dos NPCs.

### 16.14 Aceite, riscos e custo

**Aceite por tarefa:** testes de 16.13 daquela tarefa, `check_all` verde, revisão independente e, nas provas 1, 2 e 3, **Arthur jogando** (teste automático não substitui). **Riscos:** (1) a ação especial fica sem entrada até se decidir onde ela entra (entre 1 a 4); (2) o corpo do jogador é da apresentação: relato antigo de posição contra o reaparecimento (teste da derrota cobre); (3) o save ganha o combate: com a P39 aprovada, o save de antes da C-2 carrega com o combate vazio; sem ela, a C-2 não vai ao `main`; os campos novos do `character` (LW-156) não pedem recusa, porque ausente vale o padrão certo (`character.md` E3); (4) sem a DEC-247 a Prova 1 fica sem tela de vida e estamina. **Custo:** zero; nenhum serviço, API, asset nem dependência nova.
