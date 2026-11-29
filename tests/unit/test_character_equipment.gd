extends GutTest
## LW-148 parte 2b: equipar, desequipar e desgastar os itens do `CharacterModule` (docs/modules/character.md, E2 e E7) e os eventos `ItemEquipped` e `ItemBroken`. Usa os DADOS REAIS de `data/character` (espada, armadura leve e armadura pesada) e sempre DOIS atores, para o item de um nunca valer para o outro. O save, o `on_load` e o `validate()` do equipamento ficam em `test_character_equipment_save.gd`.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"

var _skill_catalog: SkillDefsLoader.LoadResult
var _item_catalog: ItemDefsLoader.LoadResult
var _module: CharacterModule
var _world: World
var _bus: EventBus
var _equipped: Array[ItemEquipped] = []
var _broken: Array[ItemBroken] = []
var _extra_worlds: Array[World] = []


func _load_terrain() -> TerrainData:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.terrain


func before_each() -> void:
	_skill_catalog = SkillDefsLoader.load_dir()
	_item_catalog = ItemDefsLoader.load_dir()
	assert_true(_item_catalog.result.ok, _item_catalog.result.message)
	_module = CharacterModule.new(_load_terrain(), _skill_catalog, _item_catalog)
	var clock: SimClock = SimClock.new()
	_bus = EventBus.new(clock)
	_world = World.new(SimContext.new(clock, _bus, WorldRng.new(3), IdGenerator.new()))
	assert_true(_world.register_module("character", _module).ok)
	_world.setup()
	_bus.subscribe("ItemEquipped", func(event: SimEvent) -> void: _equipped.append(event as ItemEquipped))
	_bus.subscribe("ItemBroken", func(event: SimEvent) -> void: _broken.append(event as ItemBroken))
	_equipped.clear()
	_broken.clear()
	_extra_worlds.clear()


func after_each() -> void:
	_world.teardown()
	for extra: World in _extra_worlds:
		extra.teardown()


## Um módulo à parte (sem o catálogo de itens se `items` for nulo), já registrado num mundo próprio com `setup()`.
func _extra_module(items: ItemDefsLoader.LoadResult) -> CharacterModule:
	var module: CharacterModule = CharacterModule.new(_load_terrain(), _skill_catalog, items)
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), IdGenerator.new()))
	assert_true(world.register_module("character", module).ok)
	world.setup()
	_extra_worlds.append(world)
	return module


func _spawn() -> int:
	var spawned: SpawnResult = _module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


func _create(actor_id: int, def_id: String) -> int:
	var created: ItemCreateResult = _module.request_create_item(actor_id, def_id, 60)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


## Onde a instância está segundo a consulta: o slot, texto vazio no inventário ou "<ausente>" se o ator não a tem.
func _slot_of(actor_id: int, item_id: int) -> String:
	for view: ItemView in _module.peek_inventory(actor_id).items:
		if view.item_id == item_id:
			return view.equipped_slot
	return "<ausente>"


func _durability_of(actor_id: int, item_id: int) -> int:
	for view: ItemView in _module.peek_inventory(actor_id).items:
		if view.item_id == item_id:
			return view.durability
	return -1


## Entrega os eventos e devolve os `ItemEquipped` que chegaram desde a última chamada, como [item, ator, slot].
func _take_equipped() -> Array:
	_bus.dispatch()
	var rows: Array = []
	for event: ItemEquipped in _equipped:
		rows.append([event.item_id, event.actor_id, event.slot])
	_equipped.clear()
	return rows


## Entrega os eventos e devolve os `ItemBroken` que chegaram desde a última chamada, como [item, dono].
func _take_broken() -> Array:
	_bus.dispatch()
	var rows: Array = []
	for event: ItemBroken in _broken:
		rows.append([event.item_id, event.owner_id])
	_broken.clear()
	return rows


func test_equip_puts_each_item_in_the_slot_of_its_definition_and_publishes_one_event_each() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var sword: int = _create(actor, SWORD)
	var armor: int = _create(actor, LIGHT)
	var foreign: int = _create(other, SWORD)
	var weight: int = _module.peek_inventory(actor).total_weight
	var equipped: Result = _module.request_equip(actor, sword)
	assert_true(equipped.ok, equipped.message)
	assert_eq([_slot_of(actor, sword), _slot_of(actor, armor), _slot_of(other, foreign)], ["weapon", "", ""], "A espada vai para a arma; o resto fica no inventário.")
	assert_true(_module.request_equip(actor, armor).ok)
	assert_eq([_slot_of(actor, sword), _slot_of(actor, armor), _slot_of(other, foreign)], ["weapon", "armor", ""], "A armadura vai para o slot da armadura: o slot vem da definição.")
	var query: CharacterInventoryQuery = _module.peek_inventory(actor)
	assert_eq([query.items.size(), query.total_weight], [2, weight], "Equipar não tira do inventário nem muda o peso.")
	assert_eq(_take_equipped(), [[sword, actor, "weapon"], [armor, actor, "armor"]], "Um evento por item equipado, com item, ator e slot.")


