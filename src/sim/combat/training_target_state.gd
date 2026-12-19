class_name TrainingTargetState
extends RefCounted
## Estado de um alvo de treino (contrato do `combat`, seção 16.11): vida e a contagem para voltar. Armadura, vida máxima e tempo de volta vêm da definição `def_id`.

const KEYS: Array[String] = ["target_id", "def_id", "hp", "respawn_at_ms"]

var target_id: int = IdGenerator.NO_ID
var def_id: String = ""
var hp: int = 0
## Instante do relógio do encontro em que o alvo caído volta; 0 = está de pé.
var respawn_at_ms: int = 0


static func create(id: int, def: CombatDefs.TrainingTarget) -> TrainingTargetState:
	var state: TrainingTargetState = TrainingTargetState.new()
	state.target_id = id
	state.def_id = def.id
	state.hp = def.max_hp
	return state


func is_alive() -> bool:
	return hp > 0


func to_dict() -> Dictionary:
	return {"target_id": target_id, "def_id": def_id, "hp": hp, "respawn_at_ms": respawn_at_ms}


## Dado inválido não muda nada.
func from_dict(data: Dictionary, catalog: CombatCatalog) -> Result:
	var problem: String = _problem_with(data, catalog)
	if not problem.is_empty():
		return Result.failure(CombatDefsLoader.CODE_INVALID, "alvo de treino inválido (%s): %s" % [problem, str(data)])
	target_id = int(data["target_id"])
	def_id = data["def_id"]
	hp = int(data["hp"])
	respawn_at_ms = int(data["respawn_at_ms"])
	return Result.success()


## O campo com problema; vazio = tudo certo.
static func _problem_with(data: Dictionary, catalog: CombatCatalog) -> String:
	if not CombatSaveRead.has_exactly(data, KEYS):
		return "campos"
	if typeof(data["def_id"]) != TYPE_STRING or not catalog.training_targets.has(data["def_id"]):
		return "def_id"
	if CombatSaveRead.int_in(data, "target_id", IdGenerator.FIRST_ID, IdGenerator.MAX_ID) == CombatSaveRead.INVALID:
		return "target_id"
	var life: int = CombatSaveRead.int_in(data, "hp", 0, catalog.training_targets[data["def_id"]].max_hp)
	if life == CombatSaveRead.INVALID:
		return "hp"
	var back_at: int = CombatSaveRead.int_in(data, "respawn_at_ms", 0, IdGenerator.MAX_ID)
	# Só o caído tem hora para voltar.
	if back_at == CombatSaveRead.INVALID or (life == 0) != (back_at > 0):
		return "respawn_at_ms"
	return ""
