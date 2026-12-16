extends GutTest
## LW-148c C5-T2 (docs/modules/character.md, E11): a SAÍDA da peça vendida (`request_transfer_item` com a causa `sale`): tira só a instância pedida, confere antes de escrever com a mesma conferência do `peek_item_value` (paridade), publica `ItemSold` uma vez e depois de tirar, com a marca de origem, não aceita outra causa e não salva nada novo (o jogo sem venda salva e entra no hash como hoje).

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const CHARACTER_SOURCES: String = "res://src/sim/character"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const SALE: String = "sale"
## O `market_id` é um número opaco para o `character`: nenhum ator tem este id.
const MARKET: int = 777
const NO_SUCH_ID: int = 999999
const MARK: int = 4242

var _items: ItemDefsLoader.LoadResult
var _module: CharacterModule
var _world: World
var _bus: SpyBus
var _worlds: Array[World] = []
var _sold: Array[Array] = []


## O barramento que anota, a cada `ItemSold` PUBLICADO, se a peça ainda estava com o vendedor naquele instante. A sonda é um método do teste (o barramento não guarda o módulo: sem ciclo de referências).
class SpyBus:
	extends EventBus

	var probe: Callable
	var held_at_publish: Array[bool] = []

	func _init(clock: SimClock) -> void:
		super(clock)

	func publish(event: SimEvent) -> void:
		var sold: ItemSold = event as ItemSold
		if sold != null:
			var held: bool = probe.call(sold.seller_id, sold.item_id)
			held_at_publish.append(held)
		super(event)


## O módulo de antes da venda, só no que importa ao hash: devolve o dicionário antigo escrito à mão.
class LegacyCharacter:
	extends SimModule

	func serialize() -> Dictionary:
		return {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}}


func before_each() -> void:
	_items = ItemDefsLoader.load_dir(DATA_DIR)
	assert_true(_items.result.ok, _items.result.message)
	_worlds.clear()
	_sold.clear()
	_build()


func after_each() -> void:
	for world: World in _worlds:
		world.teardown()


func _terrain() -> TerrainData:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	return terrain.terrain


func _world_with(module: SimModule, bus: EventBus, clock: SimClock) -> World:
	var world: World = World.new(SimContext.new(clock, bus, WorldRng.new(3), IdGenerator.new()))
	assert_true(world.register_module("character", module).ok)
	world.setup()
	_worlds.append(world)
	return world


func _build() -> void:
	_module = CharacterModule.new(_terrain(), null, _items)
	var clock: SimClock = SimClock.new()
	_bus = SpyBus.new(clock)
	_bus.probe = _holds
	_world = _world_with(_module, _bus, clock)
	_bus.subscribe("ItemSold", _on_item_sold)


func _holds(seller_id: int, item_id: int) -> bool:
	for view: ItemView in _module.peek_inventory(seller_id).items:
		if view.item_id == item_id:
			return true
	return false


func _on_item_sold(event: SimEvent) -> void:
	var sold: ItemSold = event as ItemSold
	_sold.append([sold.item_id, sold.def_id, sold.seller_id, sold.market_id, sold.origin_owner_id])


## Entrega os eventos pendentes e devolve as cargas dos `ItemSold` que chegaram desde a última chamada.
func _flush() -> Array[Array]:
	_bus.dispatch()
	var arrived: Array[Array] = _sold.duplicate()
	_sold.clear()
	return arrived


func _spawn() -> int:
	var spawned: SpawnResult = _module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


