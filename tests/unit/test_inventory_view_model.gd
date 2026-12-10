extends GutTest
## LW-148b (PR 2 do inventário; docs/modules/presentation.md, P8): o `InventoryViewModel`, SEM janela, com o `character` e a economia reais e a ponte real (as peças, os bens e os pesos vêm de `peek_inventory_view`).
## O modelo COPIA a leitura em linhas próprias e não tem regra de jogo: refaz tudo a cada `refresh` (nunca soma), fica VAZIO e inválido quando a ponte é nula ou a leitura falha (nenhum número velho), separa a peça equipada da mochila e só compara peso com capacidade para EXIBIR o aviso. Ler nunca muda o estado do jogo.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1482
const SETTLEMENT: String = "test_settlement_a"
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const BREAD: String = "bread"
const WOOL: String = "wool"
const UNKNOWN_ID: int = 999999
const FAILED_CODE: String = "TEST_INVENTORY_READ_FAILED"
const SOME_CAPACITY: int = 40

var _terrain: TerrainData
var _places: Array[Place] = []
var _market_position: Vector3
var _economy_setup: EconomySetup
var _character_setup: CharacterSetup
var _host: SimulationHostNode
var _bridge: SimBridge
var _actor_id: int = 0
var _market_id: int = 0
var _model: InventoryViewModel = InventoryViewModel.new()


## A ponte do teste devolve a leitura que o teste puser (só o peso, a capacidade e a lista de slots importam aos limites).
class CannedBridge:
	extends SimBridge

	var canned: BridgePlayerEquipmentReplies.InventoryViewReply

	func peek_inventory_view(_actor_id: int) -> BridgePlayerEquipmentReplies.InventoryViewReply:
		return canned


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


## Um jogo só com o personagem e a economia reais, com o jogador nascido, a conta aberta e JUNTO ao mercado.
func before_each() -> void:
	_model = InventoryViewModel.new()
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	_bridge = SimBridge.new(_host, _terrain, _places)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok)
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	_market_id = _host.economy.peek_market_of(SETTLEMENT).market_id


func after_each() -> void:
	_host.runner.finish()
	_host.free()


func _add(def_id: String, quality: int) -> int:
	var created: ItemCreateResult = _host.character.request_create_item(_actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _state() -> String:
	return str([_host.character.serialize(), _host.economy.serialize()])


func _ids(rows: Array) -> Array:
	var ids: Array = []
	for row: InventoryViewModel.ItemRow in rows:
		ids.append(row.item_id)
	return ids


## Uma leitura simulada com `weight` carregado e `capacity` de capacidade, sem peças nem bens.
func _canned(weight: int, capacity: int) -> CannedBridge:
	var bridge: CannedBridge = CannedBridge.new(_host, _terrain, _places)
	var slots: Array[String] = ["weapon", "armor"]
	bridge.canned = BridgePlayerEquipmentReplies.InventoryViewReply.new(Result.success(), [], [], slots, weight, capacity)
	return bridge


func test_a_null_bridge_gives_an_empty_invalid_model() -> void:
	assert_false(_model.refresh(null, _actor_id))
	assert_false(_model.is_valid())
	assert_eq([_model.slots(), _model.item_rows(), _model.backpack_rows(), _model.goods()], [[], [], [], []], "Nenhuma lista.")
	assert_eq([_model.total_weight(), _model.capacity(), _model.is_over_capacity()], [0, 0, false], "Nenhum número.")
	assert_null(_model.equipped_in(ItemDef.SLOT_WEAPON))
	assert_null(_model.item_row(1))


func test_a_failed_reading_after_a_good_one_leaves_no_old_number() -> void:
	var sword: int = _add(SWORD, 60)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 2, BridgePlayerEconomyReplies.SIDE_BUY).result.ok)
	assert_true(_model.refresh(_bridge, _actor_id))
	var good_signature: String = _model.signature()
	assert_true(_model.is_valid() and _model.total_weight() > 0 and not _model.goods().is_empty(), "A leitura boa tem peso e bem.")
	assert_false(_model.refresh(_bridge, UNKNOWN_ID), "Ator desconhecido: a leitura falha.")
	assert_false(_model.is_valid())
	assert_eq([_model.slots(), _model.item_rows(), _model.backpack_rows(), _model.goods()], [[], [], [], []], "Nenhuma lista velha.")
	assert_eq([_model.total_weight(), _model.capacity(), _model.is_over_capacity()], [0, 0, false], "Nenhum número velho.")
	assert_eq(_model.funds(), 0, "Nem o dinheiro velho.")
	assert_null(_model.equipped_in(ItemDef.SLOT_WEAPON), "Nem a peça equipada.")
	assert_ne(_model.signature(), good_signature)
	assert_true(_model.refresh(_bridge, _actor_id), "Uma leitura boa de novo refaz tudo.")
	assert_eq(_model.signature(), good_signature)


