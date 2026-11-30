extends GutTest
## LW-149b (docs/modules/character.md, E6): o save da ORIGEM e o jogo COMO ANTES. A chave `origin` do ator é opcional (só existe com origem); um módulo sem os catálogos novos nasce, salva e entra no hash EXATAMENTE como antes (sem comparar com hash fixo: o módulo antigo é escrito à mão); o save de antes da LW-149b carrega e salva igual; a ida e a volta pelo JSON guarda origem, kit e ordem; `on_load` recusa a origem ruim sem mudar o estado e o `validate()` aponta o mesmo. Mesmos dados e terreno de teste de `test_character_spawn.gd`.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const ORIGIN_FIELD: String = "origin_field"
const ORIGIN_CITY: String = "origin_city"
const ORIGIN_ROAD: String = "origin_road"
const SWORD: String = "item_sword"
## Os locais das três origens, DENTRO do mapa de 8 x 6 m do terreno de teste.
const PLACE_POSITIONS: Dictionary = {"a_home_01": Vector3(1.0, 14.0, 1.0), "b_market_01": Vector3(5.0, 14.0, 3.0), "b_rest_01": Vector3(7.0, 14.0, 5.0)}

var _terrain: TerrainData
var _skills: SkillDefsLoader.LoadResult
var _items: ItemDefsLoader.LoadResult
var _origins: OriginDefsLoader.LoadResult
var _kit: StartingKitLoader.LoadResult
var _worlds: Array[World] = []


## O módulo de ANTES da LW-149b, só no que importa ao hash: devolve o dicionário antigo escrito à mão.
class LegacyCharacter:
	extends SimModule

	var _saved: Dictionary

	func _init(saved: Dictionary) -> void:
		_saved = saved

	func serialize() -> Dictionary:
		return _saved


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	_skills = SkillDefsLoader.load_dir()
	_items = ItemDefsLoader.load_dir()
	var places: Array[Place] = []
	for place_id: String in PLACE_POSITIONS:
		places.append(Place.new(place_id, "a", "home", PLACE_POSITIONS[place_id], 1))
	_origins = OriginDefsLoader.load_dir(DATA_DIR, places)
	assert_true(_origins.result.ok, _origins.result.message)
	var item_ids: Array[String] = []
	for def: ItemDef in _items.items:
		item_ids.append(def.id)
	_kit = StartingKitLoader.load_dir(DATA_DIR, item_ids)
	assert_true(_kit.result.ok, _kit.result.message)


func after_each() -> void:
	for world: World in _worlds:
		world.teardown()
	_worlds.clear()


## O módulo com todos os catálogos (habilidades, itens, origens e kit); o `old_module` é o de antes (só habilidades e itens); o `bare_module`, o do início (só o terreno).
func _real_module() -> CharacterModule:
	return CharacterModule.new(_terrain, _skills, _items, CharacterModule.NO_CAPACITY, _origins, _kit)


func _old_module() -> CharacterModule:
	return CharacterModule.new(_terrain, _skills, _items)


func _mount(module: SimModule) -> World:
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), IdGenerator.new()))
	assert_true(world.register_module("character", module).ok)
	world.setup()
	_worlds.append(world)
	return world


## Faz o contador de IDs de `world` ser o de `other`: o hash do mundo inclui o contador, e dois mundos que gastaram IDs diferentes nunca teriam o mesmo hash.
func _copy_ids(world: World, other: World) -> void:
	var copied: Result = world.context.ids.on_load(other.context.ids.serialize())
	assert_true(copied.ok, copied.message)


## O bloco `character` de ANTES para os ATORES dados (posição do ponto de nascimento do terreno e yaw 0, nada mais).
func _old_block(actors: Array[int]) -> Dictionary:
	var spawn: Vector3 = _terrain.peek_spawn_point()
	var saved: Dictionary = {}
	for actor: int in actors:
		saved[str(actor)] = {"position": [spawn.x, spawn.y, spawn.z], "yaw": CharacterModule.SPAWN_YAW}
	return {"characters": saved}


## O save com `value` na chave `origin` do ator (o resto é o de `good`).
func _with_origin(good: Dictionary, actor: int, value: Variant) -> Dictionary:
	var bad: Dictionary = good.duplicate(true)
	var characters: Dictionary = bad[CharacterModule.KEY_CHARACTERS]
	var entry: Dictionary = characters[str(actor)]
	entry[CharacterModule.KEY_ORIGIN] = value
	return bad


