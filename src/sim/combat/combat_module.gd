class_name CombatModule
extends SimModule
## O módulo `combat` no `World` (LW-150, tarefa C-2b; contrato do `combat`, seções 16.4, 16.5, 16.7 e 16.11), sem tela. A ponte repassa as intenções do jogador (`BridgePlayerCombat`, C-3a) e o `SimulationHost` faz o encontro andar (`request_advance_encounters`). As regras são do `CombatRules`; aqui ficam as intenções, o encontro, o save, o equipamento lido do `character` e a distância e o ângulo, calculados das posições: quem chama nunca envia distância, dano nem zona. Sem encontro e sem alvo caído o estado é VAZIO (o relógio zera) e nada vai para o save; no jogo novo não pede ID nem publica evento.

const CODE_NOT_READY: String = "COMBAT_NOT_READY"
const CODE_NO_ID: String = "COMBAT_NO_ID"
const CM_PER_M: float = CombatDefs.CM_PER_M

var _catalog: CombatCatalog
## Id do item do `character` -> id de arma ou armadura do combate.
var _items: CombatDefsLoader.ItemRefs
var _character: CharacterModule
var _rules: CombatRules
var _ctx: SimContext
var _state: CombatWorldState = CombatWorldState.new()


func _init(catalog: CombatCatalog, items: CombatDefsLoader.ItemRefs, character: CharacterModule) -> void:
	_catalog = catalog
	_items = items
	_character = character
	_rules = CombatRules.new(catalog)


func setup(ctx: SimContext) -> void:
	_ctx = ctx


func omits_empty_state() -> bool:
	return true


## Há algo no bloco (encontro, combatente ou alvo, inclusive o caído que ainda volta)? Só leitura e sem alocar: o anfitrião pergunta a cada quadro se o relógio do encontro precisa andar (16.7).
func has_state() -> bool:
	return not _state.is_empty()


## LW-151 C-3b: o combate para a tela (HUD e boneco de treino), SÓ LEITURA e em CÓPIAS (`CombatHudQuery`): não muda o bloco do save, não pede ID e não anda o relógio, e vale com o jogo pausado. A arma é sempre a equipada AGORA (a do próximo golpe: o módulo sincroniza o equipamento antes de cada intenção e de cada avanço, e na pausa o registro pode ficar uma troca atrás). Quem ainda não tem combatente aparece descansado, livre e sem alvo. Ator desconhecido: o código do `character`.
func peek_hud(actor_id: int) -> CombatHudQuery:
	var access: Result = _access("peek_hud", actor_id)
	if not access.ok:
		return CombatHudQuery.new(access)
	var worn_weapon: String = _worn(actor_id)[0]
	var fighter: CombatantState = _state.combatants.get(actor_id)
	if fighter == null:
		fighter = CombatantState.create(actor_id, worn_weapon, "", _catalog.params)
	return CombatHudQuery.build(_catalog, _state, fighter, worn_weapon)


## R1: selecionar não ataca; trocar de alvo desliga o automático. O alvo de treino nasce aqui, na primeira interação (é quando ganha ID).
func request_select_target(actor_id: int, target_def_id: String) -> Result:
	var access: Result = _access("request_select_target", actor_id)
	if not access.ok:
		return access
	var target: TrainingTargetState = _target_of(target_def_id)
	if not _catalog.training_targets.has(target_def_id) or (target != null and not target.is_alive()):
		return Result.failure(CombatRules.CODE_NO_TARGET, "CombatModule.request_select_target: ator %d, alvo '%s' inexistente ou caído." % [actor_id, target_def_id])
	var encounter: CombatWorldState.Encounter = _state.encounters.get(actor_id)
	var target_id: int = target.target_id if target != null else _ctx.ids.next_id()
	var encounter_id: int = encounter.encounter_id if encounter != null else _ctx.ids.next_id()
	if target_id == IdGenerator.NO_ID or encounter_id == IdGenerator.NO_ID:
		return Result.failure(CODE_NO_ID, "CombatModule.request_select_target: o contador de IDs esgotou.")
	if target == null:
		target = TrainingTargetState.create(target_id, _catalog.training_targets[target_def_id])
		_state.targets[target_id] = target
	if encounter == null:
		var worn: Array[String] = _worn(actor_id)
		_state.combatants[actor_id] = CombatantState.create(actor_id, worn[0], worn[1], _catalog.params)
		encounter = CombatWorldState.Encounter.new(encounter_id, actor_id, target_id)
		_state.encounters[actor_id] = encounter
	encounter.target_id = target_id
	var selected: Result = _rules.select_target(_state.combatants[actor_id], target)
	_sync_equipment(_state.combatants[actor_id])
	return selected


