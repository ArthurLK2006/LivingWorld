extends GutTest
## LW-148c C5-T2 (docs/modules/character.md, E11): o VALOR pela qualidade (`max(1, floor(base_value × value_bp / 10000))`) e a consulta `peek_item_value`: as 9 combinações e os limites das faixas por conta à mão, o mínimo 1, o piso, a durabilidade que não muda o valor, o `value_bp` que vem do dado, as recusas na ordem e a consulta que não escreve. Valores esperados ESCRITOS À MÃO.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const NO_SUCH_ID: int = 999999

var _items: ItemDefsLoader.LoadResult
var _module: CharacterModule
var _world: World
var _bus: EventBus
var _worlds: Array[World] = []
var _temp_dirs: Array[DirAccess] = []
var _sold: Array[int] = []


func before_each() -> void:
	_items = ItemDefsLoader.load_dir(DATA_DIR)
	assert_true(_items.result.ok, _items.result.message)
	_worlds.clear()
	_sold.clear()
	_build(_items)


func after_each() -> void:
	for world: World in _worlds:
		world.teardown()
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


func _new_module(items: ItemDefsLoader.LoadResult) -> CharacterModule:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	return CharacterModule.new(terrain.terrain, null, items)


## O módulo com o catálogo dado, num mundo e num barramento próprios (desmontados no `after_each`).
func _build(items: ItemDefsLoader.LoadResult) -> void:
	_module = _new_module(items)
	var clock: SimClock = SimClock.new()
	_bus = EventBus.new(clock)
	_world = World.new(SimContext.new(clock, _bus, WorldRng.new(3), IdGenerator.new()))
	assert_true(_world.register_module("character", _module).ok)
	_world.setup()
	_worlds.append(_world)
	_bus.subscribe("ItemSold", _on_item_sold)


func _on_item_sold(event: SimEvent) -> void:
	_sold.append((event as ItemSold).item_id)


func _spawn() -> int:
	var spawned: SpawnResult = _module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


func _create(actor_id: int, def_id: String, quality: int) -> int:
	var created: ItemCreateResult = _module.request_create_item(actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _value(actor_id: int, item_id: int) -> int:
	var queried: ItemValue = _module.peek_item_value(actor_id, item_id)
	assert_true(queried.result.ok, queried.result.message)
	return queried.value


## Uma linha por caso: [definição, qualidade, faixa, valor].
func _assert_rows(rows: Array[Array]) -> void:
	var actor: int = _spawn()
	for row: Array in rows:
		var def_id: String = row[0]
		var quality: int = row[1]
		var item_id: int = _create(actor, def_id, quality)
		var queried: ItemValue = _module.peek_item_value(actor, item_id)
		assert_true(queried.result.ok, queried.result.message)
		assert_eq([queried.value, queried.quality, queried.tier_id], [row[3], quality, row[2]], "%s de qualidade %d" % [def_id, quality])


func test_the_nine_combinations_of_definition_and_tier_match_the_hand_computed_values() -> void:
	# Base 100, 70 e 140 vezes 100% (Comum), 200% (Bem-feito) e 250% (Excelente).
	_assert_rows([
		[SWORD, 30, "common", 100], [SWORD, 55, "well_made", 200], [SWORD, 85, "excellent", 250],
		[LIGHT, 30, "common", 70], [LIGHT, 55, "well_made", 140], [LIGHT, 85, "excellent", 175],
		[HEAVY, 30, "common", 140], [HEAVY, 55, "well_made", 280], [HEAVY, 85, "excellent", 350],
	])


func test_the_value_changes_exactly_at_the_tier_limits() -> void:
	_assert_rows([
		[SWORD, 1, "common", 100], [SWORD, 49, "common", 100], [SWORD, 50, "well_made", 200],
		[SWORD, 79, "well_made", 200], [SWORD, 80, "excellent", 250], [SWORD, 100, "excellent", 250],
	])


## Os dados reais nunca dão menos que o `base_value` (o Comum é 10000 e as faixas não decrescem), então o mínimo 1 só se vê trocando EM MEMÓRIA a carga já validada: espada de `base_value` 1 com o Comum a 1 (floor de 0,0001 = 0, que vira 1).
func test_the_value_is_never_below_one() -> void:
	for def: ItemDef in _items.items:
		if def.id == SWORD:
			def.base_value = 1
	var actor: int = _spawn()
	var item_id: int = _create(actor, SWORD, 30)
	assert_eq(_value(actor, item_id), 1, "base_value 1 a 100%.")
	_items.tiers[0].value_bp = 1
	assert_eq(_value(actor, item_id), 1, "floor(0,0001) é 0: o mínimo é 1.")
	assert_eq(ItemSaleRule.value_of(3, 3000), 1, "floor(0,9) é 0: o mínimo é 1.")


func test_the_value_rounds_down_and_never_to_the_nearest() -> void:
	for def: ItemDef in _items.items:
		if def.id == SWORD:
			def.base_value = 3
	var actor: int = _spawn()
	assert_eq(_value(actor, _create(actor, SWORD, 85)), 7, "3 x 250% = 7,5: fica 7.")
	assert_eq(ItemSaleRule.value_of(7, 25000), 17, "17,5 fica 17.")
	assert_eq(ItemSaleRule.value_of(3, 19999), 5, "5,9997 fica 5.")


func test_the_value_ignores_the_durability() -> void:
	var actor: int = _spawn()
	var item_id: int = _create(actor, SWORD, 85)
	assert_eq(_value(actor, item_id), 250, "Peça inteira.")
	assert_true(_module.request_wear_item(actor, item_id, 40).result.ok)
	assert_eq(_value(actor, item_id), 250, "Peça gasta.")
	assert_eq(_module.request_wear_item(actor, item_id, 1000).durability, 0)
	assert_eq(_value(actor, item_id), 250, "Peça quebrada.")


func test_changing_a_value_bp_only_in_the_json_changes_the_value() -> void:
	var dir: DirAccess = DirAccess.create_temp("lw148ct2")
	_temp_dirs.append(dir)
	for file_name: String in ["items.json", "quality_tiers.json"]:
		var text: String = FileAccess.get_file_as_string(DATA_DIR.path_join(file_name)).replace("\"value_bp\": 25000", "\"value_bp\": 30000")
		var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(file_name), FileAccess.WRITE)
		file.store_string(text)
		file.close()
	var changed: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir(dir.get_current_dir())
	assert_true(changed.result.ok, changed.result.message)
	_build(changed)
	var actor: int = _spawn()
	assert_eq(_value(actor, _create(actor, SWORD, 85)), 300, "100 x 300%.")
	assert_eq(_value(actor, _create(actor, SWORD, 55)), 200, "A faixa que não mudou.")


