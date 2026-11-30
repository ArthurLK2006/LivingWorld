extends GutTest
## LW-149b (docs/modules/character.md, E6): o nascimento APLICA a origem e o kit inicial. Usa os dados REAIS de `data/character` (três origens, o kit de espada e armadura leve, as habilidades e os itens) com locais de teste dentro do mapa pequeno do terreno de teste (os ids são os de `origins.json`). Aqui: as três origens dão estados IGUAIS (só o id da origem e a posição mudam: a origem é só narrativa), o kit (um só, igual em toda origem e para todo ator), a origem inexistente recusada sem gastar ID e o TUDO OU NADA (capacidade, item fora do catálogo, ID esgotado no meio). O save e o jogo como antes estão em `test_character_spawn_save.gd`; a ligação e o jogo real, em `test_character_spawn_wiring.gd`.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const ORIGIN_FIELD: String = "origin_field"
const ORIGIN_CITY: String = "origin_city"
const ORIGIN_ROAD: String = "origin_road"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
## O kit aprovado por Arthur (28/11/2026): espada e armadura leve, qualidade 30, uma de cada; o peso é 4 + 6.
const KIT_QUALITY: int = 30
const KIT_WEIGHT: int = 10
## Os locais das três origens, DENTRO do mapa de 8 x 6 m do terreno de teste.
const PLACE_POSITIONS: Dictionary = {"a_home_01": Vector3(1.0, 14.0, 1.0), "b_market_01": Vector3(5.0, 14.0, 3.0), "b_rest_01": Vector3(7.0, 14.0, 5.0)}

var _terrain: TerrainData
var _skills: SkillDefsLoader.LoadResult
var _items: ItemDefsLoader.LoadResult
var _origins: OriginDefsLoader.LoadResult
var _kit: StartingKitLoader.LoadResult
var _worlds: Array[World] = []


## Entrega os IDs que pedir e depois esgota (devolve NO_ID), sem o `push_error` do gerador real: prova o "tudo ou nada" quando o contador acaba NO MEIO do nascimento.
class IdsThenExhausted:
	extends IdGenerator

	var _left: int

	func _init(count: int) -> void:
		_left = count

	func next_id() -> int:
		if _left <= 0:
			return NO_ID
		_left -= 1
		return super.next_id()


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	_skills = SkillDefsLoader.load_dir()
	_items = ItemDefsLoader.load_dir()
	assert_true(_items.result.ok, _items.result.message)
	var places: Array[Place] = []
	for place_id: String in PLACE_POSITIONS:
		places.append(Place.new(place_id, "a", "home", PLACE_POSITIONS[place_id], 1))
	_origins = OriginDefsLoader.load_dir(DATA_DIR, places)
	assert_true(_origins.result.ok, _origins.result.message)
	_kit = StartingKitLoader.load_dir(DATA_DIR, _item_ids())
	assert_true(_kit.result.ok, _kit.result.message)


func after_each() -> void:
	for world: World in _worlds:
		world.teardown()
	_worlds.clear()


func _item_ids() -> Array[String]:
	var ids: Array[String] = []
	for def: ItemDef in _items.items:
		ids.append(def.id)
	return ids


## O módulo com todos os catálogos reais (habilidades, itens, origens e kit).
func _real_module(capacity: int = CharacterModule.NO_CAPACITY) -> CharacterModule:
	return CharacterModule.new(_terrain, _skills, _items, capacity, _origins, _kit)


func _mount(module: CharacterModule, ids: IdGenerator = null) -> World:
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), IdGenerator.new() if ids == null else ids))
	assert_true(world.register_module("character", module).ok)
	world.setup()
	_worlds.append(world)
	return world


func _kit_from(rows: Array) -> StartingKitLoader.LoadResult:
	var tables: Dictionary[String, Array] = {StartingKitLoader.KIT_TABLE: rows}
	return StartingKitLoader.from_tables(tables, DATA_DIR, ["item_ghost", SWORD, LIGHT])