func test_equip_in_an_occupied_slot_swaps_and_the_old_item_stays_in_the_inventory() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var light: int = _create(actor, LIGHT)
	var heavy: int = _create(actor, HEAVY)
	var theirs: int = _create(other, LIGHT)
	assert_true(_module.request_equip(other, theirs).ok)
	assert_true(_module.request_equip(actor, light).ok)
	var weight: int = _module.peek_inventory(actor).total_weight
	var swapped: Result = _module.request_equip(actor, heavy)
	assert_true(swapped.ok, "Com o slot ocupado há troca [PROPOSTA], não recusa: %s" % swapped.message)
	assert_eq([_slot_of(actor, light), _slot_of(actor, heavy), _slot_of(other, theirs)], ["", "armor", "armor"], "O antigo volta ao inventário, o novo ocupa o slot e o outro ator não é tocado.")
	var query: CharacterInventoryQuery = _module.peek_inventory(actor)
	assert_eq([query.items.size(), query.total_weight], [2, weight], "A troca não perde o item antigo: o peso total é o dos dois, antes e depois.")
	assert_true(_module.request_equip(actor, light).ok, "E a troca volta.")
	assert_eq([_slot_of(actor, light), _slot_of(actor, heavy)], ["armor", ""])
	assert_eq(_take_equipped(), [[theirs, other, "armor"], [light, actor, "armor"], [heavy, actor, "armor"], [light, actor, "armor"]], "Cada troca é UM evento, o do item novo.")


func test_equipping_what_is_already_equipped_is_a_success_without_effect_and_without_event() -> void:
	var actor: int = _spawn()
	var sword: int = _create(actor, SWORD)
	assert_true(_module.request_equip(actor, sword).ok)
	assert_eq(_take_equipped().size(), 1, "O primeiro pedido equipa de fato.")
	var before: Dictionary = _module.serialize()
	var again: Result = _module.request_equip(actor, sword)
	assert_true(again.ok, again.message)
	assert_eq(_module.serialize(), before, "Nada mudou.")
	assert_eq(_take_equipped(), [], "Sem mudança, sem evento.")


func test_equip_refuses_bad_requests_with_the_right_code_and_changes_nothing() -> void:
	var first: int = _spawn()
	var second: int = _spawn()
	var sword: int = _create(first, SWORD)
	var armor: int = _create(second, LIGHT)
	assert_true(_module.request_equip(second, armor).ok)
	_take_equipped()
	var before: Dictionary = _module.serialize()
	# [ator, item, código esperado]: o item do outro ator (inclusive o que ele já equipou), item que não existe e ator que não existe.
	var cases: Array[Array] = [
		[first, armor, CharacterModule.CODE_ITEM_NOT_HERE], [second, sword, CharacterModule.CODE_ITEM_NOT_HERE],
		[first, 9999, CharacterModule.CODE_ITEM_NOT_HERE], [first, 0, CharacterModule.CODE_ITEM_NOT_HERE], [first, -1, CharacterModule.CODE_ITEM_NOT_HERE],
		[9999, sword, CharacterModule.CODE_UNKNOWN_ACTOR], [0, sword, CharacterModule.CODE_UNKNOWN_ACTOR],
	]
	for row: Array in cases:
		var refused: Result = _module.request_equip(row[0], row[1])
		assert_false(refused.ok, "Deveria recusar %s." % [row])
		assert_eq(refused.code, row[2], str(row))
	assert_eq(_module.serialize(), before, "Recusa não altera o estado.")
	assert_eq(_take_equipped(), [], "Nem publica evento.")


func test_equipment_commands_refuse_a_module_without_setup_and_one_without_the_item_catalog() -> void:
	var without_setup: CharacterModule = CharacterModule.new(_load_terrain(), _skill_catalog, _item_catalog)
	assert_eq(without_setup.request_equip(1, 5).code, CharacterModule.CODE_NOT_READY)
	assert_eq(without_setup.request_unequip(1, "weapon").code, CharacterModule.CODE_NOT_READY)
	assert_eq(without_setup.request_wear_item(1, 5, 1).result.code, CharacterModule.CODE_NOT_READY)
	var bare: CharacterModule = _extra_module(null)
	var spawned: SpawnResult = bare.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	var results: Array[Result] = [bare.request_equip(spawned.actor_id, 5), bare.request_unequip(spawned.actor_id, "weapon"), bare.request_wear_item(spawned.actor_id, 5, 1).result]
	for refused: Result in results:
		assert_eq(refused.code, CharacterModule.CODE_INVALID_VALUE, refused.message)
		assert_string_contains(refused.message, "indisponíveis")


