# Emendas propostas a arquivos protegidos (02/12/2026): EP1, EP2, EP3 e EP5 AUTORIZADAS E APLICADAS (PR #264); EP4 NÃO APLICADA

**Estado (atualizado em 02/12/2026): Arthur autorizou por escrito, no chat, "Autorizo EP1, 2, 3 e 5" (resposta à P25); as quatro foram aplicadas no PR #264 (integrado), que altera os três arquivos protegidos (`project.godot`, `docs/DEVELOPMENT_ROADMAP.md` e `docs/DECISIONS.md`) e, por achado da revisão independente, a constante da ação em `src/app/input_actions.gd` e o teste do mapa de entradas (`tests/unit/test_input_actions.gd`, só a tecla nova e a contagem): sem elas o teste recusaria a ação nova (a EP1b, não protegida, entrou junto). A EP4 (DEC-242) NÃO foi aplicada: espera a resposta à P20 (a esquiva entra no v0.1?).** O texto abaixo é o registro do que foi proposto. Arthur pediu, na orientação consolidada de 02/12/2026, o **diff específico** do `project.godot` e a **emenda exata** do roadmap **antes** de qualquer edição, e que a DEC-240 e a DEC-200 sejam corrigidas. Cada emenda abaixo precisa da **autorização específica e por escrito dele** (pendência P25). Os rótulos **EP1 a EP5** (Emenda Protegida) **não têm relação** com os experimentos E3, E4a e E4b da economia. Todos os diffs foram gerados contra o `main` `4cbcc59` e conferidos com `git apply --check --unidiff-zero` (sem aplicar); os arquivos `.diff` completos estão em `docs/operacao/emendas-propostas-02-12/` e, depois da autorização, entram num único PR só dessas emendas, com revisão independente e CI verde. **Se ele autorizar só parte, o Maestro aplica só essa parte.**

| # | Emenda | Arquivo protegido | Libera | Depende também de |
|---|---|---|---|---|
| EP1 | tecla I (`inventory_toggle`) | `project.godot` | a tela de inventário | - |
| EP2 | a LW-148b sem dependência da LW-171 e da LW-172 | `docs/DEVELOPMENT_ROADMAP.md` | a ordem do inventário | - |
| EP3 | DEC-240: o dinheiro fica com o jogador | `docs/DECISIONS.md` | fecha o conflito C3 | - |
| EP4 | DEC-242: botão direito especial, sem bloqueio básico (duas variantes da esquiva) | `docs/DECISIONS.md` | o Contrato 2 revisto | **P20** (a esquiva entra no v0.1?) |
| EP5 | DEC-200 dividida: inventário (APROVADA) e HUD (nova DEC-247, PROPOSTA) | `docs/DECISIONS.md` | o aditivo B | - |

## EP1. `project.godot`: a tecla I

**O que faz:** acrescenta a ação `inventory_toggle` com a tecla física **I**. Nada mais no arquivo muda.

```diff
--- a/project.godot
+++ b/project.godot
@@ -65,0 +66,5 @@
+]
+}
+inventory_toggle={
+"deadzone": 0.2,
+"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":73,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
```

**Análise de conflitos** (leitura do `main`): a tecla I **não tem nenhum uso** hoje (nem no `project.godot`, nem no código); não colide com as ações atuais (W A S D, Shift, Espaço, E, P, setas, rolagem, 1 e 2, Esc) nem com as de depuração (Tab, F3, N, B, T, F5, F9) nem com as teclas Q, R, F e T do SP6 de teste. `physical_keycode` 73 é a posição física da tecla (vale no teclado ABNT2 e no US). Os atalhos padrão do Godot (`ui_*`) não usam o I. Nenhum roteiro manual cita o I. O painel, ao abrir, deve **ignorar** o I enquanto outro painel (mercado, oficina, confirmações) estiver aberto, como as outras telas.

Parte **não protegida** (entra no PR de implementação, junto com a tela):

```diff
--- a/src/app/input_actions.gd
+++ b/src/app/input_actions.gd
@@ -17,0 +18 @@
+const INVENTORY_TOGGLE: StringName = &"inventory_toggle"
```

## EP2. Roadmap: a LW-148b sem a dependência da LW-172