## O inventário do ator como linhas simples (ordem crescente de `item_id`): tudo que o estado do item diz.
func _rows(module: CharacterModule, actor: int) -> Array:
	var rows: Array = []
	for view: ItemView in module.peek_inventory(actor).items:
		rows.append([view.item_id, view.def_id, view.quality, view.durability, view.weight, view.rarity, view.quality_tier, view.equipped_slot])
	return rows


## Tudo que um ator tem EXCETO a origem e a posição: o `serialize()` com as duas normalizadas, o inventário, o peso e as habilidades (nível, pontos e patamar de TODAS as do catálogo).
func _snapshot(module: CharacterModule, actor: int) -> Dictionary:
	var saved: Dictionary = module.serialize()
	var entry: Dictionary = (saved[CharacterModule.KEY_CHARACTERS] as Dictionary)[str(actor)]
	entry.erase(CharacterModule.KEY_ORIGIN)
	entry[CharacterModule.KEY_POSITION] = []
	var skills: Array = []
	for def: SkillDef in _skills.skills:
		var skill: SkillQuery = module.peek_skill(actor, def.id)
		skills.append([def.id, skill.result.ok, skill.level, skill.points, skill.tier])
	return {"saved": saved, "rows": _rows(module, actor), "weight": module.peek_inventory(actor).total_weight, "skills": skills, "problems": module.validate()}


func test_the_three_origins_give_identical_states_except_the_origin_id_and_the_position() -> void:
	var snapshots: Array[Dictionary] = []
	var expected_places: Dictionary = {ORIGIN_FIELD: "a_home_01", ORIGIN_CITY: "b_market_01", ORIGIN_ROAD: "b_rest_01"}
	for origin_id: String in expected_places:
		var module: CharacterModule = _real_module()
		_mount(module)
		var spawned: SpawnResult = module.request_spawn(origin_id)
		assert_true(spawned.result.ok, spawned.result.message)
		var stored: CharacterQuery = module.peek_character(spawned.actor_id)
		assert_eq([stored.origin_id, stored.position, stored.yaw], [origin_id, PLACE_POSITIONS[expected_places[origin_id]], CharacterModule.SPAWN_YAW], "%s: a origem guardada e o local de partida dela." % origin_id)
		snapshots.append(_snapshot(module, spawned.actor_id))
	assert_eq(snapshots[0], snapshots[1], "campo e cidade: mesmo kit, mesmos níveis, mesmo estado.")
	assert_eq(snapshots[1], snapshots[2], "cidade e estrada: mesmo kit, mesmos níveis, mesmo estado.")
	var skills: Array = snapshots[0]["skills"]
	assert_false(skills.is_empty(), "O catálogo de habilidades tem habilidades (o teste não é vazio).")
	for row: Array in skills:
		assert_eq([row[1], row[2], row[3]], [true, _skills.starting_level, 0], "%s: o nível inicial dos dados, 0 pontos." % row[0])
	assert_eq((snapshots[0]["rows"] as Array).size(), 2, "O kit entrou (o teste não compara inventários vazios).")


func test_the_kit_is_the_same_for_every_actor_in_file_order_and_nothing_is_equipped() -> void:
	var module: CharacterModule = _real_module()
	_mount(module)
	var first: SpawnResult = module.request_spawn(ORIGIN_FIELD)
	var second: SpawnResult = module.request_spawn(ORIGIN_ROAD)
	assert_eq([first.actor_id, second.actor_id], [IdGenerator.FIRST_ID, IdGenerator.FIRST_ID + 3], "Cada nascimento gasta o ator mais as duas instâncias do kit.")
	var seen: Array[int] = []
	for actor: int in [first.actor_id, second.actor_id]:
		var inventory: CharacterInventoryQuery = module.peek_inventory(actor)
		assert_true(inventory.result.ok, inventory.result.message)
		assert_eq(inventory.items.size(), 2, "Espada e armadura leve.")
		assert_eq([inventory.items[0].def_id, inventory.items[1].def_id], [SWORD, LIGHT], "A ordem dos IDs é a do arquivo.")
		assert_eq([inventory.items[0].item_id, inventory.items[1].item_id], [actor + 1, actor + 2], "IDs novos, um depois do outro.")
		for view: ItemView in inventory.items:
			var def: ItemDef = _items.items.filter(func(candidate: ItemDef) -> bool: return candidate.id == view.def_id)[0]
			assert_eq([view.quality, view.equipped_slot, view.durability, view.weight], [KIT_QUALITY, "", def.durability_max, def.weight], "%s: qualidade do kit, sem equipar, durabilidade e peso da definição." % view.def_id)
			assert_false(seen.has(view.item_id), "O item %d está em UM lugar só." % view.item_id)
			seen.append(view.item_id)
		assert_eq(inventory.total_weight, KIT_WEIGHT, "Peso total do kit.")
	assert_eq(module.validate(), [] as Array[String], "Dois atores com kit: o `validate` limpo.")