## Clique no vazio ou Esc (R3): solta o alvo. O golpe já iniciado segue.
func request_clear_target(actor_id: int) -> Result:
	var access: Result = _access("request_clear_target", actor_id)
	if access.ok and _state.combatants.has(actor_id):
		_rules.clear_target(_state.combatants[actor_id])
		_close_finished()
	return access


func request_set_auto_attack(actor_id: int, is_on: bool) -> Result:
	var access: Result = _access("request_set_auto_attack", actor_id)
	if not access.ok:
		return access
	if not _state.combatants.has(actor_id):
		return Result.failure(CombatRules.CODE_NO_TARGET, "CombatModule.request_set_auto_attack: ator %d sem alvo." % actor_id) if is_on else access
	var combatant: CombatantState = _state.combatants[actor_id]
	_sync_equipment(combatant)
	return _rules.set_auto_attack(combatant, _state.targets.get(combatant.target_id), is_on)


func request_use_skill_in_combat(actor_id: int, skill_id: String) -> CombatRules.AttackResult:
	return _strike("request_use_skill_in_combat", actor_id, skill_id, false)


## A simulação escolhe o golpe pela arma equipada (16.5).
func request_use_special(actor_id: int) -> CombatRules.AttackResult:
	return _strike("request_use_special", actor_id, CombatRules.NO_SKILL, true)


## Avança o relógio do encontro (tempo real; a pausa é não chamar) e devolve o que aconteceu. Anda em passos de `encounter_step_ms` para o fim de um encontro valer no mesmo instante, seja qual for o `dt`.
func request_advance_encounters(dt_ms: int) -> Array[CombatRules.AttackResult]:
	var happened: Array[CombatRules.AttackResult] = []
	for combatant: CombatantState in _state.sorted_combatants():
		_sync_equipment(combatant)
	_close_finished()
	var left_ms: int = dt_ms
	while left_ms > 0 and not _state.is_empty():
		var slice_ms: int = mini(left_ms, _catalog.params.encounter_step_ms)
		left_ms -= slice_ms
		happened.append_array(_rules.advance(_state.clock, slice_ms, _fighters(), _state.sorted_targets()))
		_close_finished()
	return happened


func serialize() -> Dictionary:
	return _state.to_dict()


## O bloco do save é lido num estado novo e conferido por inteiro; só então substitui o atual. O `character` carrega antes (ordem de registro).
func on_load(data: Dictionary) -> Result:
	var loaded: CombatWorldState = CombatWorldState.new()
	var problem: String = loaded.read(data, _catalog)
	if problem.is_empty():
		problem = "; ".join(_problems_of(loaded))
	if not problem.is_empty():
		return Result.failure(CombatDefsLoader.CODE_INVALID, "CombatModule.on_load: %s." % problem)
	_state = loaded
	return Result.success()


func validate() -> Array[String]:
	return _problems_of(_state)


func debug_summary() -> Dictionary:
	return {"encounters": _state.encounters.size(), "targets": _state.targets.size(), "clock_ms": _state.clock.now_ms}


func _problems_of(state: CombatWorldState) -> Array[String]:
	var found: Array[String] = state.problems()
	for actor_id: int in state.combatants:
		if not _character.peek_character(actor_id).result.ok:
			found.append("combatente %d sem personagem" % actor_id)
	return found


## Módulo pronto, ator conhecido e com inventário legível (o equipamento sai dele).
func _access(method: String, actor_id: int) -> Result:
	if _ctx == null:
		return Result.failure(CODE_NOT_READY, "CombatModule.%s: módulo sem setup." % method)
	return _character.peek_inventory(actor_id).result


## Habilidade ou especial no alvo selecionado. Sem encontro não há alvo, e a recusa não cria estado.
func _strike(method: String, actor_id: int, skill_id: String, is_special: bool) -> CombatRules.AttackResult:
	var access: Result = _access(method, actor_id)
	if access.ok and not _state.combatants.has(actor_id):
		access = Result.failure(CombatRules.CODE_NO_TARGET, "CombatModule.%s: ator %d sem alvo selecionado." % [method, actor_id])
	if not access.ok:
		return CombatRules.AttackResult.new(access, skill_id)
	var combatant: CombatantState = _state.combatants[actor_id]
	_sync_equipment(combatant)
	var target: TrainingTargetState = _state.targets.get(combatant.target_id)
	if is_special:
		return _rules.request_special(combatant, target, _distance_cm(actor_id, target), _state.clock)
	return _rules.request_skill(combatant, target, skill_id, _distance_cm(actor_id, target), _state.clock)


