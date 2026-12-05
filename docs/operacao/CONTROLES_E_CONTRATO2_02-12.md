# Mapa de controles revisado e pendências finais do Contrato 2 (02/12/2026)

**Estado: PROPOSTA para o aceite de Arthur.** O `project.godot` e o `src/app/input_actions.gd` **não foram tocados**; o PR #207 (rascunho do Contrato 2) **não está aprovado** e nenhuma recomendação dele vale por concordância geral. Responde ao item 6 do relatório pedido na orientação de 02/12 (decisões O-14 e O-15 e conflitos C1 e C2 de `docs/operacao/ORIENTACAO_ARTHUR_02-12.md`). Fatos levantados em leitura do `main`; valores marcados [HIP] são hipóteses a calibrar no playtest dele.

## 1. O que cada entrada faz hoje (levantamento)

| Entrada | Ação (`project.godot`) | Efeito hoje | Onde |
|---|---|---|---|
| W A S D, Shift esquerdo | `move_*`, `run` | andar e correr | `player_body.gd:156-157` |
| **Espaço** | `jump` | **pular** | `player_body.gd:102,146,166` |
| E | `interact` | interagir (mercado, oficina, coleta) e fechar painel | `interaction_view.gd:275-279`, `market_view.gd:191`, `workshop_view.gd:198` |
| P | `pause` | pausa | `game_app.gd:156-171` |
| Setas | `look_*` | giram e inclinam a câmera | `third_person_camera.gd:168-171` |
| **Botão direito segurado e arrastado** | `camera_orbit` (botão 2) | **orbita a câmera**; o clique em si não faz nada | `third_person_camera.gd:149-153` |
| Rolagem | `zoom_in`, `zoom_out` | zoom | `third_person_camera.gd:155-158` |
| **1 e 2** | `speed_normal`, `speed_double` | **velocidade do tempo 1x e 2x** | `hud_view.gd:73-87` |
| Esc | `ui_cancel` (padrão do Godot) | fecha ou cancela painel | `market_view.gd:188`, `workshop_view.gd:197` |
| **Clique esquerdo** | nenhuma | **nada no mundo** (só botões de tela) | sem tratamento em `src` |
| **I** | nenhuma | nada (o inventário não existe) | - |
| Tab, F3, N, B, T | inspetores | ferramentas de depuração | `npc_inspector_panel.gd`, `economy_inspector_panel.gd` |
| F5, F9 | `quick_save`, `quick_load` | só no build de depuração | `game_app.gd:176-184` |

Decisões que fixam controles: **DEC-116** (APROVADA: WASD e "nenhuma tecla fixa no código"); **DEC-242** (APROVADA: clique seleciona, segundo clique ou comando liga o ataque automático, teclas 1 a 4 para habilidades, rolagem para zoom; **Espaço e botão direito reservados**; "hoje o Espaço é pular"); `docs/backlog.md:115` (Q, R, F, T, Esc e clique esquerdo do SP6 entram no mapa na Fase 5 **com autorização de Arthur**). O Contrato 2 (rascunho, seção 16.3, C2-5) já lista o mesmo conflito.

## 2. O mapa proposto para o combate do v0.1