func test_a_broken_item_does_not_equip_and_a_broken_equipped_one_stays_put_but_cannot_be_equipped_again() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var sword: int = _create(actor, SWORD)
	var spare: int = _create(actor, SWORD)
	var theirs: int = _create(other, SWORD)
	assert_true(_module.request_equip(actor, sword).ok)
	assert_true(_module.request_equip(other, theirs).ok)
	_take_equipped()
	var weight: int = _module.peek_inventory(actor).total_weight
	assert_true(_module.request_wear_item(actor, sword, 1000).result.ok)
	assert_true(_module.request_wear_item(actor, spare, 1000).result.ok)
	assert_eq([_slot_of(actor, sword), _durability_of(actor, sword), _module.peek_inventory(actor).total_weight], ["weapon", 0, weight], "O quebrado equipado continua equipado e mantém o peso.")
	var again: Result = _module.request_equip(actor, sword)
	assert_eq(again.code, CharacterModule.CODE_INVALID_VALUE, "O quebrado que já está equipado também não 'equipa de novo'.")
	assert_string_contains(again.message, "inoperante")
	var loose: Result = _module.request_equip(actor, spare)
	assert_eq(loose.code, CharacterModule.CODE_INVALID_VALUE, "O quebrado solto não equipa.")
	assert_string_contains(loose.message, "inoperante")
	assert_eq([_slot_of(actor, sword), _slot_of(actor, spare), _slot_of(other, theirs)], ["weapon", "", "weapon"], "A recusa não trocou nada (nem o slot do outro ator).")
	assert_eq(_take_equipped(), [], "Recusa não publica evento.")
	assert_true(_module.request_unequip(actor, "weapon").ok, "O quebrado equipado pode ser desequipado.")
	assert_eq([_slot_of(actor, sword), _module.peek_inventory(actor).items.size()], ["", 2], "E continua no inventário (não é destruído).")
	assert_eq(_module.request_equip(actor, sword).code, CharacterModule.CODE_INVALID_VALUE, "Depois de desequipado continua sem equipar.")


func test_unequip_gives_the_item_back_to_the_inventory_without_an_event_and_without_touching_the_other_actor() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var sword: int = _create(actor, SWORD)
	var foreign: int = _create(other, SWORD)
	assert_true(_module.request_equip(actor, sword).ok)
	assert_true(_module.request_equip(other, foreign).ok)
	_take_equipped()
	var weight: int = _module.peek_inventory(actor).total_weight
	var unequipped: Result = _module.request_unequip(actor, "weapon")
	assert_true(unequipped.ok, unequipped.message)
	var query: CharacterInventoryQuery = _module.peek_inventory(actor)
	assert_eq([_slot_of(actor, sword), query.items.size(), query.total_weight], ["", 1, weight], "Volta ao inventário: continua com o ator, com o mesmo peso.")
	assert_eq(_slot_of(other, foreign), "weapon", "O slot do outro ator não muda.")
	assert_eq(_take_equipped(), [], "Desequipar não publica evento (o contrato não cataloga um).")
	assert_eq(_module.request_unequip(actor, "weapon").code, CharacterModule.CODE_ITEM_NOT_HERE, "Agora o slot está vazio.")
	assert_true(_module.request_equip(actor, sword).ok, "O item nunca saiu do jogo: equipa de novo.")
	assert_eq(_take_equipped(), [[sword, actor, "weapon"]])


func test_unequip_refuses_bad_slots_and_empty_slots_and_changes_nothing() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var sword: int = _create(actor, SWORD)
	assert_true(_module.request_equip(actor, sword).ok)
	_take_equipped()
	var before: Dictionary = _module.serialize()
	# [ator, slot, código esperado]: slot que não existe (inclusive a grafia errada), slot válido e vazio, slot do outro ator e ator inexistente.
	var cases: Array[Array] = [
		[actor, "shield", CharacterModule.CODE_SLOT_INVALID], [actor, "", CharacterModule.CODE_SLOT_INVALID], [actor, "Weapon", CharacterModule.CODE_SLOT_INVALID], [actor, " weapon", CharacterModule.CODE_SLOT_INVALID],
		[actor, "armor", CharacterModule.CODE_ITEM_NOT_HERE], [other, "weapon", CharacterModule.CODE_ITEM_NOT_HERE],
		[9999, "weapon", CharacterModule.CODE_UNKNOWN_ACTOR],
	]
	for row: Array in cases:
		var refused: Result = _module.request_unequip(row[0], row[1])
		assert_false(refused.ok, "Deveria recusar %s." % [row])
		assert_eq(refused.code, row[2], str(row))
	assert_eq(_module.serialize(), before, "Recusa não altera o estado.")
	assert_eq(_slot_of(actor, sword), "weapon", "A espada continua equipada.")
	assert_eq(_take_equipped(), [])


