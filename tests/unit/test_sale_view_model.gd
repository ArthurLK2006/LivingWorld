extends GutTest
## LW-148c C5-T5, itens (a) e do texto: o `SaleViewModel` (src/presentation/ui/market/sale_view_model.gd; contrato em docs/modules/presentation.md, "Aba de venda de equipamento (LW-148c C5-T5)") com respostas FEITAS À MÃO (uma ponte falsa que devolve o que o teste manda, sem jogo): as linhas na ORDEM da ponte, com cada número e cada chave copiados (vendável, equipada, mercado sem fundos), a lista vazia, a falha da
## leitura (sem linhas e sem saldo, NUNCA um número da leitura anterior), a leitura única por atualização com os ids pedidos, as cópias (mexer na resposta ou na lista devolvida não muda o modelo) e a ponte nula. E a varredura dos textos: toda chave `sale.*` que a ponte pode devolver (`FAILURE_KEYS`, `FALLBACK_KEY` e `KEY_SOLD`) e toda chave da aba tem texto em `data/text/pt_br.json`.

const SWORD: String = "item_sword"
const ARMOR: String = "item_armor_light"
const ACTOR: int = 11
const MARKET: int = 22

var _texts: UiText
var _host: SimulationHostNode
var _bridge: FakeBridge
var _model: SaleViewModel


## A ponte que devolve a resposta preparada e anota os ids de cada leitura.
class FakeBridge:
	extends SimBridge

	var reply: BridgePlayerSalesReplies.SaleOffersReply
	var reads: Array[Array] = []

	func _init(host: SimulationHostNode) -> void:
		super(host, null)

	func peek_sale_offers(actor_id: int, market_id: int) -> BridgePlayerSalesReplies.SaleOffersReply:
		reads.append([actor_id, market_id])
		return reply


func before_each() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	_texts = loaded.texts
	_host = SimulationHostNode.new()
	_bridge = FakeBridge.new(_host)
	_model = SaleViewModel.new()


func after_each() -> void:
	_host.free()


## A peça `item_id` da definição `def_id` (faixa `tier`, no slot `slot`) com a cotação `quote`: a mesma montagem que a ponte faz, à mão.
func _entry(item_id: int, def_id: String, quality: int, tier: String, slot: String, quote: SaleReplies.SaleQuote) -> BridgePlayerSalesReplies.SaleOfferEntry:
	var item: ItemView = ItemView.new(ItemInstance.new(item_id, def_id, quality, 100, 1), tier, "common", slot)
	return BridgePlayerSalesReplies.SaleOfferEntry.new(item, quote)


func _three_rows() -> Array[BridgePlayerSalesReplies.SaleOfferEntry]:
	var rows: Array[BridgePlayerSalesReplies.SaleOfferEntry] = []
	rows.append(_entry(5, SWORD, 30, "common", "", SaleReplies.SaleQuote.new(Result.success(), 60, 30)))
	rows.append(_entry(3, ARMOR, 30, "common", "armor", SaleReplies.SaleQuote.new(Result.failure(CharacterModule.CODE_ITEM_IN_USE, "em uso"))))
	rows.append(_entry(9, SWORD, 80, "excellent", "", SaleReplies.SaleQuote.new(Result.failure(EconomyCodes.MARKET_NO_FUNDS, "sem fundos"), 150, 75)))
	return rows


func test_the_rows_keep_the_bridges_order_and_copy_every_number_and_key() -> void:
	_bridge.reply = BridgePlayerSalesReplies.SaleOffersReply.new(Result.success(), MARKET, 40, _three_rows())
	assert_true(_model.refresh(_bridge, ACTOR, MARKET))
	var rows: Array[SaleViewModel.Row] = _model.rows()
	assert_eq([_model.is_valid(), _model.market_funds(), rows.size()], [true, 40, 3], "Leitura boa: saldo do mercado e uma linha por peça.")
	assert_eq([rows[0].item_id, rows[1].item_id, rows[2].item_id], [5, 3, 9], "Na ordem da ponte (nunca reordenada pela tela).")
	assert_eq([rows[0].def_id, rows[0].quality, rows[0].quality_tier, rows[0].item_value, rows[0].paid, rows[0].sellable, rows[0].refusal_key, rows[0].has_numbers()], [SWORD, 30, "common", 60, 30, true, "", true], "A vendável: o valor, o que o mercado paga e nenhum motivo.")
	assert_eq([rows[1].def_id, rows[1].sellable, rows[1].refusal_key, rows[1].item_value, rows[1].paid, rows[1].has_numbers()], [ARMOR, false, "sale.in_use", 0, 0, false], "A equipada: o motivo é a chave da ponte e a conta não foi feita (sem número).")
	assert_eq([rows[2].sellable, rows[2].refusal_key, rows[2].item_value, rows[2].paid, rows[2].has_numbers(), rows[2].quality_tier], [false, "sale.market_no_funds", 150, 75, true, "excellent"], "O mercado sem fundos: o motivo da ponte e o que ele pagaria.")


