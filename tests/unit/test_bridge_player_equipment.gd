extends GutTest
## LW-148b (PR 1 do inventário; docs/modules/bridge.md, B4): o EQUIPAMENTO e a MOCHILA do jogador pela ponte (`SimBridge.request_equip`, `request_unequip` e `peek_inventory_view`), sem janela, com o `character` e a economia reais.
## A ponte só repassa: cada recusa volta COMO VEIO do `character` (código e mensagem, sem tradução) e sem mudar nada; a troca em slot ocupado deixa a peça de antes na mochila e a resposta diz qual era; a leitura é cópia, não muda estado, é determinística e sobrevive a salvar e carregar. A falta de jogo, de personagem e de economia é de `tests/unit/test_sim_bridge_gap.gd`.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 148
const SETTLEMENT: String = "test_settlement_a"
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const BREAD: String = "bread"
const WOOL: String = "wool"
const UNKNOWN_ID: int = 999999
const NO_ITEM: int = IdGenerator.NO_ID

var _terrain: TerrainData
var _places: Array[Place] = []
var _market_position: Vector3
var _economy_setup: EconomySetup
var _character_setup: CharacterSetup
var _host: SimulationHostNode
var _bridge: SimBridge
var _actor_id: int = 0
var _market_id: int = 0
var _extra_hosts: Array[SimulationHostNode] = []


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	_places = settlements.places
	for place: Place in _places:
		if place.id == MARKET_PLACE_ID:
			_market_position = place.position
	_economy_setup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(_economy_setup.result.ok, _economy_setup.result.message)
	_character_setup = CharacterSetup.from_dir()
	assert_true(_character_setup.result.ok, _character_setup.result.message)


## Um jogo só com o personagem e a economia reais, com o jogador nascido, a conta aberta e JUNTO ao mercado `a_market_01` (para comprar bens).
func before_each() -> void:
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	_bridge = SimBridge.new(_host, _terrain, _places)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok, "O jogador começa junto ao mercado.")
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	_market_id = _host.economy.peek_market_of(SETTLEMENT).market_id


func after_each() -> void:
	for extra: SimulationHostNode in _extra_hosts:
		extra.runner.finish()
		extra.free()
	_extra_hosts.clear()
	_host.runner.finish()
	_host.free()