func _target_of(target_def_id: String) -> TrainingTargetState:
	for target: TrainingTargetState in _state.sorted_targets():
		if target.def_id == target_def_id:
			return target
	return null


## [arma, armadura] do que o personagem tem equipado; sem nada, os ids de "sem arma" e "sem armadura".
func _worn(actor_id: int) -> Array[String]:
	var weapon: String = _catalog.params.unarmed_weapon_id
	var armor: String = _catalog.params.no_armor_id
	for view: ItemView in _character.peek_inventory(actor_id).items:
		if not view.equipped_slot.is_empty():
			weapon = _items.weapons.get(view.def_id, weapon)
			armor = _items.armors.get(view.def_id, armor)
	return [weapon, armor]


## Trocar a arma no meio de um golpe o cancela: o golpe era da arma antiga, e o save com a arma nova e a especial da antiga seria recusado.
func _sync_equipment(combatant: CombatantState) -> void:
	var worn: Array[String] = _worn(combatant.combatant_id)
	combatant.armor_id = worn[1]
	if combatant.weapon_id != worn[0]:
		combatant.weapon_id = worn[0]
		_rules.cancel_strike(combatant)
	_drop_unused_targets()


## Os combatentes em ordem de ID, cada um com a distância e o ângulo até o alvo que o golpe dele mira agora.
func _fighters() -> Array[CombatRules.Fighter]:
	var fighters: Array[CombatRules.Fighter] = []
	for combatant: CombatantState in _state.sorted_combatants():
		var target: TrainingTargetState = _state.targets.get(combatant.engaged_target_id())
		fighters.append(CombatRules.Fighter.new(combatant, _distance_cm(combatant.combatant_id, target), _angle_deg(combatant.combatant_id, target)))
	return fighters


## Do alvo ao personagem, no plano do chão, em cm; sem alvo, zero.
func _offset_cm(actor_id: int, target: TrainingTargetState) -> Vector2:
	if target == null:
		return Vector2.ZERO
	var def: CombatDefs.TrainingTarget = _catalog.training_targets[target.def_id]
	var position: Vector3 = _character.peek_character(actor_id).position
	return Vector2(position.x * CM_PER_M - def.x_cm, position.z * CM_PER_M - def.z_cm)


func _distance_cm(actor_id: int, target: TrainingTargetState) -> int:
	return roundi(_offset_cm(actor_id, target).length())


## 0 = o personagem está à frente do alvo; 180 = nas costas. `facing_deg` segue o yaw do Godot (0 olha para -Z, 90 para -X).
func _angle_deg(actor_id: int, target: TrainingTargetState) -> int:
	if target == null:
		return 0
	var facing: float = deg_to_rad(_catalog.training_targets[target.def_id].facing_deg)
	return roundi(rad_to_deg(absf(Vector2(-sin(facing), -cos(facing)).angle_to(_offset_cm(actor_id, target)))))


## O encontro acaba quando o alvo cai (16.11), quando o personagem se afasta mais que `disengage_distance_cm`, ou quando, sem alvo selecionado, nada ficou pendente (golpe, estamina, intervalo): assim soltar e escolher de novo não enche a estamina.
func _close_finished() -> void:
	for actor_id: int in _state.encounters.keys():
		var combatant: CombatantState = _state.combatants[actor_id]
		var target: TrainingTargetState = _state.targets[_state.encounters[actor_id].target_id]
		var is_rested: bool = combatant.target_id == IdGenerator.NO_ID and combatant.phase == CombatantState.Phase.IDLE \
				and combatant.stamina_milli >= _catalog.params.stamina_max * CombatantState.MILLI_PER_POINT and combatant.auto_next_ms <= _state.clock.now_ms
		if not target.is_alive() or is_rested or _distance_cm(actor_id, target) > _catalog.params.disengage_distance_cm:
			_state.encounters.erase(actor_id)
			_state.combatants.erase(actor_id)
	_drop_unused_targets()


## Alvo de pé que ninguém usa não é estado (16.7); o caído fica até voltar. Sem nada, o relógio zera.
func _drop_unused_targets() -> void:
	for target_id: int in _state.targets.keys():
		if _state.targets[target_id].is_alive() and not _state.is_referenced(target_id):
			_state.targets.erase(target_id)
	if _state.is_empty():
		_state.clock = CombatClock.new()
