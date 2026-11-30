extends GutTest
## LW-148 parte 2b: o save do equipamento no `CharacterModule` (docs/modules/character.md, E7): a chave opcional `equipped` de cada ator, o `on_load` e o `validate()` pela MESMA régua (`EquipmentRule.problems_of`), sempre com DOIS atores (o 1 sempre correto: um defeito só no ator 2 não pode passar nem ser atribuído ao 1). O jogo novo, sem nada equipado, tem de serializar e entrar no hash EXATAMENTE como antes da parte 2b. Usa os DADOS REAIS de `data/character`; os comandos e os eventos estão em `test_character_equipment.gd`.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const SAVED_POSITION: Array = [1.0, 2.0, 3.0]
const SAVED_YAW: float = 0.5

var _skill_catalog: SkillDefsLoader.LoadResult
var _item_catalog: ItemDefsLoader.LoadResult
var _module: CharacterModule
var _world: World
var _extra_worlds: Array[World] = []


## O módulo de ANTES da parte 2b, só no que importa ao hash: devolve o dicionário antigo escrito à mão.
class LegacyCharacter:
	extends SimModule

	func serialize() -> Dictionary:
		return {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}}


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
func _world_for(module: SimModule, ids: IdGenerator) -> World:
	var world: World = _make_world(module, ids)
	_extra_worlds.append(world)
	return world


## Um módulo à parte (sem o catálogo de itens se `items` for nulo), já num mundo próprio.
func _extra_module(items: ItemDefsLoader.LoadResult) -> CharacterModule:
	var module: CharacterModule = CharacterModule.new(_load_terrain(), _skill_catalog, items)
	_world_for(module, IdGenerator.new())
	return module


func _spawn() -> int:
	var spawned: SpawnResult = _module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


func _create(actor_id: int, def_id: String) -> int:
	var created: ItemCreateResult = _module.request_create_item(actor_id, def_id, 60)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


## Onde a instância está segundo a consulta de `module`: o slot, texto vazio no inventário ou "<ausente>".
func _slot_in(module: CharacterModule, actor_id: int, item_id: int) -> String:
	for view: ItemView in module.peek_inventory(actor_id).items:
		if view.item_id == item_id:
			return view.equipped_slot
	return "<ausente>"


## Tudo que a consulta mostra de um ator, em lista comparável: o peso total e, por instância, a durabilidade e o lugar.
func _digest(query: CharacterInventoryQuery) -> Array:
	var rows: Array = [query.result.ok, query.total_weight]
	for view: ItemView in query.items:
		rows.append([view.item_id, view.def_id, view.durability, view.equipped_slot])
	return rows


## Um registro de item como o save o grava (qualidade 60, durabilidade 50, peso 4, sem marca de origem).
func _record(item_id: int, def_id: String = SWORD) -> Dictionary:
	return {"item_id": item_id, "def_id": def_id, "quality": 60, "durability": 50, "weight": 4, "origin_owner_id": 0}


## O registro de um ator no save: posição, orientação, os itens e, se houver, as chaves extras (por exemplo `equipped`).
func _entry(items: Array, extra: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"position": SAVED_POSITION, "yaw": SAVED_YAW, "items": items}
	entry.merge(extra)
	return entry


## O save de dois atores: o 1 sempre correto (a espada 8, equipada) e o 2 com a espada 20 e a armadura leve 21 e o `equipped` dado.
func _save_two(equipped_of_second: Variant) -> Dictionary:
	return {"characters": {"1": _entry([_record(8)], {"equipped": {"weapon": 8}}), "2": _entry([_record(20), _record(21, LIGHT)], {"equipped": equipped_of_second})}}


