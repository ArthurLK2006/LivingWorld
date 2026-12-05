# Emendas em arquivos protegidos, 05/12/2026 (combate)

**Estado: PROPOSTA, exceto a EP6, autorizada e já aplicada no `main` (PR #278).** Nenhuma outra foi aplicada. Os diffs exatos estão em `emendas-propostas-05-12/`, gerados contra o `main` `9e149c4` (revisados em 05/12 depois das duas revisões independentes). Aplicam-se nesta ordem (EP7, EP8, EP13 no roadmap; EP9, EP10, EP12 em `DECISIONS.md`; EP11 no `project.godot`; EP14 em `TECHNICAL_ARCHITECTURE.md`), testados em sequência com `git apply`. Se Arthur autorizar só parte, o Maestro gera de novo o diff daquela parte. Ao aplicar emendas em `DECISIONS.md`, a versão do documento sobe para 0.25 e o registro de alterações ganha a linha.

| EP | Arquivo | O que faz | Precisa para |
|---|---|---|---|
| **EP6** (APLICADA, #278) | roadmap | linha da LW-153b: "(DEC-200)" vira "(DEC-247)" | consistência |
| **EP7** | roadmap | dependência da LW-150 na LW-148 passa a dizer o que ela usa (itens, instâncias, equipar, durabilidade); **não exige o instrutor** | começar a LW-150 |
| **EP8** | roadmap | LW-153 ganha a ação especial e deixa a esquiva para a **LW-153c** (linha nova, fora das 192) | LW-153 e Prova 3 |
| **EP9** | decisões | DEC-242: esquiva no v0.1, ação especial por arma, velocidade em `-` e `=`; notas na DEC-182 e na DEC-240 ("ferido") | Provas 1 e 3 |
| **EP10** | decisões | DEC-192 e DEC-199 passam de PROPOSTA a APROVADA (a direção que ele aprovou) | LW-151 e LW-155 |
| **EP11** | `project.godot` | `-` e `=` na velocidade; `combat_skill_1` a `4` (teclas 1 a 4); `combat_select` (botão esquerdo) | LW-153 |
| **EP12** | decisões | DEC-247 (HUD) passa a APROVADA com o conteúdo do Contrato 2 | LW-153b |
| **EP13** | roadmap | registra a exceção ao portão que ele autorizou, com a condição "validação da primeira prova **e das dependências**"; **inclui a LW-153c (esquiva)**, o que é uma extensão da lista dele e depende desta autorização | rastreabilidade |
| **EP14** | arquitetura (`TECHNICAL_ARCHITECTURE.md`) | acrescenta `omits_empty_state()` à interface dos módulos (padrão falso) e a nota no formato do save: módulo novo e vazio fica fora do bloco do mundo | LW-150 sem mudar as impressões digitais de hoje |

## EP14: por que e qual a alternativa

Registrar o módulo `combat` acrescenta hoje uma chave vazia ao save e muda a impressão digital de todo jogo (inclusive a dos testes de referência). Com a emenda, o módulo vazio não entra, os valores de referência ficam iguais e a mudança no código é pequena (`src/core/sim_module.gd` e `src/core/world/world.gd`, tarefa C-2). Saves de antes do combate são recusados com mensagem de qualquer forma (o agendador exige uma entrada por módulo; DEC-186). **Alternativa:** não emendar, registrar normalmente e regravar uma vez os valores de referência (autorização específica, DEC-175); a cada módulo novo da Fase 5 isso se repetiria. **Recomendação:** EP14.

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
| botão direito | `camera_orbit` | o mesmo; toque curto = especial | nenhuma ação nova no mesmo botão; a câmera passa a orbitar só depois de 8 px |
| Espaço | `jump` | o mesmo; em combate, esquiva (Prova 3) | nenhuma ação nova na mesma tecla |
| Esc | fecha painéis | também solta o alvo se não houver painel | o painel tem prioridade |

A cena de teste descartável `tests/soak/sp6/` registra o próprio clique esquerdo; ela não faz parte do jogo nem do CI de jogo.

**Testes que mudam junto (na LW-153, sem enfraquecer nada):** `tests/unit/test_input_actions.gd` (25 ações viram 30; velocidade em `-` e `=`; as quatro habilidades; `combat_select` no botão esquerdo) e `src/app/input_actions.gd` (constantes novas). As garantias ficam: tecla física, uma tecla ou um botão por ação, nenhuma tecla escrita no código (`tools/check_input_keys`).

Nas EP10, EP12 e EP14, a data fica como `[data da autorização]` e é preenchida quando Arthur autorizar.