func test_wear_goes_down_to_zero_and_publishes_item_broken_exactly_once() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var sword: int = _create(actor, SWORD)
	var spare: int = _create(actor, SWORD)
	var theirs: int = _create(other, SWORD)
	var full: int = _durability_of(actor, sword)
	assert_gt(full, 30, "Os dados dão folga para o teste.")
	assert_true(_module.request_equip(actor, sword).ok)
	var weight: int = _module.peek_inventory(actor).total_weight
	var first: ItemWearResult = _module.request_wear_item(actor, sword, 30)
	assert_true(first.result.ok, first.result.message)
	assert_eq([first.durability, first.broken], [full - 30, false], "Desgaste que não zera só faz descer.")
	assert_eq([_durability_of(actor, sword), _durability_of(actor, spare), _durability_of(other, theirs)], [full - 30, full, full], "Só o item desgastado muda (os outros, do mesmo ator ou não, ficam como estavam).")
	assert_eq(_take_broken(), [], "Ainda não quebrou.")
	var one: ItemWearResult = _module.request_wear_item(other, theirs, 1)
	assert_eq([one.result.ok, one.durability, one.broken], [true, full - 1, false], "O menor desgaste válido é 1 (e vale para o item solto de outro ator).")
	var last: ItemWearResult = _module.request_wear_item(actor, sword, full)
	assert_eq([last.result.ok, last.durability, last.broken], [true, 0, true], "Mais do que resta: para em zero (o excesso se perde) e quebra.")
	assert_eq(_take_broken(), [[sword, actor]], "ItemBroken com o item e o dono, UMA vez.")
	var more: ItemWearResult = _module.request_wear_item(actor, sword, 5)
	assert_eq([more.result.ok, more.durability, more.broken], [true, 0, false], "Desgastar o que já está em zero é sucesso sem efeito.")
	assert_eq(_take_broken(), [], "E não publica de novo.")
	var query: CharacterInventoryQuery = _module.peek_inventory(actor)
	assert_eq([query.items.size(), query.total_weight, _slot_of(actor, sword)], [2, weight, "weapon"], "O quebrado não é destruído: continua no inventário, equipado, com o peso.")
	var exact: ItemWearResult = _module.request_wear_item(actor, spare, full)
	assert_eq([exact.durability, exact.broken], [0, true], "O desgaste que cai exatamente em zero também quebra (item solto).")
	assert_eq(_take_broken(), [[spare, actor]], "Um evento só para o outro item.")


func test_wear_refuses_bad_requests_with_the_right_code_and_changes_nothing() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var sword: int = _create(actor, SWORD)
	var foreign: int = _create(other, SWORD)
	var before: Dictionary = _module.serialize()
	# [ator, item, desgaste, código esperado]: item do outro ator, item que não existe, ator inexistente e desgaste menor que 1.
	var cases: Array[Array] = [
		[actor, foreign, 5, CharacterModule.CODE_ITEM_NOT_HERE], [other, sword, 5, CharacterModule.CODE_ITEM_NOT_HERE], [actor, 9999, 5, CharacterModule.CODE_ITEM_NOT_HERE],
		[9999, sword, 5, CharacterModule.CODE_UNKNOWN_ACTOR],
		[actor, sword, 0, CharacterModule.CODE_INVALID_VALUE], [actor, sword, -1, CharacterModule.CODE_INVALID_VALUE], [actor, sword, -100, CharacterModule.CODE_INVALID_VALUE],
	]
	for row: Array in cases:
		var worn: ItemWearResult = _module.request_wear_item(row[0], row[1], row[2])
		assert_false(worn.result.ok, "Deveria recusar %s." % [row])
		assert_eq(worn.result.code, row[3], str(row))
	assert_eq(_module.serialize(), before, "Recusa não altera o estado (nem a durabilidade).")
	assert_eq(_take_broken(), [], "Nem publica evento.")


func test_peek_inventory_shows_where_each_item_is_in_ascending_order() -> void:
	var actor: int = _spawn()
	var sword: int = _create(actor, SWORD)
	var light: int = _create(actor, LIGHT)
	var heavy: int = _create(actor, HEAVY)
	assert_true(_module.request_equip(actor, sword).ok)
	assert_true(_module.request_equip(actor, heavy).ok)
	var rows: Array = []
	for view: ItemView in _module.peek_inventory(actor).items:
		rows.append([view.item_id, view.equipped_slot])
	assert_eq(rows, [[sword, "weapon"], [light, ""], [heavy, "armor"]], "Em ordem crescente de item_id, cada um com o seu lugar.")
	assert_true(_module.request_unequip(actor, "weapon").ok)
	assert_eq([_slot_of(actor, sword), _slot_of(actor, heavy)], ["", "armor"], "Desequipado a espada, só ela volta a vazio.")