func test_a_new_game_without_equipment_serializes_and_hashes_exactly_as_before() -> void:
	var actor: int = _spawn()
	assert_true(_module.report_position(actor, Vector3(2.0, 3.0, 4.0), 0.75).ok)
	var legacy: Dictionary = {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}}
	# Pedidos recusados e consultas não deixam rastro: o dicionário continua o de antes.
	assert_false(_module.request_equip(actor, 5).ok)
	assert_false(_module.request_unequip(actor, "weapon").ok)
	assert_false(_module.request_unequip(actor, "shield").ok)
	assert_false(_module.request_wear_item(actor, 5, 1).result.ok)
	assert_true(_module.peek_inventory(actor).result.ok)
	assert_eq(_module.serialize(), legacy, "O dicionário de antes da parte 2b, escrito à mão.")
	assert_eq(JSON.stringify(_module.serialize(), "", true, true), JSON.stringify(legacy, "", true, true), "Byte a byte.")
	var ids: IdGenerator = IdGenerator.new()
	ids.next_id()
	var legacy_world: World = _world_for(LegacyCharacter.new(), ids)
	assert_eq(_world.state_hash(), legacy_world.state_hash(), "O hash do mundo é o de um módulo que ainda grava só o formato antigo.")
	# Só itens soltos: a chave nova não existe. Equipar a cria; desequipar a tira e devolve o hash de antes.
	var sword: int = _create(actor, SWORD)
	var loose: Dictionary = _module.serialize()["characters"]["1"]
	assert_true(loose.has("items") and not loose.has("equipped"), "Só itens soltos: sem a chave `equipped`.")
	var hashes: Array = [_world.state_hash()]
	var loose_save: Dictionary = _module.serialize()
	assert_true(_module.request_equip(actor, sword).ok)
	var worn: Dictionary = _module.serialize()["characters"]["1"]
	assert_eq(worn["equipped"], {"weapon": sword}, "Equipada, a chave existe: {slot: item_id}.")
	hashes.append(_world.state_hash())
	assert_ne(hashes[0], hashes[1], "Equipar muda o hash: o equipamento é estado.")
	assert_true(_module.request_unequip(actor, "weapon").ok)
	assert_false(_module.serialize()["characters"]["1"].has("equipped"), "Sem item equipado a chave some (nada de `equipped` vazio).")
	assert_eq(_module.serialize(), loose_save, "E o save volta ao de antes de equipar.")


func test_save_round_trip_through_json_keeps_the_equipment_a_broken_item_and_the_sorted_order() -> void:
	var first: int = _spawn()
	var second: int = _spawn()
	var sword: int = _create(first, SWORD)
	var light: int = _create(first, LIGHT)
	var heavy: int = _create(second, HEAVY)
	var blade: int = _create(second, SWORD)
	for pair: Array in [[first, sword], [first, light], [second, heavy]]:
		assert_true(_module.request_equip(pair[0], pair[1]).ok)
	assert_true(_module.request_wear_item(first, sword, 1000).result.ok, "O quebrado equipado também vai e volta pelo save.")
	var saved: Dictionary = _module.serialize()
	assert_eq(saved["characters"][str(first)]["equipped"].keys(), ["armor", "weapon"], "Em ordem crescente do nome do slot.")
	assert_eq(saved["characters"][str(first)]["equipped"], {"armor": light, "weapon": sword})
	assert_eq(saved["characters"][str(second)]["equipped"], {"armor": heavy}, "O ator 2 só equipou a armadura; a espada ficou solta.")
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(saved, "", true, true))
	var fresh: CharacterModule = _extra_module(_item_catalog)
	var loaded: Result = fresh.on_load(parsed)
	assert_true(loaded.ok, loaded.message)
	assert_eq(fresh.serialize(), saved, "A ida e volta devolve o mesmo save.")
	for actor: int in [first, second]:
		assert_eq(_digest(fresh.peek_inventory(actor)), _digest(_module.peek_inventory(actor)), "A consulta de cada ator volta igual.")
	assert_eq([_slot_in(fresh, first, sword), _slot_in(fresh, second, heavy), _slot_in(fresh, second, blade)], ["weapon", "armor", ""], "Cada item no lugar de antes.")
	assert_eq(fresh.validate().size(), 0, str(fresh.validate()))


