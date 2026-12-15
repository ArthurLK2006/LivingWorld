extends GutTest
## LW-148c C5-T4 (docs/modules/economy.md, 18.12; docs/modules/bridge.md, "Venda de equipamento"): a VENDA do jogador pela ponte (`SimBridge.request_sell_item` e `peek_sale_offers`), sem janela, com a economia, o `character` e o terreno REAIS (dados de `data/`, três povoados) e o adaptador REAL da venda (com o duplo que anota as chamadas da porta: `SaleAppGame.FlakyAdapter`). A ponte só coordena: (1) o ator é um personagem GUARDADO no `character`, (2) o jogador está ao ALCANCE do mercado (regra do `world`, a mesma do comércio), (3) a economia confere, paga e tira a peça pela porta.
## Cada recusa volta COMO VEIO (código e mensagem) com a chave do texto `sale.*` (nunca o texto); a recusa de alcance vence qualquer erro da economia e nunca chega à porta; a oferta é só leitura e em cópia, sem número velho.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 148
const SETTLEMENT: String = "test_settlement_a"
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
const ARMOR: String = "item_armor_light"
const UNKNOWN_ID: int = 999999
const ARMOR_VALUE: int = 70
const ARMOR_PAID: int = 35
const SOME_FUNDS: int = 40
const PAID_AFTER_ONE_SWORD: int = 45

var _terrain: TerrainData
var _places: Array[Place] = []
var _market_position: Vector3
var _economy_setup: EconomySetup
var _character_setup: CharacterSetup
var _host: SimulationHostNode
var _bridge: SimBridge
var _economy: EconomyModule
var _spy: SaleAppGame.FlakyAdapter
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


## Um jogo só com o personagem (catálogos reais) e a economia (sem NPCs), com o jogador nascido e a conta aberta, JUNTO ao mercado `a_market_01`; a porta é o adaptador real que anota as chamadas.
func before_each() -> void:
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	_bridge = SimBridge.new(_host, _terrain, _places)
	_economy = _host.economy
	_spy = SaleAppGame.FlakyAdapter.new(_host.character)
	_economy.set_item_sale_port(_spy)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok, "O jogador começa junto ao mercado.")
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	_market_id = _economy.peek_market_of(SETTLEMENT).market_id
	_spy.calls.clear()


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


func _ids() -> Array[int]:
	var ids: Array[int] = []
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		ids.append(view.item_id)
	return ids


func _funds() -> int:
	return _economy.peek_balance(_actor_id).balance


func _market_funds() -> int:
	return _economy.peek_balance(_market_id).balance


## Deixa o mercado com `amount` moedas, passando a diferença de ou para o jogador (arranjo; só o `Ledger` move dinheiro).
func _set_market_funds(amount: int) -> void:
	var spare: int = _market_funds() - amount
	if spare == 0:
		return
	var from_id: int = _market_id if spare > 0 else _actor_id
	var to_id: int = _actor_id if spare > 0 else _market_id
	assert_true(_economy._state.ledger.transfer(from_id, to_id, absi(spare), Ledger.REASON_TRADE).ok)


## O mundo todo que a venda pode mexer, em texto: a economia e o `character`. Igual = nada mudou.
func _world_text() -> String:
	return JSON.stringify([_economy.serialize(), _host.character.serialize()])


func _sell(item_id: int) -> BridgePlayerSalesReplies.SellItemReply:
	return _bridge.request_sell_item(_actor_id, _market_id, item_id)


