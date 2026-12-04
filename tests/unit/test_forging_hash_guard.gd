extends GutTest
## LW-148 T3: a GUARDA do jogo novo (DEC-175; docs/modules/character.md, E10): com o catálogo de receitas carregado e nenhuma receita ensinada, o `serialize` e o `state_hash` do `character` são os de antes da fabricação, byte a byte; `learned_recipes` só aparece depois do primeiro ensino; o marco nunca é salvo; criar e desfazer uma instância devolve o estado do personagem. Nenhum valor de referência é regravado: o dicionário "de antes" é escrito à mão.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const FORGING: String = "forging"
const SWORD: String = "item_sword"
const LIGHT: String = "forge_armor_light"
const PROFESSIONAL: int = 25

var _skills: SkillDefsLoader.LoadResult
var _items: ItemDefsLoader.LoadResult
var _recipes: ForgeRecipeLoader.LoadResult
var _tiers: ForgeTierLoader.LoadResult
var _module: CharacterModule
var _world: World
var _worlds: Array[World] = []


## O módulo de antes da fabricação, só no que importa ao hash: devolve o dicionário antigo escrito à mão.
class LegacyCharacter:
	extends SimModule

	func serialize() -> Dictionary:
		return {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}}


func before_each() -> void:
	_skills = SkillDefsLoader.load_dir(DATA_DIR)
	_items = ItemDefsLoader.load_dir(DATA_DIR)
	_recipes = ForgeRecipeLoader.load_dir(DATA_DIR)
	_tiers = ForgeTierLoader.load_dir(DATA_DIR)
	assert_true(_skills.result.ok and _items.result.ok and _recipes.result.ok and _tiers.result.ok, "Os dados reais carregam.")
	_worlds.clear()
	_build(true)


func after_each() -> void:
	for world: World in _worlds:
		world.teardown()


## Monta o módulo num mundo próprio; `with_forge` falso é o módulo de antes da fabricação (sem os leitores da T1).
func _build(with_forge: bool) -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	if with_forge:
		_module = CharacterModule.new(terrain.terrain, _skills, _items, CharacterModule.NO_CAPACITY, null, null, _recipes, _tiers)
	else:
		_module = CharacterModule.new(terrain.terrain, _skills, _items)
	var clock: SimClock = SimClock.new()
	_world = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), IdGenerator.new()))
	assert_true(_world.register_module("character", _module).ok)
	_world.setup()
	_worlds.append(_world)


## O mundo com o módulo de antes, que já gastou o mesmo ID de personagem.
func _legacy_world() -> World:
	var clock: SimClock = SimClock.new()
	var ids: IdGenerator = IdGenerator.new()
	ids.next_id()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), ids))
	assert_true(world.register_module("character", LegacyCharacter.new()).ok)
	world.setup()
	_worlds.append(world)
	return world


func _spawn() -> int:
	var spawned: SpawnResult = _module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


func _entry(actor_id: int) -> Dictionary:
	var characters: Dictionary = _module.serialize()["characters"]
	var entry: Dictionary = characters[str(actor_id)]
	return entry


## O ator no estado de antes: na posição e na orientação da fixture, sem habilidade, item nem receita.
func _legacy_actor() -> int:
	var actor: int = _spawn()
	assert_true(_module.report_position(actor, Vector3(2.0, 3.0, 4.0), 0.75).ok)
	return actor