func _add(def_id: String, quality: int) -> int:
	var created: ItemCreateResult = _host.character.request_create_item(_actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _def(def_id: String) -> ItemDef:
	for def: ItemDef in _character_setup.items.items:
		if def.id == def_id:
			return def
	assert_true(false, "A definição '%s' deveria constar nos dados." % def_id)
	return null


func _view() -> BridgePlayerEquipmentReplies.InventoryViewReply:
	var reply: BridgePlayerEquipmentReplies.InventoryViewReply = _bridge.peek_inventory_view(_actor_id)
	assert_true(reply.result.ok, reply.result.message)
	return reply


func _entry(reply: BridgePlayerEquipmentReplies.InventoryViewReply, item_id: int) -> BridgePlayerEquipmentReplies.InventoryItemEntry:
	for entry: BridgePlayerEquipmentReplies.InventoryItemEntry in reply.items:
		if entry.item_id == item_id:
			return entry
	assert_true(false, "O item %d deveria constar na leitura." % item_id)
	return null


func _ids(reply: BridgePlayerEquipmentReplies.InventoryViewReply) -> Array:
	var ids: Array = []
	for entry: BridgePlayerEquipmentReplies.InventoryItemEntry in reply.items:
		ids.append(entry.item_id)
	return ids


## A leitura achatada em valores simples: serve para comparar duas leituras (e a de um jogo carregado).
func _digest(reply: BridgePlayerEquipmentReplies.InventoryViewReply) -> Array:
	var rows: Array = [reply.result.ok, reply.slots, reply.total_weight, reply.capacity]
	for entry: BridgePlayerEquipmentReplies.InventoryItemEntry in reply.items:
		rows.append([entry.item_id, entry.def_id, entry.name_key, entry.slot, entry.quality, entry.quality_tier, entry.durability, entry.durability_max, entry.weight, entry.rarity, entry.equipped_slot, entry.broken])
	for good: BridgePlayerEquipmentReplies.InventoryGoodEntry in reply.goods:
		rows.append([good.good_id, good.name_key, good.quantity, good.weight])
	return rows


## O estado do personagem e da economia, para provar que recusar e ler não mudam nada.
func _state() -> String:
	return str([_host.character.serialize(), _host.economy.serialize()])


func test_equipping_a_free_slot_says_the_slot_and_that_nothing_was_there() -> void:
	var sword: int = _add(SWORD, 60)
	var reply: BridgePlayerEquipmentReplies.EquipReply = _bridge.request_equip(_actor_id, sword)
	assert_true(reply.result.ok, reply.result.message)
	assert_eq([reply.slot, reply.previous_item_id], [ItemDef.SLOT_WEAPON, NO_ITEM], "Slot livre: a arma vai para `weapon` e não havia peça antes.")
	assert_eq(_entry(_view(), sword).equipped_slot, ItemDef.SLOT_WEAPON)


func test_equipping_over_an_occupied_slot_names_the_old_piece_and_keeps_both_in_the_pack() -> void:
	var first: int = _add(SWORD, 40)
	var second: int = _add(SWORD, 90)
	var armor: int = _add(LIGHT, 60)
	assert_true(_bridge.request_equip(_actor_id, first).result.ok)
	assert_true(_bridge.request_equip(_actor_id, armor).result.ok)
	var before: BridgePlayerEquipmentReplies.InventoryViewReply = _view()
	var swapped: BridgePlayerEquipmentReplies.EquipReply = _bridge.request_equip(_actor_id, second)
	assert_true(swapped.result.ok, swapped.result.message)
	assert_eq([swapped.slot, swapped.previous_item_id], [ItemDef.SLOT_WEAPON, first], "A troca diz o slot e qual peça estava nele.")
	var after: BridgePlayerEquipmentReplies.InventoryViewReply = _view()
	assert_eq([_ids(after), after.total_weight], [_ids(before), before.total_weight], "Nenhuma peça duplicou nem sumiu, e o peso não mudou.")
	assert_eq([_entry(after, first).equipped_slot, _entry(after, second).equipped_slot, _entry(after, armor).equipped_slot], ["", ItemDef.SLOT_WEAPON, ItemDef.SLOT_ARMOR], "A antiga volta à mochila, a nova ocupa o slot e a armadura não se mexe.")
	var again: BridgePlayerEquipmentReplies.EquipReply = _bridge.request_equip(_actor_id, second)
	assert_true(again.result.ok, again.result.message)
	assert_eq([again.slot, again.previous_item_id], [ItemDef.SLOT_WEAPON, second], "Equipar o que já está equipado é sucesso sem efeito: a peça de antes é ela mesma.")
	assert_eq(_digest(_view()), _digest(after), "E nada muda.")


func test_unequipping_returns_the_piece_to_the_pack_and_names_it() -> void:
	var sword: int = _add(SWORD, 60)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	var reply: BridgePlayerEquipmentReplies.EquipReply = _bridge.request_unequip(_actor_id, ItemDef.SLOT_WEAPON)
	assert_true(reply.result.ok, reply.result.message)
	assert_eq([reply.slot, reply.previous_item_id], [ItemDef.SLOT_WEAPON, sword], "O desequipar diz o slot e qual peça voltou à mochila.")
	var view: BridgePlayerEquipmentReplies.InventoryViewReply = _view()
	assert_eq([_ids(view), _entry(view, sword).equipped_slot], [[sword], ""], "A peça continua na mochila, fora do slot.")


## Cada recusa volta como veio (a mesma resposta do `character` chamado direto), com o código real, o slot e a peça de antes, e NADA muda.
func test_every_refusal_comes_back_from_the_character_without_translation() -> void:
	var sword: int = _add(SWORD, 60)
	var broken: int = _add(SWORD, 70)
	var other: int = _host.character.request_spawn().actor_id
	var foreign: int = _host.character.request_create_item(other, SWORD, 60).item_id
	var worn: ItemWearResult = _host.character.request_wear_item(_actor_id, broken, _def(SWORD).durability_max)
	assert_true(worn.result.ok and worn.broken, "A peça quebrada de apoio.")
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	var saved: String = _state()
	var cases: Array[Array] = [
		[_bridge.request_equip(_actor_id, UNKNOWN_ID), _host.character.request_equip(_actor_id, UNKNOWN_ID), CharacterModule.CODE_ITEM_NOT_HERE, "", NO_ITEM],
		[_bridge.request_equip(_actor_id, foreign), _host.character.request_equip(_actor_id, foreign), CharacterModule.CODE_ITEM_NOT_HERE, "", NO_ITEM],
		[_bridge.request_equip(UNKNOWN_ID, sword), _host.character.request_equip(UNKNOWN_ID, sword), CharacterModule.CODE_UNKNOWN_ACTOR, "", NO_ITEM],
		[_bridge.request_equip(_actor_id, broken), _host.character.request_equip(_actor_id, broken), CharacterModule.CODE_INVALID_VALUE, ItemDef.SLOT_WEAPON, sword],
		[_bridge.request_unequip(_actor_id, "head"), _host.character.request_unequip(_actor_id, "head"), CharacterModule.CODE_SLOT_INVALID, "", NO_ITEM],
		[_bridge.request_unequip(_actor_id, ItemDef.SLOT_ARMOR), _host.character.request_unequip(_actor_id, ItemDef.SLOT_ARMOR), CharacterModule.CODE_ITEM_NOT_HERE, ItemDef.SLOT_ARMOR, NO_ITEM],
	]
	for index: int in cases.size():
		var reply: BridgePlayerEquipmentReplies.EquipReply = cases[index][0]
		var direct: Result = cases[index][1]
		assert_false(reply.result.ok, "Caso %d recusa." % index)
		assert_eq([reply.result.code, reply.result.message], [direct.code, direct.message], "Caso %d: código e mensagem do `character`, sem tradução." % index)
		assert_eq([reply.result.code, reply.slot, reply.previous_item_id], [cases[index][2], cases[index][3], cases[index][4]], "Caso %d: o código real, o slot e a peça de antes." % index)
	assert_eq(_state(), saved, "Nenhuma recusa muda o estado.")


func test_the_view_gives_every_field_of_each_piece() -> void:
	var sword: int = _add(SWORD, 60)
	var armor: int = _add(LIGHT, 100)
	var broken: int = _add(HEAVY, 49)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_host.character.request_wear_item(_actor_id, armor, 30).result.ok)
	assert_true(_host.character.request_wear_item(_actor_id, broken, _def(HEAVY).durability_max).result.ok)
	var view: BridgePlayerEquipmentReplies.InventoryViewReply = _view()
	assert_eq(_ids(view), [sword, armor, broken], "Em ordem crescente de `item_id`, a do `character`.")
	var sword_def: ItemDef = _def(SWORD)
	var light_def: ItemDef = _def(LIGHT)
	var heavy_def: ItemDef = _def(HEAVY)
	var rows: Array = []
	for item_id: int in [sword, armor, broken]:
		var entry: BridgePlayerEquipmentReplies.InventoryItemEntry = _entry(view, item_id)
		rows.append([entry.item_id, entry.def_id, entry.name_key, entry.slot, entry.quality, entry.quality_tier, entry.durability, entry.durability_max, entry.weight, entry.rarity, entry.equipped_slot, entry.broken])
	assert_eq(rows, [
		[sword, SWORD, sword_def.name_key, ItemDef.SLOT_WEAPON, 60, "well_made", sword_def.durability_max, sword_def.durability_max, sword_def.weight, ItemDef.RARITY_COMMON, ItemDef.SLOT_WEAPON, false],
		[armor, LIGHT, light_def.name_key, ItemDef.SLOT_ARMOR, 100, "excellent", light_def.durability_max - 30, light_def.durability_max, light_def.weight, ItemDef.RARITY_COMMON, "", false],
		[broken, HEAVY, heavy_def.name_key, ItemDef.SLOT_ARMOR, 49, "common", 0, heavy_def.durability_max, heavy_def.weight, ItemDef.RARITY_COMMON, "", true],
	], "Peça equipada, fora do slot e quebrada: todos os campos, o nome vem da definição e `broken` é a durabilidade zero.")