func test_the_player_sells_a_piece_and_the_money_the_piece_and_the_text_key_follow() -> void:
	var sword: int = _add(SWORD, SaleAppGame.QUALITY_WELL_MADE)
	var funds_before: int = _funds()
	var market_before: int = _market_funds()
	var money_before: int = _economy.peek_conservation().sum
	var sold: BridgePlayerSalesReplies.SellItemReply = _sell(sword)
	assert_true(sold.result.ok, sold.result.message)
	assert_eq([sold.item_id, sold.item_value, sold.paid, sold.text_key], [sword, SaleAppGame.VALUE_WELL_MADE, SaleAppGame.PAID_WELL_MADE, "sale.sold"], "Bem-feito: o valor do `character` (200), metade no mercado (100) e a chave do sucesso.")
	assert_eq([_funds() - funds_before, market_before - _market_funds()], [SaleAppGame.PAID_WELL_MADE, SaleAppGame.PAID_WELL_MADE], "O mercado perdeu EXATAMENTE o que o jogador ganhou.")
	assert_eq(_economy.peek_conservation().sum, money_before, "Nenhuma moeda nasceu nem sumiu.")
	assert_false(_ids().has(sword), "A peça saiu do `character`.")
	assert_eq(_spy.calls, ["can_take", "take"] as Array[String], "Pela porta: confere (`can_take`) e só depois tira (`take`), cada um uma vez.")
	assert_true(_economy.peek_conservation().ok)
	assert_eq(_economy.validate(), [] as Array[String])
	var common: int = _add(SWORD, SaleAppGame.QUALITY_COMMON)
	var common_sold: BridgePlayerSalesReplies.SellItemReply = _sell(common)
	assert_eq([common_sold.result.ok, common_sold.item_value, common_sold.paid], [true, SaleAppGame.VALUE_COMMON, PAID_AFTER_ONE_SWORD], "Comum: vale 100 e paga 45, não 50, porque o mercado acabou de comprar uma espada (10% a menos, E1).")
	var again: BridgePlayerSalesReplies.SellItemReply = _sell(common)
	assert_eq([again.result.ok, again.result.code, again.paid, again.item_value], [false, CharacterModule.CODE_ITEM_UNKNOWN, 0, 0], "Vender de novo a peça que já saiu é recusado, sem pagar nada.")