func test_a_save_from_before_the_equipment_loads_and_serializes_back_unchanged() -> void:
	var old_save: Dictionary = {"characters": {"1": _entry([_record(8), _record(9, LIGHT)]), "2": _entry([_record(20)])}}
	var loaded: Result = _module.on_load(old_save)
	assert_true(loaded.ok, loaded.message)
	assert_eq(_module.serialize(), old_save, "Sem a chave, volta sem a chave.")
	assert_eq([_slot_in(_module, 1, 8), _slot_in(_module, 1, 9), _slot_in(_module, 2, 20)], ["", "", ""], "Nada vem equipado.")
	assert_true(_module.request_equip(1, 8).ok, "O ator carregado já pode equipar.")
	# `equipped: {}` e o decimal sem fração valem; `{}` não volta a ser gravado.
	var tolerant: Dictionary = {"characters": {"1": _entry([_record(8)], {"equipped": {}}), "2": _entry([_record(20)], {"equipped": {"weapon": 20.0}})}}
	assert_true(_module.on_load(tolerant).ok)
	assert_eq([_slot_in(_module, 1, 8), _slot_in(_module, 2, 20)], ["", "weapon"])
	assert_false(_module.serialize()["characters"]["1"].has("equipped"), "`{}` não volta a ser gravado.")
	assert_eq(_module.serialize()["characters"]["2"]["equipped"], {"weapon": 20})


func test_on_load_rejects_invalid_equipment_naming_the_actor_and_the_slot_and_keeps_the_state() -> void:
	assert_true(_module.on_load(_save_two({"weapon": 20})).ok)
	var before: Dictionary = _module.serialize()
	# [o `equipped` do ator 2, o que a mensagem tem de citar]
	var cases: Array[Array] = [
		[5, "equipped"], [[], "equipped"], ["x", "equipped"], [null, "equipped"],
		[{"weapon": "20"}, "slot 'weapon'"], [{"weapon": 20.5}, "slot 'weapon'"], [{"weapon": null}, "slot 'weapon'"], [{"weapon": [20]}, "slot 'weapon'"], [{"weapon": NAN}, "slot 'weapon'"], [{"weapon": 1.0e300}, "slot 'weapon'"],
		[{"shield": 20}, "slot 'shield'"], [{"": 20}, "slot ''"], [{"Weapon": 20}, "slot 'Weapon'"],
		[{"weapon": 999}, "item 999"], [{"weapon": 0}, "item 0"], [{"weapon": -20}, "item -20"],
		[{"weapon": 8}, "outro dono"], [{"armor": 8}, "outro dono"],
		[{"armor": 20}, "outro slot"], [{"weapon": 21}, "outro slot"], [{"weapon": 20, "armor": 20}, "outro slot"],
	]
	for row: Array in cases:
		var refused: Result = _module.on_load(_save_two(row[0]))
		assert_false(refused.ok, "Deveria recusar %s." % [row])
		assert_eq(refused.code, CharacterModule.CODE_INVALID_SAVE, str(row))
		assert_string_contains(refused.message, "ator 2", "A mensagem aponta o ator com o defeito: %s" % [row])
		assert_false(refused.message.contains("ator 1"), "O ator 1 está certo e não é citado: %s" % refused.message)
		assert_string_contains(refused.message, row[1], "A mensagem aponta o problema: %s" % [row])
	assert_eq(_module.serialize(), before, "Carga recusada não altera o estado.")
	# Dois slots errados no mesmo ator: vale o primeiro em ordem crescente do nome do slot (armor antes de weapon).
	var both: Result = _module.on_load(_save_two({"weapon": 999, "armor": 8}))
	assert_string_contains(both.message, "slot 'armor'", "Cita o primeiro slot em ordem crescente: %s" % both.message)
	assert_false(both.message.contains("slot 'weapon'"), both.message)
	assert_eq(_module.serialize(), before)


