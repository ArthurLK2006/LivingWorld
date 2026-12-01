extends GutTest
## LW-148 T2a (docs/modules/economy.md, 18.3 e 18.11; DEC-175): a GUARDA do hash da destruição da forja. Um jogo novo que NÃO forja salva e entra no hash exatamente como antes (as mesmas chaves, os mesmos bytes e o mesmo próximo
## ID de `test_economy_flow_save.gd`), mesmo com a lista `forgeable_goods` presente nas definições: a lista é só leitura e não é estado. Uma recusa não deixa chave, byte, ID nem hash diferentes; uma forja que valeu muda SÓ o
## inventário e o total destruído do bem (nenhuma chave nova, nenhum ID gasto). Nenhum valor de referência é regravado.

const FlowSave = preload("res://tests/unit/test_economy_flow_save.gd")
const START: int = 1000
const DATA_DIR: String = "res://data/economy"
const METAL: String = "metal"
const HELD: int = 6

var _rigs: Array[ResourceRig] = []


func after_each() -> void:
	for rig: ResourceRig in _rigs:
		rig.release()
	_rigs.clear()


func _forgeable(definitions: EconomyDefinitions) -> Array[ForgeableGoodDef]:
	var loaded: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.load_dir(DATA_DIR, definitions.goods, definitions.kinds)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_false(loaded.entries.is_empty(), "A lista real tem a linha da partida (senão a guarda não prova nada).")
	return loaded.entries


func test_a_new_game_that_does_not_forge_is_byte_for_byte_the_one_before() -> void:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	setup.definitions.forgeable_goods = _forgeable(setup.definitions)
	var module: EconomyModule = EconomyModule.new(false, setup.definitions)
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(FlowSave.SEED), IdGenerator.new()))
	assert_true(world.register_module("economy", module).ok)
	world.setup()
	world.post_setup()
	world.on_new_game(FlowSave.SEED)
	var block: Dictionary = module.serialize()
	var keys: Array[String] = []
	keys.assign(block.keys())
	assert_eq(keys, FlowSave.NEW_GAME_KEYS, "as mesmas chaves, na mesma ordem (nenhuma chave nova da forja)")
	assert_eq(JSON.stringify(block, "", true, true).sha256_text(), FlowSave.NEW_GAME_SHA256, "os mesmos bytes de antes da forja")
	assert_eq(world.context.ids.next_id(), FlowSave.NEW_GAME_NEXT_ID, "a lista de bens forjáveis não gastou nenhum ID")


func test_refusals_leave_bytes_ids_and_hash_and_a_forge_changes_only_the_goods_of_the_save() -> void:
	var rig: ResourceRig = ResourceRig.with_module(START)
	_rigs.append(rig)
	rig.definitions.forgeable_goods = _forgeable(rig.definitions)
	var player: int = rig.open_player(0)
	assert_true(rig.move(rig.market_id(), player, METAL, HELD).ok)
	var ids: IdGenerator = rig.runner.world.context.ids
	var bytes_before: String = rig.module_bytes()
	var hash_before: String = rig.runner.world.state_hash()
	var ids_before: Dictionary = ids.serialize()
	assert_eq(rig.module.request_forge_goods(player, "bread", 1).code, EconomyCodes.NOT_FORGEABLE)
	assert_eq(rig.module.request_forge_goods(player, METAL, 0).code, EconomyCodes.BAD_QUANTITY)
	assert_eq(rig.module.request_forge_goods(player, METAL, HELD + 1).code, EconomyCodes.INSUFFICIENT_GOODS)
	assert_eq(rig.module.request_forge_goods(9999, METAL, 1).code, EconomyCodes.UNKNOWN_OWNER)
	assert_eq(rig.module_bytes(), bytes_before, "as recusas não mudam um byte")
	assert_eq(rig.runner.world.state_hash(), hash_before, "nem o hash do mundo")
	assert_eq(ids.serialize(), ids_before, "nem gastam ID")
	var keys_before: Array = rig.module.serialize().keys()
	assert_true(rig.module.request_forge_goods(player, METAL, 3).ok)
	var block: Dictionary = rig.module.serialize()
	assert_eq(block.keys(), keys_before, "a forja que valeu não cria chave nova no bloco da economia")
	assert_false(block.has(EconomyPersistence.KEY_ACTIVITIES) or block.has(EconomyPersistence.KEY_RESOURCE_NODES), "sem sessão e sem nó: as chaves da coleta continuam ausentes")
	assert_eq(block["goods"]["destroyed"][METAL], {"forged": 3}, "o único acréscimo é o total destruído por `forged`")
	assert_eq(ids.serialize(), ids_before, "a forja não gasta ID")
	assert_ne(rig.runner.world.state_hash(), hash_before, "o inventário mudou: o hash acompanha")