func test_the_rows_are_the_bridge_entries_in_the_same_order() -> void:
	var sword: int = _add(SWORD, 60)
	var armor: int = _add(LIGHT, 100)
	var broken: int = _add(HEAVY, 49)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_host.character.request_wear_item(_actor_id, armor, 30).result.ok)
	var whole_durability: int = _bridge.peek_inventory_view(_actor_id).items[2].durability_max
	assert_true(_host.character.request_wear_item(_actor_id, broken, whole_durability).result.ok)
	assert_true(_model.refresh(_bridge, _actor_id))
	var reply: BridgePlayerEquipmentReplies.InventoryViewReply = _bridge.peek_inventory_view(_actor_id)
	assert_eq(_ids(_model.item_rows()), [sword, armor, broken], "Por `item_id` crescente, a ordem da ponte.")
	for index: int in reply.items.size():
		var entry: BridgePlayerEquipmentReplies.InventoryItemEntry = reply.items[index]
		var row: InventoryViewModel.ItemRow = _model.item_rows()[index]
		assert_eq([row.item_id, row.def_id, row.name_key, row.slot, row.quality, row.quality_tier, row.durability, row.durability_max, row.weight, row.rarity, row.equipped_slot, row.is_broken], [entry.item_id, entry.def_id, entry.name_key, entry.slot, entry.quality, entry.quality_tier, entry.durability, entry.durability_max, entry.weight, entry.rarity, entry.equipped_slot, entry.broken], "A linha %d é a cópia da entrada." % index)
	assert_eq([_model.item_row(armor).is_broken, _model.item_row(broken).is_broken, _model.item_row(sword).is_equipped()], [false, true, true], "Quebrada é o que a ponte disse; equipada é ter slot.")
	assert_eq(_model.slots(), reply.slots, "A lista de slots é a da ponte.")


func test_the_equipped_piece_is_in_its_card_and_not_in_the_backpack() -> void:
	var sword: int = _add(SWORD, 60)
	var spare: int = _add(SWORD, 30)
	var armor: int = _add(LIGHT, 60)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_model.refresh(_bridge, _actor_id))
	assert_eq(_model.equipped_in(ItemDef.SLOT_WEAPON).item_id, sword, "A espada equipada está no cartão da arma.")
	assert_null(_model.equipped_in(ItemDef.SLOT_ARMOR), "Armadura não equipada: cartão vazio.")
	assert_null(_model.equipped_in("head"), "Slot que não existe: nulo.")
	assert_null(_model.equipped_in(""), "Slot vazio: nulo.")
	assert_eq(_ids(_model.backpack_rows()), [spare, armor], "A mochila tem as outras, na ordem da ponte, sem a equipada.")
	assert_true(_bridge.request_equip(_actor_id, armor).result.ok)
	assert_true(_model.refresh(_bridge, _actor_id))
	assert_eq([_model.equipped_in(ItemDef.SLOT_ARMOR).item_id, _ids(_model.backpack_rows())], [armor, [spare]], "Equipar a armadura a tira da mochila.")
	assert_eq(_ids(_model.item_rows()), [sword, spare, armor], "A lista inteira continua com as três.")


