extends GutTest
## LW-151, tarefa C-3a: as INTENÇÕES de combate do jogador pela ponte (`SimBridge.request_select_target`, `request_clear_target`, `request_set_auto_attack`, `request_use_skill_in_combat` e `request_use_special`, atrás do `BridgePlayerCombat`), sem janela, com o `character` e o `combat` REAIS (dados de `data/`), num jogo só com os dois.
## A ponte só confere que há `combat` e repassa: o `Result` volta COMO VEIO do módulo (o código `COMBAT_*` ou o do `character`, sem tradução) e a recusa não muda nada (nem o bloco do save, nem o contador de IDs); sem o módulo, `BRIDGE_NO_COMBAT` (e sem jogo, `BRIDGE_NO_GAME`). Quem faz o encontro andar é o host: `tests/integration/test_sim_host_combat.gd`.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1511
const TARGET: String = "training_target_01"
const UNKNOWN_TARGET: String = "training_target_99"
const SWORD: String = "item_sword"
const SWORD_QUALITY: int = 50
const HEAVY: String = "heavy_strike"
const SPECIAL: String = "sword_power_strike"
const UNKNOWN_SKILL: String = "no_such_skill"
const UNKNOWN_ACTOR: int = 999999
## 2 m à frente (+X) do alvo de treino (data/combat/training_targets.json: 27700, 54200, virado para 270 graus).
const FRONT_X_M: float = 279.0
const FRONT_Z_M: float = 542.0

var _terrain: TerrainData
var _character_setup: CharacterSetup
var _hosts: Array[SimulationHostNode] = []
var _host: SimulationHostNode
var _bridge: SimBridge
var _actor_id: int = 0


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	_character_setup = CharacterSetup.from_dir()
	assert_true(_character_setup.result.ok, _character_setup.result.message)


## O jogo só com o personagem e o combate reais, com o jogador nascido de punhos, 2 m à frente do alvo de treino.
func before_each() -> void:
	_host = _new_host(_character_setup)
	_bridge = SimBridge.new(_host, _terrain)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, Vector3(FRONT_X_M, 0.0, FRONT_Z_M), 0.0).ok)


func after_each() -> void:
	for host: SimulationHostNode in _hosts:
		if host.runner != null:
			host.runner.finish()
		host.free()
	_hosts.clear()


func _new_host(setup: CharacterSetup) -> SimulationHostNode:
	var host: SimulationHostNode = SimulationHostNode.new()
	_hosts.append(host)
	host.start_new_game(SEED, _terrain, [], null, 0, null, null, setup)
	return host


func _equip_sword() -> void:
	var sword: ItemCreateResult = _host.character.request_create_item(_actor_id, SWORD, SWORD_QUALITY)
	assert_true(sword.result.ok, sword.result.message)
	assert_true(_host.character.request_equip(_actor_id, sword.item_id).ok)


## O combatente do ator, como o módulo o guarda no save.
func _fighter() -> Dictionary:
	return _host.combat.serialize()["combatants"][0]


## O bloco do combate e o contador de IDs: o que uma recusa não pode mudar.
func _snapshot() -> Array:
	return [_host.combat.serialize(), _host.runner.world.context.ids.serialize()["next_id"]]


## Cada caso é [o `Result` que a ponte devolveu, o código esperado]; nenhum mudou o `snapshot` de antes.
func _assert_refusals(cases: Array, frozen: Array) -> void:
	for refusal: Array in cases:
		var refused: Result = refusal[0]
		assert_false(refused.ok, "Devia recusar com %s." % refusal[1])
		assert_eq(refused.code, refusal[1], refused.message)
	assert_eq(_snapshot(), frozen, "A recusa não muda nada.")


## As cinco intenções, com argumentos quaisquer: a falta do módulo é conferida ANTES de olhar os argumentos.
func _intentions(bridge: SimBridge) -> Array[Result]:
	return [bridge.request_select_target(1, TARGET), bridge.request_clear_target(1), bridge.request_set_auto_attack(1, true), bridge.request_use_skill_in_combat(1, HEAVY), bridge.request_use_special(1)]


