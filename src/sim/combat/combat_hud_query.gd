class_name CombatHudQuery
extends RefCounted
## Resultado de `CombatModule.peek_hud` (LW-151, tarefa C-3b, para o HUD da LW-153b; consultas em cópia do contrato do `combat`, seção 12): o combate como a tela precisa ver, SÓ LEITURA e em CÓPIAS (textos, inteiros, floats e booleanos; nenhuma referência ao estado do módulo). `result.ok` diz se o ator existe; só então o resto vale (em falha, valores iniciais e listas vazias).
## Não traz dano, distância nem zona (a tela não decide nada disso) nem texto de interface: só chaves (`name_key`). A montagem é `build`, função PURA: não escreve no estado, não pede ID e não anda o relógio.

var result: Result
## O relógio do encontro (`CombatClock.now_ms`): os instantes `*_ms` desta resposta são dele e só valem NESTA resposta: o relógio volta a 0 quando o bloco do combate esvazia (sem encontro e sem alvo caído), então a tela não guarda um `*_ms` de uma leitura para a outra.
var now_ms: int = 0
var weapon_id: String = ""
var weapon_name_key: String = ""
## Vazio = a arma não tem ação especial.
var special_skill_id: String = ""
## Em pontos inteiros (o estado guarda milésimos).
var stamina: int = 0
var stamina_max: int = 0
## Um valor de `CombatantState.Phase`; `strike_skill_id` é o golpe em curso (vazio = livre).
var phase: int = CombatantState.Phase.IDLE
var phase_ends_ms: int = 0
var strike_skill_id: String = ""
var auto_attack_on: bool = false
var auto_next_ms: int = 0
## O alvo selecionado; sem ele, os campos `target_*` ficam nos valores iniciais.
var has_target: bool = false
var target_def_id: String = ""
var target_hp: int = 0
var target_hp_max: int = 0
var target_alive: bool = false
var target_respawn_at_ms: int = 0
## As habilidades REGULARES, na ordem de `combat_skills.json`: as que alguma arma lista como especial ficam de fora.
var skills: Array[SkillRow] = []
## TODOS os alvos de treino do catálogo, em ordem de `def_id`, haja ou não quem lute.
var targets: Array[TargetRow] = []
## Além desta distância (em metros) do alvo o encontro acaba: a tela não oferece selecionar um alvo mais longe que isso (ele soltaria no quadro seguinte).
var disengage_distance_m: float = 0.0


func _init(query_result: Result) -> void:
	result = query_result


## `fighter` é o combatente do ator ou, se ele ainda não tem registro, um recém-criado (o módulo não o guarda). `worn_weapon_id` é a arma equipada AGORA, a que o próximo golpe usaria: vale ela, e não a do registro, que na pausa pode ficar uma troca atrás. Só lê `catalog`, `state` e `fighter`.
static func build(catalog: CombatCatalog, state: CombatWorldState, fighter: CombatantState, worn_weapon_id: String) -> CombatHudQuery:
	var query: CombatHudQuery = CombatHudQuery.new(Result.success())
	var weapon: CombatDefs.Weapon = catalog.weapons[worn_weapon_id]
	query.now_ms = state.clock.now_ms
	query.weapon_id = weapon.id
	query.weapon_name_key = weapon.name_key
	query.special_skill_id = weapon.special_skill_id
	query.stamina = floori(float(fighter.stamina_milli) / CombatantState.MILLI_PER_POINT)
	query.stamina_max = catalog.params.stamina_max
	query.phase = fighter.phase
	query.phase_ends_ms = fighter.phase_ends_ms
	query.strike_skill_id = fighter.skill_id
	query.auto_attack_on = fighter.auto_attack_on
	query.auto_next_ms = fighter.auto_next_ms
	query.disengage_distance_m = catalog.params.disengage_distance_cm / CombatDefs.CM_PER_M
	query._read_selected(catalog, state.targets.get(fighter.target_id))
	for skill: CombatDefs.Skill in catalog.skills.values():
		if not catalog.is_special(skill.id):
			query.skills.append(SkillRow.new(skill))
	query._read_targets(catalog, state)
	return query


func _read_selected(catalog: CombatCatalog, selected: TrainingTargetState) -> void:
	has_target = selected != null
	if not has_target:
		return
	target_def_id = selected.def_id
	target_hp = selected.hp
	target_hp_max = catalog.training_targets[selected.def_id].max_hp
	target_alive = selected.is_alive()
	target_respawn_at_ms = selected.respawn_at_ms


## Um alvo que ainda não nasceu no bloco (ninguém o selecionou) aparece de pé e com a vida cheia.
func _read_targets(catalog: CombatCatalog, state: CombatWorldState) -> void:
	var born: Dictionary[String, TrainingTargetState] = {}
	for target: TrainingTargetState in state.targets.values():
		born[target.def_id] = target
	var def_ids: Array = catalog.training_targets.keys()
	def_ids.sort()
	for def_id: String in def_ids:
		targets.append(TargetRow.new(catalog.training_targets[def_id], born.get(def_id)))


## Uma habilidade regular: só o que a barra mostra (o custo e os tempos), nunca o dano.
class SkillRow:
	extends RefCounted

	var skill_id: String
	var name_key: String
	var stamina_cost: int
	var prepare_ms: int
	var recover_ms: int

	func _init(skill: CombatDefs.Skill) -> void:
		skill_id = skill.id
		name_key = skill.name_key
		stamina_cost = skill.stamina_cost
		prepare_ms = skill.prepare_ms
		recover_ms = skill.recover_ms


## Um alvo de treino: onde fica (metros), para onde olha (graus do yaw do Godot) e a vida DE AGORA. `live` é o estado dele no bloco, ou nulo se ainda não nasceu.
class TargetRow:
	extends RefCounted

	var def_id: String
	var x_m: float
	var z_m: float
	var facing_deg: int
	var hp: int
	var hp_max: int
	var alive: bool
	var respawn_at_ms: int

	func _init(def: CombatDefs.TrainingTarget, live: TrainingTargetState) -> void:
		def_id = def.id
		x_m = def.x_cm / CombatDefs.CM_PER_M
		z_m = def.z_cm / CombatDefs.CM_PER_M
		facing_deg = def.facing_deg
		hp_max = def.max_hp
		hp = def.max_hp if live == null else live.hp
		alive = live == null or live.is_alive()
		respawn_at_ms = 0 if live == null else live.respawn_at_ms