**O que faz:** só o texto da linha 1226 do `docs/DEVELOPMENT_ROADMAP.md` (a LW-148b está na tabela das tarefas PROPOSTAS, que "não entram no total de 192", linha 1222). **Confirmação de que não existe dependência técnica real** (leitura do `main` em 02/12/2026): a LW-171 (camadas de economia, militar e perigo do mapa) e a LW-172 (pilha de contextos de entrada e seleção tática) não entregam nada que a tela use; a 148b precisa de consulta do inventário (`peek_player_items`, existe), comandos de equipar e desequipar (`character_module.gd:214` e `:225`, existem), um painel no padrão das telas de hoje (`workshop_view.gd`, existe) e uma tecla (falta, EP1); nenhuma referência às LW-171 e LW-172 existe em código-fonte. A própria pendência P19 já dizia que a dependência é "só de ordem".

```diff
--- a/docs/DEVELOPMENT_ROADMAP.md
+++ b/docs/DEVELOPMENT_ROADMAP.md
@@ -1226 +1226 @@
-| **LW-148b** | IMPL | [NÚCLEO] | **Tela de inventário e equipamento** por `ViewModel` (DEC-200) | depois da LW-172 | LW-148, LW-172 | sem a tela o jogador não equipa nem confere o que carrega |
+| **LW-148b** | IMPL | [NÚCLEO] | **Tela de inventário e equipamento** por `ViewModel` (DEC-200; tecla I; slots Arma e Armadura; troca atômica) | depois da LW-148 (a LW-172 migra a tela para a pilha de contextos quando existir) | LW-148 | sem a tela o jogador não equipa nem confere o que carrega; **sem dependência técnica da LW-171 e da LW-172** (conferido em 02/12/2026; autorizado por Arthur na orientação consolidada, O-13 (D3)) |
```

**Emenda 2 (SEPARADA, não é pedida aqui):** a LW-148b continua na lista das tarefas **propostas** (fora do total de 192 e do placar). Se Arthur quiser que ela passe à lista oficial, é outra emenda (total 193 e uma linha no `ROADMAP_STATUS.md`), com autorização própria; o Maestro prepara o diff exato quando ele disser.

## EP3. DEC-240: o dinheiro

**O que faz:** a "Decisão" da DEC-240 já diz que o jogador mantém equipamentos, dinheiro e recursos, mas a linha "Consequências" diz que o dinheiro "entra no contrato 2", o que o deixa aparentemente em aberto. A emenda de uma frase tira a ambiguidade (o rascunho do Contrato 2 já segue a "Decisão"). O GDD 6.6 ainda descreve os dois modos de morte; a DEC-240 prevê a atualização na LW-189 (arquivo protegido, não incluído aqui).

```diff
--- a/docs/DECISIONS.md
+++ b/docs/DECISIONS.md
@@ -3561 +3561 @@
-| **Consequências** | As tarefas propostas LW-148a, LW-156a, LW-156c, LW-156d e LW-156e deixam de ser necessárias e saem das propostas (roadmap); a LW-175 deixa de pedir a escolha do modo; o autosave segue pelo salvamento robusto (LW-176). O que acontece com o dinheiro e com a vida ao reaparecer entra no contrato 2. O GDD 6.6 é atualizado na LW-189. A DEC-181 fica preservada, com nota. |
+| **Consequências** | As tarefas propostas LW-148a, LW-156a, LW-156c, LW-156d e LW-156e deixam de ser necessárias e saem das propostas (roadmap); a LW-175 deixa de pedir a escolha do modo; o autosave segue pelo salvamento robusto (LW-176). **Confirmado por Arthur em 02/12/2026: dinheiro, equipamentos e materiais permanecem com o jogador na derrota, sem exceção.** O que acontece com a vida e com a duração da fraqueza ao reaparecer entra no contrato 2. O GDD 6.6 é atualizado na LW-189. A DEC-181 fica preservada, com nota. |
```

## EP4. DEC-242: botão direito e bloqueio (a esquiva depende da P20)

**O que faz:** registra que o **bloqueio básico universal não é requisito do v0.1** e que o **botão direito é a ação especial de combate**, e atualiza o título (o antigo citava "bloqueio, esquiva"). **A esquiva tem duas variantes** conforme a resposta de Arthur à **P20**: **EP4a** deixa a esquiva na Expansão C (o Espaço segue reservado e é pulo); **EP4b** a traz para o v0.1 no Espaço (esquiva com alvo hostil selecionado ou nos 5 s depois de dar ou levar dano; pulo fora disso). Só uma das duas é aplicada.

**Variante EP4a (esquiva fica na Expansão C):**