func test_a_module_without_the_new_catalogs_spawns_and_hashes_exactly_as_before() -> void:
	for module: CharacterModule in [_old_module(), CharacterModule.new(_terrain)]:
		var world: World = _mount(module)
		var first: SpawnResult = module.request_spawn()
		var second: SpawnResult = module.request_spawn()
		var actors: Array[int] = [first.actor_id, second.actor_id]
		assert_eq(actors, [IdGenerator.FIRST_ID, IdGenerator.FIRST_ID + 1] as Array[int], "Nenhum ID a mais: um por personagem.")
		assert_true(module.serialize() == _old_block(actors), "O `serialize` é o bloco antigo, byte a byte: sem `origin`, sem `items`.")
		var legacy: World = _mount(LegacyCharacter.new(_old_block(actors)))
		_copy_ids(legacy, world)
		assert_eq(world.state_hash(), legacy.state_hash(), "O hash do mundo é o de um módulo que só grava o formato antigo (com os mesmos IDs gastos).")
		var stored: CharacterQuery = module.peek_character(first.actor_id)
		assert_eq([stored.position, stored.origin_id], [_terrain.peek_spawn_point(), ""], "No ponto de nascimento do terreno, sem origem.")


func test_a_world_without_a_character_saves_and_hashes_as_before_even_with_the_origin_data() -> void:
	var module: CharacterModule = _real_module()
	var world: World = _mount(module)
	assert_true(module.serialize() == {"characters": {}}, "Sem ninguém, o bloco é o de antes.")
	assert_eq(world.state_hash(), _mount(CharacterModule.new(_terrain)).state_hash(), "O hash é o do módulo sem catálogos.")
	assert_true(module.on_load({"characters": {}}).ok, "E o bloco vazio carrega.")


func test_a_save_from_before_the_origins_loads_and_serializes_back_unchanged() -> void:
	var old: CharacterModule = _old_module()
	var old_world: World = _mount(old)
	var actor: int = old.request_spawn().actor_id
	assert_true(old.request_create_item(actor, SWORD, 60).result.ok)
	assert_true(old.request_use_skill(actor, _skills.skills[0].id, 0).result.ok)
	var old_save: Dictionary = old.serialize()
	assert_false(JSON.stringify(old_save).contains("origin\""), "O save de antes não tem a chave `origin`.")
	var current: CharacterModule = _real_module()
	var world: World = _mount(current)
	var loaded: Result = current.on_load(old_save)
	assert_true(loaded.ok, loaded.message)
	assert_true(current.serialize() == old_save, "Carregar e salvar devolve o mesmo bloco (sem `origin`).")
	assert_eq([current.peek_character(actor).origin_id, current.validate()], ["", [] as Array[String]], "Sem origem e sem problema.")
	_copy_ids(world, old_world)
	assert_eq(world.state_hash(), old_world.state_hash(), "O hash do mundo carregado é o do mundo de antes (com os mesmos IDs gastos).")


func test_the_origin_and_the_kit_survive_a_json_round_trip_in_the_same_order() -> void:
	var module: CharacterModule = _real_module()
	var world: World = _mount(module)
	var first: int = module.request_spawn(ORIGIN_CITY).actor_id
	var second: int = module.request_spawn(ORIGIN_ROAD).actor_id
	assert_true(module.request_use_skill(second, _skills.skills[0].id, 0).result.ok)
	var saved: Dictionary = module.serialize()
	var entry: Dictionary = (saved[CharacterModule.KEY_CHARACTERS] as Dictionary)[str(first)]
	assert_eq(entry[CharacterModule.KEY_ORIGIN], ORIGIN_CITY, "O save guarda a origem do ator.")
	# Variant: o que o JSON devolve (decimais no lugar de inteiros); o módulo confere o tipo.
	var parsed: Variant = JSON.parse_string(JSON.stringify(saved))
	var restored: CharacterModule = _real_module()
	var restored_world: World = _mount(restored)
	var loaded: Result = restored.on_load(parsed as Dictionary)
	assert_true(loaded.ok, loaded.message)
	assert_true(restored.serialize() == saved, "Ida e volta devolvem o mesmo bloco.")
	_copy_ids(restored_world, world)
	assert_eq(restored_world.state_hash(), world.state_hash(), "O hash do mundo é o mesmo (com os mesmos IDs gastos).")
	assert_eq((restored.serialize()[CharacterModule.KEY_CHARACTERS] as Dictionary).keys(), [str(first), str(second)], "Os atores seguem em ordem crescente.")
	for actor: int in [first, second]:
		var before: CharacterQuery = module.peek_character(actor)
		var after: CharacterQuery = restored.peek_character(actor)
		assert_eq([after.origin_id, after.position, after.yaw], [before.origin_id, before.position, before.yaw], "Ator %d: origem e posição." % actor)
		assert_eq(restored.peek_inventory(actor).items.map(func(view: ItemView) -> int: return view.item_id), module.peek_inventory(actor).items.map(func(view: ItemView) -> int: return view.item_id), "Ator %d: os itens do kit, na mesma ordem." % actor)
	assert_eq(restored.validate(), [] as Array[String], "O jogo carregado está limpo.")