func test_the_model_only_repeats_what_the_bridge_says_about_equipped_and_funds() -> void:
	var entries: Array[BridgePlayerSalesReplies.SaleOfferEntry] = []
	entries.append(_entry(1, SWORD, 30, "common", "weapon", SaleReplies.SaleQuote.new(Result.success(), 60, 30)))
	_bridge.reply = BridgePlayerSalesReplies.SaleOffersReply.new(Result.success(), MARKET, 0, entries)
	assert_true(_model.refresh(_bridge, ACTOR, MARKET))
	assert_true(_model.rows()[0].sellable, "O slot de equipar é só um dado copiado pela ponte: quem recusa é a ponte, e ela disse que vende. A tela não decide 'equipada'.")
	assert_eq(_model.market_funds(), 0, "E o saldo 0 também é só o que a ponte entregou: o modelo não decide 'sem fundos'.")


func test_a_failed_read_gives_an_invalid_empty_model_and_never_an_old_number() -> void:
	_bridge.reply = BridgePlayerSalesReplies.SaleOffersReply.new(Result.success(), MARKET, 40, _three_rows())
	assert_true(_model.refresh(_bridge, ACTOR, MARKET))
	_bridge.reply = BridgePlayerSalesReplies.SaleOffersReply.new(Result.failure("CHARACTER_UNKNOWN_ACTOR", "ator desconhecido"), MARKET)
	assert_false(_model.refresh(_bridge, ACTOR, MARKET), "A leitura que falha devolve falso.")
	assert_eq([_model.is_valid(), _model.market_funds(), _model.rows().size()], [false, 0, 0], "Sem linhas e sem saldo: nenhum número da leitura anterior.")
	var entries: Array[BridgePlayerSalesReplies.SaleOfferEntry] = [_entry(7, ARMOR, 30, "common", "", SaleReplies.SaleQuote.new(Result.success(), 70, 35))]
	_bridge.reply = BridgePlayerSalesReplies.SaleOffersReply.new(Result.success(), MARKET, 5, entries)
	assert_true(_model.refresh(_bridge, ACTOR, MARKET))
	assert_eq([_model.market_funds(), _model.rows().size(), _model.rows()[0].item_id, _model.rows()[0].paid], [5, 1, 7, 35], "A leitura seguinte traz só os números de agora.")


func test_an_empty_list_is_valid_with_no_rows_and_the_markets_funds() -> void:
	_bridge.reply = BridgePlayerSalesReplies.SaleOffersReply.new(Result.success(), MARKET, 12)
	assert_true(_model.refresh(_bridge, ACTOR, MARKET))
	assert_eq([_model.is_valid(), _model.rows().size(), _model.market_funds()], [true, 0, 12], "Sem peças: válido, vazio, com o saldo.")


func test_each_refresh_reads_the_offers_once_with_the_ids_asked_and_keeps_only_copies() -> void:
	var entries: Array[BridgePlayerSalesReplies.SaleOfferEntry] = _three_rows()
	_bridge.reply = BridgePlayerSalesReplies.SaleOffersReply.new(Result.success(), MARKET, 40, entries)
	assert_true(_model.refresh(_bridge, ACTOR, MARKET))
	assert_eq(_bridge.reads, [[ACTOR, MARKET]] as Array[Array], "UMA leitura, com o ator e o mercado pedidos.")
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in entries:
		entry.paid = 999
		entry.sellable = false
	entries.clear()
	var rows: Array[SaleViewModel.Row] = _model.rows()
	assert_eq([rows.size(), rows[0].paid, rows[0].sellable], [3, 30, true], "Mexer na resposta da ponte depois não muda o modelo (cópia).")
	rows.clear()
	assert_eq(_model.rows().size(), 3, "E a lista devolvida também é uma cópia.")
	assert_true(_model.refresh(_bridge, ACTOR, MARKET))
	assert_eq(_bridge.reads.size(), 2, "Cada atualização relê a ponte: nunca número velho.")