func test_validate_points_out_the_same_equipment_problems_the_load_refuses_for_the_second_actor() -> void:
	# [o `equipped` do ator 2, aceito?]: o mesmo veredito pelo save e pelo estado posto à força; o defeito só no ator 2.
	var rows: Array[Array] = [
		[{"weapon": 20}, true], [{"weapon": 20, "armor": 21}, true], [{}, true],
		[{"shield": 20}, false], [{"weapon": 999}, false], [{"weapon": 8}, false], [{"armor": 8}, false], [{"armor": 20}, false], [{"weapon": 21}, false], [{"weapon": 20, "armor": 20}, false],
	]
	for row: Array in rows:
		var accepted: bool = _module.on_load(_save_two(row[0])).ok
		assert_eq(accepted, row[1], "Save com %s." % [row])
		assert_true(_module.on_load(_save_two({})).ok)
		var injected: Dictionary = row[0]
		var equipped: Dictionary[String, int] = _module._characters[2].equipped
		for slot: String in injected:
			equipped[slot] = int(injected[slot])
		var problems: Array[String] = _module.validate()
		assert_eq(problems.is_empty(), row[1], "validate() com %s: %s" % [row, problems])
		if not row[1] and not problems.is_empty():
			assert_string_contains(problems[0], "personagem 2", "O problema é do ator 2.")
			assert_false(problems[0].contains("personagem 1"), problems[0])


func test_validate_covers_every_actor_and_lists_equipment_problems_by_actor_then_slot_in_order() -> void:
	assert_true(_module.on_load(_save_two({"weapon": 20})).ok)
	assert_eq(_module.validate().size(), 0, str(_module.validate()))
	# Estado corrompido à força (o on_load nunca o aceitaria): o ator 1 com um slot que não existe e o ator 2 com o item do ator 1 numa armadura.
	_module._characters[1].equipped["shield"] = 8
	_module._characters[2].equipped["armor"] = 8
	var problems: Array[String] = _module.validate()
	assert_eq(problems.size(), 2, str(problems))
	if problems.size() == 2:
		assert_string_contains(problems[0], "personagem 1")
		assert_string_contains(problems[0], "slot 'shield'")
		assert_string_contains(problems[1], "personagem 2")
		assert_string_contains(problems[1], "slot 'armor'")
		assert_string_contains(problems[1], "item 8")
		assert_string_contains(problems[1], "outro dono", "Item do ator 1 no slot do ator 2.")
	# A espada do ator 2 em dois slots: a de armadura é de outro slot e o mesmo item aparece duas vezes (um item, um lugar).
	_module._characters[1].equipped.erase("shield")
	_module._characters[2].equipped["armor"] = 20
	var twice: Array[String] = _module.validate()
	assert_eq(twice.size(), 2, str(twice))
	if twice.size() == 2:
		assert_string_contains(twice[0], "personagem 2")
		assert_string_contains(twice[0], "outro slot")
		assert_string_contains(twice[1], "personagem 2")
		assert_string_contains(twice[1], "dois slots")
		assert_string_contains(twice[1], "item 20")


func test_validate_lists_the_slots_of_one_actor_in_ascending_order_whatever_the_insertion_order() -> void:
	assert_true(_module.on_load(_save_two({"weapon": 20})).ok)
	# Dois slots com defeito no MESMO ator, inseridos na ordem inversa do alfabeto (weapon e depois armor): a lista vem em ordem crescente do nome do slot.
	_module._characters[2].equipped.clear()
	_module._characters[2].equipped["weapon"] = 8
	_module._characters[2].equipped["armor"] = 9
	var problems: Array[String] = _module.validate()
	assert_eq(problems.size(), 2, str(problems))
	if problems.size() == 2:
		assert_string_contains(problems[0], "slot 'armor'", "armor vem antes de weapon.")
		assert_string_contains(problems[0], "item 9")
		assert_string_contains(problems[1], "slot 'weapon'")
		assert_string_contains(problems[1], "item 8")


func test_a_module_without_the_item_catalog_refuses_the_equipped_key_and_debug_summary_does_not_change() -> void:
	var bare: CharacterModule = _extra_module(null)
	var refused: Result = bare.on_load({"characters": {"1": {"position": SAVED_POSITION, "yaw": SAVED_YAW, "equipped": {}}}})
	assert_eq(refused.code, CharacterModule.CODE_INVALID_SAVE, "Sem catálogo não há como conferir: recusa a chave `equipped`.")
	assert_string_contains(refused.message, "indisponíveis")
	assert_string_contains(refused.message, "ator 1")
	var actor: int = _spawn()
	var sword: int = _create(actor, SWORD)
	var summary: Dictionary = _module.debug_summary()
	assert_true(_module.request_equip(actor, sword).ok)
	assert_eq(_module.debug_summary(), summary, "O resumo de depuração não muda com o equipamento.")