func test_a_save_with_a_bad_origin_is_refused_whole_and_the_state_stays() -> void:
	var module: CharacterModule = _real_module()
	var world: World = _mount(module)
	var actor: int = module.request_spawn(ORIGIN_FIELD).actor_id
	var good: Dictionary = module.serialize()
	var hash_before: String = world.state_hash()
	var cases: Array[Dictionary] = [
		{"label": "origem desconhecida", "value": "origin_nope", "expect": "origem 'origin_nope' desconhecida"},
		{"label": "outro tipo: número", "value": 5, "expect": "texto não vazio"},
		{"label": "outro tipo: lista", "value": ["origin_field"], "expect": "texto não vazio"},
		{"label": "outro tipo: nulo", "value": null, "expect": "texto não vazio"},
		{"label": "texto vazio", "value": "", "expect": "texto vazio"},
	]
	for test_case: Dictionary in cases:
		var label: String = test_case["label"]
		var refused: Result = module.on_load(_with_origin(good, actor, test_case["value"]))
		assert_eq(refused.code, CharacterModule.CODE_INVALID_SAVE, label)
		assert_string_contains(refused.message, "ator %d" % actor, "%s: a mensagem diz o ator." % label)
		assert_string_contains(refused.message, test_case["expect"], label)
		assert_true(module.serialize() == good, "%s: o estado não mudou." % label)
	assert_eq(world.state_hash(), hash_before, "E o hash é o de antes de todas as recusas.")


func test_a_save_with_an_origin_is_refused_by_a_module_without_a_usable_origin_catalog() -> void:
	var source: CharacterModule = _real_module()
	_mount(source)
	var actor: int = source.request_spawn(ORIGIN_ROAD).actor_id
	var with_origin: Dictionary = source.serialize()
	var broken: OriginDefsLoader.LoadResult = OriginDefsLoader.LoadResult.new(Result.failure("X", "origens quebradas"), [] as Array[OriginDef])
	for module: CharacterModule in [_old_module(), CharacterModule.new(_terrain, _skills, _items, CharacterModule.NO_CAPACITY, broken, _kit)]:
		_mount(module)
		var refused: Result = module.on_load(with_origin)
		assert_eq(refused.code, CharacterModule.CODE_INVALID_SAVE, "O módulo sem catálogo que sirva não confere a origem e recusa.")
		assert_string_contains(refused.message, "ator %d" % actor)
		assert_string_contains(refused.message, "origin_road")
		assert_true(module.serialize() == {"characters": {}}, "O estado ficou como estava (sem ninguém).")


func test_validate_points_the_same_origin_problems_in_ascending_actor_order() -> void:
	var module: CharacterModule = _real_module()
	_mount(module)
	var first: int = module.request_spawn(ORIGIN_FIELD).actor_id
	var second: int = module.request_spawn(ORIGIN_CITY).actor_id
	assert_eq(module.validate(), [] as Array[String], "Duas origens do catálogo: limpo.")
	module._characters[second].origin_id = "origin_zzz"
	module._characters[first].origin_id = "origin_nope"
	var problems: Array[String] = module.validate()
	assert_eq(problems.size(), 2, "Um problema por ator, nada além.")
	assert_string_contains(problems[0], "personagem %d" % first, "O menor ator vem primeiro.")
	assert_string_contains(problems[0], "origem 'origin_nope' desconhecida", "O mesmo texto da recusa do `on_load`.")
	assert_string_contains(problems[1], "personagem %d" % second)
	assert_string_contains(problems[1], "origin_zzz")
	var plain: CharacterModule = _old_module()
	_mount(plain)
	var actor: int = plain.request_spawn().actor_id
	assert_eq(plain.validate(), [] as Array[String], "Sem origem não há o que conferir.")
	plain._characters[actor].origin_id = ORIGIN_FIELD
	var unchecked: Array[String] = plain.validate()
	assert_eq(unchecked.size(), 1, "Origem guardada num módulo sem catálogo: um problema.")
	assert_string_contains(unchecked[0], "catálogo de origens")
