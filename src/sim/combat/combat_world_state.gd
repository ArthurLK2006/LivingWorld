class_name CombatWorldState
extends RefCounted
## O que o `combat` grava (LW-150, tarefa C-2b; contrato do `combat`, seção 16.7): relógio, encontros, combatentes e alvos de treino. Vazio, nada vai para o save. `read` preenche um objeto NOVO com o bloco do save e `problems` confere as referências cruzadas: o módulo só adota o objeto se as duas passarem.

const KEY_CLOCK: String = "clock"
const KEY_ENCOUNTERS: String = "encounters"
const KEY_COMBATANTS: String = "combatants"
const KEY_TARGETS: String = "targets"
const KEYS: Array[String] = [KEY_CLOCK, KEY_ENCOUNTERS, KEY_COMBATANTS, KEY_TARGETS]

var clock: CombatClock = CombatClock.new()
## Por `actor_id`: um encontro por personagem, e o combatente é o próprio ator.
var encounters: Dictionary[int, Encounter] = {}
var combatants: Dictionary[int, CombatantState] = {}
## Por `target_id`.
var targets: Dictionary[int, TrainingTargetState] = {}


func is_empty() -> bool:
	return encounters.is_empty() and combatants.is_empty() and targets.is_empty()


## O alvo é o de algum encontro ou o travado num golpe em preparo.
func is_referenced(target_id: int) -> bool:
	for actor_id: int in encounters:
		if encounters[actor_id].target_id == target_id:
			return true
	for actor_id: int in combatants:
		if combatants[actor_id].strike_target_id == target_id:
			return true
	return false


func sorted_combatants() -> Array[CombatantState]:
	var sorted: Array[CombatantState] = []
	for actor_id: int in _sorted_ids(combatants.keys()):
		sorted.append(combatants[actor_id])
	return sorted


func sorted_targets() -> Array[TrainingTargetState]:
	var sorted: Array[TrainingTargetState] = []
	for target_id: int in _sorted_ids(targets.keys()):
		sorted.append(targets[target_id])
	return sorted


## Listas em ordem de ID, para o mesmo estado dar sempre o mesmo hash.
func to_dict() -> Dictionary:
	if is_empty():
		return {}
	var by_id: Array[Encounter] = []
	by_id.assign(encounters.values())
	by_id.sort_custom(func(first: Encounter, second: Encounter) -> bool: return first.encounter_id < second.encounter_id)
	return {
		KEY_CLOCK: clock.to_dict(),
		KEY_ENCOUNTERS: by_id.map(func(encounter: Encounter) -> Dictionary: return encounter.to_dict()),
		KEY_COMBATANTS: sorted_combatants().map(func(combatant: CombatantState) -> Dictionary: return combatant.to_dict()),
		KEY_TARGETS: sorted_targets().map(func(target: TrainingTargetState) -> Dictionary: return target.to_dict()),
	}


## Devolve o problema encontrado (vazio = lido); `{}` é o estado vazio. Só num objeto novo: em falha ele fica pela metade e é descartado.
func read(data: Dictionary, catalog: CombatCatalog) -> String:
	if data.is_empty():
		return ""
	if not CombatSaveRead.has_exactly(data, KEYS) or not data[KEY_CLOCK] is Dictionary:
		return "campos do bloco: %s" % str(data.keys())
	for key: String in [KEY_ENCOUNTERS, KEY_COMBATANTS, KEY_TARGETS]:
		if not data[key] is Array or not (data[key] as Array).all(func(item: Variant) -> bool: return item is Dictionary):
			return "'%s' deve ser uma lista de objetos" % key
	var outcome: Result = clock.from_dict(data[KEY_CLOCK], catalog.params.encounter_step_ms)
	if not outcome.ok:
		return outcome.message
	var last_id: int = IdGenerator.NO_ID
	for raw: Dictionary in data[KEY_ENCOUNTERS]:
		var encounter: Encounter = Encounter.read(raw)
		if encounter == null or encounter.encounter_id <= last_id or encounters.has(encounter.actor_id):
			return "encontro inválido, repetido ou fora da ordem de ID: %s" % str(raw)
		last_id = encounter.encounter_id
		encounters[encounter.actor_id] = encounter
	last_id = IdGenerator.NO_ID
	for raw: Dictionary in data[KEY_COMBATANTS]:
		var combatant: CombatantState = CombatantState.new()
		outcome = combatant.from_dict(raw, catalog)
		if not outcome.ok or combatant.combatant_id <= last_id:
			return "combatente inválido ou fora da ordem de ID: %s" % str(raw)
		last_id = combatant.combatant_id
		combatants[last_id] = combatant
	last_id = IdGenerator.NO_ID
	for raw: Dictionary in data[KEY_TARGETS]:
		var target: TrainingTargetState = TrainingTargetState.new()
		outcome = target.from_dict(raw, catalog)
		if not outcome.ok or target.target_id <= last_id:
			return "alvo de treino inválido ou fora da ordem de ID: %s" % str(raw)
		last_id = target.target_id
		targets[last_id] = target
	return "bloco sem nada (estado vazio não é gravado)" if is_empty() else ""


