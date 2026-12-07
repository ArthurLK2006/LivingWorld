# Contrato dos estados de animação do personagem (ART-14c)

**Status (06/12/2026):** APROVADO pelo Maestro para implementar em rascunho; só integra com o aceite visual de Arthur. 14c-1 (montador e composição, sobre a ART-14a) IMPLEMENTADA; 14c-2 (receita, máquina de estados e driver, sobre a 14c-1; usa o arquivo de clipes da ART-14b) em três PRs pequenos por causa do limite de 300 linhas: 14c-2a (a receita e o leitor `ArmedStance`) IMPLEMENTADA; 14c-2b (a máquina `CharacterStateMachine`) IMPLEMENTADA; 14c-2c (driver) ainda sem código. Só apresentação e só aditivo: o catálogo público e tudo em `data/` ficam como estão, e `build`, `swap_part`, `is_playing`, `current_clip`, `clear`, `set_paint` e `attach_weapon` do `CharacterAssembler` mantêm assinatura e resultado. Nada liga a máquina ao jogo: ler o combate e a velocidade do corpo e chamar o driver é do Maestro, depois da Prova 1 da C-5.

## O que é
Um sistema reutilizável (qualquer personagem de peças, qualquer arma, qualquer postura) para os estados: parado sem arma, parado armado, andar, correr, atacar e voltar ao normal. A UAL só tem dois clipes armados (`Sword_Idle` e `Sword_Attack`, ART-14b), então o andar e o correr armados são COMPOSTOS: o clipe-base do catálogo (`walk`, `jog`) com a cadeia do braço direito (`clavicle_r`, `upperarm_r`, `lowerarm_r`, `hand_r`) travada na pose do `Sword_Idle`. Medido nesta frente, com o encaixe da ART-14a: a espada cruza o corpo em 5 de 12 quadros do walk e 12 de 12 do jog crus, e em 0 de 12 nos compostos; no `Sword_Idle` e no `Sword_Attack`, 0.

## 14c-1: montador e composição (código, só aditivo)
No `CharacterAssembler` (nada existente muda; `play` ganha um parâmetro opcional):
- `add_clips(clips: Dictionary, options: CharacterRetarget.Options = null) -> bool`: retargeta clipes de outro arquivo (`{chave: {"path", "name", "loop"?}}`, o formato de `CharacterCatalog.animations()` mais `loop` opcional) para o esqueleto montado e os junta à biblioteca. Tudo ou nada; falso se não há personagem, se uma chave já existe ou se um arquivo ou clipe falta.
- `add_clip(key: String, clip: Animation) -> bool`: junta uma animação já pronta (por exemplo composta). Falso para chave vazia ou existente, ou animação nula.
- `has_clip(key)` e `clip_of(key) -> Animation` (a instância da biblioteca; quem compõe duplica, ninguém altera).
- `play(clip: String, blend: float = -1.0, speed: float = 1.0) -> bool`: o clipe em laço com mistura (segundos; -1 = padrão do `AnimationPlayer`) e escala de reprodução.
- `pose(clip: String, time: float, blend: float = -1.0) -> bool`: segura o clipe no instante `time` (velocidade 0), para os clipes que o ESTADO do combate dirige (o golpe).

`ClipCompose.hold_bones(base: Animation, pose: Animation, bones: PackedStringArray, at_time: float) -> Animation` (estática, sem Node): cópia de `base` em que a trilha de rotação de cada osso de `bones` vira uma trilha constante com o valor de `pose` em `at_time`; todas as outras trilhas ficam como estavam. Nulo se faltar a trilha de um dos ossos em `base` ou em `pose` (ou se a de `pose` não tiver chaves).