func test_the_refusals_come_in_the_contract_order_each_one_as_it_came_and_none_changes_anything() -> void:
	var worn: int = _add(SWORD, SaleAppGame.QUALITY_COMMON)
	assert_true(_host.character.request_equip(_actor_id, worn).ok)
	var plain: int = _add(SWORD, SaleAppGame.QUALITY_COMMON)
	var before: String = _world_text()
	# (1) o ator é um personagem do `character`: o id do mercado não é.
	var stranger: BridgePlayerSalesReplies.SellItemReply = _bridge.request_sell_item(_market_id, _market_id, plain)
	var unknown_actor: Result = _host.character.peek_character(_market_id).result
	assert_eq([stranger.result.code, stranger.result.message, stranger.text_key], [unknown_actor.code, unknown_actor.message, "sale.failed"], "Ator desconhecido: o código e a mensagem do `character`; chave de reserva.")
	assert_eq(_spy.calls, [] as Array[String], "E a porta nem foi consultada.")
	# (2) LONGE vence a economia: a peça equipada E o mercado sem fundos também recusariam, mas a primeira recusa é a do alcance.
	_set_market_funds(0)
	assert_true(_bridge.request_report_position(_actor_id, _market_position + Vector3(SaleAppGame.FAR_M, 0.0, 0.0), 0.0).ok)
	before = _world_text()
	var far_equipped: BridgePlayerSalesReplies.SellItemReply = _sell(worn)
	var far_plain: BridgePlayerSalesReplies.SellItemReply = _sell(plain)
	var trade_far: BridgePlayerEconomyReplies.PlayerTradeReply = _bridge.request_trade(_actor_id, _market_id, "bread", 1, BridgePlayerEconomyReplies.SIDE_BUY)
	for far: BridgePlayerSalesReplies.SellItemReply in [far_equipped, far_plain]:
		assert_eq([far.result.code, far.text_key, far.paid, far.item_value], [MarketReach.CODE_PLACE_TOO_FAR, "sale.too_far", 0, 0], "Longe do mercado: a recusa do `world`, antes de qualquer erro da economia.")
		assert_eq(far.result.message, trade_far.result.message, "A MESMA conferência do comércio: a mesma mensagem do `world`.")
	assert_eq(_spy.calls, [] as Array[String], "Longe, a economia nunca chega a consultar a porta.")
	assert_eq(_world_text(), before, "Nada mudou.")
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok)
	before = _world_text()
	# (3) perto: o que vem é da economia e do `character`, como veio.
	for row: Array in [["peça equipada", worn, CharacterModule.CODE_ITEM_IN_USE, "sale.in_use"], ["mercado sem fundos", plain, EconomyCodes.MARKET_NO_FUNDS, "sale.market_no_funds"], ["peça inexistente", UNKNOWN_ID, CharacterModule.CODE_ITEM_UNKNOWN, "sale.no_item"]]:
		_spy.calls.clear()
		var quote: SaleReplies.SaleQuote = _economy.peek_sale_quote(_market_id, _actor_id, row[1])
		var refused: BridgePlayerSalesReplies.SellItemReply = _sell(row[1])
		assert_eq([refused.result.code, refused.text_key, refused.paid], [row[2], row[3], 0], "%s: o código da economia ou do `character` e a chave dele." % row[0])
		assert_eq(refused.result.message, quote.result.message, "%s: a mensagem COMO VEIO da economia (a ponte não reescreve)." % row[0])
		assert_false(_spy.calls.has("take"), "%s: a peça NÃO é tirada." % row[0])
		assert_eq(_world_text(), before, "%s: nada mudou." % row[0])
	_set_market_funds(100)
	var other: int = _host.character.request_spawn().actor_id
	var theirs: int = _host.character.request_create_item(other, SWORD, SaleAppGame.QUALITY_COMMON).item_id
	var not_mine: BridgePlayerSalesReplies.SellItemReply = _sell(theirs)
	assert_eq([not_mine.result.code, not_mine.text_key], [CharacterModule.CODE_ITEM_NOT_HERE, "sale.no_item"], "A peça de outro ator não se vende.")
	var no_market: BridgePlayerSalesReplies.SellItemReply = _bridge.request_sell_item(_actor_id, UNKNOWN_ID, plain)
	assert_eq([no_market.result.code, no_market.text_key], [EconomyCodes.UNKNOWN_MARKET, "sale.failed"], "Mercado inexistente: a ponte não responde e deixa a economia dar o erro de sempre.")
	_economy.set_item_sale_port(null)
	var no_port: BridgePlayerSalesReplies.SellItemReply = _sell(plain)
	assert_eq([no_port.result.code, no_port.text_key], [EconomyCodes.NO_SALE_PORT, "sale.failed"], "Sem a porta ligada a economia recusa e a ponte repassa.")


