extends GutTest
## O apresentador da tela de mercado no estilo B (`Market2Presenter`, src/presentation/ui/market2/market2_presenter.gd), com a ponte ROTEIRIZADA e os textos de verdade (`data/text/pt_br.json`): as duas linhas das listas ("O mercado vende" e "Você leva", com a palavra do motivo quando o mercado não paga),
## e a barra de pedido (nome, média, total, dinheiro de agora e de depois, o aviso escrito, a nota de que o preço muda com a quantidade e o botão ligado só quando nada barra). Toda frase vem do arquivo de textos, por chave.

const ACTOR: int = 1
const BREAD: String = "bread"
const ORE: String = "ore"
const BUY: String = Market2Model.SIDE_BUY
const SELL: String = Market2Model.SIDE_SELL

var _bridge: Market2TestBridge
var _model: Market2Model
var _texts: UiText


func before_all() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	_texts = loaded.texts


## Pão (10 / 7, estoque 30) e minério em falta (40 / 30, estoque 0); o jogador leva 4 pães e tem 200.
func before_each() -> void:
	_bridge = Market2TestBridge.new()
	_bridge.add_good(BREAD, 10, 7, 30)
	_bridge.add_good(ORE, 40, 30, 0, true)
	_bridge.held = {BREAD: 4}
	_refresh()


func _refresh() -> void:
	_model = Market2Model.new()
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))


func _t(key: String, values: Dictionary = {}) -> String:
	return _texts.get_text(key, values)


func _order(good_id: String, quantity: int, side: String, is_paused: bool = false) -> Market2Presenter.Order:
	return Market2Presenter.order(_model, good_id, quantity, side, _texts, is_paused)


func test_a_sell_row_shows_the_unit_price_and_the_stock_and_writes_the_shortage_in_words() -> void:
	var bread: Market2Presenter.Cells = Market2Presenter.sell_cells(_model.line_of(BREAD), _texts)
	assert_eq([bread.good_id, bread.image_id, bread.title, bread.first, bread.second, bread.second_tone], [BREAD, BREAD, _t("good.bread.name"), "10", "30", Market2Presenter.Tone.NORMAL], "O pão: a imagem do pão, o nome, o preço e o estoque.")
	var ore: Market2Presenter.Cells = Market2Presenter.sell_cells(_model.line_of(ORE), _texts)
	assert_eq([ore.first, ore.second, ore.second_tone], ["40", _t("ui.market.shortage", {"stock": 0}), Market2Presenter.Tone.WARN], "Em falta: a palavra vem escrita (a cor só reforça).")
	assert_string_contains(ore.second, "falta")


func test_a_carry_row_shows_how_many_and_what_one_unit_pays_or_the_word_why_not() -> void:
	var cells: Market2Presenter.Cells = Market2Presenter.carry_cells(_model.line_of(BREAD), _texts)
	assert_eq([cells.first, cells.second, cells.second_tone], ["4", "7", Market2Presenter.Tone.NORMAL], "Leva 4 e recebe 7 por unidade.")
	_bridge.refusals["sell:bread"] = EconomyCodes.MARKET_FULL
	_refresh()
	cells = Market2Presenter.carry_cells(_model.line_of(BREAD), _texts)
	assert_eq([cells.second, cells.second_tone], [_t("ui.market.not_buying"), Market2Presenter.Tone.MUTED], "Mercado cheio: a palavra do motivo, apagada.")
	_bridge.refusals.clear()
	_bridge.cash = 5
	_refresh()
	cells = Market2Presenter.carry_cells(_model.line_of(BREAD), _texts)
	assert_eq([cells.second, cells.second_tone], [_t("ui.market.no_cash"), Market2Presenter.Tone.MUTED], "Sem caixa: a palavra do motivo, apagada.")


func test_a_buy_order_writes_name_average_total_and_the_money_change_and_lets_the_player_act() -> void:
	_bridge.step = 2
	var order: Market2Presenter.Order = _order(BREAD, 3, BUY)
	assert_eq([order.good_id, order.image_id, order.title, order.side], [BREAD, BREAD, _t("good.bread.name"), BUY], "O bem da barra é o escolhido, com a imagem dele.")
	assert_eq([order.average, order.total, order.funds_change], [_t("ui.market.average", {"average": 12}), "36", _t("ui.market.funds_change", {"before": 200, "after": 164})], "3 pães: média 12, total 36, o dinheiro vai de 200 a 164.")
	assert_eq([order.action_text, order.warning, order.can_act], [_t("ui.market.buy"), "", true], "Sem aviso, o botão Comprar está ligado.")
	assert_eq(order.note, _t("ui.market.price_rises"), "Comprando mais de uma, a média passou do preço da unidade: a nota aparece.")
	assert_eq(_order(BREAD, 1, BUY).note, "", "Uma unidade: nenhuma nota.")
	_bridge.step = 0
	assert_eq(_order(BREAD, 3, BUY).note, "", "Preço sem variação: nenhuma nota.")