func test_the_view_has_goods_slots_total_weight_and_capacity() -> void:
	var sword: int = _add(SWORD, 60)
	var heavy: int = _add(HEAVY, 60)
	assert_true(_bridge.request_equip(_actor_id, heavy).result.ok)
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = _bridge.request_trade(_actor_id, _market_id, BREAD, 2, BridgePlayerEconomyReplies.SIDE_BUY)
	assert_true(bought.result.ok, bought.result.message)
	var wool: BridgePlayerEconomyReplies.PlayerTradeReply = _bridge.request_trade(_actor_id, _market_id, WOOL, 1, BridgePlayerEconomyReplies.SIDE_BUY)
	assert_true(wool.result.ok, wool.result.message)
	var view: BridgePlayerEquipmentReplies.InventoryViewReply = _view()
	var owned: BridgePlayerEconomyReplies.PlayerEconomyReply = _bridge.peek_player_economy(_actor_id)
	var expected: Array = []
	for row: Dictionary in owned.goods:
		var good_id: String = str(row["good_id"])
		var quantity: int = int(row["quantity"])
		expected.append([good_id, "good.%s.name" % good_id, quantity, quantity * _host.economy.peek_good(good_id).weight])
	var shown: Array = []
	for good: BridgePlayerEquipmentReplies.InventoryGoodEntry in view.goods:
		shown.append([good.good_id, good.name_key, good.quantity, good.weight])
	assert_eq(shown, expected, "Os bens são os da economia (a mesma leitura do `peek_player_economy`), cada pilha com a chave do nome e o peso TOTAL.")
	assert_true(shown.has([BREAD, "good.bread.name", 2, 2 * _host.economy.peek_good(BREAD).weight]), "O pão comprado: 2 unidades e o peso delas.")
	assert_eq(view.total_weight, _def(SWORD).weight + _def(HEAVY).weight + owned.weight, "O peso total é o das peças (também a equipada) mais o dos bens.")
	assert_eq(view.funds, owned.funds, "O dinheiro é o da conta do jogador, o mesmo do `peek_player_economy`.")
	var categories: Dictionary[String, String] = {}
	for good: BridgePlayerEquipmentReplies.InventoryGoodEntry in view.goods:
		assert_eq(good.category, _host.economy.peek_good(good.good_id).category, "A categoria é a da economia: %s." % good.good_id)
		categories[good.good_id] = good.category
	assert_eq([categories.get(BREAD), categories.get(WOOL)], ["food", "raw_material"], "Cada bem com a categoria dele: o pão é comida, a lã é matéria-prima.")
	assert_eq([view.capacity, _bridge.peek_player_items(_actor_id).capacity], [owned.capacity, owned.capacity], "A capacidade é a do dono na economia, a mesma que o `character` recebe.")
	assert_eq(view.slots, ItemDefsLoader.SLOTS, "A lista de slots: hoje `weapon` e `armor`.")
	assert_eq([_entry(view, sword).equipped_slot, _entry(view, heavy).equipped_slot], ["", ItemDef.SLOT_ARMOR])