func test_the_offers_list_every_piece_with_the_numbers_of_the_economy_and_the_reason_of_each_refusal() -> void:
	var worn: int = _add(SWORD, SaleAppGame.QUALITY_COMMON)
	var well_made: int = _add(SWORD, SaleAppGame.QUALITY_WELL_MADE)
	var armor: int = _add(ARMOR, SaleAppGame.QUALITY_COMMON)
	assert_true(_host.character.request_equip(_actor_id, worn).ok)
	_spy.calls.clear()
	var listed: BridgePlayerSalesReplies.SaleOffersReply = _bridge.peek_sale_offers(_actor_id, _market_id)
	assert_true(listed.result.ok, listed.result.message)
	assert_eq([listed.market_id, listed.market_funds], [_market_id, _market_funds()], "O mercado pedido e o saldo dele (do `Ledger`).")
	var ids: Array[int] = []
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in listed.offers:
		ids.append(entry.item_id)
	assert_eq(ids, _ids(), "Uma linha por peça do jogador, na ordem do `character` (item_id crescente).")
	var by_id: Dictionary[int, BridgePlayerSalesReplies.SaleOfferEntry] = {}
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in listed.offers:
		by_id[entry.item_id] = entry
	var worn_row: BridgePlayerSalesReplies.SaleOfferEntry = by_id[worn]
	assert_eq([worn_row.sellable, worn_row.refusal_code, worn_row.refusal_key, worn_row.equipped_slot, worn_row.item_value, worn_row.paid], [false, CharacterModule.CODE_ITEM_IN_USE, "sale.in_use", "weapon", 0, 0], "A espada EQUIPADA: a recusa é do `character` (equipada), sem números, e o slot é dado copiado.")
	assert_eq(worn_row.refusal_message, _economy.peek_sale_quote(_market_id, _actor_id, worn).result.message, "A mensagem da recusa é a da economia, como veio (a ponte não decide 'equipada').")
	var good_row: BridgePlayerSalesReplies.SaleOfferEntry = by_id[well_made]
	assert_eq([good_row.sellable, good_row.def_id, good_row.quality, good_row.quality_tier, good_row.equipped_slot, good_row.item_value, good_row.paid, good_row.refusal_code, good_row.refusal_message, good_row.refusal_key], [true, SWORD, SaleAppGame.QUALITY_WELL_MADE, "well_made", "", SaleAppGame.VALUE_WELL_MADE, SaleAppGame.PAID_WELL_MADE, "", "", ""], "Bem-feito: 200 por 100, sem recusa.")
	var armor_row: BridgePlayerSalesReplies.SaleOfferEntry = by_id[armor]
	assert_eq([armor_row.sellable, armor_row.item_value, armor_row.paid], [true, ARMOR_VALUE, ARMOR_PAID], "Armadura leve Comum: 70 por 35.")
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in listed.offers:
		var quote: SaleReplies.SaleQuote = _economy.peek_sale_quote(_market_id, _actor_id, entry.item_id)
		assert_eq([entry.sellable, entry.item_value, entry.paid, entry.refusal_code], [quote.result.ok, quote.item_value, quote.paid, "" if quote.result.ok else quote.result.code], "Paridade com a cotação da economia, linha %d." % entry.item_id)
	assert_false(_spy.calls.has("take"), "Só consulta: a porta nunca tirou nada.")
	_set_market_funds(SOME_FUNDS)
	var poor: BridgePlayerSalesReplies.SaleOffersReply = _bridge.peek_sale_offers(_actor_id, _market_id)
	assert_eq(poor.market_funds, SOME_FUNDS, "O saldo novo, sem número velho.")
	var poor_by_id: Dictionary[int, BridgePlayerSalesReplies.SaleOfferEntry] = {}
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in poor.offers:
		poor_by_id[entry.item_id] = entry
	var broke: BridgePlayerSalesReplies.SaleOfferEntry = poor_by_id[well_made]
	assert_eq([broke.sellable, broke.refusal_code, broke.refusal_key, broke.item_value, broke.paid], [false, EconomyCodes.MARKET_NO_FUNDS, "sale.market_no_funds", SaleAppGame.VALUE_WELL_MADE, SaleAppGame.PAID_WELL_MADE], "Mercado sem fundos para a peça de 100: a recusa dele, com o que ele pagaria (200 e 100) para a tela mostrar.")
	assert_true(poor_by_id[armor].sellable, "A de 35 ainda cabe nos 40.")


