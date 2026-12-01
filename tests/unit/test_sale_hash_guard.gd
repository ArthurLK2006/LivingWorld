extends GutTest
## LW-148c C5-T1 (docs/modules/economy.md, 18.12; DEC-175): a GUARDA do jogo novo com os dados da venda. Um jogo novo salva e entra no hash exatamente como antes (as mesmas chaves, os mesmos bytes e o mesmo próximo ID de `test_economy_flow_save.gd`), com ou sem `buyback_params` nas definições: o parâmetro é só leitura e não é estado.
## O `state_hash` do mundo também é o mesmo com e sem o parâmetro. Nenhum valor de referência é gravado ou regravado aqui (a guarda inteira de hashes roda no `check_all`); a coluna `value_bp` das faixas é só dado do `character` e não entra em save nem em hash.
## LW-148c C5-T3: com a porta de venda ligada, cotações e vendas RECUSADAS também não escrevem nada, e os motivos `item_sale` e `item_sale_undo` só aparecem no save depois de uma venda que moveu dinheiro.

const FlowSave = preload("res://tests/unit/test_economy_flow_save.gd")
const DATA_DIR: String = "res://data/economy"


## Um jogo novo da economia com (ou sem) o parâmetro da venda nas definições; com `attempt_sales`, a porta de venda (duplo) é ligada e uma cotação e uma venda são pedidas e RECUSADAS antes de o bloco ser lido.
func _new_game(params: BuybackParams, attempt_sales: bool = false) -> NewGame:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	setup.definitions.buyback_params = params
	var module: EconomyModule = EconomyModule.new(false, setup.definitions)
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(FlowSave.SEED), IdGenerator.new()))
	assert_true(world.register_module("economy", module).ok)
	world.setup()
	world.post_setup()
	world.on_new_game(FlowSave.SEED)
	if attempt_sales:
		module.set_item_sale_port(SaleRig.PortDouble.new())
		assert_false(module.peek_sale_quote(SaleRig.UNKNOWN, SaleRig.UNKNOWN, SaleRig.ITEM).result.ok)
		assert_false(module.request_sell_item(SaleRig.UNKNOWN, SaleRig.UNKNOWN, SaleRig.ITEM).result.ok)
	var game: NewGame = NewGame.new()
	game.block = module.serialize()
	game.state_hash = world.state_hash()
	game.next_id = world.context.ids.next_id()
	return game


func test_a_new_game_with_the_sale_data_is_byte_for_byte_the_one_before() -> void:
	var loaded: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_not_null(loaded.params, "O arquivo real existe (senão a guarda não prova nada).")
	var without: NewGame = _new_game(null)
	var with_data: NewGame = _new_game(loaded.params)
	var keys: Array[String] = []
	keys.assign(with_data.block.keys())
	assert_eq(keys, FlowSave.NEW_GAME_KEYS, "as mesmas chaves, na mesma ordem (nenhuma chave nova da venda)")
	assert_eq(JSON.stringify(with_data.block, "", true, true).sha256_text(), FlowSave.NEW_GAME_SHA256, "os mesmos bytes de antes da venda")
	assert_eq(with_data.next_id, FlowSave.NEW_GAME_NEXT_ID, "o parâmetro da venda não gastou nenhum ID")
	assert_eq(with_data.block, without.block, "com e sem o parâmetro, o bloco salvo é o mesmo")
	assert_false(without.state_hash.is_empty(), "o hash existe (senão a igualdade abaixo não prova nada)")
	assert_eq(with_data.state_hash, without.state_hash, "e o hash do mundo também")


func test_the_sale_port_and_refused_sales_keep_the_new_game_bytes_and_save_no_sale_reason() -> void:
	var loaded: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var tried: NewGame = _new_game(loaded.params, true)
	assert_eq(JSON.stringify(tried.block, "", true, true).sha256_text(), FlowSave.NEW_GAME_SHA256, "porta ligada e venda recusada: os mesmos bytes de antes da venda")
	assert_eq(tried.next_id, FlowSave.NEW_GAME_NEXT_ID)
	assert_eq(tried.state_hash, _new_game(null).state_hash)
	assert_true(Ledger.REASONS.has(Ledger.REASON_ITEM_SALE) and Ledger.REASONS.has(Ledger.REASON_ITEM_SALE_UNDO), "os motivos existem (senão a linha abaixo não prova nada)")
	assert_false(JSON.stringify(tried.block).contains(Ledger.REASON_ITEM_SALE), "nenhum motivo da venda no save")


func test_refused_sales_in_a_game_with_a_player_write_nothing_and_only_a_real_sale_saves_its_reason() -> void:
	var rig: SaleRig = SaleRig.build()
	var before: Array[String] = rig.snapshot()
	rig.port.modes["can_take"] = SaleRig.MODE_FAIL
	assert_false(rig.sell().result.ok)
	rig.port.modes.clear()
	rig.drop_buyback()
	assert_false(rig.sell().result.ok)
	rig.set_buyback(5000)
	assert_true(rig.quote().result.ok, "a cotação que daria certo também só lê")
	rig.module.set_item_sale_port(null)
	assert_false(rig.sell().result.ok)
	assert_eq(rig.snapshot(), before)
	assert_false(before[0].contains(Ledger.REASON_ITEM_SALE))
	rig.module.set_item_sale_port(rig.port)
	assert_true(rig.sell().result.ok)
	var moved: Dictionary = rig.module.serialize()["ledger"]["moved"]
	assert_eq([moved.get(Ledger.REASON_ITEM_SALE), moved.has(Ledger.REASON_ITEM_SALE_UNDO)], [SaleRig.PAID, false], "o controle: a venda de verdade grava só o motivo dela")
	rig.release()


## O que um jogo novo da economia produz: o bloco salvo, o hash do mundo e o próximo ID.
class NewGame:
	extends RefCounted

	var block: Dictionary
	var state_hash: String
	var next_id: int