## Referências cruzadas e o que as regras nunca produzem; vazio = coerente.
func problems() -> Array[String]:
	var found: Array[String] = []
	var ids: Array[int] = []
	ids.assign(combatants.keys() + targets.keys())
	for actor_id: int in encounters:
		var encounter: Encounter = encounters[actor_id]
		ids.append(encounter.encounter_id)
		if not combatants.has(actor_id) or not targets.has(encounter.target_id):
			found.append("encontro %d sem combatente ou sem alvo" % encounter.encounter_id)
		elif not combatants[actor_id].target_id in [IdGenerator.NO_ID, encounter.target_id]:
			found.append("encontro %d: o combatente mira outro alvo" % encounter.encounter_id)
	for index: int in ids.size():
		if ids.find(ids[index]) != index:
			found.append("ID %d repetido" % ids[index])
	for actor_id: int in combatants:
		var combatant: CombatantState = combatants[actor_id]
		if not encounters.has(actor_id):
			found.append("combatente %d sem encontro" % actor_id)
		if combatant.strike_target_id != IdGenerator.NO_ID and not targets.has(combatant.strike_target_id):
			found.append("combatente %d: golpe em alvo que não existe" % actor_id)
		if combatant.phase != CombatantState.Phase.IDLE and combatant.phase_ends_ms <= clock.now_ms:
			found.append("combatente %d: golpe vencido" % actor_id)
	var def_ids: Array[String] = []
	for target_id: int in targets:
		var target: TrainingTargetState = targets[target_id]
		if def_ids.has(target.def_id):
			found.append("dois alvos da definição '%s'" % target.def_id)
		def_ids.append(target.def_id)
		if not target.is_alive() and target.respawn_at_ms <= clock.now_ms:
			found.append("alvo %d caído com a volta vencida" % target_id)
		if target.is_alive() and not is_referenced(target_id):
			found.append("alvo %d de pé sem encontro" % target_id)
	if is_empty() and (clock.now_ms != 0 or clock.carry_ms != 0):
		found.append("relógio andado sem encontro nem alvo")
	return found


func _sorted_ids(keys: Array) -> Array[int]:
	var ids: Array[int] = []
	ids.assign(keys)
	ids.sort()
	return ids


## O encontro (contrato, seção 5): de um lado o personagem, do outro o alvo.
class Encounter:
	extends RefCounted

	const KEYS: Array[String] = ["encounter_id", "actor_id", "target_id"]

	var encounter_id: int
	var actor_id: int
	var target_id: int

	func _init(id: int, actor: int, target: int) -> void:
		encounter_id = id
		actor_id = actor
		target_id = target

	func to_dict() -> Dictionary:
		return {"encounter_id": encounter_id, "actor_id": actor_id, "target_id": target_id}

	## null = dado inválido.
	static func read(data: Dictionary) -> Encounter:
		if not CombatSaveRead.has_exactly(data, KEYS):
			return null
		var values: Array[int] = []
		for key: String in KEYS:
			values.append(CombatSaveRead.int_in(data, key, IdGenerator.FIRST_ID, IdGenerator.MAX_ID))
		return null if values.has(CombatSaveRead.INVALID) else Encounter.new(values[0], values[1], values[2])