func test_a_warning_turns_the_button_off_writes_the_phrase_and_never_promises_a_money_change() -> void:
	_bridge.step = 2
	_bridge.funds = 30
	_refresh()
	var order: Market2Presenter.Order = _order(BREAD, 3, BUY)
	assert_eq([order.warning, order.can_act, order.total, order.funds_change], [_t("economy.trade.no_funds"), false, "36", "30"], "Sem dinheiro: o aviso escrito, o botão apagado, o total à vista e o dinheiro como está (sem o \"depois\").")
	var sell: Market2Presenter.Order = _order(BREAD, 5, SELL)
	assert_eq([sell.warning, sell.can_act, sell.action_text], [_t("economy.trade.no_goods"), false, _t("ui.market.sell")], "Vender mais do que leva: o aviso do que falta.")


func test_a_refused_quote_has_no_numbers_and_the_phrase_of_the_refusal() -> void:
	_bridge.refusals["buy:ore"] = EconomyCodes.INSUFFICIENT_STOCK
	var order: Market2Presenter.Order = _order(ORE, 1, BUY)
	assert_eq([order.total, order.average, order.funds_change, order.warning, order.can_act], ["", "", "200", _t("economy.trade.no_stock"), false], "Sem estoque: sem total nem média, o dinheiro como está e o aviso do motivo.")


func test_a_paused_clock_turns_the_button_off_without_inventing_a_warning() -> void:
	var order: Market2Presenter.Order = _order(BREAD, 2, BUY, true)
	assert_eq([order.can_act, order.warning, order.total], [false, "", "20"], "Pausado: o botão apaga, os números continuam e nenhum aviso falso aparece.")


func test_a_sell_order_notes_the_average_drop_only_from_two_units_and_only_when_it_happens() -> void:
	_bridge.step = 1
	assert_eq(_order(BREAD, 3, SELL).note, _t("ui.market.price_drops"), "Vendendo 3, a média ficou abaixo do que a primeira paga: a nota aparece.")
	assert_eq(_order(BREAD, 1, SELL).note, "", "Uma unidade: nenhuma nota.")
	_bridge.step = 0
	assert_eq(_order(BREAD, 3, SELL).note, "", "Preço sem variação: nenhuma nota.")


func test_an_unknown_good_or_an_invalid_model_gives_an_empty_order_with_the_button_off() -> void:
	var order: Market2Presenter.Order = _order("nope", 1, BUY)
	assert_eq([order.good_id, order.title, order.total, order.can_act, order.action_text], ["", "", "", false, _t("ui.market.buy")], "Bem que o mercado não tem: barra vazia, botão apagado.")
	_bridge.player_readable = false
	_model = Market2Model.new()
	assert_false(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	order = _order(BREAD, 1, SELL)
	assert_eq([order.good_id, order.can_act, order.action_text], ["", false, _t("ui.market.sell")], "Modelo inválido: barra vazia, botão apagado.")


func test_every_text_the_presenter_and_the_model_use_exists_in_the_text_file() -> void:
	var keys: Array[String] = [
		Market2Presenter.KEY_SHORTAGE, Market2Presenter.KEY_NOT_BUYING, Market2Presenter.KEY_NO_CASH, Market2Presenter.KEY_AVERAGE, Market2Presenter.KEY_FUNDS_CHANGE,
		Market2Presenter.KEY_PRICE_RISES, Market2Presenter.KEY_PRICE_DROPS, Market2Presenter.KEY_BUY, Market2Presenter.KEY_SELL,
		Market2Model.KEY_NO_FUNDS, Market2Model.KEY_NO_GOODS, Market2Model.KEY_MARKET_NO_FUNDS, Market2Model.KEY_MARKET_FULL,
	]
	for key: String in BridgePlayerEconomyReplies.PlayerTradeReply.FAILURE_KEYS.values():
		keys.append(key)
	keys.append(BridgePlayerEconomyReplies.PlayerTradeReply.FALLBACK_KEY)
	for key: String in keys:
		assert_true(_texts.has_key(key), "Falta o texto %s." % key)
