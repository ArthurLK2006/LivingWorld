extends GutTest
## LW-148 parte 2a: as instâncias de item e o inventário no `CharacterModule` (docs/modules/character.md, E1, E2, E7 e E9): criação, consulta, capacidade e save. Usa os DADOS REAIS de `data/character` (três itens e três faixas de qualidade) e, onde precisa de outros pesos, um catálogo montado por `ItemDefsLoader.from_tables`. A regra pura (faixas, limite duro) é da `ItemRule` (testada em `test_item_rule.gd`): aqui se confere a LIGAÇÃO e o jogo novo SEM item, que não pode mudar.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const SAVED_POSITION: Array = [1.0, 2.0, 3.0]
const SAVED_YAW: float = 0.5
const FIELDS: Array[String] = ["item_id", "def_id", "quality", "durability", "weight", "origin_owner_id"]

var _skill_catalog: SkillDefsLoader.LoadResult
var _item_catalog: ItemDefsLoader.LoadResult
var _module: CharacterModule
var _world: World
var _extra_worlds: Array[World] = []


## O módulo de ANTES da LW-148, só no que importa ao hash: devolve o dicionário antigo escrito à mão.
class LegacyCharacter:
	extends SimModule

	func serialize() -> Dictionary:
		return {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}}


## Um gerador que entrega o primeiro ID e depois esgota (devolve NO_ID sem o `push_error` do gerador real).
class OneIdThenExhausted:
	extends IdGenerator

	var _given: bool = false

	func next_id() -> int:
		if _given:
			return NO_ID
		_given = true
		return FIRST_ID


func _load_terrain() -> TerrainData:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.terrain


func before_each() -> void:
	_skill_catalog = SkillDefsLoader.load_dir()
	_item_catalog = ItemDefsLoader.load_dir()
	assert_true(_item_catalog.result.ok, _item_catalog.result.message)
	_module = CharacterModule.new(_load_terrain(), _skill_catalog, _item_catalog)
	_world = _make_world(_module, IdGenerator.new())
	_extra_worlds.clear()


func after_each() -> void:
	_world.teardown()
	for extra: World in _extra_worlds:
		extra.teardown()


func _make_world(module: SimModule, ids: IdGenerator) -> World:
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), ids))
	assert_true(world.register_module("character", module).ok)
	world.setup()
	return world


## Outro mundo de teste com o módulo registrado e já em setup(); o teardown é do after_each.
func _world_with(module: SimModule, ids: IdGenerator = null) -> World:
	var world: World = _make_world(module, IdGenerator.new() if ids == null else ids)
	_extra_worlds.append(world)
	return world


## Um módulo à parte (com as habilidades reais e o catálogo de itens dado), já num mundo próprio.
func _extra_module(items: ItemDefsLoader.LoadResult, capacity: int = -1) -> CharacterModule:
	var module: CharacterModule = CharacterModule.new(_load_terrain(), _skill_catalog, items, capacity)
	_world_with(module)
	return module


func _spawn_in(module: CharacterModule) -> int:
	var spawned: SpawnResult = module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


func _spawn() -> int:
	return _spawn_in(_module)