func test_reading_changes_nothing_and_two_readings_are_equal() -> void:
	var sword: int = _add(SWORD, 60)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 1, BridgePlayerEconomyReplies.SIDE_BUY).result.ok)
	var saved: String = _state()
	var first: BridgePlayerEquipmentReplies.InventoryViewReply = _view()
	var second: BridgePlayerEquipmentReplies.InventoryViewReply = _view()
	assert_eq(_digest(first), _digest(second), "Duas leituras seguidas dão o mesmo.")
	assert_eq(_state(), saved, "Ler não muda estado nenhum (nem do personagem, nem da economia).")
	first.items.clear()
	first.goods.clear()
	first.slots.clear()
	assert_eq(_digest(_view()), _digest(second), "A resposta é cópia: mexer nela não muda a próxima leitura.")


func test_the_view_fails_clean_for_an_unknown_actor_or_a_player_without_an_account() -> void:
	var walker: int = _host.character.request_spawn().actor_id
	var unknown: BridgePlayerEquipmentReplies.InventoryViewReply = _bridge.peek_inventory_view(UNKNOWN_ID)
	var no_account: BridgePlayerEquipmentReplies.InventoryViewReply = _bridge.peek_inventory_view(walker)
	assert_eq(unknown.result.code, CharacterModule.CODE_UNKNOWN_ACTOR, "Ator que o `character` não conhece: o código dele.")
	assert_eq(no_account.result.code, _bridge.peek_player_economy(walker).result.code, "Sem conta aberta, a falha é a da economia, como em `peek_player_economy`.")
	for failed: BridgePlayerEquipmentReplies.InventoryViewReply in [unknown, no_account]:
		assert_false(failed.result.ok)
		assert_eq([failed.items.size(), failed.goods.size(), failed.slots.size(), failed.total_weight, failed.capacity], [0, 0, 0, 0, 0], "Sem lista parcial nem número velho.")


## Salvar e carregar o jogo real mantém o equipado, e a leitura do jogo carregado é a mesma da de antes.
func test_a_saved_and_loaded_game_keeps_what_is_equipped_and_reads_the_same() -> void:
	var sword: int = _add(SWORD, 60)
	var armor: int = _add(LIGHT, 90)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_bridge.request_equip(_actor_id, armor).result.ok)
	var before: Array = _digest(_view())
	# Salvar exige a fila de eventos vazia: o `capture_game` recusa com eventos publicados e ainda não entregues.
	_host.runner.world.context.events.dispatch()
	var loaded: SimulationHostNode = SimulationHostNode.new()
	_extra_hosts.append(loaded)
	var restored: Result = loaded.load_game(_host.runner.capture_game(), _terrain, [], null, _economy_setup, null, _character_setup)
	assert_true(restored.ok, restored.message)
	var after: BridgePlayerEquipmentReplies.InventoryViewReply = SimBridge.new(loaded, _terrain, _places).peek_inventory_view(_actor_id)
	assert_true(after.result.ok, after.result.message)
	assert_eq([_entry(after, sword).equipped_slot, _entry(after, armor).equipped_slot], [ItemDef.SLOT_WEAPON, ItemDef.SLOT_ARMOR], "O equipado volta do save.")
	assert_eq(_digest(after), before, "E a leitura inteira é a mesma.")
