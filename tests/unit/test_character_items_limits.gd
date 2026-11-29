extends GutTest
## LW-148 parte 2a: os limites que a revisão independente achou sem teste: a capacidade ZERO é uma capacidade real no `on_load` e no `validate()`; os limites exatos do `item_id` e da marca de origem; e o dono citado quando o item repetido não é do ator 1. Usa os dados reais de `data/character`.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const SWORD: String = "item_sword"
const SAVED_POSITION: Array = [1.0, 2.0, 3.0]
const SAVED_YAW: float = 0.5

var _world: World


## Um módulo com os catálogos reais, a capacidade dada e um mundo próprio (um por teste).
func _module_with(capacity: int) -> CharacterModule:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	var items: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir()
	assert_true(items.result.ok, items.result.message)
	var module: CharacterModule = CharacterModule.new(terrain.terrain, SkillDefsLoader.load_dir(), items, capacity)
	var clock: SimClock = SimClock.new()
	_world = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), IdGenerator.new()))
	assert_true(_world.register_module("character", module).ok)
	_world.setup()
	return module


func after_each() -> void:
	if _world != null:
		_world.teardown()
		_world = null


func _record(item_id: int, weight: int = 4, origin: int = 0) -> Dictionary:
	return {"item_id": item_id, "def_id": SWORD, "quality": 60, "durability": 50, "weight": weight, "origin_owner_id": origin}


func _entry(items: Variant) -> Dictionary:
	return {"position": SAVED_POSITION, "yaw": SAVED_YAW, "items": items}


func _save(entries: Dictionary) -> Dictionary:
	return {"characters": entries}


func test_a_capacity_of_zero_is_a_real_limit_for_the_load_and_for_validate() -> void:
	var module: CharacterModule = _module_with(0)
	var before: Dictionary = module.serialize()
	var heavy: Result = module.on_load(_save({"1": _entry([_record(5, 4)])}))
	assert_eq(heavy.code, CharacterModule.CODE_INVALID_SAVE, "Peso 4 com capacidade 0 não cabe.")
	assert_string_contains(heavy.message, "capacidade")
	assert_eq(module.serialize(), before, "Carga recusada não altera o estado.")
	assert_true(module.on_load(_save({"1": _entry([_record(5, 0)])})).ok, "Peso 0 cabe na capacidade 0 (limite exato).")
	assert_eq(module.validate().size(), 0, str(module.validate()))
	# Estado corrompido à força (o on_load nunca o aceitaria): peso 4 com capacidade 0.
	module._characters[1].items[6] = ItemInstance.new(6, SWORD, 60, 50, 4)
	var problems: Array[String] = module.validate()
	assert_eq(problems.size(), 1, str(problems))
	if problems.size() == 1:
		assert_string_contains(problems[0], "personagem 1")
		assert_string_contains(problems[0], "capacidade")


func test_the_upper_and_lower_limits_of_the_item_id_and_of_the_origin_mark_are_exact() -> void:
	var module: CharacterModule = _module_with(-1)
	var top: int = IdGenerator.MAX_ID
	assert_true(module.on_load(_save({"1": _entry([_record(top)])})).ok, "O maior ID válido serve.")
	assert_true(module.on_load(_save({"1": _entry([_record(IdGenerator.FIRST_ID)])})).ok, "O menor ID válido serve.")
	assert_true(module.on_load(_save({"1": _entry([_record(7, 4, top)])})).ok, "A marca de origem no maior ID serve.")
	assert_true(module.on_load(_save({"1": _entry([_record(7, 4, 0)])})).ok, "A marca de origem 0 (sem marca) serve.")
	var before: Dictionary = module.serialize()
	var cases: Array[Array] = [
		[top + 1, 0, "ID fora da faixa"], [IdGenerator.FIRST_ID - 1, 0, "ID fora da faixa"],
		[7, top + 1, "marca de origem"], [7, -1, "marca de origem"],
	]
	for bad: Array in cases:
		var refused: Result = module.on_load(_save({"1": _entry([_record(bad[0], 4, bad[1])])}))
		assert_eq(refused.code, CharacterModule.CODE_INVALID_SAVE, str(bad))
		assert_string_contains(refused.message, bad[2], str(bad))
		assert_eq(module.serialize(), before, "Carga recusada não altera o estado: %s" % [bad])
	# O mesmo veredicto no estado em memória.
	module._characters[1].items[7] = ItemInstance.new(top + 1, SWORD, 60, 50, 4)
	module._characters[1].items[8] = ItemInstance.new(8, SWORD, 60, 50, 4, top + 1)
	var problems: Array[String] = module.validate()
	assert_eq(problems.size(), 2, str(problems))


func test_the_repeated_item_cites_the_real_first_owner_and_not_always_actor_1() -> void:
	var module: CharacterModule = _module_with(-1)
	var before: Dictionary = module.serialize()
	var shared: Dictionary = _save({"1": _entry([_record(8)]), "2": _entry([_record(9)]), "3": _entry([_record(10), _record(9)])})
	var refused: Result = module.on_load(shared)
	assert_eq(refused.code, CharacterModule.CODE_INVALID_SAVE)
	assert_string_contains(refused.message, "ator 3", "Quem repete o item.")
	assert_string_contains(refused.message, "item 9")
	assert_string_contains(refused.message, "com o ator 2", "Quem já o tinha é o ator 2, não o 1.")
	assert_eq(module.serialize(), before, "Carga recusada não altera o estado.")
	# O mesmo no estado em memória: o ator 3 recebe à força um item que o ator 2 já tem.
	assert_true(module.on_load(_save({"1": _entry([_record(8)]), "2": _entry([_record(9)]), "3": _entry([_record(10)])})).ok)
	module._characters[3].items[9] = ItemInstance.new(9, SWORD, 60, 50, 4)
	var problems: Array[String] = module.validate()
	assert_eq(problems.size(), 1, str(problems))
	if problems.size() == 1:
		assert_string_contains(problems[0], "personagem 3")
		assert_string_contains(problems[0], "com o ator 2", "Aponta o ator 2 como quem já tinha o item.")