func test_select_auto_attack_skill_and_clear_are_accepted_and_reach_the_module() -> void:
	_equip_sword()
	assert_true(_bridge.request_select_target(_actor_id, TARGET).ok)
	assert_eq([_fighter()["weapon_id"], _fighter()["auto_attack_on"], _fighter()["skill_id"]], ["weapon_sword", false, ""], "Selecionar não ataca; a espada equipada vale.")
	assert_true(_bridge.request_set_auto_attack(_actor_id, true).ok)
	assert_true(_fighter()["auto_attack_on"])
	assert_true(_bridge.request_use_skill_in_combat(_actor_id, HEAVY).ok)
	assert_eq([_fighter()["skill_id"], _fighter()["phase"]], [HEAVY, CombatantState.Phase.PREPARING])
	assert_true(_bridge.request_clear_target(_actor_id).ok)
	assert_eq([_fighter()["target_id"], _fighter()["auto_attack_on"], _fighter()["skill_id"]], [IdGenerator.NO_ID, false, HEAVY], "Soltar o alvo desliga o automático; o golpe já iniciado segue.")
	assert_true(_bridge.request_set_auto_attack(_actor_id, false).ok, "Desligar sempre pode.")


func test_the_special_is_accepted_with_the_sword_and_the_simulation_picks_the_strike() -> void:
	_equip_sword()
	assert_true(_bridge.request_select_target(_actor_id, TARGET).ok)
	assert_true(_bridge.request_use_special(_actor_id).ok)
	assert_eq(_fighter()["skill_id"], SPECIAL)


func test_a_refusal_carries_the_module_code_and_changes_nothing() -> void:
	var unknown: String = CharacterModule.CODE_UNKNOWN_ACTOR
	var no_target: String = CombatRules.CODE_NO_TARGET
	var frozen: Array = _snapshot()
	var cases: Array = [
		[_bridge.request_select_target(UNKNOWN_ACTOR, TARGET), unknown],
		[_bridge.request_select_target(_actor_id, UNKNOWN_TARGET), no_target],
		[_bridge.request_clear_target(UNKNOWN_ACTOR), unknown],
		[_bridge.request_set_auto_attack(UNKNOWN_ACTOR, true), unknown],
		[_bridge.request_set_auto_attack(_actor_id, true), no_target],
		[_bridge.request_use_skill_in_combat(UNKNOWN_ACTOR, HEAVY), unknown],
		[_bridge.request_use_skill_in_combat(_actor_id, HEAVY), no_target],
		[_bridge.request_use_special(UNKNOWN_ACTOR), unknown],
		[_bridge.request_use_special(_actor_id), no_target],
	]
	_assert_refusals(cases, frozen)
	assert_true(_bridge.request_select_target(_actor_id, TARGET).ok)
	frozen = _snapshot()
	cases = [
		[_bridge.request_use_special(_actor_id), CombatRules.CODE_NO_SPECIAL],
		[_bridge.request_use_skill_in_combat(_actor_id, UNKNOWN_SKILL), CombatRules.CODE_UNKNOWN_SKILL],
		[_bridge.request_use_skill_in_combat(_actor_id, SPECIAL), CombatRules.CODE_UNKNOWN_SKILL],
	]
	_assert_refusals(cases, frozen)


func test_without_the_combat_module_every_intention_fails_with_the_bridge_code() -> void:
	var without_catalogs: SimulationHostNode = _new_host(null)
	assert_null(without_catalogs.combat, "Sem os catálogos do personagem não há combate.")
	for refused: Result in _intentions(SimBridge.new(without_catalogs, _terrain)):
		assert_false(refused.ok)
		assert_eq(refused.code, SimBridge.CODE_NO_COMBAT, refused.message)
	var never_started: SimulationHostNode = SimulationHostNode.new()
	_hosts.append(never_started)
	for host: SimulationHostNode in [null, never_started]:
		for refused: Result in _intentions(SimBridge.new(host, _terrain)):
			assert_eq(refused.code, SimBridge.CODE_NO_GAME, "Sem host ou com o host ainda sem jogo: %s" % refused.message)
