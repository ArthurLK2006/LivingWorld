# Contrato dos estados de animação do personagem (ART-14c)

**Status:** PROPOSTO, nada implementado; à espera do OK do Maestro. Dois PRs empilhados: 14c-1 (montador e composição, sobre a ART-14a) e 14c-2 (receita, máquina de estados e driver, sobre a 14c-1; usa o arquivo de clipes da ART-14b). Só apresentação e só aditivo: o catálogo público e tudo em `data/` ficam como estão, e `build`, `swap_part`, `is_playing`, `current_clip`, `clear`, `set_paint` e `attach_weapon` do `CharacterAssembler` mantêm assinatura e resultado. Nada liga a máquina ao jogo: ler o combate e a velocidade do corpo e chamar o driver é do Maestro, depois da Prova 1 da C-5.

## O que é
Um sistema reutilizável (qualquer personagem de peças, qualquer arma, qualquer postura) para os estados: parado sem arma, parado armado, andar, correr, atacar e voltar ao normal. A UAL só tem dois clipes armados (`Sword_Idle` e `Sword_Attack`, ART-14b), então o andar e o correr armados são COMPOSTOS: o clipe-base do catálogo (`walk`, `jog`) com a cadeia do braço direito (`clavicle_r`, `upperarm_r`, `lowerarm_r`, `hand_r`) travada na pose do `Sword_Idle`. Medido nesta frente, com o encaixe da ART-14a: a espada cruza o corpo em 5 de 12 quadros do walk e 12 de 12 do jog crus, e em 0 de 12 nos compostos; no `Sword_Idle` e no `Sword_Attack`, 0.

## 14c-1: montador e composição (código, só aditivo)
No `CharacterAssembler` (nada existente muda; `play` ganha um parâmetro opcional):
- `add_clips(clips: Dictionary, options: CharacterRetarget.Options = null) -> bool`: retargeta clipes de outro arquivo (`{chave: {"path", "name", "loop"?}}`, o formato de `CharacterCatalog.animations()` mais `loop` opcional) para o esqueleto montado e os junta à biblioteca. Tudo ou nada; falso se não há personagem, se uma chave já existe ou se um arquivo ou clipe falta.
- `add_clip(key: String, clip: Animation) -> bool`: junta uma animação já pronta (por exemplo composta). Falso para chave vazia ou existente, ou animação nula.
- `has_clip(key)` e `clip_of(key) -> Animation` (a instância da biblioteca; quem compõe duplica, ninguém altera).
- `play(clip: String, blend: float = -1.0, speed: float = 1.0) -> bool`: o clipe em laço com mistura (segundos; -1 = padrão do `AnimationPlayer`) e escala de reprodução.
- `pose(clip: String, time: float, blend: float = -1.0) -> bool`: segura o clipe no instante `time` (velocidade 0), para os clipes que o ESTADO do combate dirige (o golpe).

`ClipCompose.hold_bones(base: Animation, pose: Animation, bones: PackedStringArray, at_time: float) -> Animation` (estática, sem Node): cópia de `base` em que a trilha de rotação de cada osso de `bones` vira uma trilha constante com o valor de `pose` em `at_time`; todas as outras trilhas ficam como estavam. Nulo se faltar a trilha de um dos ossos em `base` ou em `pose`.

## 14c-2: receita, máquina e driver
**Receita** `assets/characters/quaternius/animations/armed_states.json` (versão 1, fechada, no mesmo padrão do `.attach.json`; sob `assets/`, nada em `data/`). Por postura (começa com `sword`): o arquivo e os clipes (`Sword_Idle` em laço, `Sword_Attack`), `contact_s` (0,4333 s, o quadro em que a ponta passa pelo alcance máximo, medido), os ossos a travar e quais clipes-base compor (`walk` e `jog`), as velocidades `walk` e `jog` do personagem (m/s com o pé de apoio colado, as de `CharacterLocomotion.pick`) e as misturas. Chaves no montador: `sword_idle`, `sword_walk`, `sword_jog` e `sword_attack`.

**`CharacterStateMachine`** (`RefCounted`, pura, sem Node nem relógio): `step(input, delta) -> Output`.
- Entrada: `drawn` (arma na mão), `speed_mps` do corpo, `phase` do golpe (`IDLE`, `PREPARING`, `RECOVERING`, os do `CombatantState`), `phase_elapsed_s` e `phase_duration_s`.
- Saída: a chave do clipe, a escala de reprodução, a mistura e, só no golpe, o instante do clipe.
- Parado ou andando: o `CharacterLocomotion.pick` (o que já escolhe `idle`, `walk` e `jog` das figuras) decide o clipe-base e a escala; armado, a chave vira a `sword_*` correspondente (`sword_idle` parado).
- Golpe: PREPARING vai de 0 a `contact_s` (instante = `contact_s` x decorrido / duração) e RECOVERING de `contact_s` ao fim (instante = `contact_s` + (comprimento - `contact_s`) x decorrido / duração), de modo que o contato cai quando o combate resolve o golpe, qualquer que seja a duração da habilidade (200 a 1.100 ms). Terminada a fase, volta ao clipe de movimento com mistura.
- Sem `drawn` não há golpe (não há clipe de ataque desarmado): a fase do combate é ignorada.

**`CharacterStateDriver`** (`Node`): `bind(assembler, stance, weapon_scene, attach)` e `update(input, delta)`; aplica a saída com `play` ou `pose`, prende a arma ao sacar e a solta no fim da mistura de volta ao desarmado. A UAL não tem clipe de sacar nem de guardar: a arma aparece e some.

## Testes (sem janela, com os ativos reais)
14c-1: `add_clips` (retarget idêntico ao do `build`, tudo ou nada, chave repetida), `add_clip`, `play` e `pose` (instante, velocidade 0, mistura), a composição (os 4 ossos constantes iguais ao `Sword_Idle` em `at_time`, as demais trilhas intactas, recusas), o montador sem nada novo idêntico ao de antes e o caso medido (espada fora do corpo no walk e no jog compostos, com o controle negativo nos crus). 14c-2: leitura e recusas da receita, a tabela da máquina (entradas e saídas, histerese do andar, contato do golpe nos 4 tempos de habilidade, retorno), o driver sobre a guerreira real e a espada, e que nada chama o `peek_combat_hud` (o mapa do combate para a entrada é do Maestro).

## Limites (sem maquiagem)
- Uma postura (espada de uma mão). Arco, cajado e escudo são receitas futuras; o código não muda para elas.
- Sem sacar, guardar, golpe recebido, morte, rolamento, agachar nem magia (a UAL tem alguns; entram quando houver inimigos e magias).
- A trava de chão (sola afunda 2 cm no idle e 3,4 cm no walk) é PR próprio; esta entrega não a muda.
- As velocidades `walk` e `jog` da guerreira saem de uma medição nova (não existe para peças) e ficam na receita como [HIP] até o Maestro e a UX/UI as verem no jogo.

## Para decidir (Maestro)
1. Os métodos novos do `CharacterAssembler` e o parâmetro opcional de `play`.
2. A receita sob `assets/` (as misturas e as velocidades são ajustes de sensação; se preferir em `data/presentation/`, que é protegido, diga onde).
3. UM parágrafo em `docs/modules/presentation.md` para a 14c, como foi na 14a (sim ou não).
4. A entrada da máquina (`drawn`, velocidade, fase, decorrido e duração) cabe no que o `peek_combat_hud` da C-5 entrega? Se não, diga o campo que falta.
