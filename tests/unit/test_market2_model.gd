extends GutTest
## O modelo de dados da tela de mercado no estilo B (`Market2Model`, src/presentation/ui/market2/market2_model.gd), com uma ponte ROTEIRIZADA (`Market2TestBridge`, sem jogo por baixo): uma linha por bem em ordem crescente de `good_id`, o que o jogador recebe por UMA unidade (a cotação de venda, não o `bid` da linha),
## o caixa e o povoado do mercado; os avisos de cada pedido na ordem do MERCADO_2 (a recusa da cotação, sem dinheiro, o mercado sem caixa, o que o jogador não leva); o "Máx." só com cotações; e a falha de leitura que deixa o modelo vazio e inválido (nenhum número velho passa por atual).

const ACTOR: int = 1
const BREAD: String = "bread"
const WOOD: String = "wood"
const ORE: String = "ore"
const KEY_NO_STOCK: String = "economy.trade.no_stock"
const KEY_BANNED: String = "economy.trade.banned"
const KEY_FAILED: String = "economy.trade.failed"

var _bridge: Market2TestBridge
var _model: Market2Model


## Três bens, cadastrados FORA de ordem de propósito (madeira antes de pão): o pão custa 10 e paga 7, o jogador leva 4 pães.
func before_each() -> void:
	_bridge = Market2TestBridge.new()
	_bridge.add_good(WOOD, 8, 6, 20)
	_bridge.add_good(BREAD, 10, 7, 30)
	_bridge.add_good(ORE, 40, 30, 0, true)
	_bridge.held = {BREAD: 4}
	_model = Market2Model.new()
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID), "A leitura da ponte roteirizada dá certo.")


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for line: Market2Model.Line in _model.lines():
		ids.append(line.good_id)
	return ids


func test_refresh_copies_the_numbers_and_lists_one_line_per_good_in_ascending_order() -> void:
	assert_true(_model.is_valid())
	assert_eq([_model.funds(), _model.weight(), _model.capacity(), _model.cash(), _model.settlement_id()], [200, 12, 100, 500, Market2TestBridge.SETTLEMENT], "O dinheiro, o peso, a capacidade, o caixa e o povoado são os da ponte.")
	assert_eq(_ids(), [BREAD, ORE, WOOD] as Array[String], "Uma linha por bem, em ordem crescente.")
	var bread: Market2Model.Line = _model.line_of(BREAD)
	assert_eq([bread.ask, bread.stock, bread.is_in_shortage, bread.owned, bread.receive, bread.refusal], [10, 30, false, 4, 7, ""], "O pão: compra 10, estoque 30, o jogador leva 4 e recebe 7 por unidade.")
	var ore: Market2Model.Line = _model.line_of(ORE)
	assert_eq([ore.ask, ore.stock, ore.is_in_shortage, ore.owned, ore.receive], [40, 0, true, 0, 0], "O minério em falta fica marcado; quem não leva nada não tem preço de venda.")
	assert_null(_model.line_of("nope"), "Um bem que o mercado não tem não tem linha.")


func test_the_price_of_a_carried_good_is_the_quote_not_the_bid_of_the_row() -> void:
	_bridge.step = 0
	_bridge.rows[1].bid = 99
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	assert_eq(_model.line_of(BREAD).receive, 99, "O valor vem da cotação de 1 unidade (aqui roteirizada pelo `bid`), e a cotação é o que a ponte devolve.")
	_bridge.refusals["sell:bread"] = EconomyCodes.MARKET_FULL
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	assert_eq(_model.line_of(BREAD).receive, 0, "Cotação recusada: nada a receber, mesmo com `bid` na linha.")


func test_a_carried_good_the_market_does_not_buy_says_why() -> void:
	_bridge.refusals["sell:bread"] = EconomyCodes.MARKET_FULL
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	assert_eq([_model.line_of(BREAD).receive, _model.line_of(BREAD).refusal], [0, "economy.trade.market_full"], "Mercado cheio: a linha guarda a chave do motivo.")
	_bridge.refusals.clear()
	_bridge.cash = 5
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	assert_eq([_model.line_of(BREAD).receive, _model.line_of(BREAD).refusal], [0, Market2Model.KEY_MARKET_NO_FUNDS], "Caixa menor que o preço de uma unidade: sem caixa.")


func test_any_failed_read_leaves_the_model_empty_and_invalid_and_the_next_good_read_replaces_everything() -> void:
	_bridge.player_readable = false
	assert_false(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID), "Sem conta: falha.")
	assert_false(_model.is_valid())
	assert_eq([_ids().size(), _model.funds(), _model.cash(), _model.settlement_id()], [0, 0, 0, ""], "Falhou: nenhum número velho fica.")
	assert_false(_model.verdict(BREAD, 1, Market2Model.SIDE_BUY).quoted, "Sem leitura, nenhuma conta de pedido.")
	assert_false(_model.refresh(null, ACTOR, Market2TestBridge.MARKET_ID), "Ponte nula: falha.")
	assert_false(_model.refresh(_bridge, ACTOR, 99999), "Mercado que não existe: falha.")
	_bridge.player_readable = true
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	assert_eq(_ids().size(), 3, "Depois de uma leitura boa, o modelo volta inteiro.")