Como ficou (medido no Godot 4.7.2, detalhes que o texto acima não fixava):
- `play`: pedir de novo o clipe que já toca na MESMA velocidade não faz nada no `AnimationPlayer` (cada `play` com mistura 0 CORTA a mistura em andamento, e com mistura empilha uma cópia do clipe: medidos), de modo que quem dirige o personagem pode pedi-lo a cada quadro e a mistura dura o pedido. Com OUTRA velocidade o clipe segue de onde está na nova, mas uma mistura em andamento é cortada: limite do motor aceito (o `speed_scale`, que não a cortaria, escala também a duração da mistura, a congela em 0 e dá `inf` com velocidade ínfima), então quem muda a velocidade espera a mistura acabar. Um clipe sem laço que terminou toca de novo; `blend` ou `speed` não finito = falso.
- `pose`: toca com velocidade personalizada 0 (a escala 0 do animador congelaria a mistura vinda do clipe anterior, a personalizada não) e aplica o quadro na hora; as chamadas seguintes no mesmo clipe só reposicionam (outro `play` cortaria a mistura), e passar o mesmo clipe de `play` para `pose`, ou o contrário, no meio de uma mistura a corta; o instante é limitado a [0, comprimento] à força, porque o `seek` do motor dá a volta nos clipes em laço.
- `pose` no instante final de um clipe SEM laço (o fim do RECOVERING): o animador PARA (`is_playing()` fica falso), mas a pose segue aplicada e o `play` seguinte mistura a partir dela (medido; o driver da 14c-2c não pode tratar "parou" como "voltou ao normal").
- `add_clips`: `loop` `true` liga `LOOP_LINEAR`, `false` liga `LOOP_NONE` e ausente deixa o da fonte; só caminhos `res://`; chave vazia ou com `/`, `:`, `,` ou `[` é recusada (o motor logaria erro e quebraria o "tudo ou nada").
- `hold_bones` usa `Animation.duplicate()`: o tempo das chaves da cópia fica em float32 (erro de cerca de 1e-7 s) e os valores saem exatos.

## 14c-2: receita, máquina e driver
**Receita** `assets/characters/quaternius/animations/armed_states.json` (versão 1, fechada, no mesmo padrão do `.attach.json`; sob `assets/`, nada em `data/`). Por postura (começa com `sword`): o arquivo e os clipes (`Sword_Idle` em laço, `Sword_Attack`), `contact_s` (0,4333 s, o quadro em que a ponta passa pelo alcance máximo, medido), os ossos a travar e quais clipes-base compor (`walk` e `jog`), as velocidades `walk` e `jog` do personagem (m/s com o pé de apoio colado, as de `CharacterLocomotion.pick`) e as misturas. Chaves no montador: `sword_idle`, `sword_walk`, `sword_jog` e `sword_attack`.

Como ficou (14c-2a, classe `ArmedStance`): `version` (1) e `stances` (id -> postura; o id tem minúsculas, dígitos e `_` e vira o prefixo das chaves). Cada postura traz, todos obrigatórios e sem campo extra: `file` (`res://...glb`), `idle` e `attack` (diferentes entre si), `contact_s` (maior que 0 e até 10 s), `hold_bones`, `hold_time_s` (o instante do `idle` em que a cadeia fica travada; 0), `compose` (só `walk` e `jog`), `speeds` (uma por item de `compose`) e `blends` (`move` 0,2 s, `draw` 0,25 s e `strike` 0,1 s, [HIP]). O leitor NÃO confere se o `.glb` existe nem se os clipes e ossos existem nele (isso é da 14c-2c, que junta o arquivo da ART-14b) e valida todas as posturas do arquivo (uma ruim falha o arquivo inteiro). As `speeds` são as da guerreira e valem também desarmado (o `CharacterLocomotion.pick` as usa nos dois casos); outro corpo pede valores próprios (receita v2).