func _create(actor_id: int, def_id: String, quality: int) -> int:
	var created: ItemCreateResult = _module.request_create_item(actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _sell(seller_id: int, item_id: int) -> Result:
	return _module.request_transfer_item(seller_id, MARKET, item_id, SALE)


## O registro do ator no `serialize` (o que o save e o hash enxergam).
func _entry(save: Dictionary, actor_id: int) -> Dictionary:
	var characters: Dictionary = save["characters"]
	var entry: Dictionary = characters[str(actor_id)]
	return entry


func _total_weight(actor_id: int) -> int:
	return _module.peek_inventory(actor_id).total_weight


func test_the_sale_takes_only_the_requested_instance_and_the_weight_drops() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var first: int = _create(actor, SWORD, 30)
	var middle: int = _create(actor, LIGHT, 55)
	var last: int = _create(actor, HEAVY, 85)
	_create(other, LIGHT, 55)
	assert_true(_module.request_equip(actor, last).ok)
	assert_eq(_total_weight(actor), 22, "Espada 4, leve 6 e pesada 12.")
	var expected: Dictionary = _module.serialize().duplicate(true)
	var kept: Array = _entry(expected, actor)["items"]
	kept.remove_at(1)
	var sold: Result = _sell(actor, middle)
	assert_true(sold.ok, sold.message)
	assert_eq(_total_weight(actor), 16)
	assert_eq(_module.serialize(), expected, "Só a peça do meio saiu: a primeira, a equipada, o outro ator e as marcas ficam.")
	assert_eq(_module.peek_item_value(actor, first).value, 100)
	assert_eq(_module.validate(), [] as Array[String])


func test_selling_the_only_instance_leaves_the_save_of_who_never_had_it() -> void:
	var actor: int = _spawn()
	var before: Dictionary = _module.serialize()
	assert_true(_sell(actor, _create(actor, SWORD, 30)).ok)
	assert_eq(_module.serialize(), before, "Nenhum estado novo: nem chave de venda nem lista vazia.")


func test_item_sold_is_published_once_after_the_item_left() -> void:
	var actor: int = _spawn()
	var item_id: int = _create(actor, LIGHT, 55)
	assert_true(_sell(actor, item_id).ok)
	assert_eq(_bus.held_at_publish, [false] as Array[bool], "Publicado uma vez e com a peça já fora.")
	assert_eq(_flush(), [[item_id, LIGHT, actor, MARKET, 0]] as Array[Array], "Peça, definição, vendedor, mercado e marca 0.")
	assert_eq(_flush(), [] as Array[Array], "Nada mais chega.")


func test_the_origin_mark_travels_in_the_event_and_the_sale_writes_none() -> void:
	var actor: int = _spawn()
	var marked: int = _create(actor, SWORD, 30)
	var plain: int = _create(actor, SWORD, 30)
	var save: Dictionary = _module.serialize()
	var rows: Array = _entry(save, actor)["items"]
	var first_row: Dictionary = rows[0]
	first_row["origin_owner_id"] = MARK
	assert_true(_module.on_load(save).ok)
	assert_true(_sell(actor, marked).ok)
	assert_true(_sell(actor, plain).ok)
	assert_eq(_flush(), [[marked, SWORD, actor, MARKET, MARK], [plain, SWORD, actor, MARKET, 0]] as Array[Array], "A marca viaja; quem não tinha segue sem.")


## [vendedor, peça, causa, código]: cada recusa deixa o estado e o hash iguais e não publica.
func test_every_refusal_changes_nothing_and_publishes_nothing() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var mine: int = _create(actor, SWORD, 30)
	var theirs: int = _create(other, LIGHT, 30)
	var equipped: int = _create(actor, HEAVY, 30)
	var armed: int = _create(actor, SWORD, 85)
	assert_true(_module.request_equip(actor, equipped).ok)
	assert_true(_module.request_equip(actor, armed).ok)
	_bus.dispatch()
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	var cases: Array[Array] = [
		[NO_SUCH_ID, mine, SALE, CharacterModule.CODE_UNKNOWN_ACTOR],
		[actor, NO_SUCH_ID, SALE, CharacterModule.CODE_ITEM_UNKNOWN],
		[actor, theirs, SALE, CharacterModule.CODE_ITEM_NOT_HERE],
		[actor, equipped, SALE, CharacterModule.CODE_ITEM_IN_USE],
		[actor, armed, SALE, CharacterModule.CODE_ITEM_IN_USE],
		[actor, mine, "theft", CharacterModule.CODE_INVALID_VALUE],
		[actor, mine, "loot", CharacterModule.CODE_INVALID_VALUE],
		[actor, mine, "SALE", CharacterModule.CODE_INVALID_VALUE],
		[actor, mine, "", CharacterModule.CODE_INVALID_VALUE],
	]
	for row: Array in cases:
		var seller: int = row[0]
		var item_id: int = row[1]
		var cause: String = row[2]
		var refused: Result = _module.request_transfer_item(seller, MARKET, item_id, cause)
		assert_false(refused.ok, "Vendedor %d, peça %d, causa '%s'." % [seller, item_id, cause])
		assert_eq(refused.code, row[3], refused.message)
		assert_string_contains(refused.message, "request_transfer_item")
		assert_eq(_module.serialize(), before, "Nada mudou (causa '%s', peça %d)." % [cause, item_id])
		assert_eq(_world.state_hash(), hash_before)
	assert_eq(_flush(), [] as Array[Array])
	assert_eq(_bus.held_at_publish, [] as Array[bool], "Nenhum ItemSold publicado.")


func test_selling_the_same_instance_again_is_refused_without_a_second_event() -> void:
	var actor: int = _spawn()
	var item_id: int = _create(actor, SWORD, 30)
	assert_true(_sell(actor, item_id).ok)
	assert_eq(_sell(actor, item_id).code, CharacterModule.CODE_ITEM_UNKNOWN)
	assert_eq(_module.peek_item_value(actor, item_id).result.code, CharacterModule.CODE_ITEM_UNKNOWN)
	assert_eq(_flush().size(), 1)


## A consulta diz sim EXATAMENTE quando a venda tem sucesso, e na recusa as duas dão o mesmo código.
func test_peek_and_transfer_agree_in_every_case() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var good: int = _create(actor, SWORD, 30)
	var broken: int = _create(actor, LIGHT, 85)
	var equipped: int = _create(actor, HEAVY, 30)
	var armed: int = _create(actor, SWORD, 85)
	var theirs: int = _create(other, SWORD, 30)
	assert_true(_module.request_wear_item(actor, broken, 1000).broken)
	assert_true(_module.request_equip(actor, equipped).ok)
	assert_true(_module.request_equip(actor, armed).ok)
	var cases: Array[Array] = [[NO_SUCH_ID, good], [actor, NO_SUCH_ID], [actor, theirs], [actor, equipped], [actor, armed], [actor, good], [actor, broken]]
	var outcomes: Array[bool] = []
	for row: Array in cases:
		var seller: int = row[0]
		var item_id: int = row[1]
		var peeked: Result = _module.peek_item_value(seller, item_id).result
		var moved: Result = _sell(seller, item_id)
		assert_eq(moved.ok, peeked.ok, "Vendedor %d, peça %d: %s | %s" % [seller, item_id, peeked.message, moved.message])
		assert_eq(moved.code, peeked.code, "Vendedor %d, peça %d." % [seller, item_id])
		outcomes.append(moved.ok)
	assert_eq(outcomes, [false, false, false, false, false, true, true] as Array[bool], "A peça quebrada também se vende; a espada equipada não.")
	assert_true(_module.request_unequip(actor, ItemDef.SLOT_WEAPON).ok)
	assert_true(_module.peek_item_value(actor, armed).result.ok, "Desequipada, a espada se consulta.")
	assert_true(_sell(actor, armed).ok, "Desequipada, a espada vende.")
	var unready: CharacterModule = CharacterModule.new(_terrain(), null, _items)
	assert_eq(unready.request_transfer_item(1, MARKET, 2, SALE).code, unready.peek_item_value(1, 2).result.code)
	assert_eq(unready.request_transfer_item(1, MARKET, 2, SALE).code, CharacterModule.CODE_NOT_READY)


func test_a_save_after_a_sale_round_trips_with_the_item_gone() -> void:
	var actor: int = _spawn()
	var gone: int = _create(actor, SWORD, 30)
	var kept: int = _create(actor, LIGHT, 55)
	assert_true(_sell(actor, gone).ok)
	var saved: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	var loaded: Result = _module.on_load(saved)
	assert_true(loaded.ok, loaded.message)
	assert_eq(_module.serialize(), saved)
	assert_eq(_world.state_hash(), hash_before)
	assert_eq(_module.peek_item_value(actor, gone).result.code, CharacterModule.CODE_ITEM_UNKNOWN)
	assert_eq(_module.peek_item_value(actor, kept).value, 140)


## DEC-175: jogo novo, sem venda, salva e entra no hash como antes (a consulta e a recusa não deixam rastro).
func test_a_game_without_any_sale_serializes_and_hashes_as_before() -> void:
	var actor: int = _spawn()
	assert_true(_module.report_position(actor, Vector3(2, 3, 4), 0.75).ok)
	assert_false(_module.peek_item_value(actor, NO_SUCH_ID).result.ok)
	assert_false(_sell(actor, NO_SUCH_ID).ok)
	var legacy_clock: SimClock = SimClock.new()
	var legacy: World = _world_with(LegacyCharacter.new(), EventBus.new(legacy_clock), legacy_clock)
	legacy.context.ids.next_id()  # o nascimento consumiu um ID: o contador entra no hash do mundo
	assert_eq(_module.serialize(), {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}})
	assert_eq(_world.state_hash(), legacy.state_hash())


## Aceite 6: o `character` não ouve evento nenhum e não cita a venda da economia (os imports entre os módulos são da regra G do check_architecture).
func test_the_character_listens_to_no_event_and_names_no_sale_port() -> void:
	var checked: int = 0
	var folders: Array[String] = [CHARACTER_SOURCES]
	while not folders.is_empty():
		var dir_path: String = folders.pop_back()
		for sub_dir: String in DirAccess.get_directories_at(dir_path):
			folders.append(dir_path.path_join(sub_dir))
		for file_name: String in DirAccess.get_files_at(dir_path):
			if not file_name.ends_with(".gd"):
				continue
			var source: String = FileAccess.get_file_as_string(dir_path.path_join(file_name))
			checked += 1
			for forbidden: String in [".subscribe(", "ItemSalePort", "ItemSaleAdapter", "EconomyModule", "NpcModule", "WorldModule"]:
				assert_false(source.contains(forbidden), "%s não pode conter '%s'." % [file_name, forbidden])
	assert_gt(checked, 20, "A varredura leu os fontes do character.")