func test_the_goods_and_the_weights_are_the_bridge_ones() -> void:
	var sword: int = _add(SWORD, 60)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 3, BridgePlayerEconomyReplies.SIDE_BUY).result.ok)
	assert_true(_bridge.request_trade(_actor_id, _market_id, WOOL, 1, BridgePlayerEconomyReplies.SIDE_BUY).result.ok)
	assert_true(_model.refresh(_bridge, _actor_id))
	var reply: BridgePlayerEquipmentReplies.InventoryViewReply = _bridge.peek_inventory_view(_actor_id)
	var shown: Array = []
	for good: InventoryViewModel.GoodRow in _model.goods():
		shown.append([good.good_id, good.name_key, good.quantity, good.weight])
	var expected: Array = []
	for entry: BridgePlayerEquipmentReplies.InventoryGoodEntry in reply.goods:
		expected.append([entry.good_id, entry.name_key, entry.quantity, entry.weight])
	assert_eq(shown, expected, "Os bens e o peso da pilha são os da ponte.")
	assert_true(shown.has([BREAD, "good.bread.name", 3, 3 * _host.economy.peek_good(BREAD).weight]), "O pão: 3 unidades e o peso delas.")
	assert_eq([_model.total_weight(), _model.capacity()], [reply.total_weight, reply.capacity], "O peso total (peças e bens) e a capacidade são os da ponte.")
	assert_eq(_model.funds(), reply.funds, "O dinheiro é o da ponte.")
	var shown_categories: Array = []
	for good: InventoryViewModel.GoodRow in _model.goods():
		shown_categories.append([good.good_id, good.category])
	var expected_categories: Array = []
	for entry: BridgePlayerEquipmentReplies.InventoryGoodEntry in reply.goods:
		expected_categories.append([entry.good_id, entry.category])
	assert_eq(shown_categories, expected_categories, "A categoria de cada bem é a da ponte.")
	assert_true(shown_categories.has([BREAD, "food"]) and shown_categories.has([WOOL, "raw_material"]), "Pão e lã, cada um com a sua.")
	assert_gt(_model.total_weight(), 0)


func test_over_capacity_is_true_only_above_the_limit() -> void:
	for limit: Array in [[SOME_CAPACITY - 1, SOME_CAPACITY, false], [SOME_CAPACITY, SOME_CAPACITY, false], [SOME_CAPACITY + 1, SOME_CAPACITY, true], [0, 0, false], [1, 0, true]]:
		assert_true(_model.refresh(_canned(limit[0], limit[1]), _actor_id))
		assert_eq([_model.total_weight(), _model.capacity(), _model.is_over_capacity()], [limit[0], limit[1], limit[2]], "Peso %d, capacidade %d." % [limit[0], limit[1]])


func test_a_reading_the_bridge_refuses_is_an_invalid_model() -> void:
	var bridge: CannedBridge = _canned(0, 0)
	bridge.canned = BridgePlayerEquipmentReplies.InventoryViewReply.new(Result.failure(FAILED_CODE, "leitura recusada de propósito (duplo de teste)."))
	assert_false(_model.refresh(bridge, _actor_id))
	assert_false(_model.is_valid())


func test_refreshing_never_changes_the_game_state_and_the_lists_are_copies() -> void:
	var sword: int = _add(SWORD, 60)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	var saved: String = _state()
	for _round: int in 3:
		assert_true(_model.refresh(_bridge, _actor_id))
	assert_false(_model.refresh(_bridge, UNKNOWN_ID))
	assert_eq(_state(), saved, "Ler (e falhar ao ler) não muda o personagem nem a economia.")
	assert_true(_model.refresh(_bridge, _actor_id))
	var signature: String = _model.signature()
	_model.item_rows().clear()
	_model.slots().clear()
	_model.goods().clear()
	assert_eq([_model.item_rows().size(), _model.slots().size(), _model.signature()], [1, ItemDefsLoader.SLOTS.size(), signature], "Mexer na cópia não muda o modelo.")


func test_the_signature_changes_with_what_the_screen_shows_and_not_otherwise() -> void:
	var sword: int = _add(SWORD, 60)
	assert_true(_model.refresh(_bridge, _actor_id))
	var in_pack: String = _model.signature()
	assert_true(_model.refresh(_bridge, _actor_id))
	assert_eq(_model.signature(), in_pack, "A mesma leitura dá o mesmo resumo.")
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_model.refresh(_bridge, _actor_id))
	assert_ne(_model.signature(), in_pack, "Equipar muda o resumo.")
	assert_true(_bridge.request_unequip(_actor_id, ItemDef.SLOT_WEAPON).result.ok)
	assert_true(_model.refresh(_bridge, _actor_id))
	assert_eq(_model.signature(), in_pack, "Guardar de volta devolve o resumo de antes.")