**`CharacterStateMachine`** (`RefCounted`, pura, sem Node nem relógio): `step(intent, delta) -> Choice` (`Intent`: o que o corpo faz agora; `Choice`: a escolha; o nome `Input` é um singleton do motor).
- Entrada: `drawn` (arma na mão), `speed_mps` do corpo, `phase` do golpe (`IDLE`, `PREPARING`, `RECOVERING`, os do `CombatantState`), `phase_elapsed_s` e `phase_duration_s`.
- Saída: a chave do clipe, a escala de reprodução, a mistura e, só no golpe, o instante do clipe.
- Histerese do andar: uma troca `walk` <-> `jog` só vale depois de `MIN_DWELL_S` (0,25 s, [HIP]) do clipe atual em cena; parar, andar, sacar, guardar e golpear são imediatos. Um golpe seguido de outro sem nenhum quadro de IDLE mantém a chave e o instante salta do fim ao começo do ataque, sem mistura.
- Parado ou andando: o `CharacterLocomotion.pick` (o que já escolhe `idle`, `walk` e `jog` das figuras) decide o clipe-base e a escala; armado, a chave vira a `sword_*` correspondente (`sword_idle` parado).
- Golpe: PREPARING vai de 0 a `contact_s` (instante = `contact_s` x decorrido / duração) e RECOVERING de `contact_s` ao fim (instante = `contact_s` + (comprimento - `contact_s`) x decorrido / duração), de modo que o contato cai quando o combate resolve o golpe, qualquer que seja a duração da habilidade (200 a 1.100 ms). Terminada a fase, volta ao clipe de movimento com mistura.
- Sem `drawn` não há golpe (não há clipe de ataque desarmado): a fase do combate é ignorada.

**`CharacterStateDriver`** (`Node`): `bind(assembler, stance, weapon_scene, attach)` e `update(input, delta)`; aplica a saída com `play` ou `pose`, prende a arma ao sacar e a solta no fim da mistura de volta ao desarmado. Enquanto a mistura de uma troca não acaba (contada pelos `delta`), o driver repete a velocidade já aplicada: mudá-la no meio cortaria a mistura. A UAL não tem clipe de sacar nem de guardar: a arma aparece e some.

## Testes (sem janela, com os ativos reais)
14c-1: `add_clips` (retarget idêntico ao do `build`, tudo ou nada, chave repetida), `add_clip`, `play` e `pose` (instante, velocidade 0, mistura), a composição (os 4 ossos constantes iguais à pose em `at_time`, as demais trilhas intactas, recusas; na 14c-1 a pose é o `idle` do catálogo, porque o `Sword_Idle` vem da ART-14b, PR à parte) e o montador sem nada novo idêntico ao de antes (os testes do montador e do encaixe seguem verdes, sem edição). O caso medido (espada fora do corpo no walk e no jog compostos, com o controle negativo nos crus) e o `Sword_Idle` real ficam para a 14c-2c, que junta a 14b. 14c-2: leitura e recusas da receita, a tabela da máquina (entradas e saídas, histerese do andar, contato do golpe nos 4 tempos de habilidade, retorno), o driver sobre a guerreira real e a espada, e que nada chama o `peek_combat_hud` (o mapa do combate para a entrada é do Maestro).

## Limites (sem maquiagem)
- Uma postura (espada de uma mão). Arco, cajado e escudo são receitas futuras; o código não muda para elas.
- Sem sacar, guardar, golpe recebido, morte, rolamento, agachar nem magia (a UAL tem alguns; entram quando houver inimigos e magias).
- A trava de chão (sola afunda 2 cm no idle e 3,4 cm no walk) é PR próprio; esta entrega não a muda.
- As velocidades `walk` e `jog` da guerreira saem de uma medição nova (não existe para peças) e ficam na receita como [HIP] até o Maestro e a UX/UI as verem no jogo.

## Decisões do Maestro (06/12/2026, mensagem de sessão; não é autorização de Arthur)
1. Os métodos novos do `CharacterAssembler` e o parâmetro opcional de `play`: SIM.
2. A receita sob `assets/`: SIM (nada em `data/`).
3. UM parágrafo aditivo em `docs/modules/presentation.md`: SIM (o mesmo parágrafo se atualiza nos PRs seguintes; nunca um segundo).
4. A entrada da máquina não pede campo novo: `drawn` = `weapon_id != "weapon_fists"`; `phase` = `BridgePlayerCombatReplies.PHASE_*`; duração = `prepare_ms` ou `recover_ms` da habilidade do golpe (`strike_skill_id`); decorrido = duração - (`phase_ends_ms` - `now_ms`); SPECIAL é ignorado; não tocar no `peek_combat_hud` (rascunho #299). O driver recebe a entrada pronta e não lê a ponte: ligá-lo ao jogo (`main_world_view`) é do Maestro, depois da Prova 1.
5. Tamanho de PR: até 300 linhas (tolerância 450); `tools/check_all` inteiro antes de empurrar.