| Entrada | Proposta | Muda em relação a hoje? |
|---|---|---|
| **Clique esquerdo** em criatura hostil | 1º clique **seleciona** o alvo; 2º clique no mesmo alvo **liga** o ataque automático; de novo no mesmo alvo **desliga** | novo (hoje o clique esquerdo não faz nada no mundo) |
| Clique em **outra** criatura | troca o alvo e **desliga** o automático (um 2º clique liga de novo): "substituir" sem lutar sem confirmação | novo |
| Clique no vazio, ou **Esc** sem painel aberto | solta o alvo e desliga o automático | Esc ganha uma 2ª função (só age sem painel) |
| **1, 2, 3, 4** | habilidades ativas (1 pesado, 2 rápido, 3 perfurante, 4 livre; a ordem é a do roadmap, [HIP]) | **tira 1 e 2 da velocidade** |
| **Botão direito, toque curto** | **ação especial de combate** (ataque ou habilidade especial da arma; sem alvo nem combate, não faz nada) | novo; **a órbita continua**, ver 3.1 |
| **Botão direito segurado e arrastado** | orbita a câmera, como hoje | não muda |
| **Espaço** | **esquiva** em combate; **pulo** fora de combate (ver 3.2: **depende de Arthur**) | muda o pulo |
| **- e =** (e as teclas de mais e menos do teclado numérico) | velocidade do tempo 1x e 2x | as teclas mudam (1 e 2 saem) |
| **I** | abre e fecha o inventário (Esc também fecha) | novo, ver `ADITIVOS_RASCUNHO_02-12.md` (PR #257, em rascunho) |
| E, WASD, Shift, P, rolagem, setas | **sem mudança** | - |

**Alternativas para o teclado, sem mouse:** `Tab` próximo alvo hostil, `X` liga ou desliga o ataque automático, `R` ação especial (letras são [HIP], sugestão do Maestro; hoje Q e F não têm uso no jogo, mas o SP6 de teste em `tests/soak/sp6` usa Q, R, F e T, e T e N são de depuração: a escolha final é dele). O `Tab` hoje é o atalho alternativo de um inspetor de depuração (`inspector_toggle_alt`): mudaria para F4 (a confirmar se esses inspetores existem fora do build de depuração).

## 3. Os conflitos e as opções (a escolha é de Arthur)

### 3.1. Botão direito: ação especial contra órbita da câmera

| Opção | Como funciona | Consequência |
|---|---|---|
| **A (recomendada)** toque curto = especial; arrastar = órbita | toque: botão solto em até 250 ms e com o mouse movido menos de 8 px [HIP]; mais que isso é arrasto e orbita. É o mesmo gesto que os RPGs de mouse usam | a ação sai ao **soltar** o botão (cerca de 0,1 a 0,25 s depois); os roteiros 1 e 2 (LW-054, LW-086) que ensinam "segurar e arrastar" continuam valendo |
| B | órbita vai para o **botão do meio** (e Alt mais clique esquerdo arrastando); o direito vira só a ação, no clique | a ação sai ao **apertar**; quem usa **touchpad** (sem botão do meio) fica só com as setas para a órbita; mexe nos roteiros 1 e 2 |
| C | especial numa tecla (R) e o botão direito segue orbitando | sem conflito, mas **contraria** o que Arthur pediu para o botão direito |

### 3.2. Espaço: esquiva ou pulo (e **a esquiva entra no v0.1?**)

A DEC-242 põe a esquiva na Expansão C e mantém o Espaço reservado; a orientação lista "Espaço = esquiva" e diz que "a esquiva pode continuar", **sem dizer se entra no v0.1 (pergunta P20)**.

| Opção | Como funciona | Consequência |
|---|---|---|
| **D (hoje, DEC-242 sem emenda)** | esquiva fica na Expansão C; Espaço segue pular | nenhum controle muda por causa da esquiva; é a opção sem emenda |
| **A (recomendada, se a esquiva entrar no v0.1)** | Espaço = **esquiva com um alvo hostil selecionado ou nos 5 s depois de dar ou levar dano**; fora disso, **pulo** | a regra precisa de um **indicador de combate visível** na tela; risco de uma esquiva inesperada na hora de pular um obstáculo perto de um inimigo; emenda à DEC-242 |
| B | Espaço = esquiva sempre; o pulo vai para outra tecla (C) ou sai do v0.1 | o pulo some do mapa atual; precisa conferir se algum trecho do mundo exige pular (não verificado) |

### 3.3. Teclas 1 e 2 (velocidade) e o Esc

- **Velocidade:** `-` e `=` (no teclado numérico, menos e mais). Alternativa: dar o botão de velocidade na tela (o HUD já trata a ação). Não recomendo manter 1 e 2 como velocidade fora do combate (ação inesperada na transição de combate, a opção (b) do rascunho do Contrato 2).
- **Esc:** com painel aberto fecha o painel (como hoje); sem painel, solta o alvo (DEC-242 e rascunho do Contrato 2, linha 201). Painéis consomem o evento antes (`set_input_as_handled`), então os dois usos nunca disparam juntos.

### 3.4. Clique esquerdo e a seleção

Hoje o clique esquerdo está livre. **Dependência técnica:** as criaturas e os NPCs precisam de colisão para o mouse achá-los (`docs/backlog.md:204` registra NPC sem colisão); isso é da LW-153, não deste documento.

## 4. Acessibilidade e personalização futura (sem remapeamento completo agora)

- **Tudo é ação do `InputMap`** (DEC-116 já diz "nenhuma tecla fixa no código"): a tela de remapeamento (LW-175) é trabalho futuro de interface, sem refazer o combate.
- **Nenhuma função essencial só com o mouse:** próximo alvo, ligar e desligar o ataque e a ação especial têm tecla (seção 2); tocar ou arrastar tem limiar generoso [HIP].
- **Sem tempo apertado:** a janela da esquiva e as recargas são números do playtest de Arthur (nenhum número foi aprovado).
- Controle de **gamepad** segue pendente (DEC-116).

## 5. `project.godot` em duas etapas (protegido; só com autorização específica)

1. **Feito (autorizado por ele em 02/12/2026 e aplicado no PR #264):** só `inventory_toggle` = I (o diff exato e a análise de conflitos estão em `docs/operacao/EMENDAS_PROTEGIDAS_PROPOSTAS_02-12.md`).
2. **Com o aceite do mapa e do Contrato 2:** as ações de combate, a mudança da velocidade e a do pulo, num único PR com o diff exato.

## 6. Pendências finais do Contrato 2 (o que a orientação muda e o que continua aberto)

A orientação **fecha** apenas: a derrota mantém dinheiro, equipamentos e materiais (C3); o bloqueio básico não é requisito do v0.1 (C1); o botão direito é ação especial; I é o inventário. **Ela não aprova números** (dano, penalidades, munição, drops). O resto continua dele; a recomendação do rascunho fica como está, **para ele decidir ponto a ponto**:

| Ponto | O que a orientação diz | Recomendação | É número dele? |
|---|---|---|---|
| C2-1 "último local seguro" | nada | (a) o último local seguro visitado | não |
| C2-2 e C2-3 "fraqueza" e vida ao reaparecer | **divergência X11:** a DEC-240 diz "fraqueza temporária **leve**"; a orientação diz "penalidade temporária **moderada** de recuperação" | (a) reaparecer "ferido" (sem estado novo); **qual palavra vale e o valor: Arthur** | **sim** |
| C2-4 interromper o automático | "interromper ou substituir, conforme contexto" | (a): clique no mesmo alvo alterna; trocar de alvo ou soltar desliga (compatível com o mapa da seção 2) | não |
| C2-5 controles | a orientação lista os controles desejados e proíbe sobrescrever sem revisar | **resolvido por este documento, se ele aceitar a seção 2** | escolhas de 3.1 a 3.3 |
| C2-6 e C2-7 arco e munição | "não aprove números de munição" | (a) alcance por alvo; (a) munição como bem | **sim** (munição) |
| C2-8 números das armas e da armadura média | "não aprove números" | (a) PR de dados proposto pelo implementador, aprovado por ele | **sim** |
| C2-9 fila de intenções, C2-10 relógio do encontro, C2-15 dificuldade da habilidade | nada | (a), (a), (a) (técnicas) | não |
| C2-11 drops | "não aprove drops" | (a) sem drops no v0.1 | **sim** |
| C2-12 criaturas | nada | aprovar em bloco `ecology.md` 15 **só depois do aceite dele** | não |
| C2-13 saque de NPC morto | nada | (a) fora do v0.1 | não |
| C2-14 DEC-192, DEC-199 e DEC-200 | **DEC-200 se divide**: inventário avança, HUD volta à revisão | aprovar 192 e 199 com o contrato; a parte do HUD da 200 junto do contrato; a de inventário já está nos aditivos | não |
| **C2-16 (novo)** a "habilidade especial" do botão direito | existe a ideia, não o conteúdo | definir uma por arma (por exemplo, golpe forte que custa mais estamina), **sem número** até o playtest | **sim** |
| **C2-17 (novo)** a esquiva entra no v0.1? (P20) | "a esquiva pode continuar" | **pergunta: v0.1 (emenda à DEC-242) ou Expansão C** | decisão dele |

**Ordem que ele pediu:** o combate só avança depois dos requisitos técnicos do inventário (arma equipada) e da aprovação do contrato revisto.