func test_a_kit_line_with_a_count_gives_that_many_separate_instances_once() -> void:
	var kit: StartingKitLoader.LoadResult = _kit_from([{"id": "kit__item_sword", "item_def_id": SWORD, "count": 3, "quality": 55}])
	assert_true(kit.result.ok, kit.result.message)
	var module: CharacterModule = CharacterModule.new(_terrain, _skills, _items, CharacterModule.NO_CAPACITY, _origins, kit)
	_mount(module)
	var actor: int = module.request_spawn("").actor_id
	assert_eq(_rows(module, actor).map(func(row: Array) -> Array: return [row[0] - actor, row[1], row[2]]), [[1, SWORD, 55], [2, SWORD, 55], [3, SWORD, 55]], "Três instâncias separadas, uma vez cada.")


func test_an_empty_origin_means_the_first_origin_of_the_file_and_a_module_without_origins_keeps_the_terrain_point() -> void:
	var module: CharacterModule = _real_module()
	_mount(module)
	var first: OriginDef = _origins.origins[0]
	var spawned: SpawnResult = module.request_spawn()
	var stored: CharacterQuery = module.peek_character(spawned.actor_id)
	assert_eq([stored.origin_id, stored.position], [first.id, first.start_position], "Vazia = a PRIMEIRA origem do arquivo, na posição dela.")
	var plain: CharacterModule = CharacterModule.new(_terrain, _skills, _items, CharacterModule.NO_CAPACITY, null, _kit)
	_mount(plain)
	var refused: SpawnResult = plain.request_spawn(ORIGIN_FIELD)
	assert_eq([refused.result.code, refused.actor_id], [CharacterModule.CODE_ORIGIN_UNKNOWN, IdGenerator.NO_ID], "Origem não vazia sem catálogo é recusada.")
	var at_terrain: SpawnResult = plain.request_spawn()
	var found: CharacterQuery = plain.peek_character(at_terrain.actor_id)
	assert_eq([at_terrain.actor_id, found.position, found.origin_id, _rows(plain, at_terrain.actor_id).size()], [IdGenerator.FIRST_ID, _terrain.peek_spawn_point(), "", 2], "Sem catálogo de origens: o ponto de nascimento do terreno, sem origem, e o kit entra do mesmo jeito (o recusado não gastou ID).")


func test_an_unknown_origin_is_refused_without_actor_item_id_or_state_change() -> void:
	var module: CharacterModule = _real_module()
	var world: World = _mount(module)
	var twin: CharacterModule = _real_module()
	_mount(twin)
	var hash_before: String = world.state_hash()
	var ids_before: Dictionary = world.context.ids.serialize()
	for wrong: String in ["origin_nope", "Origin_Field", "ORIGIN_CITY", "origin_field ", " origin_road", "origin"]:
		var refused: SpawnResult = module.request_spawn(wrong)
		assert_eq([refused.result.code, refused.actor_id], [CharacterModule.CODE_ORIGIN_UNKNOWN, IdGenerator.NO_ID], "'%s' não é uma origem." % wrong)
		for known: String in [ORIGIN_FIELD, ORIGIN_CITY, ORIGIN_ROAD]:
			assert_string_contains(refused.result.message, known, "A mensagem lista as origens conhecidas.")
	assert_eq(world.state_hash(), hash_before, "O estado é idêntico (o hash do mundo é o de antes).")
	assert_true(world.context.ids.serialize() == ids_before, "Nenhum ID foi gasto.")
	assert_eq(module.debug_summary()["count"], 0, "Nenhum ator nasceu.")
	var next: SpawnResult = module.request_spawn(ORIGIN_FIELD)
	var expected: SpawnResult = twin.request_spawn(ORIGIN_FIELD)
	assert_eq(next.actor_id, expected.actor_id, "O spawn seguinte recebe o ID que receberia sem a falha.")
	assert_eq(_rows(module, next.actor_id), _rows(twin, expected.actor_id), "E os mesmos itens, com os mesmos IDs.")


