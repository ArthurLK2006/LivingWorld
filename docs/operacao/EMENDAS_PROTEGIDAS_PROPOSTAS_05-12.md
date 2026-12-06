# Emendas em arquivos protegidos, 05/12/2026 (combate)

**Estado:** a EP6 está no `main` (PR #278). Em 05/12 Arthur aprovou a **EP14 e a EP15** (aplicadas no ramo do combate e **validadas com o módulo real**, PR #295; integração só depois do teste de jogo) e a **EP11** só no ramo experimental (PR #292), e decidiu que o **botão direito é só da câmera**: EP8 e EP9 foram ajustadas a isso. As demais seguem PROPOSTA. Os diffs exatos estão em `emendas-propostas-05-12/`, gerados contra o `main` `9e149c4` (revisados em 05/12 depois das duas revisões independentes). Aplicam-se nesta ordem (EP7, EP8, EP13 no roadmap; EP9, EP10, EP12 em `DECISIONS.md`; EP11 no `project.godot`; EP14 em `TECHNICAL_ARCHITECTURE.md`; EP15 em `DECISIONS.md` e no roadmap), testados em sequência com `git apply`. Se Arthur autorizar só parte, o Maestro gera de novo o diff daquela parte. A 3ª mensagem de 05/12 aprovou a direção da EP7 à EP13 sem liberar a edição: cada uma é pedida no portão da última coluna. Ao aplicar emendas em `DECISIONS.md`, a versão do documento sobe para 0.25 e o registro de alterações ganha a linha.

| EP | Arquivo | O que faz | Precisa para | Quando pedir a autorização |
|---|---|---|---|---|
| **EP6** (APLICADA, #278) | roadmap | linha da LW-153b: "(DEC-200)" vira "(DEC-247)" | consistência | já aplicada |
| **EP7** | roadmap | dependência da LW-150 na LW-148 passa a dizer o que ela usa (itens, instâncias, equipar, durabilidade); **não exige o instrutor** | começar a LW-150 | **agora**: antes de integrar a C-1 |
| **EP8** | roadmap | LW-153 ganha a ação especial e deixa a esquiva para a **LW-153c** (linha nova, fora das 192) | LW-153 e Prova 3 | antes de integrar a C-4 |
| **EP9** | decisões | DEC-242: esquiva no v0.1, ação especial por arma, velocidade em `-` e `=`; notas na DEC-182 e na DEC-240 ("ferido") | Provas 1 e 3 | antes de integrar a C-4 |
| **EP10** | decisões | DEC-192 e DEC-199 passam de PROPOSTA a APROVADA (a direção que ele aprovou) | LW-151 e LW-155 | antes de integrar a C-3 (e da Prova 2) |
| **EP11** | `project.godot` | `-` e `=` na velocidade; `combat_skill_1` a `4` (teclas 1 a 4); `combat_select` (botão esquerdo) | LW-153 | quando a C-4 começar |
| **EP12** | decisões | DEC-247 (HUD) passa a APROVADA com o conteúdo do Contrato 2 | LW-153b | antes de integrar a C-5 |
| **EP13** | roadmap | registra a exceção ao portão que ele autorizou, com a condição "validação da primeira prova **e das dependências**"; **inclui a LW-153c (esquiva)**, o que é uma extensão da lista dele e depende desta autorização | rastreabilidade | **agora**: antes de integrar qualquer código de combate |
| **EP14** (revisada) | arquitetura (`TECHNICAL_ARCHITECTURE.md`) | acrescenta `omits_empty_state()` à interface dos módulos (padrão falso): módulo de estado inicial vazio fica fora do save enquanto vazio, e o save feito antes dele continua carregando | LW-150 sem mudar impressões digitais nem recusar saves | com a decisão sobre os saves |
| **EP15** (nova) | decisões e roadmap | DEC-248: a regra acima como exceção pontual à DEC-186 e à LW-174 ("módulo ausente é recusado") | o mesmo | com a decisão sobre os saves |

## Saves antigos e o combate (EP14 revisada e EP15)

**Causa.** `World.on_load` exige um bloco de dados para cada módulo registrado, e `Scheduler.on_load` exige uma entrada (`last_run`, `next_due`) para cada um: sem ela o agendador não saberia quando rodar o módulo. Registrar o `combat` faria os dois recusarem todo save anterior.

**Compatibilidade não é o mesmo que o hash.** O `state_hash` é a impressão do estado do mundo (sem o agendador). Deixar o bloco vazio de fora mantém os hashes de referência, mas sozinho não faz o save antigo carregar: o agendador ainda recusaria. Por isso a regra tem as duas partes.

| Alternativa | Efeito | Avaliação |
|---|---|---|
| **A. Preencher na leitura** (protótipo [#284](https://github.com/ArthurLK2006/LivingWorld/pull/284)) | O save antigo carrega com o combate vazio; o hash não muda; carregar não grava no arquivo; `save_version` continua 2 | **Recomendada** |
| B. Subir o `save_version` e migrar | Também carrega, com uma versão nova e mais um passo na cadeia de migração | Contraria a DEC-127 e a DEC-186; não protege mais (a soma de verificação do arquivo já pega corrupção) |
| C. Recusar os saves anteriores | Nada muda no núcleo | Você não autorizou |
| D. Guardar o combate dentro do `character` | Nenhum módulo novo | Quebra a regra de um dono por dado |

**Provado no protótipo** (8 testes novos e 16 scripts de save e hash existentes, 99 de 99): um save real, com o jogador e 2 dias, carrega no jogo com o módulo novo e o mesmo hash; os dois jogos seguem iguais por 1540 minutos; com estado, a ida e volta preserva tudo; são recusados módulo comum ausente, módulo desconhecido, estado do módulo novo sem a entrada no agendador, dado inválido e arquivo adulterado ou truncado; carregar não altera o disco e, depois de um save novo, o original fica intacto em `.bak1`.

**Limites.** O módulo do teste é um substituto: o encontro de verdade é testado na C-2 e na C-3; o save depois da derrota, só com a LW-156. O arquivo original sai da rotação depois de mais 3 saves (como qualquer save hoje). Se um dia o agendador ganhar orçamento de tempo, o módulo vazio também gastaria unidades (hoje não há orçamento). Um arquivo que perdesse só o bloco do mundo do módulo com estado, mantendo a entrada do agendador, seria lido como módulo vazio (tem o formato de um save legítimo); corrupção acidental é barrada antes pela soma de verificação do arquivo. Revisão independente do protótipo: aprovado, sem bloqueio nem ponto importante.

**Se aprovar:** a mudança entra com a C-2, junto das notas em `docs/modules/world.md`, `economy.md` e `character.md`. **Se não aprovar:** a alternativa B ou C é decisão sua; a C-2 fica fora do `main`.

## EP7: por que a dependência é documental

LW-150 depende no roadmap de LW-146, 147 e 148. A 148 está parcial só pelo **instrutor** (T4), que o combate não usa. O que o combate usa já está no `main` com CI: itens e instâncias em dados, mochila, equipar, desgaste e peso (PRs #205, #209, #210, #211). A 147 está integrada sem aceite, o que não trava a seguinte (AGENTS 14.2). Da 146 falta o próprio Contrato 2.

## EP11: análise de conflitos e testes (antes de tocar no `project.godot`)

**Ligações de hoje:** W, A, S, D, Shift esquerdo, Espaço, E, P, I, setas, 1, 2, F3, Tab, N, B, T, F5, F9; mouse: botão direito (câmera), rolagem (zoom). `Esc` é a ação nativa `ui_cancel`.

| Entrada | Hoje | Depois | Conflito |
|---|---|---|---|
| `-` e `=` (teclas físicas 45 e 61) | livres | velocidade 1x e 2x | nenhum; no ABNT2 ficam nas mesmas posições |
| 1 e 2 | velocidade | habilidades 1 e 2 | resolvido pela mudança acima |
| 3 e 4 | livres | habilidades 3 e 4 | nenhum |
| botão esquerdo | sem ação no mundo (só nos painéis) | selecionar e ligar o ataque (`combat_select`) | o painel consome o clique antes (o mundo trata só o que sobrar) |
| botão direito | `camera_orbit` | **o mesmo, só a câmera** (Arthur, 05/12, 6ª mensagem): nenhum clique curto, longo ou arrasto ataca ou ativa habilidade; a especial fica sem tecla | nenhum |
| Espaço | `jump` | o mesmo; em combate, esquiva (Prova 3) | nenhuma ação nova na mesma tecla |
| Esc | fecha painéis | também solta o alvo se não houver painel | o painel tem prioridade |

A cena de teste descartável `tests/soak/sp6/` registra o próprio clique esquerdo; ela não faz parte do jogo nem do CI de jogo.

**Testes que mudam junto (na LW-153, sem enfraquecer nada):** `tests/unit/test_input_actions.gd` (25 ações viram 30; velocidade em `-` e `=`; as quatro habilidades; `combat_select` no botão esquerdo) e `src/app/input_actions.gd` (constantes novas). As garantias ficam: tecla física, uma tecla ou um botão por ação, nenhuma tecla escrita no código (`tools/check_input_keys`).

Nas EP10, EP12 e EP14, a data fica como `[data da autorização]` e é preenchida quando Arthur autorizar.
