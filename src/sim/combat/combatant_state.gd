class_name CombatantState
extends RefCounted
## `CombatantState` (contrato do `combat`, seções 5 e 16): o que o combate lembra de quem luta. Só dados; quem muda é o `CombatRules`. Os campos `_at_ms`, `_next_ms` e `_ends_ms` são instantes do `CombatClock`. A vida de quem tem `character` não mora aqui (um dono por dado).

enum Phase { IDLE, PREPARING, RECOVERING }

## A estamina é guardada em milésimos para a regeneração não perder fração (SP6).
const MILLI_PER_POINT: int = 1000
const KEYS: Array[String] = ["combatant_id", "weapon_id", "armor_id", "target_id", "auto_attack_on", "stamina_milli", "stamina_regen_at_ms", "auto_next_ms", "phase", "phase_ends_ms", "skill_id", "strike_target_id", "buffered_skill_id"]

var combatant_id: int = IdGenerator.NO_ID
var weapon_id: String = ""
var armor_id: String = ""
var target_id: int = IdGenerator.NO_ID
var auto_attack_on: bool = false
var stamina_milli: int = 0
## A estamina volta nos milissegundos DEPOIS deste instante.
var stamina_regen_at_ms: int = 0
var auto_next_ms: int = 0
var phase: int = Phase.IDLE
var phase_ends_ms: int = 0
## O golpe em preparo ou recuperação; vazio quando livre.
var skill_id: String = ""
## O alvo travado no começo do preparo: soltar ou trocar a seleção não desvia o golpe já iniciado (SP6).
var strike_target_id: int = IdGenerator.NO_ID
var buffered_skill_id: String = ""


## Arma ou armadura vazia = sem arma ou sem armadura (os ids dos parâmetros); outro id tem de existir no catálogo (quem chama o tira de dado já validado). Nasce livre e com a estamina cheia.
static func create(id: int, weapon: String, armor: String, params: CombatDefs.Params) -> CombatantState:
	var state: CombatantState = CombatantState.new()
	state.combatant_id = id
	state.weapon_id = params.unarmed_weapon_id if weapon.is_empty() else weapon
	state.armor_id = params.no_armor_id if armor.is_empty() else armor
	state.stamina_milli = params.stamina_max * MILLI_PER_POINT
	return state


## O alvo cuja distância e ângulo o `CombatRules.advance` precisa receber.
func engaged_target_id() -> int:
	return strike_target_id if phase == Phase.PREPARING else target_id


func to_dict() -> Dictionary:
	return {
		"combatant_id": combatant_id, "weapon_id": weapon_id, "armor_id": armor_id, "target_id": target_id,
		"auto_attack_on": auto_attack_on, "stamina_milli": stamina_milli, "stamina_regen_at_ms": stamina_regen_at_ms,
		"auto_next_ms": auto_next_ms, "phase": phase, "phase_ends_ms": phase_ends_ms, "skill_id": skill_id,
		"strike_target_id": strike_target_id, "buffered_skill_id": buffered_skill_id,
	}


## Dado inválido não muda nada.
func from_dict(data: Dictionary, catalog: CombatCatalog) -> Result:
	var problem: String = _problem_with(data, catalog)
	if not problem.is_empty():
		return Result.failure(CombatDefsLoader.CODE_INVALID, "combatente inválido (%s): %s" % [problem, str(data)])
	combatant_id = int(data["combatant_id"])
	weapon_id = data["weapon_id"]
	armor_id = data["armor_id"]
	target_id = int(data["target_id"])
	auto_attack_on = data["auto_attack_on"]
	stamina_milli = int(data["stamina_milli"])
	stamina_regen_at_ms = int(data["stamina_regen_at_ms"])
	auto_next_ms = int(data["auto_next_ms"])
	phase = int(data["phase"])
	phase_ends_ms = int(data["phase_ends_ms"])
	skill_id = data["skill_id"]
	strike_target_id = int(data["strike_target_id"])
	buffered_skill_id = data["buffered_skill_id"]
	return Result.success()


## O campo com problema; vazio = tudo certo. Além do tipo e da faixa, recusa combinações que as regras nunca produzem.
static func _problem_with(data: Dictionary, catalog: CombatCatalog) -> String:
	if not CombatSaveRead.has_exactly(data, KEYS):
		return "campos"
	for key: String in ["target_id", "stamina_regen_at_ms", "auto_next_ms", "phase_ends_ms", "strike_target_id"]:
		if CombatSaveRead.int_in(data, key, 0, IdGenerator.MAX_ID) == CombatSaveRead.INVALID:
			return key
	if CombatSaveRead.int_in(data, "combatant_id", IdGenerator.FIRST_ID, IdGenerator.MAX_ID) == CombatSaveRead.INVALID:
		return "combatant_id"
	if CombatSaveRead.int_in(data, "stamina_milli", 0, catalog.params.stamina_max * MILLI_PER_POINT) == CombatSaveRead.INVALID:
		return "stamina_milli"
	var current: int = CombatSaveRead.int_in(data, "phase", Phase.IDLE, Phase.RECOVERING)
	if current == CombatSaveRead.INVALID:
		return "phase"
	for key: String in ["weapon_id", "armor_id", "skill_id", "buffered_skill_id"]:
		if typeof(data[key]) != TYPE_STRING:
			return key
	if not catalog.weapons.has(data["weapon_id"]):
		return "weapon_id"
	if not catalog.armors.has(data["armor_id"]):
		return "armor_id"
	var active: String = data["skill_id"]
	if (current == Phase.IDLE) != active.is_empty() or (not active.is_empty() and not catalog.can_use(data["weapon_id"], active)):
		return "skill_id"
	var queued: String = data["buffered_skill_id"]
	if not queued.is_empty() and (current != Phase.RECOVERING or not catalog.can_use(data["weapon_id"], queued)):
		return "buffered_skill_id"
	# Livre, as regras zeram o fim da fase; em golpe, ele é sempre maior que 0 (preparo e recuperação têm ao menos 1 ms).
	if (current == Phase.IDLE) != (int(data["phase_ends_ms"]) == 0):
		return "phase_ends_ms"
	if (current == Phase.PREPARING) != (int(data["strike_target_id"]) != IdGenerator.NO_ID):
		return "strike_target_id"
	if typeof(data["auto_attack_on"]) != TYPE_BOOL or (data["auto_attack_on"] and int(data["target_id"]) == IdGenerator.NO_ID):
		return "auto_attack_on"
	return ""