func test_a_capacity_below_the_kit_weight_refuses_the_spawn_and_the_exact_limit_passes() -> void:
	var tight: CharacterModule = _real_module(KIT_WEIGHT - 1)
	var world: World = _mount(tight)
	var hash_before: String = world.state_hash()
	var ids_before: Dictionary = world.context.ids.serialize()
	var refused: SpawnResult = tight.request_spawn(ORIGIN_CITY)
	assert_eq([refused.result.code, refused.actor_id], [CharacterModule.CODE_TOO_HEAVY, IdGenerator.NO_ID], "Capacidade %d, kit de %d: recusa." % [KIT_WEIGHT - 1, KIT_WEIGHT])
	assert_eq([world.state_hash() == hash_before, world.context.ids.serialize() == ids_before, tight.debug_summary()["count"]], [true, true, 0], "Sem ator, sem item e sem ID gasto.")
	var exact: CharacterModule = _real_module(KIT_WEIGHT)
	_mount(exact)
	var spawned: SpawnResult = exact.request_spawn(ORIGIN_CITY)
	assert_true(spawned.result.ok, "O limite exato (%d) passa: %s" % [KIT_WEIGHT, spawned.result.message])
	var inventory: CharacterInventoryQuery = exact.peek_inventory(spawned.actor_id)
	assert_eq([inventory.total_weight, inventory.capacity, exact.validate()], [KIT_WEIGHT, KIT_WEIGHT, [] as Array[String]], "Carrega exatamente a capacidade.")


func test_the_kit_weight_counts_every_instance_of_a_line_and_the_exact_limit_passes() -> void:
	var two_swords: StartingKitLoader.LoadResult = _kit_from([{"id": "kit__item_sword", "item_def_id": SWORD, "count": 2, "quality": KIT_QUALITY}])
	assert_true(two_swords.result.ok, "O carregador aceita a linha: " + two_swords.result.message)
	var weight: int = 2 * _items.items[_item_ids().find(SWORD)].weight
	var tight: CharacterModule = CharacterModule.new(_terrain, _skills, _items, weight - 1, _origins, two_swords)
	var world: World = _mount(tight)
	var hash_before: String = world.state_hash()
	var ids_before: Dictionary = world.context.ids.serialize()
	var refused: SpawnResult = tight.request_spawn("")
	assert_eq([refused.result.code, refused.actor_id], [CharacterModule.CODE_TOO_HEAVY, IdGenerator.NO_ID], "Duas espadas pesam %d e a capacidade é %d: recusa." % [weight, weight - 1])
	assert_eq([world.state_hash() == hash_before, world.context.ids.serialize() == ids_before, tight.debug_summary()["count"]], [true, true, 0], "Sem ator, sem item e sem ID gasto.")
	var exact: CharacterModule = CharacterModule.new(_terrain, _skills, _items, weight, _origins, two_swords)
	_mount(exact)
	var spawned: SpawnResult = exact.request_spawn("")
	assert_true(spawned.result.ok, "O limite exato (%d) passa: %s" % [weight, spawned.result.message])
	assert_eq([exact.peek_inventory(spawned.actor_id).items.size(), exact.peek_inventory(spawned.actor_id).total_weight], [2, weight], "As duas espadas e o peso das duas.")


