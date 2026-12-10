extends GutTest
## DEC-248 (parte da economia): o bem de casa (`household_use`) é gasto por um comando próprio, sem aliviar necessidade (comida não passa por ele), aparece em `peek_household_goods` e o carregador recusa a mistura com comida. Os testes marcam o bem na
## memória: não dependem de a lenha estar ligada nos dados.

## O mercado do povoado A (ID 1) começa com 60 de lenha.
const SEED: int = 73
const MARKET: int = 1
const NPC: int = 100


func _module(household: Array[String]) -> EconomyModule:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	for good: GoodDef in setup.definitions.goods:
		good.household_use = household.has(good.id)
	return EconomyModule.new(false, setup.definitions)


func _world(module: EconomyModule) -> World:
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(SEED), IdGenerator.new()))
	assert_true(world.register_module("economy", module).ok)
	world.setup()
	world.post_setup()
	world.on_new_game(SEED)
	return world


func _ids(query: EconomyReplies.GoodsQuery) -> Array[String]:
	var ids: Array[String] = []
	for good: EconomyReplies.GoodQuery in query.goods:
		ids.append(good.good_id)
	return ids


func test_the_household_goods_are_only_the_marked_ones_in_good_id_order() -> void:
	assert_eq(_ids(_module([]).peek_household_goods()), [] as Array[String], "Sem marca nos dados não há bem de casa.")
	assert_eq(_ids(_module(["wood", "fabric"]).peek_household_goods()), ["fabric", "wood"] as Array[String])


func test_using_a_household_good_destroys_it_and_the_meal_command_still_refuses_it() -> void:
	var module: EconomyModule = _module(["wood"])
	var world: World = _world(module)
	assert_true(module.request_open_owner(NPC, "npc").ok)
	assert_true(module.request_transfer_goods(MARKET, NPC, "wood", 3).ok)
	assert_eq(module.request_consume(NPC, "wood", 1).result.code, EconomyCodes.NOT_CONSUMABLE, "O consumo continua só da comida.")
	var used: Result = module.request_use_household_good(NPC, "wood", 2)
	assert_true(used.ok, used.message)
	assert_eq(module.peek_inventory(NPC).rows, [{"good_id": "wood", "quantity": 1}] as Array[Dictionary])
	var wood: Array[Dictionary] = module.peek_goods_conservation().rows.filter(func(row: Dictionary) -> bool: return row["good_id"] == "wood")
	assert_eq([wood[0]["destroyed"], wood[0]["ok"]], [2, true], "Destruído com o motivo `consumed` e a conservação fecha.")
	assert_eq(module.request_use_household_good(NPC, "wood", 2).code, EconomyCodes.INSUFFICIENT_GOODS)
	assert_eq(module.validate(), [] as Array[String])
	world.teardown()


func test_food_unmarked_goods_and_unknown_goods_are_refused_and_nothing_changes() -> void:
	var module: EconomyModule = _module([])
	var world: World = _world(module)
	assert_true(module.request_open_owner(NPC, "npc").ok)
	assert_true(module.request_transfer_goods(MARKET, NPC, "wood", 3).ok)
	assert_true(module.request_transfer_goods(MARKET, NPC, "bread", 1).ok)
	assert_eq(module.request_use_household_good(NPC, "bread", 1).code, EconomyCodes.NOT_CONSUMABLE, "Comida não passa pelo comando da casa.")
	assert_eq(module.request_use_household_good(NPC, "wood", 1).code, EconomyCodes.NOT_CONSUMABLE)
	assert_eq(module.request_use_household_good(NPC, "stone", 1).code, EconomyCodes.UNKNOWN_GOOD)
	assert_eq(module.peek_inventory(NPC).rows, [{"good_id": "bread", "quantity": 1}, {"good_id": "wood", "quantity": 3}] as Array[Dictionary])
	world.teardown()


func test_the_loader_reads_the_mark_and_refuses_it_on_food() -> void:
	var wood: Dictionary = {"id": "wood", "name_key": "good.wood", "category": "raw_material", "base_value": 4, "weight": 5, "perishability_days": 0, "household_use": true}
	var plain: Dictionary = {"id": "stone", "name_key": "good.stone", "category": "raw_material", "base_value": 2, "weight": 5, "perishability_days": 0}
	var loaded: GoodsLoader.LoadResult = GoodsLoader.from_tables({"goods": [wood, plain], "owner_kinds": []} as Dictionary[String, Array], "mem")
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq([loaded.goods[0].household_use, loaded.goods[1].household_use], [true, false])
	var food: Dictionary = wood.duplicate()
	food.merge({"need_id": "hunger", "need_relief": 10})
	var refused: GoodsLoader.LoadResult = GoodsLoader.from_tables({"goods": [food], "owner_kinds": []} as Dictionary[String, Array], "mem")
	assert_false(refused.result.ok)
	assert_string_contains(refused.result.message, "household_use")