## [ator, peça, código]: a ordem é ator, peça, dono, equipada; cada linha leva o PRIMEIRO código que se aplica.
func test_the_refusals_come_in_order_and_change_nothing() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var mine: int = _create(actor, SWORD, 30)
	var theirs: int = _create(other, LIGHT, 30)
	var equipped: int = _create(actor, HEAVY, 30)
	var armed: int = _create(actor, SWORD, 85)
	assert_true(_module.request_equip(actor, equipped).ok)
	assert_true(_module.request_equip(actor, armed).ok)
	assert_true(_module.request_equip(other, theirs).ok)
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	var cases: Array[Array] = [
		[NO_SUCH_ID, mine, CharacterModule.CODE_UNKNOWN_ACTOR],
		[NO_SUCH_ID, NO_SUCH_ID, CharacterModule.CODE_UNKNOWN_ACTOR],
		[actor, NO_SUCH_ID, CharacterModule.CODE_ITEM_UNKNOWN],
		[actor, theirs, CharacterModule.CODE_ITEM_NOT_HERE],
		[actor, equipped, CharacterModule.CODE_ITEM_IN_USE],
		[actor, armed, CharacterModule.CODE_ITEM_IN_USE],
		[other, theirs, CharacterModule.CODE_ITEM_IN_USE],
	]
	for row: Array in cases:
		var seller: int = row[0]
		var item_id: int = row[1]
		var queried: ItemValue = _module.peek_item_value(seller, item_id)
		assert_false(queried.result.ok, "Ator %d, peça %d." % [seller, item_id])
		assert_eq(queried.result.code, row[2], queried.result.message)
		assert_string_contains(queried.result.message, "peek_item_value")
		assert_eq([queried.value, queried.quality, queried.tier_id], [0, 0, ""], "Na falha não há valor.")
	assert_eq(_module.serialize(), before)
	assert_eq(_world.state_hash(), hash_before)
	assert_true(_module.request_unequip(actor, ItemDef.SLOT_WEAPON).ok)
	assert_eq(_value(actor, armed), 250, "Desequipada, a espada se consulta e vale.")


func test_a_module_that_is_not_ready_or_has_no_item_catalog_refuses() -> void:
	assert_eq(_new_module(_items).peek_item_value(1, 2).result.code, CharacterModule.CODE_NOT_READY)
	_build(null)
	assert_eq(_module.peek_item_value(_spawn(), NO_SUCH_ID).result.code, CharacterModule.CODE_INVALID_VALUE)


func test_the_query_writes_nothing_and_publishes_nothing() -> void:
	var actor: int = _spawn()
	var item_id: int = _create(actor, SWORD, 55)
	_create(actor, LIGHT, 85)
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	for attempt: int in 3:
		assert_eq(_value(actor, item_id), 200, "Consulta %d." % attempt)
	_bus.dispatch()
	assert_eq(_module.serialize(), before)
	assert_eq(_world.state_hash(), hash_before)
	assert_eq(_sold, [] as Array[int])
