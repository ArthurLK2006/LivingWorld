# Delegação da Frente 4: UX/UI e Experiência do Jogador

> **Superado em 10/12/2026:** o inventário do jogo é o "Livro do mercador" (PR #364); o painel anterior volta com `LW_INVENTORY_CLASSIC=1`. O que segue sobre o #280 e `LW_INVENTORY_V2` é histórico.

Preparada pelo Maestro em 06/12/2026, a pedido de Arthur (quatro frentes especializadas). **Não é aceite, não autoriza merge e não muda contrato, regra, dado nem save.** Vale junto com o `AGENTS.md` (só Arthur o altera), o `CLAUDE.md`, `docs/operacao/MAESTRO.md` §9 (as quatro frentes e a comunicação direta entre sessões) e `docs/operacao/FILA.md` (a fila única). A sessão se chama `lw-uxui`.

## 1. Missão e regra de ouro
- **Missão:** assumir, aos poucos, o desenvolvimento visual e a experiência de uso das interfaces do Living World.
- **Primeira responsabilidade:** o **Inventário 2.0**, aproveitando por inteiro o trabalho do PR #280.
- **Uma só implementação do inventário novo: a desta frente, sobre o #280.** O Maestro congela qualquer trabalho dele no inventário; a arte entrega peças e encaixes; ninguém abre um segundo caminho.
- **A frente muda apresentação e experiência, nunca regras, dados oficiais, saves ou contratos.** O que a tela precisa e não existe é um **pedido de dado** ao Maestro (4 linhas: o quê, para qual tela, formato desejado, por quê). O Maestro responde com contrato e implementa a ponte.
- Custo adicional **ZERO** (permanente): nada de ferramenta, fonte, kit de interface, asset ou plugin pago; todo asset com licença conferida pacote a pacote.

## 2. Transferência formal do Inventário 2.0 (PR #280)

### 2.1 Ramo e commit de referência
| Item | Valor |
|---|---|
| PR | [#280](https://github.com/ArthurLK2006/LivingWorld/pull/280), rascunho: "Protótipo V1 do Inventário 2.0 (RASCUNHO, NÃO INTEGRAR sem o aceite visual)" |
| Ramo | `inventario-2-v1` (remoto e worktree `.worktrees/inventario-2-v1`, **entregue a esta frente**: o Maestro não o toca mais) |
| Commit de referência | `9eb6c110201d6d053c31cacd099d85103b16faed` (última atualização em 05/12/2026, 14:15 UTC) |
| Base do ramo | `cc92faba` (main de 05/12). O `main` hoje é `3f7b3651`: o ramo está **46 commits atrás** |
| Primeiro passo | `git merge origin/main` no ramo (merge, não rebase: preserva o histórico do PR), `--import`, `tools/check_all` verde. Só depois, qualquer mudança |
| Demonstração local | `demo_local/demo_inventario.gd` no worktree (não versionada, de propósito; **nunca** commitar `demo_local/` nem `*.import` de imagens) |

### 2.2 Estado atual do PR
- Rascunho, **mergeável** pelo GitHub, 1 verificação (`check_all`) **verde** na cabeça acima; 21 arquivos, +1378/-7. **Não integrado.**
- Só liga com a variável de ambiente `LW_INVENTORY_V2=1`; sem ela, o painel de sempre (o do jogo) segue intacto e seus testes inalterados.
- **O aceite visual do V1 por Arthur está pendente** (é dele, só dele; o Maestro não registra aceite em nome dele).
- A única execução com janela autorizada por Arthur (11 capturas) **já foi usada**. Os dois defeitos que ela mostrou (nomes fora dos quadros; texto do HUD atrás do título) foram corrigidos e conferidos **só por medida**: ninguém viu o estado corrigido. **Nenhuma janela nova sem autorização expressa de Arthur para aquela execução.**

### 2.3 Arquivos: de quem é cada um
| De quem | Arquivos |
|---|---|
| **Desta frente** (edita à vontade, no ramo) | `src/presentation/ui/inventory2/**`: `inventory2_view.gd` (315 linhas), `inventory2_layout.gd` (275), `inventory2_entries.gd` (109), `inventory2_theme.gd` (90), `inventory2_preview.gd` (63), `inventory2_icon.gd` (59), mais os `.uid`; `tests/integration/test_inventory2_real_scene.gd` (357 linhas); as 73 chaves `ui.inventory2.*` em `data/text/pt_br.json`; a linha de montagem do inventário e a constante `INVENTORY_V2_ENV` em `main_world_view.gd` (7 linhas) |
| **Compartilhados** (só com cuidado; os testes do painel atual não podem mudar) | `src/presentation/ui/inventory/inventory_view_model.gd` (+10 linhas: `category` por bem e `funds()`; o painel atual o usa também); `main_world_view.gd` (só as linhas `_setup_*` da própria tela); `data/text/pt_br.json` (só chaves do próprio prefixo) |
| **Do Maestro** (a frente pede, não edita) | o aditivo só de leitura da ponte: `src/bridge/bridge_player_equipment.gd` e `bridge_player_equipment_replies.gd` (`category` do bem e `funds` do jogador); `src/sim/economy/api/economy_replies.gd` e `src/sim/economy/support/economy_queries.gd` (expõem `category`); toda a `src/sim/**` e `src/bridge/**`; `docs/modules/*`; `data/**` |
| **Intocado até o aceite** | o painel atual, `src/presentation/ui/inventory/**` (view 310, view model 162, layout 178) e seus testes |

### 2.4 Contratos e decisões aplicáveis
- **Contratos:** `docs/modules/presentation.md` (a camada de apresentação), `docs/modules/bridge.md` (as leituras `peek_*` e as ações `request_*`), `docs/modules/character.md` (itens, equipamento, mochila), `docs/modules/economy.md` (bens e categorias).
- **Decisões aprovadas:** DEC-200 (inventário e equipamento, 02/12), DEC-193 (fronteira equipamento x economia), DEC-243 (ofício do jogador no v0.1), DEC-246 (adaptador do app). Os aditivos do inventário estão só no PR [#257](https://github.com/ArthurLK2006/LivingWorld/pull/257) (`docs/operacao/ADITIVOS_RASCUNHO_02-12.md`, que **não está no `main`**): rascunho, **não vale como contrato**.
- **Decisões de Arthur sobre o inventário** (`docs/operacao/DECISOES_ARTHUR_05-12.md`, "Inventário 2.0", e `ORIENTACAO_ARTHUR_05-12.md`, item 3): sequência V1 a V5; o inventário atual segue como o do jogo até o aceite; **não integrar o novo antes do aceite visual**; V2 com a guerreira aprovada, **local, fora do repositório**, sem integrar, preservando originais, licenças e procedência, podendo trocar de personagem, **mesmo estado da simulação, sem segundo inventário**; uma execução do Godot com janela (usada); "separar estado, representação, cosmético, malhas e encaixes, persistência"; **cada etapa com demonstração, testes, revisão independente e aceite**.
- **Pedido à arte da V2:** `docs/operacao/PEDIDO_ARTE_PREVIA_3D.md`; entrega do ferreiro: `docs/arte/ENTREGA_ART-13a.md`; captura: `docs/arte/CAPTURA_DO_JOGO.md`.
- **Regras do repositório que mais pegam aqui:** `tools/check_literal_text` (nenhum texto literal em `src/presentation`: tudo por chave `ui.x.y` e `UiText.get_text`); `tools/check_architecture` (a apresentação não cita `class_name` de `src/sim`; só fala com a simulação pela ponte; um README por subpasta de `presentation`); AGENTS 3.3 (número de hipótese em constante nomeada), 5.2 (tolerância de 450 linhas efetivas por tarefa), 9.5 (nunca afrouxar teste), 12.5 (arquivos protegidos).

### 2.5 Testes existentes
| Grupo | Arquivo |
|---|---|
| Novo (cena real) | `tests/integration/test_inventory2_real_scene.gd`: 8 testes, 354 asserts: sem a variável usa o painel atual; equipar e desequipar por clique mudam a simulação; espaços e abas indisponíveis sem ação habilitada; categorias, busca, ordem, modo e rodapé seguem a simulação; pausado não envia nada, digitar mantém aberto e Esc fecha; o layout cabe nas três resoluções no pior caso; todo item e bem tem ícone e todo polígono é desenhável; o teclado alcança todas as áreas e "aceitar" seleciona |
| Painel atual (não pode quebrar) | `tests/unit/test_inventory_view.gd`, `tests/unit/test_inventory_view_model.gd`, `tests/integration/test_inventory_real_scene.gd` |
| Ponte e regras | `tests/unit/test_bridge_player_equipment.gd`, `test_bridge_player_items.gd`, `test_carry_limit.gd`, `test_character_equipment.gd`, `test_character_equipment_save.gd` |
| Guardas | `tools/check_all` (arquitetura, teclas, texto literal, avisos do GDScript, `validate_data`, ids de conteúdo, `run_tests`) |

Como rodar (sempre sem janela): `export GODOT_BIN="/Applications/Godot 2.app/Contents/MacOS/Godot"`; `perl -e 'alarm 300; exec @ARGV' <worktree>/tools/run_tests res://tests/<pasta>/<arquivo>.gd < /dev/null`, **um arquivo por vez**. Worktree novo pede `"$GODOT_BIN" --headless --path <worktree> --import` antes (gera os `.gd.uid`; versione os `.uid` novos e **não** os `.import` de imagens ou CSV).

### 2.6 Pendências visuais e funcionais
**Visuais**
1. Aceite visual de Arthur (V1): pendente. A frente prepara **uma** demonstração e um roteiro de conferência de até 10 itens (o que abrir, o que fazer, o que observar). Arthur abre a janela; a frente nunca.
2. Estado corrigido nunca visto (2.2): reunir os ajustes e pedir **uma** nova execução com janela só se Arthur autorizar; do contrário, a demonstração que ele abre já cumpre o papel.
3. A prévia é uma **imagem estática local** da guerreira (fora do repositório) ou uma silhueta. Não é a prévia 3D (V2).
4. Os ícones são polígonos desenhados em código (provisórios). Arte final de ícones, se vier, passa pelo Maestro.
5. O tema (`inventory2_theme.gd`) é próprio; o mercado usa `MarketTheme`; não há tema compartilhado (nenhum `.tres`). Não consolidar antes do aceite (ver 3).

**Funcionais**
1. Só Arma e Armadura operam; os outros 11 espaços aparecem **indisponíveis** (só visual). Sem "Mover" e sem "Descartar" (não existem nas regras). Categoria "Missão" indisponível. **Não criar ação que a simulação não tem.**
2. Como o jogador passa a usar o painel novo no lugar do atual (hoje só `LW_INVENTORY_V2=1`) é decisão de integração (Maestro, depois do aceite), não desta frente.
3. O ramo está 46 commits atrás do `main` (2.1).
4. O #280 já passa da tolerância de tamanho (1378 linhas). O trabalho novo vai em PRs pequenos (até ~450 linhas efetivas), empilhados sobre o #280 ou, depois do aceite, sobre o `main`.

### 2.7 Próximas versões
| Versão | O quê | Quem faz | Antes precisa |
|---|---|---|---|
| **V1** | visual isolado (#280): pendências, demonstração, aceite | **Frente 4**; aceite: Arthur; integração (classe 3): Maestro | nada além do ramo atualizado |
| **V2** | prévia 3D no painel (gira com o mouse, **sem estado próprio**, usa o mesmo `CharacterAssembler` do mundo) | **V2c: Frente 4.** V2a (chave visual item→peça) e V2b (arma presa à mão): **Arte** | aceite do V1; guerreira em peças e espada separada (arte, #300) |
| **V3** | o equipamento aparece no mundo (jogador visível, arma na mão, sem save novo) | Maestro liga o montador ao corpo do jogador; Arte entrega espada e armaduras; a frente só no que for tela | V2 e aceite visual |
| **V4** | novos espaços | só depois de Arthur aprovar arquitetura, dados, regras e saves (contrato do Maestro); a frente só desenha os estados | contrato aprovado |
| **V5** | cosméticos | depois | V3 |

### 2.8 Dependências da frente de arte (sessão "Validação Blender MCP")
| O que | Estado | Observação |
|---|---|---|
| Guerreira em peças + espada separada | PR [#300](https://github.com/ArthurLK2006/LivingWorld/pull/300) (ART-13b), rascunho | empunhadura só valida no idle; aguarda aceite visual de Arthur |
| Chave visual | combinada: **id do item** (`item_sword` → `espada_larga`); `weapon_id` só decide armado ou desarmado | todo arquivo novo da arte fica sob `assets/`, nada em `data/` |
| Arma presa à mão (`attach_weapon`) | primeiro PR empilhado da arte | a arte avisa título e arquivo de contrato antes de cada PR empilhado |
| Clipes de espada (`Sword_Idle`, `Sword_Attack`) | medindo; não há "andar armado" na UAL | `UAL1_Armed_Subset.glb` entra com texto CC0, SHA no manifesto |
| Armaduras leve e pesada; mago | depois | |
| Trava de chão | PR próprio e independente | |

**Protocolo:** pedido de arte vai **direto ao `lw-arte`** (o quê, para qual tela, formato), por mensagem curta; o `lw-maestro` só é avisado se isso mudar a fila, um contrato ou uma data. Mudança de contrato nunca se combina só entre as duas.

### 2.9 Limites de atuação
**Nunca:** abrir janela do Godot sem autorização expressa de Arthur para aquela execução (tudo `--headless`); registrar aceite em nome de Arthur; fazer merge no `main` (nem do #280); tocar `project.godot`, `AGENTS.md`, `docs/GDD.md`, `docs/TECHNICAL_ARCHITECTURE.md`, `docs/DECISIONS.md`, `docs/DEVELOPMENT_ROADMAP.md`, `docs/ROADMAP_STATUS.md`, `addons/`, `tests/fixtures/`, `data/` (salvo as chaves de texto da tarefa); mudar `src/sim/**`, `src/bridge/**`, saves ou contratos; criar segundo estado ou segundo inventário; antecipar o que está fora do portão (V4, "Mover", "Descartar", telas de roadmap ainda não liberadas); enfraquecer, pular ou "ajustar" teste; gastar dinheiro; apagar worktrees, ramos ou arquivos.
**Pode:** editar a apresentação conforme 2.3; novas chaves `ui.<área>.*`; testes novos; PRs em rascunho; demonstrações locais em `demo_local/` com comando único; pedidos de dado ao Maestro; `implementador` e `revisor` proporcionais ao risco (quem implementa não aprova; mutantes só no revisor).

## 3. Telas que a frente assume depois (nenhuma antes do portão)
| Tela | Hoje | Quando a frente assume | O que fica com o Maestro |
|---|---|---|---|
| **HUD do combate** | em implementação pelo Maestro (C-5): `src/presentation/ui/combat/**` e chaves `ui.combat.*` | **depois** da C-5 revisada, da C-6 pronta e do **primeiro retorno de Arthur sobre a Prova 1**. Passam a **view** e os textos; a C-5 não é interrompida nem refeita | o modelo (`combat_hud_model.gd`), `peek_combat_hud`/`CombatHudReply` e as regras |
| Mercado (compra), venda, contratos | no `main`: `ui/market/**` (market_view 306, sale_page 210, contracts_page 306, mais modelos, layouts e confirmações) | depois do aceite do V1; **uma tela por PR**, sem mudar regra | `request_*`/`peek_*` e as regras |
| Oficina e fabricação; coleta | no `main`: `ui/workshop/**` (view 341), `ui/gather/**` (view 236) | idem | idem |
| HUD base; pausa e velocidade | `hud_view.gd` (111); sem tela de pausa própria | depois do portão do HUD de combate | o host e a ponte |
| Profissões e progressão; mapa; menus; configurações; ajuda | **não existem** (nenhuma tela, nenhuma chave). Roadmap: LW-172/173, LW-175, LW-176, LW-186; propostas LW-148b e LW-153b | só quando o roadmap liberar (dependem de LW-149, LW-172 e da Frente 3 para profissões) | contratos e dados |
| Inspetores de desenvolvimento (`src/tools/*_inspector`) | ferramentas | **não passam**: são do Maestro | tudo |
| **Linguagem visual compartilhada** | `MarketTheme`, `Inventory2Theme` e cores próprias; nenhum `.tres` | depois do V1 aceito, a frente **propõe** (documento curto) e só aplica tela a tela | revisão da arquitetura |

**Pontos de atrito entre frentes:** `main_world_view.gd` (cada tela é montada por uma `_setup_*`), `data/text/pt_br.json` (um arquivo para tudo), `src/app/input_actions.gd` (uma tecla nova mexe no `project.godot`, que é protegido: pedir ao Maestro) e `tools/check_*` (só o Maestro). Cada PR mexe só na própria linha e no próprio prefixo; quem integra resolve os conflitos.

## 4. Como a frente trabalha
- **Ambiente:** o #280 no worktree `.worktrees/inventario-2-v1`; trabalho novo em `.worktrees/ux-<tarefa>` criado de `origin/main`, ramo `ux-<tarefa>`. Nunca no `main`.
- **Git:** `git -C` e caminhos absolutos; nada de `git stash`; nunca `git add -A`; o implementador não faz commit (quem comita escolhe os arquivos); mensagens de commit terminam com `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` e o corpo de PR com `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
- **PR:** rascunho, com "NÃO INTEGRAR sem o aceite" no título quando houver portão; corpo com: o que faz, **como ver** (comando único para Arthur), verificações, limites, decisões que dependem dele e "nenhum aceite registrado".
- **Aviso de uma linha** (título + arquivo de contrato) ao `lw-maestro` antes de abrir cada PR empilhado.
- **Relatório ao Maestro** (só em marco; até 30 linhas; eventos pela mensagem curta de `MAESTRO.md` §9): concluído; verificações e resultados; pendente; decisões que dependem de Arthur (em linguagem simples: problema, opções, recomendação, impacto); próxima ação. O Maestro é o único que fala com Arthur e o único que atualiza o `ESTADO_DO_LIVING_WORLD.md`.
- **Limites dos agentes** (CLAUDE.md): exploração até ~15 chamadas e ~40 mil tokens; implementação até ~40 e ~150 mil; revisão só do diff, até ~25 e ~80 mil; na metade sem evidência, parar e relatar.

## 5. Critérios de sucesso
**Primeira entrega (V1 pronto para o aceite):** (a) ramo atualizado com o `main` e `tools/check_all` verde; (b) as pendências 2.6 tratadas ou explicadas; (c) **uma** demonstração com a mochila cheia, aberta por Arthur com um comando, mais o roteiro de conferência de até 10 itens; (d) os 8 testes atuais, mais os novos do que mudar, sem enfraquecer nenhum; os testes do painel atual intactos; (e) revisão independente (`revisor`, contexto novo) sem achado importante; (f) nenhum arquivo fora da posse tocado; (g) Arthur aceita ou pede mudanças, e **só o Maestro registra, com a palavra dele**.
**Segunda (V2c):** a prévia 3D usa o montador do mundo, sem estado próprio, troca de personagem, testes sem janela, depois do aceite do V1 e das peças da arte.
**Sempre:** texto por chave, legível nas três resoluções, teclado alcança tudo, pausado não envia nada, custo zero.

## 6. Primeiros passos
1. Ler este documento, `AGENTS.md`, `docs/modules/presentation.md` e o #280.
2. Confirmar o recebimento ao Maestro, em uma linha, com o plano da primeira entrega (até 15 linhas) e as dúvidas, se houver.
3. `git merge origin/main` em `inventario-2-v1`, `--import`, `tools/check_all`; informar o resultado.
4. Só então tratar as pendências (2.6), em PRs pequenos, e preparar a demonstração.