## O mutante "a tela calcula o valor x 0,5": todo caso acima tem pago = metade do valor; aqui o valor é 60 e o pago é 33, e a lista da página (a coluna "O mercado paga") tem de mostrar o 33 da ponte, não 30.
func test_the_paid_amount_is_the_bridges_and_never_half_of_the_value() -> void:
	var entries: Array[BridgePlayerSalesReplies.SaleOfferEntry] = []
	entries.append(_entry(4, SWORD, 30, "common", "", SaleReplies.SaleQuote.new(Result.success(), 60, 33)))
	entries.append(_entry(6, SWORD, 30, "common", "", SaleReplies.SaleQuote.new(Result.failure(EconomyCodes.MARKET_NO_FUNDS, "sem fundos"), 60, 33)))
	_bridge.reply = BridgePlayerSalesReplies.SaleOffersReply.new(Result.success(), MARKET, 100, entries)
	assert_true(_model.refresh(_bridge, ACTOR, MARKET))
	var rows: Array[SaleViewModel.Row] = _model.rows()
	assert_eq([rows[0].item_value, rows[0].paid, rows[1].item_value, rows[1].paid], [60, 33, 60, 33], "O modelo só repete o que a ponte entregou: valor 60 e pago 33, na vendável e na do mercado sem fundos.")
	var parent: Control = Control.new()
	add_child_autofree(parent)
	var page: SalePage = SalePage.new()
	page.setup(_bridge, _texts, ACTOR, parent)
	page.refresh(MARKET, false, 100)
	page.set_shown(true)
	var cells: Array[Array] = []
	for item: TreeItem in (parent.find_child("SaleList", true, false) as Tree).get_root().get_children():
		cells.append([item.get_text(SaleLayout.COLUMN_VALUE), item.get_text(SaleLayout.COLUMN_PAID)])
	assert_eq(cells, [["60", "33"], ["60", "33"]] as Array[Array], "A página mostra o valor e o que o mercado paga como vieram (33), sem fazer a conta.")


func test_a_null_bridge_is_invalid() -> void:
	assert_false(_model.refresh(null, ACTOR, MARKET))
	assert_eq([_model.is_valid(), _model.rows().size(), _model.market_funds()], [false, 0, 0])


func test_every_sale_key_the_bridge_can_return_and_every_key_of_the_tab_has_a_text() -> void:
	var keys: Array[String] = [BridgePlayerSalesReplies.KEY_SOLD, BridgePlayerSalesReplies.FALLBACK_KEY]
	keys.append_array(BridgePlayerSalesReplies.FAILURE_KEYS.values())
	keys.append_array([SalePage.KEY_TITLE, SalePage.KEY_MARKET_FUNDS, SalePage.KEY_QUALITY, SalePage.KEY_SELL, SalePage.KEY_EMPTY, SalePage.KEY_UNAVAILABLE, SalePage.KEY_HINTS])
	keys.append_array(SalePage.COLUMN_KEYS.values())
	keys.append_array([SaleConfirm.KEY_TEXT, SaleConfirm.KEY_YES, SaleConfirm.KEY_BACK, MarketView.KEY_TAB_SALE])
	for key: String in keys:
		assert_true(_texts.has_key(key), "A chave `%s` tem texto em pt_br.json." % key)
		assert_false(_texts.get_text(key).is_empty(), "E o texto de `%s` não é vazio." % key)
	var own_keys: Array[String] = []
	for key: String in BridgePlayerSalesReplies.FAILURE_KEYS.values():
		if not own_keys.has(key):
			own_keys.append(key)
	own_keys.sort()
	assert_eq(own_keys, ["sale.in_use", "sale.integrity", "sale.market_no_funds", "sale.no_item", "sale.too_far"] as Array[String], "As cinco recusas com texto próprio (as outras caem em `sale.failed`).")
	var sold: String = _texts.get_text(BridgePlayerSalesReplies.KEY_SOLD, {"item": "Espada (Comum)", "paid": 30})
	assert_eq(sold, "Você vendeu Espada (Comum) por 30 moedas.", "O sucesso diz o item e o que foi pago.")
	var integrity: String = _texts.get_text("sale.integrity")
	for word: String in ["erro interno", "venda", "fabricação", "salva", "último salvamento"]:
		assert_true(integrity.contains(word), "A falha de integridade diz em palavras simples: `%s`." % word)
	var confirm: String = _texts.get_text(SaleConfirm.KEY_TEXT, {"item": "Espada (Comum)", "paid": 30})
	assert_eq(confirm, "Vender Espada (Comum) por 30 moedas? A venda não se desfaz.", "A confirmação diz a peça, o valor e que não se desfaz.")
