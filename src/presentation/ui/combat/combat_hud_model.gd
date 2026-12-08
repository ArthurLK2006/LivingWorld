class_name CombatHudModel
extends RefCounted
## O que a TELA do combate mostra (LW-151, tarefa C-5), já calculado de UMA leitura da ponte (`peek_combat_hud`): as frações das barras (0 a 1), as linhas da barra de habilidades com o estado (pronta, sem estamina ou em curso) e o progresso do golpe, o alvo (vida, caído e quantos segundos faltam para voltar), o ataque automático, a arma e a dica de selecionar.
## PURO: sem nó, sem ponte, sem texto (só chaves) e sem relógio próprio. Não guarda a resposta: os `*_ms` dela só valem nela (o relógio do encontro volta a 0 quando o bloco do combate esvazia), então tudo o que depende deles é calculado aqui, na hora. Sem regra do combate: só conta de exibição sobre o que a simulação já decidiu.

## Estado de uma habilidade na barra: pronta, sem estamina para o custo ou em curso (é o golpe que o jogador está fazendo agora).
enum SkillState { READY, NO_STAMINA, ACTIVE }

## O dado do alvo de treino não tem `name_key`: a chave do nome nasce do id.
const KEY_TARGET_NAME: String = "combat_target.%s.name"
const MS_PER_SECOND: float = 1000.0


## Uma habilidade regular da barra. `slot` conta de 1 (a tecla é a da ação `combat_skill_<slot>`); `progress` (0 a 1) só vale com `has_progress`, que só o golpe em curso tem.
class SkillRow:
	extends RefCounted

	var slot: int
	var skill_id: String
	var name_key: String
	var stamina_cost: int
	var state: CombatHudModel.SkillState = CombatHudModel.SkillState.READY
	var has_progress: bool = false
	var progress: float = 0.0

	func _init(number: int, row: BridgePlayerCombatReplies.HudSkill) -> void:
		slot = number
		skill_id = row.skill_id
		name_key = row.name_key
		stamina_cost = row.stamina_cost


## Leitura que não vale (sem jogo ou sem combate): a tela inteira some.
var is_visible: bool = false
var stamina: int = 0
var stamina_max: int = 0
var stamina_fraction: float = 0.0
var weapon_name_key: String = ""
var skills: Array[SkillRow] = []
## Há golpe em curso que NÃO é de nenhuma linha de `skills` (a ação especial, que não tem tecla nem espaço na barra): só o estado "em curso", sem progresso.
var special_active: bool = false
var has_target: bool = false
var target_name_key: String = ""
var target_hp: int = 0
var target_hp_max: int = 0
var target_hp_fraction: float = 0.0
## Alvo caído e quantos segundos (inteiros, para cima, nunca negativos) faltam para ele voltar.
var target_fallen: bool = false
var target_respawn_seconds: int = 0
var auto_attack_on: bool = false
var show_select_hint: bool = false


static func build(reply: BridgePlayerCombatReplies.CombatHudReply) -> CombatHudModel:
	var model: CombatHudModel = CombatHudModel.new()
	if reply == null or not reply.result.ok:
		return model
	model.is_visible = true
	model.stamina = reply.stamina
	model.stamina_max = reply.stamina_max
	model.stamina_fraction = _fraction(reply.stamina, reply.stamina_max)
	model.weapon_name_key = reply.weapon_name_key
	model.auto_attack_on = reply.auto_attack_on
	model._fill_skills(reply)
	model._fill_target(reply)
	return model


## Fração de 0 a 1, limitada; máximo que não é positivo dá 0 (nunca divide por zero).
static func _fraction(value: int, maximum: int) -> float:
	if maximum <= 0:
		return 0.0
	return clampf(float(value) / float(maximum), 0.0, 1.0)


## Quanto do golpe em curso já passou (0 a 1): do preparo (`prepare_ms`) ou da recuperação (`recover_ms`) da habilidade, pelo que falta até `phase_ends_ms` no relógio da resposta.
static func _strike_progress(reply: BridgePlayerCombatReplies.CombatHudReply, row: BridgePlayerCombatReplies.HudSkill) -> float:
	var total_ms: int = row.prepare_ms if reply.phase == BridgePlayerCombatReplies.PHASE_PREPARING else row.recover_ms
	if total_ms <= 0:
		return 1.0
	return clampf(1.0 - float(reply.phase_ends_ms - reply.now_ms) / float(total_ms), 0.0, 1.0)


func _fill_skills(reply: BridgePlayerCombatReplies.CombatHudReply) -> void:
	var is_striking: bool = reply.phase != BridgePlayerCombatReplies.PHASE_IDLE and not reply.strike_skill_id.is_empty()
	var has_strike_row: bool = false
	for index: int in reply.skills.size():
		var source: BridgePlayerCombatReplies.HudSkill = reply.skills[index]
		var row: SkillRow = SkillRow.new(index + 1, source)
		if is_striking and source.skill_id == reply.strike_skill_id:
			has_strike_row = true
			row.state = SkillState.ACTIVE
			row.has_progress = true
			row.progress = _strike_progress(reply, source)
		elif reply.stamina < source.stamina_cost:
			row.state = SkillState.NO_STAMINA
		skills.append(row)
	special_active = is_striking and not has_strike_row


func _fill_target(reply: BridgePlayerCombatReplies.CombatHudReply) -> void:
	has_target = reply.has_target
	show_select_hint = not has_target
	if not has_target:
		return
	target_name_key = KEY_TARGET_NAME % reply.target_def_id
	target_hp = reply.target_hp
	target_hp_max = reply.target_hp_max
	target_hp_fraction = _fraction(reply.target_hp, reply.target_hp_max)
	target_fallen = not reply.target_alive
	if target_fallen:
		target_respawn_seconds = maxi(ceili(float(reply.target_respawn_at_ms - reply.now_ms) / MS_PER_SECOND), 0)