func _create_in(module: CharacterModule, actor_id: int, def_id: String, quality: int) -> int:
	var created: ItemCreateResult = module.request_create_item(actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _create(actor_id: int, def_id: String, quality: int) -> int:
	return _create_in(_module, actor_id, def_id, quality)


func _def(def_id: String) -> ItemDef:
	for def: ItemDef in _item_catalog.items:
		if def.id == def_id:
			return def
	assert_true(false, "O item '%s' deveria constar nos dados." % def_id)
	return null


## Um catálogo com itens de peso à escolha (`{id: peso}`; o resto da linha é o da espada) e as faixas reais.
func _catalog_with_weights(weights: Dictionary) -> ItemDefsLoader.LoadResult:
	var records: Array[Dictionary] = []
	for item_id: String in weights:
		var record: Dictionary = _def(SWORD).to_record()
		record["id"] = item_id
		record["name_key"] = "item.%s.name" % item_id
		record["combat_def_id"] = "weapon_%s" % item_id
		record["weight"] = weights[item_id]
		records.append(record)
	var tiers: Array[Dictionary] = []
	for tier: ItemDef.QualityTier in _item_catalog.tiers:
		tiers.append(tier.to_record())
	var tables: Dictionary[String, Array] = {}
	tables[ItemDefsLoader.ITEMS_TABLE] = records
	tables[ItemDefsLoader.TIERS_TABLE] = tiers
	var loaded: ItemDefsLoader.LoadResult = ItemDefsLoader.from_tables(tables, DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded


## Tudo que a consulta mostra, em lista comparável: o peso total, a capacidade e uma linha por instância.
func _digest(query: CharacterInventoryQuery) -> Array:
	var rows: Array = [query.total_weight, query.capacity]
	for view: ItemView in query.items:
		rows.append([view.item_id, view.def_id, view.quality, view.quality_tier, view.durability, view.weight, view.rarity])
	return rows


## Um registro de item como o save o grava (os valores padrão servem para a espada).
func _record(item_id: int, quality: int = 60, durability: int = 50, weight: int = 4, def_id: String = SWORD, origin: int = 0) -> Dictionary:
	return {"item_id": item_id, "def_id": def_id, "quality": quality, "durability": durability, "weight": weight, "origin_owner_id": origin}


func _entry(items: Variant) -> Dictionary:
	return {"position": SAVED_POSITION, "yaw": SAVED_YAW, "items": items}


func _save_with(items: Variant) -> Dictionary:
	return {"characters": {"1": _entry(items)}}


func test_create_gives_a_new_instance_with_the_definition_numbers_and_ids_from_the_context() -> void:
	var actor: int = _spawn()
	var sword: ItemDef = _def(SWORD)
	var created: ItemCreateResult = _module.request_create_item(actor, SWORD, 70)
	assert_true(created.result.ok, created.result.message)
	assert_eq(created.item_id, actor + 1, "O próximo ID de ctx.ids, logo depois do ator.")
	assert_eq(_create(actor, LIGHT, 1), created.item_id + 1, "Cada instância tem um ID novo (a qualidade 1 passa).")
	assert_eq(_create(actor, HEAVY, 100), created.item_id + 2, "A qualidade 100 passa.")
	var query: CharacterInventoryQuery = _module.peek_inventory(actor)
	assert_true(query.result.ok, query.result.message)
	assert_eq(query.items.size(), 3)
	if query.items.size() == 3:
		var first: ItemView = query.items[0]
		assert_eq([first.item_id, first.def_id, first.quality, first.durability, first.weight, first.rarity], [created.item_id, SWORD, 70, sword.durability_max, sword.weight, sword.rarity], "Qualidade pedida; durabilidade (cheia), peso e raridade da definição.")
		assert_eq([query.items[1].durability, query.items[1].weight], [_def(LIGHT).durability_max, _def(LIGHT).weight], "Cada instância com os números da SUA definição.")
		assert_eq([query.items[2].durability, query.items[2].weight], [_def(HEAVY).durability_max, _def(HEAVY).weight])
	assert_eq(_module._characters[actor].items[created.item_id].origin_owner_id, 0, "Sem marca de origem.")


func test_create_refuses_bad_requests_with_the_right_code_and_neither_changes_state_nor_spends_an_id() -> void:
	var actor: int = _spawn()
	var before: Dictionary = _module.serialize()
	var cases: Array[Dictionary] = [
		{"actor": actor + 7, "def": SWORD, "quality": 50, "code": CharacterModule.CODE_UNKNOWN_ACTOR},
		{"actor": 0, "def": SWORD, "quality": 50, "code": CharacterModule.CODE_UNKNOWN_ACTOR},
		{"actor": actor, "def": "item_wand", "quality": 50, "code": CharacterModule.CODE_ITEM_UNKNOWN},
		{"actor": actor, "def": "", "quality": 50, "code": CharacterModule.CODE_ITEM_UNKNOWN},
		{"actor": actor, "def": SWORD, "quality": 0, "code": CharacterModule.CODE_INVALID_VALUE},
		{"actor": actor, "def": SWORD, "quality": 101, "code": CharacterModule.CODE_INVALID_VALUE},
		{"actor": actor, "def": SWORD, "quality": -3, "code": CharacterModule.CODE_INVALID_VALUE},
	]
	for refused: Dictionary in cases:
		var created: ItemCreateResult = _module.request_create_item(refused["actor"], refused["def"], refused["quality"])
		assert_false(created.result.ok, "Deveria recusar %s." % [refused])
		assert_eq(created.result.code, refused["code"], str(refused))
		assert_eq(created.item_id, IdGenerator.NO_ID, "Sem ID quando recusa.")
	assert_eq(_module.serialize(), before, "Recusa não altera o estado.")
	assert_eq(_create(actor, SWORD, 50), actor + 1, "E nenhuma recusa gastou ID: o primeiro item é o ID logo depois do ator.")


func test_create_fails_when_the_module_is_not_ready() -> void:
	var bare: CharacterModule = CharacterModule.new(_load_terrain(), _skill_catalog, _item_catalog)
	assert_eq(bare.request_create_item(1, SWORD, 50).result.code, CharacterModule.CODE_NOT_READY, "Sem setup() o módulo não está pronto.")


func test_create_reports_an_exhausted_id_counter_and_changes_nothing() -> void:
	var module: CharacterModule = CharacterModule.new(_load_terrain(), _skill_catalog, _item_catalog)
	_world_with(module, OneIdThenExhausted.new())
	var actor: int = _spawn_in(module)
	var before: Dictionary = module.serialize()
	var created: ItemCreateResult = module.request_create_item(actor, SWORD, 50)
	assert_eq(created.result.code, CharacterModule.CODE_NO_ID)
	assert_eq(created.item_id, IdGenerator.NO_ID)
	assert_eq(module.serialize(), before, "ID esgotado não deixa instância no estado.")


func test_create_never_overwrites_an_item_that_the_id_counter_hands_out_again() -> void:
	var actor: int = _spawn()
	# Save inconsistente: o item 3 já existe, e o contador (em 2) ainda vai entregá-lo.
	assert_true(_module.on_load({"characters": {str(actor): _entry([_record(3)])}}).ok)
	assert_true(_module.request_create_item(actor, SWORD, 50).result.ok, "O ID 2 está livre.")
	var before: Dictionary = _module.serialize()
	var clash: ItemCreateResult = _module.request_create_item(actor, LIGHT, 50)
	assert_eq(clash.result.code, CharacterModule.CODE_DUPLICATE_ID, "O ID 3 já é de um item.")
	assert_eq(_module.serialize(), before, "O item que já existia não foi sobrescrito.")


func test_the_capacity_limit_is_exact_and_one_more_is_refused_without_spending_an_id() -> void:
	var module: CharacterModule = _extra_module(_catalog_with_weights({"item_free": 0, "item_light": 1, "item_bulk": 5}), 6)
	var actor: int = _spawn_in(module)
	var bulk: int = _create_in(module, actor, "item_bulk", 50)
	assert_eq(_create_in(module, actor, "item_light", 50), bulk + 1, "5 + 1 = 6: o limite exato passa.")
	var before: Dictionary = module.serialize()
	var refused: ItemCreateResult = module.request_create_item(actor, "item_light", 50)
	assert_eq(refused.result.code, CharacterModule.CODE_TOO_HEAVY, "Um a mais (7 com capacidade 6) é recusado.")
	assert_eq(refused.item_id, IdGenerator.NO_ID)
	assert_eq(module.serialize(), before, "Recusa por peso não altera o estado.")
	assert_eq(_create_in(module, actor, "item_free", 50), bulk + 2, "A recusa não gastou ID; peso 0 passa no limite exato.")
	var query: CharacterInventoryQuery = module.peek_inventory(actor)
	assert_eq([query.total_weight, query.capacity], [6, 6])
	# Sozinho, o item que pesa mais que a capacidade inteira também é recusado.
	var small: CharacterModule = _extra_module(_catalog_with_weights({"item_free": 0, "item_bulk": 5}), 4)
	var carrier: int = _spawn_in(small)
	assert_eq(small.request_create_item(carrier, "item_bulk", 50).result.code, CharacterModule.CODE_TOO_HEAVY, "5 contra a capacidade 4, sem nada carregado.")
	# Capacidade 0 existe: só passa o que não pesa.
	var empty_handed: CharacterModule = _extra_module(_catalog_with_weights({"item_free": 0, "item_bulk": 5}), 0)
	var walker: int = _spawn_in(empty_handed)
	assert_eq(empty_handed.request_create_item(walker, "item_bulk", 50).result.code, CharacterModule.CODE_TOO_HEAVY)
	assert_true(empty_handed.request_create_item(walker, "item_free", 50).result.ok)


func test_each_actor_carries_alone_and_without_a_capacity_the_module_does_not_check_the_weight() -> void:
	var capped: CharacterModule = _extra_module(_item_catalog, _def(HEAVY).weight)
	var first: int = _spawn_in(capped)
	var second: int = _spawn_in(capped)
	var third: int = _spawn_in(capped)
	_create_in(capped, first, HEAVY, 50)
	_create_in(capped, second, HEAVY, 50)
	assert_eq(capped.request_create_item(first, SWORD, 50).result.code, CharacterModule.CODE_TOO_HEAVY, "O ator 1 já está no limite.")
	assert_eq(capped.request_create_item(second, SWORD, 50).result.code, CharacterModule.CODE_TOO_HEAVY, "O ator 2 também.")
	assert_true(capped.request_create_item(third, SWORD, 50).result.ok, "O ator 3 carrega só o dele.")
	assert_eq([capped.peek_inventory(first).items.size(), capped.peek_inventory(third).items.size()], [1, 1], "Cada um com o seu inventário.")
	assert_false(capped.serialize()["characters"][str(first)]["items"][0]["item_id"] == capped.serialize()["characters"][str(second)]["items"][0]["item_id"], "Instâncias distintas.")
	for configured: int in [-1, -5]:
		var free: CharacterModule = _extra_module(_item_catalog, configured)
		var actor: int = _spawn_in(free)
		for count: int in range(3):
			_create_in(free, actor, HEAVY, 50 + count)
		var query: CharacterInventoryQuery = free.peek_inventory(actor)
		assert_eq([query.total_weight, query.capacity], [3 * _def(HEAVY).weight, -1], "Capacidade %d: sem conferência, e a consulta diz -1." % configured)


func test_peek_inventory_gives_a_copy_in_ascending_order_with_tiers_total_and_capacity() -> void:
	var module: CharacterModule = _extra_module(_item_catalog, 100)
	var actor: int = _spawn_in(module)
	# As faixas dos dados reais: Comum a partir de 1, Bem-feito de 50 e Excelente de 80 (os limites 49/50 e 79/80).
	var cases: Array[Array] = [[100, "excellent"], [49, "common"], [50, "well_made"], [79, "well_made"], [80, "excellent"], [1, "common"]]
	var ids: Array[int] = []
	for pair: Array in cases:
		ids.append(_create_in(module, actor, SWORD, pair[0]))
	var query: CharacterInventoryQuery = module.peek_inventory(actor)
	assert_true(query.result.ok, query.result.message)
	assert_eq([query.items.size(), query.total_weight, query.capacity], [6, 6 * _def(SWORD).weight, 100])
	if query.items.size() == 6:
		for index: int in range(6):
			assert_eq([query.items[index].item_id, query.items[index].quality, query.items[index].quality_tier], [ids[index], cases[index][0], cases[index][1]], "Instância %d: o item_id e o nível da qualidade." % index)
	var before: Array = _digest(query)
	var copy: ItemView = query.items[0]
	copy.quality = 1
	copy.durability = 0
	query.items.clear()
	assert_eq(_digest(module.peek_inventory(actor)), before, "A consulta é cópia: mexer nela não muda o estado.")
	var idle: int = _spawn_in(module)
	var nothing: CharacterInventoryQuery = module.peek_inventory(idle)
	assert_true(nothing.result.ok)
	assert_eq([nothing.items.size(), nothing.total_weight, nothing.capacity], [0, 0, 100], "Sem item: lista vazia, peso 0.")
	assert_false(module.serialize()["characters"][str(idle)].has("items"), "Consultar não cria linha no estado.")
	assert_eq(module.peek_inventory(idle + 50).result.code, CharacterModule.CODE_UNKNOWN_ACTOR)


func test_a_corrupted_item_with_an_unknown_definition_still_shows_with_an_empty_rarity() -> void:
	var actor: int = _spawn()
	_module._characters[actor].items[9] = ItemInstance.new(9, "item_wand", 60, 5, 4)
	var query: CharacterInventoryQuery = _module.peek_inventory(actor)
	assert_true(query.result.ok, "A consulta não cai por causa de um item estranho (o validate() o aponta).")
	assert_eq([query.items.size(), query.items[0].rarity], [1, ""])
	assert_string_contains(str(_module.validate()), "item_wand")


func test_the_rarity_in_the_inventory_comes_from_the_definition() -> void:
	var catalog: ItemDefsLoader.LoadResult = _catalog_with_weights({"item_plain": 1, "item_fine": 1})
	catalog.items[1].rarity = ItemDef.RARITY_RARE
	var module: CharacterModule = _extra_module(catalog)
	var actor: int = _spawn_in(module)
	_create_in(module, actor, "item_plain", 50)
	_create_in(module, actor, "item_fine", 50)
	var query: CharacterInventoryQuery = module.peek_inventory(actor)
	assert_eq(query.items.size(), 2)
	if query.items.size() == 2:
		assert_eq([query.items[0].rarity, query.items[1].rarity], [ItemDef.RARITY_COMMON, ItemDef.RARITY_RARE], "A raridade é da definição de cada item, não uma constante.")


## LW-148b: o nome (chave), o slot da DEFINIÇÃO e o teto da durabilidade vêm da definição, para a peça equipada, a que está fora do slot e a de definição desconhecida (vazio e 0, sem cair).
func test_the_inventory_carries_the_definition_name_slot_and_durability_max_equipped_or_not() -> void:
	var actor: int = _spawn()
	var sword: int = _create(actor, SWORD, 60)
	var armor: int = _create(actor, LIGHT, 60)
	assert_true(_module.request_equip(actor, sword).ok)
	_module._characters[actor].items[900] = ItemInstance.new(900, "item_wand", 60, 5, 4)
	var query: CharacterInventoryQuery = _module.peek_inventory(actor)
	assert_true(query.result.ok, query.result.message)
	var by_id: Dictionary[int, ItemView] = {}
	for view: ItemView in query.items:
		by_id[view.item_id] = view
	assert_eq(by_id.size(), 3)
	if by_id.size() == 3:
		var sword_def: ItemDef = _def(SWORD)
		var armor_def: ItemDef = _def(LIGHT)
		var equipped: ItemView = by_id[sword]
		assert_eq([equipped.name_key, equipped.slot, equipped.durability_max, equipped.equipped_slot], [sword_def.name_key, sword_def.slot, sword_def.durability_max, ItemDef.SLOT_WEAPON], "Equipada: os três campos são os da definição; `equipped_slot` é onde ela está.")
		var idle: ItemView = by_id[armor]
		assert_eq([idle.name_key, idle.slot, idle.durability_max, idle.equipped_slot], [armor_def.name_key, armor_def.slot, armor_def.durability_max, ""], "Fora do slot: o slot da definição continua valendo e `equipped_slot` fica vazio.")
		var unknown: ItemView = by_id[900]
		assert_eq([unknown.name_key, unknown.slot, unknown.durability_max], ["", "", 0], "Definição desconhecida: texto vazio e 0.")


func test_a_module_without_a_usable_item_catalog_refuses_item_calls_and_still_serves_the_rest() -> void:
	var broken: ItemDefsLoader.LoadResult = ItemDefsLoader.LoadResult.new(Result.failure(ItemDefsLoader.CODE_INVALID, "dados quebrados"), [] as Array[ItemDef], [] as Array[ItemDef.QualityTier])
	for catalog: ItemDefsLoader.LoadResult in [null, broken]:
		var module: CharacterModule = _extra_module(catalog)
		var actor: int = _spawn_in(module)
		var created: ItemCreateResult = module.request_create_item(actor, SWORD, 50)
		assert_eq(created.result.code, CharacterModule.CODE_INVALID_VALUE)
		assert_string_contains(created.result.message, "itens indisponíveis")
		var query: CharacterInventoryQuery = module.peek_inventory(actor)
		assert_eq(query.result.code, CharacterModule.CODE_INVALID_VALUE)
		assert_eq(module.peek_inventory(actor + 9).result.code, CharacterModule.CODE_UNKNOWN_ACTOR, "O ator inexistente vem antes do catálogo.")
		assert_true(module.report_position(actor, Vector3(2.0, 3.0, 4.0), 0.75).ok, "O resto do módulo segue funcionando.")
		assert_eq(module.serialize(), {"characters": {str(actor): {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}})
		assert_eq(module.validate().size(), 0)


func test_a_new_game_without_items_serializes_and_hashes_exactly_as_before() -> void:
	var actor: int = _spawn()
	assert_true(_module.report_position(actor, Vector3(2.0, 3.0, 4.0), 0.75).ok)
	var legacy: Dictionary = {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}}
	# Consultas e pedidos recusados não deixam rastro: o dicionário continua o de antes.
	assert_true(_module.peek_inventory(actor).result.ok)
	assert_false(_module.request_create_item(actor, "item_wand", 50).result.ok)
	assert_false(_module.request_create_item(actor, SWORD, 0).result.ok)
	assert_false(_module.request_create_item(actor + 5, SWORD, 50).result.ok)
	assert_eq(_module.serialize(), legacy, "O dicionário de antes da LW-148, escrito à mão.")
	assert_eq(JSON.stringify(_module.serialize(), "", true, true), JSON.stringify(legacy, "", true, true), "Byte a byte.")
	var ids: IdGenerator = IdGenerator.new()
	ids.next_id()
	var legacy_world: World = _world_with(LegacyCharacter.new(), ids)
	assert_eq(_world.state_hash(), legacy_world.state_hash(), "O hash do mundo é o de um módulo que ainda grava só o formato antigo (e nenhuma recusa gastou ID).")
	_create(actor, SWORD, 50)
	assert_ne(_world.state_hash(), legacy_world.state_hash(), "Depois de criar um item o hash muda (a instância é estado).")


func test_a_save_from_before_the_items_loads_and_serializes_back_unchanged() -> void:
	var old_save: Dictionary = {"characters": {"1": {"position": SAVED_POSITION, "yaw": SAVED_YAW}, "2": {"position": [4.0, 5.0, 6.0], "yaw": 1.0}}}
	var loaded: Result = _module.on_load(old_save)
	assert_true(loaded.ok, loaded.message)
	assert_eq(_module.serialize(), old_save, "Sem a chave, volta sem a chave.")
	var query: CharacterInventoryQuery = _module.peek_inventory(2)
	assert_true(query.result.ok, query.result.message)
	assert_eq([query.items.size(), query.total_weight], [0, 0])
	assert_true(_module.request_create_item(1, SWORD, 50).result.ok, "O ator carregado já pode ter item.")


func test_save_round_trip_through_json_keeps_peeks_hash_and_the_sorted_order() -> void:
	var first: int = _spawn()
	var second: int = _spawn()
	var third: int = _spawn()
	var heavy: int = _create(first, HEAVY, 90)
	_create(second, SWORD, 12)
	var light: int = _create(first, LIGHT, 55)
	_module._characters[first].items[light].durability = 7
	_module._characters[first].items[light].origin_owner_id = 77
	var saved_items: Array = _module.serialize()["characters"][str(first)]["items"]
	assert_eq(saved_items.size(), 2)
	if saved_items.size() == 2:
		assert_eq([saved_items[0]["item_id"], saved_items[1]["item_id"]], [heavy, light], "Em ordem crescente do item_id.")
		assert_eq(saved_items[1], {"item_id": light, "def_id": LIGHT, "quality": 55, "durability": 7, "weight": _def(LIGHT).weight, "origin_owner_id": 77}, "Os seis campos, com esses nomes.")
	assert_false(_module.serialize()["characters"][str(third)].has("items"), "Quem não tem item não ganha a chave.")
	var saved: Variant = JSON.parse_string(JSON.stringify(_world.serialize(), "", true, true))
	var other_module: CharacterModule = CharacterModule.new(_load_terrain(), _skill_catalog, _item_catalog)
	var other: World = _world_with(other_module)
	var loaded: Result = other.on_load(saved)
	assert_true(loaded.ok, loaded.message)
	for actor_id: int in [first, second, third]:
		assert_eq(_digest(other_module.peek_inventory(actor_id)), _digest(_module.peek_inventory(actor_id)), "Ator %d." % actor_id)
	assert_eq(other_module._characters[first].items[light].origin_owner_id, 77, "A marca de origem volta.")
	assert_eq(other.state_hash(), _world.state_hash(), "O hash deve ser igual antes e depois de salvar e carregar.")


func test_a_loaded_inventory_shows_in_ascending_item_id_whatever_the_order_of_the_list() -> void:
	var loaded: Result = _module.on_load(_save_with([_record(9), _record(3), _record(5)]))
	assert_true(loaded.ok, loaded.message)
	var query: CharacterInventoryQuery = _module.peek_inventory(1)
	assert_eq([query.items[0].item_id, query.items[1].item_id, query.items[2].item_id], [3, 5, 9], "Ordem crescente, não a ordem em que foram lidos.")
	var items: Array = _module.serialize()["characters"]["1"]["items"]
	assert_eq([items[0]["item_id"], items[1]["item_id"], items[2]["item_id"]], [3, 5, 9], "O save também.")


func test_on_load_rejects_invalid_items_and_keeps_the_state() -> void:
	var actor: int = _spawn()
	_create(actor, SWORD, 50)
	_create(actor, LIGHT, 60)
	var before: Dictionary = _module.serialize()
	var sword: ItemDef = _def(SWORD)
	var cases: Array[Dictionary] = [
		{"items": 5, "cite": "items"}, {"items": {}, "cite": "items"}, {"items": "x", "cite": "items"}, {"items": null, "cite": "items"},
		{"items": [5], "cite": "posição 0"}, {"items": [null], "cite": "posição 0"}, {"items": ["a"], "cite": "posição 0"}, {"items": [[]], "cite": "posição 0"},
		{"items": [_record(4), 7], "cite": "posição 1"},
		{"items": [_record(4, 60, 50, 4, "item_wand")], "cite": "definição"},
		{"items": [_record(0)], "cite": "ID fora"}, {"items": [_record(-1)], "cite": "ID fora"},
		{"items": [_record(4, 0)], "cite": "qualidade"}, {"items": [_record(4, 101)], "cite": "qualidade"}, {"items": [_record(4, -1)], "cite": "qualidade"},
		{"items": [_record(4, 60, -1)], "cite": "durabilidade"}, {"items": [_record(4, 60, sword.durability_max + 1)], "cite": "durabilidade"},
		{"items": [_record(4, 60, 50, -1)], "cite": "peso"}, {"items": [_record(4, 60, 50, ItemDefsLoader.MAX_NUMBER + 1)], "cite": "peso"},
		{"items": [_record(4, 60, 50, 4, SWORD, -1)], "cite": "marca de origem"},
		{"items": [_record(4), _record(4, 70)], "cite": "duas vezes"},
		{"items": [_record(4), _record(6, 0)], "cite": "item 6"},
	]
	for field: String in FIELDS:
		var missing: Dictionary = _record(4)
		missing.erase(field)
		cases.append({"items": [missing], "cite": "posição 0"})
		var wrong_types: Array = [5, null, 1.5, [1]] if field == "def_id" else ["1", 1.5, NAN, 1.0e300, null, [1]]
		for wrong: Variant in wrong_types:
			var record: Dictionary = _record(4)
			record[field] = wrong
			cases.append({"items": [record], "cite": "posição 0"})
	for invalid: Dictionary in cases:
		var result: Result = _module.on_load(_save_with(invalid["items"]))
		assert_false(result.ok, "Deveria recusar %s." % [invalid])
		assert_eq(result.code, CharacterModule.CODE_INVALID_SAVE, str(invalid))
		assert_string_contains(result.message, "ator 1", "A mensagem aponta o ator.")
		assert_string_contains(result.message, invalid["cite"], "A mensagem aponta o problema: %s." % [invalid])
	assert_eq(_module.serialize(), before, "Carga recusada não altera o estado.")
	var bare: CharacterModule = CharacterModule.new(_load_terrain(), _skill_catalog)
	_world_with(bare)
	for listed: Array in [[_record(4)], []]:
		var refused: Result = bare.on_load(_save_with(listed))
		assert_eq(refused.code, CharacterModule.CODE_INVALID_SAVE, "Sem catálogo de itens não há como conferir: recusa a chave `items`.")
		assert_string_contains(refused.message, "indisponíveis")


func test_on_load_accepts_decimals_without_fraction_and_the_exact_limits() -> void:
	var sword: ItemDef = _def(SWORD)
	var limits: Array[Dictionary] = [
		_record(1, 1, 0, 0), _record(2, 100, sword.durability_max, ItemDefsLoader.MAX_NUMBER),
		_record(IdGenerator.MAX_ID, 50, 1, 1, SWORD, IdGenerator.MAX_ID),
		{"item_id": 5.0, "def_id": SWORD, "quality": 60.0, "durability": 50.0, "weight": 4.0, "origin_owner_id": 0.0},
	]
	var loaded: Result = _module.on_load(_save_with(limits))
	assert_true(loaded.ok, loaded.message)
	var query: CharacterInventoryQuery = _module.peek_inventory(1)
	assert_eq([query.items.size(), query.items[0].durability, query.items[1].quality, query.items[1].durability, query.items[2].item_id, query.items[3].item_id], [4, 0, 100, sword.durability_max, 5, IdGenerator.MAX_ID], "Os limites exatos entram (o decimal sem fração vale como inteiro).")
	assert_eq(query.total_weight, ItemDefsLoader.MAX_NUMBER + 5, "O peso total soma o peso de CADA instância (0 + 1.000.000 + 1 + 4), não o da definição.")
	assert_eq(_module.validate().size(), 0, str(_module.validate()))
	var capped: CharacterModule = _extra_module(_item_catalog, 8)
	assert_true(capped.on_load(_save_with([_record(4), _record(5)])).ok, "4 + 4 = 8: o limite exato passa.")
	var over: Result = capped.on_load(_save_with([_record(4), _record(5), _record(6, 60, 50, 1)]))
	assert_eq(over.code, CharacterModule.CODE_INVALID_SAVE, "Um a mais (9 com capacidade 8) é recusado.")
	assert_string_contains(over.message, "capacidade")
	assert_eq(capped.peek_inventory(1).items.size(), 2, "E a carga recusada deixou o estado como estava.")


func test_the_same_item_in_two_actors_is_refused_by_the_load_and_pointed_out_by_validate() -> void:
	var actor: int = _spawn()
	_create(actor, SWORD, 50)
	var before: Dictionary = _module.serialize()
	var shared: Dictionary = {"characters": {"1": _entry([_record(8), _record(9)]), "2": _entry([_record(10)]), "3": _entry([_record(11), _record(9)])}}
	var refused: Result = _module.on_load(shared)
	assert_eq(refused.code, CharacterModule.CODE_INVALID_SAVE)
	assert_string_contains(refused.message, "ator 3", "O ator que repete o item.")
	assert_string_contains(refused.message, "item 9")
	assert_string_contains(refused.message, "ator 1", "E quem já o tinha.")
	assert_false(refused.message.contains("ator 2"), "O ator 2 está certo e não é citado: %s" % refused.message)
	assert_eq(_module.serialize(), before, "Carga recusada não altera o estado.")
	# O mesmo problema no estado em memória, com dois atores repetindo itens de um terceiro.
	var valid: Dictionary = {"characters": {"1": _entry([_record(8), _record(9)]), "2": _entry([_record(10)]), "3": _entry([_record(11)])}}
	assert_true(_module.on_load(valid).ok)
	assert_eq(_module.validate().size(), 0, "Sem repetição, nada a apontar.")
	_module._characters[2].items[8] = ItemInstance.new(8, SWORD, 60, 50, 4)
	_module._characters[3].items[9] = ItemInstance.new(9, SWORD, 60, 50, 4)
	var problems: Array[String] = _module.validate()
	assert_eq(problems.size(), 2, str(problems))
	if problems.size() == 2:
		assert_string_contains(problems[0], "personagem 2")
		assert_string_contains(problems[0], "item 8")
		assert_string_contains(problems[0], "ator 1", "Aponta quem já tinha o item.")
		assert_string_contains(problems[1], "personagem 3")
		assert_string_contains(problems[1], "item 9")
		assert_string_contains(problems[1], "ator 1")


func test_validate_points_out_the_same_item_problems_the_load_refuses() -> void:
	var actor: int = _spawn()
	_create(actor, SWORD, 50)
	assert_eq(_module.validate().size(), 0, "Item legítimo: nada a apontar.")
	var top: int = _def(SWORD).durability_max
	var big: int = ItemDefsLoader.MAX_NUMBER
	# [qualidade, durabilidade, peso, definição, marca de origem, aceito?]
	var rows: Array[Array] = [
		[0, 50, 4, SWORD, 0, false], [101, 50, 4, SWORD, 0, false], [-1, 50, 4, SWORD, 0, false], [50, -1, 4, SWORD, 0, false], [50, top + 1, 4, SWORD, 0, false],
		[50, 50, -1, SWORD, 0, false], [50, 50, big + 1, SWORD, 0, false], [50, 50, 4, "item_wand", 0, false], [50, 50, 4, SWORD, -1, false],
		[1, 0, 0, SWORD, 0, true], [100, top, big, SWORD, 0, true], [50, 50, 4, SWORD, 12, true],
	]
	for row: Array in rows:
		# A mesma instância pelo save e, depois, posta à força no estado: os dois veredictos têm de coincidir.
		var accepted: bool = _module.on_load(_save_with([_record(9, row[0], row[1], row[2], row[3], row[4])])).ok
		assert_eq(accepted, row[5], "Save com %s." % [row])
		_module._characters[actor].items.clear()
		_module._characters[actor].items[9] = ItemInstance.new(9, row[3], row[0], row[1], row[2], row[4])
		var problems: Array[String] = _module.validate()
		assert_eq(problems.is_empty(), row[5], "validate() com %s: %s" % [row, problems])
		if not row[5] and not problems.is_empty():
			assert_string_contains(problems[0], "personagem %d" % actor)
			assert_string_contains(problems[0], "item 9")
	# Peso total acima da capacidade: só o ator que passa dela é apontado.
	var capped: CharacterModule = _extra_module(_item_catalog, 8)
	var light_actor: int = _spawn_in(capped)
	var heavy_actor: int = _spawn_in(capped)
	capped._characters[light_actor].items[20] = ItemInstance.new(20, SWORD, 60, 50, 4)
	capped._characters[light_actor].items[21] = ItemInstance.new(21, SWORD, 60, 50, 4)
	for item_id: int in [30, 31, 32]:
		capped._characters[heavy_actor].items[item_id] = ItemInstance.new(item_id, SWORD, 60, 50, 4)
	var over: Array[String] = capped.validate()
	assert_eq(over.size(), 1, str(over))
	if over.size() == 1:
		assert_string_contains(over[0], "personagem %d" % heavy_actor)
		assert_string_contains(over[0], "capacidade")


func test_on_load_names_the_wrong_actor_and_the_first_wrong_item_in_sorted_order() -> void:
	var save: Dictionary = {"characters": {"1": _entry([_record(4)]), "2": _entry([_record(9, 0)])}}
	var refused: Result = _module.on_load(save)
	assert_false(refused.ok, "O ator 2 tem uma qualidade 0.")
	assert_string_contains(refused.message, "ator 2")
	assert_string_contains(refused.message, "item 9")
	assert_false(refused.message.contains("ator 1"), "O ator 1 está certo e não é citado: %s" % refused.message)
	# Dois itens errados no mesmo ator, escritos na ordem inversa: vale o de menor item_id.
	var both: Result = _module.on_load(_save_with([_record(9, 0), _record(3, 101)]))
	assert_false(both.ok)
	assert_string_contains(both.message, "item 3", "A mensagem cita o item 3, o primeiro em ordem crescente: %s" % both.message)
	assert_false(both.message.contains("item 9"), both.message)


func test_validate_covers_every_actor_and_lists_problems_by_actor_then_item_in_order() -> void:
	var first: int = _spawn()
	var second: int = _spawn()
	# Estado corrompido à força (o on_load nunca o aceitaria); os itens do ator 2 entram na ordem inversa de propósito.
	_module._characters[second].items[20] = ItemInstance.new(20, SWORD, 0, 50, 4)
	_module._characters[second].items[12] = ItemInstance.new(12, SWORD, 0, 50, 4)
	_module._characters[first].items[30] = ItemInstance.new(30, SWORD, 101, 50, 4)
	var problems: Array[String] = _module.validate()
	assert_eq(problems.size(), 3, str(problems))
	if problems.size() == 3:
		assert_string_contains(problems[0], "personagem %d" % first)
		assert_string_contains(problems[0], "item 30")
		assert_string_contains(problems[1], "personagem %d" % second)
		assert_string_contains(problems[1], "item 12", "Do ator 2, o item 12 vem antes do 20.")
		assert_string_contains(problems[2], "personagem %d" % second)
		assert_string_contains(problems[2], "item 20")


func test_debug_summary_does_not_change_with_items() -> void:
	var actor: int = _spawn()
	_create(actor, SWORD, 50)
	var summary: Dictionary = _module.debug_summary()
	assert_eq(summary.keys(), ["count", "actor_ids", "terrain_ready"])
	assert_eq([summary["count"], summary["actor_ids"].size(), summary["terrain_ready"]], [1, 1, true])