func test_the_offers_are_read_only_independent_copies_and_a_failed_read_comes_back_without_a_partial_list() -> void:
	var sword: int = _add(SWORD, SaleAppGame.QUALITY_WELL_MADE)
	var before: String = _world_text()
	var first: BridgePlayerSalesReplies.SaleOffersReply = _bridge.peek_sale_offers(_actor_id, _market_id)
	var second: BridgePlayerSalesReplies.SaleOffersReply = _bridge.peek_sale_offers(_actor_id, _market_id)
	assert_eq(_world_text(), before, "SÓ LEITURA: nada mudou no mundo.")
	assert_false(_spy.calls.has("take"))
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in first.offers:
		entry.paid = 12345
		entry.item_value = 54321
	first.offers.clear()
	var third: BridgePlayerSalesReplies.SaleOffersReply = _bridge.peek_sale_offers(_actor_id, _market_id)
	assert_eq(third.offers.size(), second.offers.size(), "Mexer na resposta de antes não mexe na seguinte (cópias).")
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in third.offers:
		if entry.item_id == sword:
			assert_eq([entry.item_value, entry.paid], [SaleAppGame.VALUE_WELL_MADE, SaleAppGame.PAID_WELL_MADE], "E os números são os de agora (nada em cache).")
	var stranger: BridgePlayerSalesReplies.SaleOffersReply = _bridge.peek_sale_offers(_market_id, _market_id)
	var unknown_actor: Result = _host.character.peek_character(_market_id).result
	assert_eq([stranger.result.code, stranger.result.message, stranger.offers.size(), stranger.market_funds], [unknown_actor.code, unknown_actor.message, 0, 0], "Ator desconhecido: a falha do `character`, sem lista e sem saldo.")
	for bad_market: int in [UNKNOWN_ID, _actor_id]:
		var no_market: BridgePlayerSalesReplies.SaleOffersReply = _bridge.peek_sale_offers(_actor_id, bad_market)
		assert_eq([no_market.result.code, no_market.offers.size(), no_market.market_funds, no_market.market_id], [EconomyCodes.UNKNOWN_MARKET, 0, 0, bad_market], "Mercado que não existe (ou que é o id de outro dono): a falha da economia, sem lista parcial.")
	var plain_host: SimulationHostNode = SimulationHostNode.new()
	_extra_hosts.append(plain_host)
	plain_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup)
	var plain_bridge: SimBridge = SimBridge.new(plain_host, _terrain, _places)
	var plain_actor: int = plain_bridge.request_spawn_character().actor_id
	assert_true(plain_bridge.request_open_player_account(plain_actor).ok)
	var no_items: CharacterInventoryQuery = plain_host.character.peek_inventory(plain_actor)
	assert_false(no_items.result.ok, "Sem o catálogo de itens o `character` recusa o inventário.")
	var blind: BridgePlayerSalesReplies.SaleOffersReply = plain_bridge.peek_sale_offers(plain_actor, plain_host.economy.peek_market_of(SETTLEMENT).market_id)
	assert_eq([blind.result.code, blind.result.message, blind.offers.size()], [no_items.result.code, no_items.result.message, 0], "A leitura do inventário que falha volta como veio.")


func test_without_a_game_or_without_modules_the_calls_fail_with_the_usual_codes_and_the_text_key() -> void:
	var idle_host: SimulationHostNode = SimulationHostNode.new()
	var idle_bridge: SimBridge = SimBridge.new(idle_host, null)
	var no_game_sale: BridgePlayerSalesReplies.SellItemReply = idle_bridge.request_sell_item(1, 2, 3)
	assert_eq([no_game_sale.result.code, no_game_sale.item_id, no_game_sale.text_key], [SimBridge.CODE_NO_GAME, 3, "sale.failed"], "Sem jogo iniciado.")
	var no_game_offers: BridgePlayerSalesReplies.SaleOffersReply = idle_bridge.peek_sale_offers(1, 2)
	assert_eq([no_game_offers.result.code, no_game_offers.market_id, no_game_offers.offers.size()], [SimBridge.CODE_NO_GAME, 2, 0])
	idle_host.free()
	var terrainless: SimulationHostNode = SimulationHostNode.new()
	terrainless.start_new_game(5)
	var terrainless_bridge: SimBridge = SimBridge.new(terrainless, null)
	assert_eq([terrainless_bridge.request_sell_item(1, 2, 3).result.code, terrainless_bridge.peek_sale_offers(1, 2).result.code], [SimBridge.CODE_NO_CHARACTER, SimBridge.CODE_NO_CHARACTER], "Jogo sem terreno: sem personagem.")
	terrainless.runner.finish()
	terrainless.free()
	var economy: EconomyModule = _host.economy
	_host.economy = null
	assert_eq([_sell(1).result.code, _bridge.peek_sale_offers(_actor_id, _market_id).result.code], [SimBridge.CODE_NO_ECONOMY, SimBridge.CODE_NO_ECONOMY], "Há personagem, mas o jogo não tem economia.")
	_host.economy = economy


