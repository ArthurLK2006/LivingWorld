extends GutTest
## LW-160c2 (docs/modules/economy.md, 18.10; DEC-175): a GUARDA do hash da coleta. Um jogo novo SEM coleta salva e entra no hash exatamente como antes: o `serialize()` do módulo não tem as chaves `resource_nodes` nem `activities` e o SHA-256 dos bytes é o que `test_economy_flow_save.gd` fixa em `NEW_GAME_SHA256` (aqui só LIDO, nunca copiado nem editado). As duas chaves só aparecem depois da primeira partida, e uma recusa não deixa chave nenhuma nem muda o hash do mundo.

const FlowSave = preload("res://tests/unit/test_economy_flow_save.gd")
const START: int = 1000
const WOOD: String = ResourceRig.WOOD
const TIER: String = ResourceRig.TIER
const KEY_NODES: String = EconomyPersistence.KEY_RESOURCE_NODES
const KEY_ACTIVITIES: String = EconomyPersistence.KEY_ACTIVITIES

var _rigs: Array[ResourceRig] = []


func after_each() -> void:
	for rig: ResourceRig in _rigs:
		rig.release()
	_rigs.clear()


func _track(rig: ResourceRig) -> ResourceRig:
	_rigs.append(rig)
	return rig


func test_a_new_game_without_gathering_is_byte_for_byte_the_one_before() -> void:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	var module: EconomyModule = EconomyModule.new(false, setup.definitions)
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(FlowSave.SEED), IdGenerator.new()))
	assert_true(world.register_module("economy", module).ok)
	world.setup()
	world.post_setup()
	world.on_new_game(FlowSave.SEED)
	var block: Dictionary = module.serialize()
	assert_false(block.has(KEY_NODES), "sem a chave `resource_nodes`")
	assert_false(block.has(KEY_ACTIVITIES), "sem a chave `activities`")
	var keys: Array[String] = []
	keys.assign(block.keys())
	assert_eq(keys, FlowSave.NEW_GAME_KEYS, "as mesmas chaves, na mesma ordem")
	assert_eq(JSON.stringify(block, "", true, true).sha256_text(), FlowSave.NEW_GAME_SHA256, "os mesmos bytes de antes da coleta")
	assert_eq(world.context.ids.next_id(), FlowSave.NEW_GAME_NEXT_ID, "a coleta não gastou nenhum ID")


func test_the_two_keys_only_appear_after_a_start_and_a_refusal_leaves_none() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var player: int = rig.open_player(0)
	var bytes: String = rig.module_bytes()
	var hash_before: String = rig.runner.world.state_hash()
	var refused: ActivityReplies.ActivityResult = rig.module.request_start_gather(player, WOOD, TIER)
	assert_eq(refused.result.code, EconomyCodes.TOOL_MISSING, "sem ferramenta")
	assert_eq(rig.module.request_start_gather(999, WOOD, TIER).result.code, EconomyCodes.NOT_GATHERER)
	assert_eq(rig.module.request_start_gather(player, "node_nope", TIER).result.code, EconomyCodes.UNKNOWN_NODE)
	var block: Dictionary = rig.module.serialize()
	assert_false(block.has(KEY_NODES) or block.has(KEY_ACTIVITIES), "uma recusa não deixa chave nenhuma")
	assert_eq(rig.module_bytes(), bytes, "os mesmos bytes")
	assert_eq(rig.runner.world.state_hash(), hash_before, "o mesmo hash do mundo")
	assert_true(rig.move(rig.market_id(), player, rig.tool_good(), 1).ok)
	assert_true(rig.module.request_start_gather(player, WOOD, TIER).result.ok)
	block = rig.module.serialize()
	assert_true(block.has(KEY_NODES) and block.has(KEY_ACTIVITIES), "as duas chaves aparecem depois da partida")
	assert_true(rig.module.request_cancel_activity(player).ok)
	block = rig.module.serialize()
	assert_false(block.has(KEY_ACTIVITIES), "sem atividade a chave some")
	assert_true(block.has(KEY_NODES), "o nó aberto fica salvo")