```diff
--- a/docs/DECISIONS.md
+++ b/docs/DECISIONS.md
@@ -348 +348 @@
-| DEC-242 | Combate do v0.1: híbrido básico; bloqueio, esquiva e combate avançado na Expansão C (emenda à DEC-182) | APROVADA |
+| DEC-242 | Combate do v0.1: híbrido básico e ação especial no botão direito; esquiva e combate avançado na Expansão C (emenda à DEC-182) | APROVADA |
@@ -3581 +3581 @@
-### DEC-242 — Combate do v0.1: híbrido básico; bloqueio, esquiva e combate avançado na Expansão C (emenda à DEC-182)
+### DEC-242 — Combate do v0.1: híbrido básico e ação especial no botão direito; esquiva e combate avançado na Expansão C (emenda à DEC-182)
@@ -3587 +3587 @@
-| **Decisão** | O v0.1 mantém o **combate híbrido básico**: o primeiro clique seleciona o alvo; o segundo clique ou um comando inicia o ataque automático, que pode ser interrompido; habilidades nas teclas 1 a 4; estamina, posição e ferimento simples; zoom por rolagem. **Bloqueio, esquiva, combos, aparadas e escudo** ficam como **Expansão C**, depois do novo playtest de Arthur que a DEC-182 já exige. Espaço e botão direito ficam reservados. |
+| **Decisão** | O v0.1 mantém o **combate híbrido básico**: o primeiro clique seleciona o alvo; o segundo clique ou um comando inicia o ataque automático, que pode ser interrompido; habilidades nas teclas 1 a 4; estamina, posição e ferimento simples; zoom por rolagem. **Emenda de 02/12/2026 (orientação consolidada de Arthur):** o **bloqueio básico universal não é requisito do v0.1** (habilidades defensivas e escudo podem voltar como habilidade própria); o **botão direito é a ação especial de combate** (toque curto; segurar e arrastar segue orbitando a câmera). **Esquiva, combos e aparadas** ficam como **Expansão C**, depois do novo playtest de Arthur que a DEC-182 já exige. O **Espaço** fica reservado. |
```

**Variante EP4b (esquiva entra no v0.1):** o mesmo, com o título "Combate do v0.1: híbrido básico, ação especial no botão direito e esquiva; combate avançado na Expansão C (emenda à DEC-182)" na tabela e no cabeçalho, e a frase da "Decisão" com a esquiva no Espaço. Arquivo completo: `docs/operacao/emendas-propostas-02-12/EP4b_dec242_esquiva_v01.diff`.

## EP5. DEC-200 dividida em duas

**O que faz:** a **DEC-200** passa a ser só a **tela de inventário e equipamento** (APROVADA por Arthur em 02/12/2026, O-13 (D3)); o **HUD de combate** vira a **DEC-247** (PROPOSTA, volta à revisão). Linhas alteradas: o índice e a seção da DEC-200, a seção nova da DEC-247 depois da DEC-246, a linha dos totais (**APROVADA 168 para 169, PROPOSTA continua 52 porque sai a DEC-200 e entra a DEC-247, total 247 para 248**) e o **"próximo número livre" da seção 7, que passa de DEC-247 para DEC-248**. O diff completo (`EP5_dec200_dec247.diff`) é grande porque a linha dos totais é uma linha só muito longa; no dia da aplicação o Maestro recontará os totais pelas linhas das tabelas (método da LW-033A) e acrescentará a nota de versão 0.24 (cabeçalho e tabela de versões) com a lista das emendas aplicadas.

Texto novo do índice e do cabeçalho, e do número livre:

```text
| DEC-200 | Tela de inventário e equipamento (o HUD de combate passou para a DEC-247) | APROVADA |
| DEC-247 | HUD de combate: vida, estamina e alvo | PROPOSTA |
### DEC-200 — Tela de inventário e equipamento (o HUD de combate passou para a DEC-247)
usar o próximo número livre (`DEC-248` em diante, na faixa da frente B, ... a DEC-247 em 02/12/2026; ...)
```

## Ordem de aplicação e o que cada autorização destrava

1. **EP1, EP2 e EP5 juntas** destravam o inventário jogável (aditivo B, três PRs de implementação) e são a prioridade que Arthur indicou.
2. **EP3** fecha o conflito C3 (derrota) e não destrava código.
3. **EP4** só depois da resposta à **P20**; destrava a revisão final do Contrato 2.
4. Procedimento: um PR **só** com as emendas autorizadas (nenhum outro arquivo), revisão independente, CI verde, e o registro da autorização dele (data e frase) no corpo do PR.