func test_the_failure_keys_are_the_documented_ones_and_any_other_code_uses_the_fallback() -> void:
	assert_eq(BridgePlayerSalesReplies.KEY_SOLD, "sale.sold")
	assert_eq(BridgePlayerSalesReplies.FALLBACK_KEY, "sale.failed")
	assert_eq(BridgePlayerSalesReplies.failure_key(MarketReach.CODE_PLACE_TOO_FAR), "sale.too_far")
	assert_eq(BridgePlayerSalesReplies.failure_key(EconomyCodes.MARKET_NO_FUNDS), "sale.market_no_funds")
	assert_eq(BridgePlayerSalesReplies.failure_key(CharacterModule.CODE_ITEM_IN_USE), "sale.in_use")
	assert_eq(BridgePlayerSalesReplies.failure_key(CharacterModule.CODE_ITEM_UNKNOWN), "sale.no_item")
	assert_eq(BridgePlayerSalesReplies.failure_key(CharacterModule.CODE_ITEM_NOT_HERE), "sale.no_item")
	for code: String in [EconomyCodes.SELL_FAILED, EconomyCodes.UNKNOWN_MARKET, EconomyCodes.UNKNOWN_OWNER, EconomyCodes.NO_SALE_PORT, EconomyCodes.BAD_VALUE, EconomyCodes.DATA_INVALID, CharacterModule.CODE_UNKNOWN_ACTOR, SimBridge.CODE_NO_GAME, "QUALQUER_OUTRO"]:
		assert_eq(BridgePlayerSalesReplies.failure_key(code), "sale.failed", "O código %s usa a chave de reserva." % code)
	for key: String in BridgePlayerSalesReplies.FAILURE_KEYS.values():
		assert_true(key.begins_with("sale."), "Toda chave de recusa é do grupo `sale.*`: %s" % key)


## LW-148c C5-T5: a falha de integridade (a venda e a fabricação ficam bloqueadas e o jogo avisa que não salva) ganhou texto PRÓPRIO; antes caía na chave de reserva.
func test_the_integrity_fault_has_its_own_text_key_and_the_other_failures_keep_the_fallback() -> void:
	assert_eq(BridgePlayerSalesReplies.failure_key(EconomyCodes.INTEGRITY_FAULT), "sale.integrity", "A falha de integridade tem a chave própria.")
	assert_eq(BridgePlayerSalesReplies.FAILURE_KEYS[EconomyCodes.INTEGRITY_FAULT], "sale.integrity", "E ela está na tabela documentada.")
	var failed: BridgePlayerSalesReplies.SellItemReply = BridgePlayerSalesReplies.SellItemReply.new(Result.failure(EconomyCodes.INTEGRITY_FAULT, "falha de teste"), 7)
	assert_eq([failed.result.code, failed.text_key, failed.item_id, failed.item_value, failed.paid], [EconomyCodes.INTEGRITY_FAULT, "sale.integrity", 7, 0, 0], "A resposta traz a chave própria, sem valor nem pagamento.")
	assert_eq(BridgePlayerSalesReplies.failure_key(EconomyCodes.SELL_FAILED), BridgePlayerSalesReplies.FALLBACK_KEY, "A falha comum da venda segue na chave de reserva.")