func test_a_buy_verdict_has_total_average_and_the_money_after_and_warns_only_without_funds() -> void:
	_bridge.step = 2
	var made: Market2Model.Verdict = _model.verdict(BREAD, 3, Market2Model.SIDE_BUY)
	assert_eq([made.quoted, made.total, made.average, made.funds_after, made.warning_key], [true, 36, 12, 164, ""], "3 pães: 10 + 12 + 14 = 36, média 12, sobram 164.")
	assert_true(made.is_clear())
	_bridge.funds = 30
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	made = _model.verdict(BREAD, 3, Market2Model.SIDE_BUY)
	assert_eq([made.quoted, made.total, made.warning_key], [true, 36, Market2Model.KEY_NO_FUNDS], "Sem dinheiro para a conta toda: o aviso.")
	assert_false(made.is_clear())


func test_a_refused_quote_gives_the_warning_of_its_code_and_no_numbers() -> void:
	_bridge.refusals["buy:ore"] = EconomyCodes.INSUFFICIENT_STOCK
	var made: Market2Model.Verdict = _model.verdict(ORE, 1, Market2Model.SIDE_BUY)
	assert_eq([made.quoted, made.total, made.warning_key], [false, 0, KEY_NO_STOCK], "Sem estoque: a chave da recusa, sem total.")
	assert_eq(made.funds_after, 200, "O dinheiro fica como está.")
	_bridge.refusals["buy:ore"] = EconomyCodes.TRADE_BANNED
	assert_eq(_model.verdict(ORE, 1, Market2Model.SIDE_BUY).warning_key, KEY_BANNED, "Comércio proibido.")
	_bridge.refusals["buy:ore"] = "CODIGO_DESCONHECIDO"
	assert_eq(_model.verdict(ORE, 1, Market2Model.SIDE_BUY).warning_key, KEY_FAILED, "Código que ninguém conhece: o texto geral, nunca um texto inventado.")


func test_a_sell_verdict_checks_the_market_cash_and_then_what_the_player_carries() -> void:
	_bridge.step = 1
	var made: Market2Model.Verdict = _model.verdict(BREAD, 3, Market2Model.SIDE_SELL)
	assert_eq([made.quoted, made.total, made.average, made.funds_after, made.warning_key], [true, 18, 6, 218, ""], "3 pães: 7 + 6 + 5 = 18, média 6, o jogador passa a ter 218.")
	made = _model.verdict(BREAD, 5, Market2Model.SIDE_SELL)
	assert_eq(made.warning_key, Market2Model.KEY_NO_GOODS, "Vender 5 levando 4: o jogador não tem o bastante.")
	_bridge.cash = 10
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	made = _model.verdict(BREAD, 5, Market2Model.SIDE_SELL)
	assert_eq(made.warning_key, Market2Model.KEY_MARKET_NO_FUNDS, "Caixa pequeno e quantidade grande: o aviso do caixa vem antes (ordem do MERCADO_2).")


func test_max_quantity_stops_at_the_first_warning_and_never_goes_below_one_or_above_the_search_limit() -> void:
	_bridge.step = 0
	assert_eq(_model.max_quantity(BREAD, Market2Model.SIDE_BUY), 20, "200 de dinheiro a 10 cada: 20 pães.")
	assert_eq(_model.max_quantity(BREAD, Market2Model.SIDE_SELL), 4, "Vender: só os 4 que o jogador leva.")
	_bridge.funds = 100000
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	assert_eq(_model.max_quantity(BREAD, Market2Model.SIDE_BUY), Market2Model.MAX_SEARCH, "Com dinheiro de sobra, o limite da busca.")
	_bridge.funds = 5
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	assert_eq(_model.max_quantity(BREAD, Market2Model.SIDE_BUY), 1, "Nem 1 sai: devolve 1 (o aviso aparece na barra).")
	_bridge.funds = 200
	assert_true(_model.refresh(_bridge, ACTOR, Market2TestBridge.MARKET_ID))
	assert_eq(_model.max_quantity(WOOD, Market2Model.SIDE_BUY), 25, "Com dinheiro de volta, a madeira a 8 chega a 25.")
	_bridge.refusals["buy:wood"] = EconomyCodes.INSUFFICIENT_STOCK
	assert_eq(_model.max_quantity(WOOD, Market2Model.SIDE_BUY), 1, "Cotação recusada: devolve 1.")


func test_the_model_only_reads_quotes_and_never_writes() -> void:
	var asked: int = _bridge.quotes_asked
	_model.verdict(BREAD, 2, Market2Model.SIDE_BUY)
	_model.max_quantity(BREAD, Market2Model.SIDE_SELL)
	assert_gt(_bridge.quotes_asked, asked, "Cada conta é uma cotação da ponte (consulta, sem executar).")
	assert_eq([_bridge.funds, _bridge.cash, _bridge.held[BREAD]], [200, 500, 4], "Nada mudou na ponte roteirizada.")