func test_a_kit_line_out_of_range_that_the_loader_never_lets_through_is_still_refused_by_the_module() -> void:
	var cases: Dictionary = {
		"quantidade 0": {"id": "kit__item_sword", "item_def_id": SWORD, "count": 0, "quality": KIT_QUALITY},
		"quantidade negativa": {"id": "kit__item_sword", "item_def_id": SWORD, "count": -1, "quality": KIT_QUALITY},
		"qualidade 0": {"id": "kit__item_sword", "item_def_id": SWORD, "count": 1, "quality": 0},
		"qualidade 101": {"id": "kit__item_sword", "item_def_id": SWORD, "count": 1, "quality": 101},
	}
	for label: String in cases:
		var entries: Array[KitEntry] = [KitEntry.new(cases[label])]
		var module: CharacterModule = CharacterModule.new(_terrain, _skills, _items, CharacterModule.NO_CAPACITY, _origins, StartingKitLoader.LoadResult.new(Result.success(), entries))
		var world: World = _mount(module)
		var hash_before: String = world.state_hash()
		var ids_before: Dictionary = world.context.ids.serialize()
		var refused: SpawnResult = module.request_spawn("")
		assert_eq([refused.result.code, refused.actor_id], [CharacterModule.CODE_DATA_INVALID, IdGenerator.NO_ID], "%s: recusado com o código de dados inválidos." % label)
		assert_eq([world.state_hash() == hash_before, world.context.ids.serialize() == ids_before, module.debug_summary()["count"]], [true, true, 0], "%s: nada nasceu e nenhum ID foi gasto." % label)


func test_a_kit_the_item_catalog_cannot_back_is_refused_and_nothing_is_born() -> void:
	var ghost: StartingKitLoader.LoadResult = _kit_from([{"id": "kit__item_ghost", "item_def_id": "item_ghost", "count": 1, "quality": 30}])
	assert_true(ghost.result.ok, "O carregador aceita o item que a lista dada tem: " + ghost.result.message)
	var cases: Dictionary = {
		"item fora do catálogo": CharacterModule.new(_terrain, _skills, _items, CharacterModule.NO_CAPACITY, _origins, ghost),
		"módulo sem catálogo de itens": CharacterModule.new(_terrain, _skills, null, CharacterModule.NO_CAPACITY, _origins, _kit),
		"carga do kit com falha": CharacterModule.new(_terrain, _skills, _items, CharacterModule.NO_CAPACITY, _origins, StartingKitLoader.LoadResult.new(Result.failure("X", "kit quebrado"), [] as Array[KitEntry])),
		"carga das origens com falha": CharacterModule.new(_terrain, _skills, _items, CharacterModule.NO_CAPACITY, OriginDefsLoader.LoadResult.new(Result.failure("X", "origens quebradas"), [] as Array[OriginDef]), _kit),
	}
	for label: String in cases:
		var module: CharacterModule = cases[label]
		var world: World = _mount(module)
		var hash_before: String = world.state_hash()
		var ids_before: Dictionary = world.context.ids.serialize()
		var refused: SpawnResult = module.request_spawn("")
		assert_eq([refused.result.code, refused.actor_id], [CharacterModule.CODE_DATA_INVALID, IdGenerator.NO_ID], "%s: recusado com o código de dados inválidos." % label)
		assert_eq([world.state_hash() == hash_before, world.context.ids.serialize() == ids_before, module.debug_summary()["count"]], [true, true, 0], "%s: nada nasceu e nenhum ID foi gasto." % label)
	assert_string_contains(cases["item fora do catálogo"].request_spawn("").result.message, "item_ghost", "A mensagem diz qual item falta.")


func test_ids_that_run_out_in_the_middle_undo_the_actor_and_its_items() -> void:
	var module: CharacterModule = _real_module()
	_mount(module, IdsThenExhausted.new(2))
	var refused: SpawnResult = module.request_spawn(ORIGIN_FIELD)
	assert_eq([refused.result.code, refused.actor_id], [CharacterModule.CODE_NO_ID, IdGenerator.NO_ID], "O ator e a espada gastaram os dois IDs; a armadura não tem ID.")
	assert_eq([module.serialize(), module.peek_character(IdGenerator.FIRST_ID).result.ok, module.validate()], [{CharacterModule.KEY_CHARACTERS: {}}, false, [] as Array[String]], "Nem o ator nem a espada ficaram.")
	assert_true(module.serialize() == _real_module().serialize(), "O bloco salvo é o de um módulo sem ninguém (os dois IDs gastos não voltam, mas nada ficou).")