func test_a_new_game_serializes_and_hashes_as_before() -> void:
	var actor: int = _legacy_actor()
	var legacy: Dictionary = {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}}
	# Consultas e pedidos recusados não deixam rastro: o dicionário continua o de antes.
	assert_true(_module.peek_recipes(actor).result.ok)
	assert_true(_module.peek_craft_plan(actor, "forge_sword").result.ok)
	assert_false(_module.peek_craft_plan(actor, LIGHT).result.ok)
	assert_true(_module.peek_can_create_forged_item(actor, SWORD, 0).ok)
	assert_false(_module.request_learn_recipe(actor, "forge_sword").ok)
	assert_false(_module.request_retract_forged_item(actor, 99).ok)
	assert_false(_module.request_record_forging_use(actor, "item_nothing").ok)
	assert_eq(_module.serialize(), legacy, "O dicionário de antes da fabricação, escrito à mão.")
	assert_eq(JSON.stringify(_module.serialize(), "", true, true), JSON.stringify(legacy, "", true, true), "Byte a byte.")
	assert_eq(_world.state_hash(), _legacy_world().state_hash(), "O hash do mundo é o de um módulo que ainda grava só o formato antigo.")


func test_the_module_without_the_recipe_catalog_serializes_and_hashes_as_before() -> void:
	_build(false)
	_legacy_actor()
	assert_eq(_module.serialize(), {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}})
	assert_eq(_world.state_hash(), _legacy_world().state_hash())


func test_learned_recipes_appear_only_after_the_first_teaching() -> void:
	var actor: int = _legacy_actor()
	var hash_before: String = _world.state_hash()
	assert_false(_entry(actor).has("learned_recipes"), "Jogo novo: nenhuma chave.")
	assert_true(_module.request_learn_recipe(actor, LIGHT).ok)
	assert_eq(_entry(actor)["learned_recipes"], [LIGHT], "Depois do primeiro ensino a chave aparece.")
	assert_ne(_world.state_hash(), hash_before, "A receita ensinada é estado: o hash muda.")


func test_the_milestone_is_never_saved() -> void:
	var actor: int = _legacy_actor()
	var save: Dictionary = _module.serialize()
	var characters: Dictionary = save["characters"]
	var entry: Dictionary = characters[str(actor)]
	entry["skills"] = {FORGING: {"level": PROFESSIONAL, "points": 0}}
	assert_true(_module.on_load(save).ok)
	assert_eq(_module.peek_recipes(actor).recipes[1].known_by, "milestone", "A leve vale pelo patamar.")
	var keys: Array = _entry(actor).keys()
	keys.sort()
	assert_eq(keys, ["position", "skills", "yaw"], "O marco é derivado do nível: só `skills` vai para o save.")


func test_a_save_with_taught_recipes_round_trips_with_the_same_hash() -> void:
	var actor: int = _legacy_actor()
	assert_true(_module.request_learn_recipe(actor, LIGHT).ok)
	var saved: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	var loaded: Result = _module.on_load(saved)
	assert_true(loaded.ok, loaded.message)
	assert_eq(_module.serialize(), saved, "Ida e volta sem perda.")
	assert_eq(_world.state_hash(), hash_before, "O hash é o mesmo antes e depois de salvar e carregar.")


func test_a_save_from_before_the_forging_loads_and_serializes_back_unchanged() -> void:
	var old_save: Dictionary = {"characters": {"1": {"position": [1.0, 2.0, 3.0], "yaw": 0.5}, "2": {"position": [4.0, 5.0, 6.0], "yaw": 1.0}}}
	var loaded: Result = _module.on_load(old_save)
	assert_true(loaded.ok, loaded.message)
	assert_eq(_module.serialize(), old_save, "Sem a chave, volta sem a chave.")
	assert_true(_module.request_learn_recipe(1, LIGHT).ok, "O ator carregado já pode aprender.")


func test_creating_and_retracting_an_instance_restores_the_character_state() -> void:
	var actor: int = _legacy_actor()
	var before: Dictionary = _module.serialize()
	var created: ForgedItemResult = _module.request_create_forged_item(actor, SWORD)
	assert_true(created.result.ok, created.result.message)
	assert_ne(_module.serialize(), before, "A instância é estado.")
	assert_true(_module.request_retract_forged_item(actor, created.item_id).ok)
	assert_eq(_module.serialize(), before, "Desfeita a criação, o personagem é o de antes (só o contador de IDs seguiu em frente).")
