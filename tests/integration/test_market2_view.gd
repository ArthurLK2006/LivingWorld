extends GutTest
## A tela de mercado no estilo B (`Market2View`, src/presentation/ui/market2/market2_view.gd), sem janela, com o jogo REAL (`res://data`), a ponte real e os textos de verdade, como em `test_market_view.gd` (a tela de hoje, que segue valendo com `LW_MARKET_CLASSIC=1`): o jogador junto ao mercado `a_market_01`, com a conta aberta.
## Confere que as duas listas mostram o mesmo que as consultas da ponte e nenhum texto de chave que falta; que escolher a linha (clique ou Enter) muda o pedido e só passar o foco por ela não; que comprar e vender enviam UM pedido com o bem, a quantidade e o lado certos e mostram o texto da resposta; que cada aviso (sem dinheiro, sem o bem) aparece escrito ANTES de apertar
## e apaga o botão; que "Máx." acha a maior quantidade sem aviso; que o relógio parado, a tela fechada e a falta de conta não enviam nada; que as abas trocam as páginas; e que abrir, atualizar e fechar não mudam o `state_hash`.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 106
const SETTLEMENT: String = "test_settlement_a"
const MARKET_PLACE_ID: String = "a_market_01"
const BREAD: String = "bread"
const WOOD: String = "wood"
const TOOL: String = "tool"
const TOOLS_TOO_MANY: int = 5
const TOO_FAR_M: float = 3.5
const GOOD_COUNT: int = 10
const BUY: String = Market2Model.SIDE_BUY
const SELL: String = Market2Model.SIDE_SELL
const KEY_FOR_MISSING_TEXT: String = "\\[[a-z_]+(\\.[a-z_]+)+\\]"

var _terrain: TerrainData
var _places: Array[Place] = []
var _center: Vector3
var _setup: EconomySetup
var _texts: UiText
var _host: SimulationHostNode
var _bridge: SpyBridge
var _economy: EconomyModule
var _actor_id: int = 0
var _market_id: int = 0
var _frozen: Array[Node] = []
var _view: Market2View


## Ponte que ANOTA cada `request_trade` (argumentos e resposta) e repassa à de verdade: prova o que a tela enviou e dá o `total` da resposta.
class SpyBridge:
	extends SimBridge

	var calls: Array[Array] = []
	var replies: Array[BridgePlayerEconomyReplies.PlayerTradeReply] = []

	func request_trade(actor_id: int, market_id: int, good_id: String, quantity: int, side: String) -> BridgePlayerEconomyReplies.PlayerTradeReply:
		var reply: BridgePlayerEconomyReplies.PlayerTradeReply = super.request_trade(actor_id, market_id, good_id, quantity, side)
		calls.append([actor_id, market_id, good_id, quantity, side])
		replies.append(reply)
		return reply


## Ponte que declara todos os bens em falta (a escassez real leva dias sem estoque; a tela só copia a marca).
class ShortageBridge:
	extends SimBridge

	func peek_economy_markets() -> BridgeEconomyReplies.EconomyMarketsReply:
		var reply: BridgeEconomyReplies.EconomyMarketsReply = super()
		for entry: BridgeEconomyReplies.EconomyMarketEntry in reply.markets:
			for row: BridgeEconomyReplies.EconomyMarketRow in entry.rows:
				row.is_in_shortage = true
		return reply


## Ponte que, depois de `is_broken = true`, perde a leitura do jogador (como se a conta sumisse com a tela aberta).
class FlakyBridge:
	extends SimBridge

	var is_broken: bool = false

	func peek_player_economy(actor_id: int) -> BridgePlayerEconomyReplies.PlayerEconomyReply:
		if is_broken:
			return BridgePlayerEconomyReplies.PlayerEconomyReply.new(Result.failure("TEST_NO_ACCOUNT", "sem conta"))
		return super(actor_id)


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	_places = settlements.places
	for place: Place in _places:
		if place.id == MARKET_PLACE_ID:
			_center = place.position
	_setup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(_setup.result.ok, _setup.result.message)
	var texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts.result.ok, texts.result.message)
	_texts = texts.texts


## Um jogo só com o personagem e a economia (sem NPCs), com o jogador junto ao mercado e a conta aberta, dois `Node3D` para a tela parar e a tela FECHADA, ligada a uma ponte espiã.
func before_each() -> void:
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _setup)
	_bridge = SpyBridge.new(_host, _terrain, _places)
	_economy = _host.economy
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _center, 0.0).ok, "O jogador começa junto ao mercado.")
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	_market_id = _economy.peek_market_of(SETTLEMENT).market_id
	_frozen.clear()
	for _index: int in 2:
		var body: Node3D = Node3D.new()
		add_child_autofree(body)
		_frozen.append(body)
	_view = _make_view(_bridge, _actor_id)


func after_each() -> void:
	_host.runner.finish()
	_host.free()


func _make_view(bridge: SimBridge, actor_id: int) -> Market2View:
	var view: Market2View = Market2View.new()
	add_child_autofree(view)
	assert_true(view.setup(bridge, _texts, actor_id, _frozen))
	watch_signals(view)
	return view


func _text(key: String, values: Dictionary = {}) -> String:
	return _texts.get_text(key, values)


## Dá `quantity` do bem ao jogador, tirando do estoque do mercado (o jogador não começa levando bens).
func _give(good_id: String, quantity: int) -> void:
	assert_true(_economy.request_transfer_goods(_market_id, _actor_id, good_id, quantity).ok, "O jogador passa a levar %d de %s." % [quantity, good_id])


func _bar() -> Market2Order:
	return _view.order_bar()


func _set_quantity(good_id: String, side: String, quantity: int) -> void:
	_view.choose(_view.row_of(side, good_id))
	_bar().quantity_box().value = quantity


func _press_action() -> void:
	_bar().action_button().pressed.emit()


func _result_text() -> String:
	return _view.layout().result.text


func _action(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _player() -> BridgePlayerEconomyReplies.PlayerEconomyReply:
	return _bridge.peek_player_economy(_actor_id)


func _market_row(good_id: String) -> BridgeEconomyReplies.EconomyMarketRow:
	for entry: BridgeEconomyReplies.EconomyMarketEntry in _bridge.peek_economy_markets().markets:
		if entry.market_id == _market_id:
			for row: BridgeEconomyReplies.EconomyMarketRow in entry.rows:
				if row.good_id == good_id:
					return row
	return null


## O caixa do mercado como a ponte o informa.
func _market_cash() -> int:
	for entry: BridgeEconomyReplies.EconomyMarketEntry in _bridge.peek_economy_markets().markets:
		if entry.market_id == _market_id:
			return entry.cash
	return -1


func _owned(good_id: String) -> int:
	for held: Dictionary in _player().goods:
		if held["good_id"] == good_id:
			return int(held["quantity"])
	return 0


func _visible_carry_ids() -> Array[String]:
	var ids: Array[String] = []
	for row: Node in _view.layout().carry_list.get_children():
		if (row as Market2Row).visible:
			ids.append((row as Market2Row).good_id)
	return ids


## A tela inteira (dinheiro, peso, caixa, as 10 linhas de comprar e as de vender) é igual ao que a ponte diz agora.
func _assert_screen_matches_the_bridge() -> void:
	var board: Market2Layout = _view.layout()
	var player: BridgePlayerEconomyReplies.PlayerEconomyReply = _player()
	assert_eq(board.funds.text, str(player.funds), "O dinheiro da bolsa de moedas.")
	assert_eq(board.weight.text, _text("ui.market.weight", {"weight": player.carried_weight, "capacity": player.capacity}), "O peso.")
	assert_eq(board.cash.text, _text("ui.market.merchant_cash", {"cash": _market_cash()}), "O caixa do mercado.")
	var carried: Array[String] = []
	for held: Dictionary in player.goods:
		carried.append(str(held["good_id"]))
	carried.sort()
	assert_eq(_visible_carry_ids(), carried, "A lista da direita mostra só o que o jogador leva.")
	var shown: int = 0
	for row: Node in board.sells_list.get_children():
		var buy_row: Market2Row = row as Market2Row
		var source: BridgeEconomyReplies.EconomyMarketRow = _market_row(buy_row.good_id)
		var stock: String = _text("ui.market.shortage", {"stock": source.stock}) if source.is_in_shortage else str(source.stock)
		assert_eq([buy_row.title_text(), buy_row.first_text(), buy_row.second_text(), buy_row.art_id()], [_text("good.%s.name" % buy_row.good_id), str(source.ask), stock, buy_row.good_id], "A linha de %s à esquerda." % buy_row.good_id)
		shown += 1
	assert_eq(shown, GOOD_COUNT, "Uma linha por bem do mercado.")
	for good_id: String in carried:
		var carry_row: Market2Row = _view.row_of(SELL, good_id)
		var unit: BridgePlayerEconomyReplies.TradeQuoteReply = _bridge.peek_trade_quote(_actor_id, _market_id, good_id, 1, SELL)
		assert_true(unit.result.ok, "Pré-condição: o mercado paga uma unidade de %s." % good_id)
		assert_eq([carry_row.first_text(), carry_row.second_text()], [str(_owned(good_id)), str(unit.total)], "A linha de %s à direita." % good_id)


func test_setup_refuses_null_parts_and_a_new_view_is_closed_hidden_and_not_processing() -> void:
	var bare: Market2View = Market2View.new()
	add_child_autofree(bare)
	assert_false(bare.setup(null, _texts, _actor_id, _frozen))
	assert_push_error("Market2View.setup")
	assert_false(bare.setup(_bridge, null, _actor_id, _frozen))
	assert_push_error("Market2View.setup")
	bare.open(_market_id)
	assert_false(bare.is_open(), "Sem `setup` nada abre.")
	assert_eq([_view.is_open(), _view.visible, _view.is_processing(), _view.layer], [false, false, false, MarketView.LAYER_INDEX])
	_view.open(_market_id)
	assert_eq([_view.is_open(), _view.visible, _view.is_processing()], [true, true, true], "Aberta: visível e atualizando sozinha.")
	_view.close()
	assert_eq([_view.is_open(), _view.visible, _view.is_processing()], [false, false, false], "Fechada de novo: invisível e sem processar.")


func test_open_shows_what_the_bridge_says_and_no_text_of_a_missing_key() -> void:
	_give(BREAD, 3)
	_give(TOOL, 1)
	_view.open(_market_id)
	_assert_screen_matches_the_bridge()
	assert_eq(_view.layout().title.text, _text("ui.market.title_of", {"settlement": _text("settlement.%s.name" % SETTLEMENT)}), "O título leva o nome do povoado.")
	assert_eq(_result_text(), "", "A linha de resultado nasce limpa.")
	assert_eq([_view.selected_good_id(), _view.selected_side()], [BREAD, BUY], "A primeira linha (em ordem de bem) já vem escolhida, do lado de comprar.")
	var missing: RegEx = RegEx.create_from_string(KEY_FOR_MISSING_TEXT)
	var board: Market2Layout = _view.layout()
	var shown: Array[String] = [board.sells_title.text, board.carry_title.text, board.market_tab.text, board.contracts_tab.text, board.sale_tab.text, _bar().max_button().text, _bar().action_button().text]
	for head: Label in board.sells_heads + board.carry_heads:
		shown.append(head.text)
	for node: Node in _view.find_children("*", "Label", true, false):
		shown.append((node as Label).text)
	for text: String in shown:
		assert_null(missing.search(text), "Texto de chave que falta: %s." % text)
	assert_eq([board.sells_heads[1].text, board.carry_heads[2].text, _bar().max_button().text], [_text("ui.market.column_pay"), _text("ui.market.column_receive"), _text("ui.market.max")])


func test_choosing_a_row_by_click_or_enter_changes_the_order_and_only_passing_the_focus_does_not() -> void:
	_give(BREAD, 3)
	_view.open(_market_id)
	var carry_row: Market2Row = _view.row_of(SELL, BREAD)
	assert_eq(get_viewport().gui_get_focus_owner(), _view.row_of(BUY, BREAD), "A linha escolhida tem o foco.")
	_view.row_of(BUY, WOOD).grab_focus()
	carry_row.grab_focus()
	assert_eq([_view.selected_good_id(), _view.selected_side(), _bar().action_button().text], [BREAD, BUY, _text("ui.market.buy")], "Só passar o foco pelas linhas (Tab, setas), inclusive pela lista da direita, NÃO muda o pedido.")
	_view.row_of(BUY, WOOD).pressed.emit()
	assert_eq([_view.selected_good_id(), _view.selected_side(), _bar().title_text()], [WOOD, BUY, _text("good.wood.name")], "Clicar ou apertar Enter numa linha a escolhe e a barra de pedido troca de bem.")
	assert_true(_view.row_of(BUY, WOOD).button_pressed and not _view.row_of(BUY, BREAD).button_pressed, "Só a linha escolhida fica apertada.")
	assert_eq(get_viewport().gui_get_focus_owner(), _bar().quantity_box().get_line_edit(), "E leva o foco à quantidade.")
	carry_row.pressed.emit()
	assert_eq([_view.selected_good_id(), _view.selected_side(), _bar().action_button().text], [BREAD, SELL, _text("ui.market.sell")], "Escolher uma linha da direita passa o pedido a vender.")
	assert_false(_view.row_of(BUY, WOOD).button_pressed, "E solta a de antes, mesmo do outro lado.")
	var board: Market2Layout = _view.layout()
	var first_buy: Market2Row = _view.row_of(BUY, BREAD)
	assert_eq(board.sale_tab.get_node(board.sale_tab.focus_next), first_buy, "Tab: a lista da esquerda tem uma parada só, a primeira linha (a escolhida agora está na direita).")
	assert_eq(first_buy.get_node(first_buy.focus_next), carry_row, "E a da direita, a linha escolhida.")


func test_buying_sends_one_request_and_shows_the_answer_the_money_and_what_the_player_now_carries() -> void:
	_view.open(_market_id)
	var funds_before: int = _player().funds
	_set_quantity(BREAD, BUY, 2)
	var quote: BridgePlayerEconomyReplies.TradeQuoteReply = _bridge.peek_trade_quote(_actor_id, _market_id, BREAD, 2, BUY)
	assert_eq([_bar().total_text(), _bar().action_button().disabled], [str(quote.total), false], "Antes de apertar, o total é o da cotação e o botão está ligado.")
	assert_eq(_bar().funds_text(), _text("ui.market.funds_change", {"before": funds_before, "after": funds_before - quote.total}), "E o dinheiro mostra de quanto para quanto.")
	_press_action()
	assert_eq(_bridge.calls, [[_actor_id, _market_id, BREAD, 2, BUY]] as Array[Array], "Saiu UM pedido, com o bem, a quantidade e o lado escolhidos.")
	var reply: BridgePlayerEconomyReplies.PlayerTradeReply = _bridge.replies[-1]
	assert_true(reply.result.ok, reply.result.message)
	assert_eq(reply.total, quote.total, "A conta cotada é a que foi cobrada.")
	assert_eq(_result_text(), "%s %s" % [_text("economy.trade.bought"), _text("ui.market.total", {"total": reply.total})], "O texto da resposta e o total dela.")
	_assert_screen_matches_the_bridge()
	assert_eq(_view.row_of(SELL, BREAD).first_text(), "2", "Os 2 pães aparecem na lista da direita.")


func test_selling_from_the_right_list_sends_a_sell_request_and_selling_it_all_keeps_a_sale_order_turned_off() -> void:
	_give(BREAD, 3)
	_view.open(_market_id)
	_set_quantity(BREAD, SELL, 2)
	assert_eq(_bar().action_button().text, _text("ui.market.sell"))
	_press_action()
	assert_eq(_bridge.calls, [[_actor_id, _market_id, BREAD, 2, SELL]] as Array[Array], "Saiu UM pedido de venda.")
	assert_true(_bridge.replies[-1].result.ok)
	assert_eq(_result_text(), "%s %s" % [_text("economy.trade.sold"), _text("ui.market.total", {"total": _bridge.replies[-1].total})])
	_assert_screen_matches_the_bridge()
	_set_quantity(BREAD, SELL, 1)
	_press_action()
	assert_eq(_visible_carry_ids(), [] as Array[String], "Vendeu tudo: a linha da direita some e a frase de que não leva nada aparece.")
	assert_true(_view.layout().nothing.visible)
	assert_eq([_view.selected_good_id(), _view.selected_side()], [BREAD, SELL], "O pedido continua sendo de VENDER esse pão: o botão não vira Comprar debaixo do dedo.")
	assert_eq([_bar().action_button().text, _bar().action_button().disabled, _bar().info_text()], [_text("ui.market.sell"), true, _text("economy.trade.no_goods")], "Apagado, com o aviso de que ele não leva mais.")
	assert_false(_view.row_of(BUY, BREAD).button_pressed, "Nenhuma linha fica apertada.")
	var sent: int = _bridge.calls.size()
	_view.refresh()
	assert_eq([_view.selected_side(), _bar().action_button().disabled, _bridge.calls.size()], [SELL, true, sent], "A atualização de cada segundo não troca o lado, e nada é enviado.")
	_view.row_of(BUY, BREAD).pressed.emit()
	assert_eq([_view.selected_side(), _bar().action_button().text, _bar().action_button().disabled], [BUY, _text("ui.market.buy"), false], "Comprar o pão só começa quando o jogador escolhe a linha da esquerda.")


func test_each_visit_starts_on_the_buy_side_of_the_last_good() -> void:
	_give(BREAD, 3)
	_view.open(_market_id)
	_set_quantity(BREAD, SELL, 2)
	assert_eq(_view.selected_side(), SELL, "Controle: a escolha estava na lista da direita.")
	_view.close()
	_view.open(_market_id)
	assert_eq([_view.selected_good_id(), _view.selected_side(), _bar().action_button().text, _bar().quantity()], [BREAD, BUY, _text("ui.market.buy"), MarketLayout.QUANTITY_DEFAULT], "Ao abrir de novo o pedido recomeça pelo lado de comprar, com a quantidade em 1.")


func test_each_warning_is_written_before_pressing_and_turns_the_button_off() -> void:
	_view.open(_market_id)
	var quote: EconomyReplies.QuoteQuery = _economy.peek_quote(_actor_id, _market_id, TOOL, TOOLS_TOO_MANY, BUY)
	assert_true(quote.result.ok and quote.total > _player().funds, "Pré-condição dos dados: %d ferramentas custam mais do que o jogador tem." % TOOLS_TOO_MANY)
	_set_quantity(TOOL, BUY, TOOLS_TOO_MANY)
	assert_eq([_bar().info_text(), _bar().info_variation(), _bar().action_button().disabled], [_text("economy.trade.no_funds"), Inventory2Theme.WARN, true], "Sem dinheiro: a frase escrita, em vermelho, e o botão apagado.")
	assert_eq(_bar().funds_text(), str(_player().funds), "Com aviso, o dinheiro fica como está (nenhum \"depois\" que não acontece).")
	_give(BREAD, 1)
	_set_quantity(BREAD, SELL, 2)
	assert_eq([_bar().info_text(), _bar().action_button().disabled], [_text("economy.trade.no_goods"), true], "Vender mais do que leva: o aviso do que falta.")
	assert_eq(_bridge.calls.size(), 0, "Os avisos não enviam nada.")


func test_a_refusal_of_the_answer_is_shown_with_its_own_text_and_changes_nothing() -> void:
	_view.open(_market_id)
	assert_lt(MarketReach.MARKET_REACH_M, TOO_FAR_M, "Pré-condição: 3,5 m passa do alcance do mercado.")
	assert_true(_bridge.request_report_position(_actor_id, _center + Vector3(TOO_FAR_M, 0.0, 0.0), 0.0).ok)
	var hash_before: String = _host.runner.world.state_hash()
	var funds_before: int = _player().funds
	_set_quantity(BREAD, BUY, 1)
	assert_false(_bar().action_button().disabled, "A cotação não confere o alcance: o botão fica ligado e a resposta recusa.")
	_press_action()
	assert_eq(_bridge.calls.size(), 1, "O pedido saiu.")
	assert_false(_bridge.replies[-1].result.ok)
	assert_eq(_result_text(), _text("economy.trade.too_far"), "O texto da recusa.")
	assert_eq([_player().funds, _host.runner.world.state_hash()], [funds_before, hash_before], "A recusa não mudou nada.")


func test_max_finds_the_largest_quantity_without_a_warning() -> void:
	_view.open(_market_id)
	_view.choose(_view.row_of(BUY, BREAD))
	var model: Market2Model = Market2Model.new()
	assert_true(model.refresh(_bridge, _actor_id, _market_id))
	var expected: int = model.max_quantity(BREAD, BUY)
	assert_between(expected, 1, Market2Model.MAX_SEARCH, "Pré-condição: há uma quantidade máxima dentro do limite.")
	_bar().max_button().pressed.emit()
	assert_eq([_bar().quantity(), _bar().info_text(), _bar().action_button().disabled], [expected, "", false], "O Máx. põe a maior quantidade que sai sem aviso.")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(_bar().quantity_box().get_line_edit().text, str(expected), "O campo MOSTRA o número que a barra usa, não só guarda o valor.")
	if expected < Market2Model.MAX_SEARCH:
		_bar().quantity_box().value = expected + 1
		assert_ne(_bar().info_text(), "", "Uma a mais já traz o aviso.")


func test_a_paused_clock_turns_the_button_off_and_nothing_is_sent() -> void:
	_view.open(_market_id)
	assert_false(_bar().action_button().disabled, "Controle: com o relógio andando o botão está ligado.")
	assert_true(_bridge.request_pause(true).ok)
	_view.buy()
	assert_eq(_bridge.calls.size(), 0, "Pausado há instantes, antes de a tela atualizar: nada é enviado.")
	_view.refresh()
	assert_true(_bar().action_button().disabled, "Pausado: o botão apaga, sem aviso falso.")
	assert_eq(_bar().info_text(), "")
	assert_true(_bridge.request_pause(false).ok)
	_view.refresh()
	assert_false(_bar().action_button().disabled, "O relógio voltou a andar.")
	_view.buy()
	assert_eq(_bridge.calls.size(), 1, "Voltou a enviar.")


func test_open_freezes_the_nodes_and_close_gives_back_the_mode_they_had() -> void:
	_frozen[0].process_mode = Node.PROCESS_MODE_ALWAYS
	_view.open(_market_id)
	_view.open(_market_id)
	for node: Node in _frozen:
		assert_eq(node.process_mode, Node.PROCESS_MODE_DISABLED, "Parado com a tela aberta.")
	_view.close()
	assert_eq([_frozen[0].process_mode, _frozen[1].process_mode], [Node.PROCESS_MODE_ALWAYS, Node.PROCESS_MODE_INHERIT], "Cada um volta ao modo que tinha.")


func test_cancel_interact_and_the_close_button_close_the_screen_and_closed_comes_out_once_each() -> void:
	get_viewport().set_input_as_handled()
	get_viewport().push_input(_action(&"market2_view_test_baseline"))
	_view._input(_action(InputActions.INTERACT))
	assert_false(get_viewport().is_input_handled(), "Fechada, a tela não toca a tecla.")
	_view.open(_market_id)
	_view._input(_action(MarketView.ACTION_CANCEL))
	assert_false(_view.is_open())
	assert_true(get_viewport().is_input_handled(), "A tecla que fecha é dada como tratada.")
	_view.open(_market_id)
	_view._input(_action(InputActions.INTERACT))
	assert_false(_view.is_open())
	_view.open(_market_id)
	_view.layout().close_button.pressed.emit()
	assert_false(_view.is_open())
	assert_signal_emit_count(_view, "closed", 3)


func test_the_tabs_swap_the_pages_and_the_old_pages_open_in_their_own_box() -> void:
	_view.open(_market_id)
	var board: Market2Layout = _view.layout()
	assert_true(board.market_tab.button_pressed and board.chrome.body.visible and board.order.visible and not board.legacy.visible, "Abre na aba Mercado, com as duas listas e a barra de pedido.")
	board.contracts_tab.pressed.emit()
	assert_true(board.contracts_tab.button_pressed and board.legacy.visible and not board.chrome.body.visible and not board.order.visible and not board.market_tab.button_pressed, "Contratos: a caixa das páginas antigas aparece e a página do mercado se esconde.")
	board.sale_tab.pressed.emit()
	assert_true(board.sale_tab.button_pressed and board.legacy.visible and not board.contracts_tab.button_pressed, "Vender equipamento: a mesma caixa, outra página.")
	board.market_tab.pressed.emit()
	assert_true(board.chrome.body.visible and board.order.visible and not board.legacy.visible, "De volta ao mercado.")
	board.sale_tab.pressed.emit()
	_view._input(_action(MarketView.ACTION_CANCEL))
	assert_false(_view.is_open(), "Esc fecha de qualquer aba.")
	_view.open(_market_id)
	assert_true(board.market_tab.button_pressed and board.chrome.body.visible, "Abrir de novo volta à aba Mercado.")


func test_without_a_game_or_an_account_the_screen_says_unavailable_and_sends_nothing() -> void:
	var idle_host: SimulationHostNode = SimulationHostNode.new()
	var unopened: int = _bridge.request_spawn_character().actor_id
	for pair: Array in [[SimBridge.new(idle_host, _terrain, _places), _actor_id], [_bridge, unopened]]:
		_view = _make_view(pair[0], pair[1])
		_view.open(_market_id)
		assert_eq(_result_text(), _text("ui.market.unavailable"))
		assert_true(_bar().action_button().disabled, "Sem leitura, o botão apaga.")
		assert_eq([_view.layout().sells_list.get_child_count(), _view.layout().funds.text, _view.layout().cash.text], [0, "", ""], "Sem linhas e sem número da leitura anterior.")
		_view.buy()
		_view.close()
	assert_eq(_bridge.calls.size(), 0, "Nada foi enviado.")
	idle_host.free()


func test_a_reading_that_fails_after_a_good_one_leaves_no_row_no_empty_phrase_and_no_tab_path_to_a_freed_row() -> void:
	var flaky: FlakyBridge = FlakyBridge.new(_host, _terrain, _places)
	_view = _make_view(flaky, _actor_id)
	_give(BREAD, 1)
	_view.open(_market_id)
	var board: Market2Layout = _view.layout()
	assert_ne(board.sale_tab.focus_next, NodePath(), "Controle: com a leitura boa o Tab está ligado às linhas.")
	flaky.is_broken = true
	_view.refresh()
	assert_eq(_result_text(), _text("ui.market.unavailable"))
	assert_eq([board.sells_list.get_child_count(), board.carry_list.get_child_count(), board.nothing.visible], [0, 0, false], "Sem linhas, e a frase de que não leva nada não fica ao lado do aviso de indisponível.")
	for control: Control in [board.sale_tab, board.market_tab, board.close_button, board.order.max_button(), board.order.action_button(), board.order.quantity_box().get_line_edit()]:
		assert_eq([control.focus_next, control.focus_previous], [NodePath(), NodePath()], "%s não aponta para uma linha que deixou de existir." % control.name)
	flaky.is_broken = false
	_view.refresh()
	assert_eq(board.sells_list.get_child_count(), GOOD_COUNT, "Voltando a leitura, as linhas voltam.")
	assert_ne(board.sale_tab.focus_next, NodePath(), "E o Tab é ligado de novo.")


func test_opening_refreshing_and_closing_never_change_the_state_hash_only_trading_does() -> void:
	var hash_before: String = _host.runner.world.state_hash()
	var time_before: BridgeReplies.TimeSnapshot = _bridge.peek_time()
	_view.open(_market_id)
	_view.refresh()
	simulate(_view, 1, MarketView.REFRESH_INTERVAL_S)
	_view.layout().contracts_tab.pressed.emit()
	_view.close()
	assert_eq(_host.runner.world.state_hash(), hash_before, "Ler a economia não muda o estado do jogo.")
	var time_after: BridgeReplies.TimeSnapshot = _bridge.peek_time()
	assert_eq([time_after.is_paused, time_after.total_minutes], [time_before.is_paused, time_before.total_minutes], "A tela não pausa nem passa o tempo.")
	assert_eq(_bridge.calls.size(), 0, "E não envia pedido nenhum.")


func test_it_refreshes_by_itself_every_second_and_keeps_the_choice_and_the_focus() -> void:
	_view.open(_market_id)
	_view.choose(_view.row_of(BUY, WOOD))
	_view.row_of(BUY, WOOD).grab_focus()
	var bread_before: String = _view.row_of(BUY, BREAD).second_text()
	assert_true(_economy.request_trade(_actor_id, _market_id, BREAD, 1, BUY).result.ok, "Uma mudança de fora (outro comprador).")
	simulate(_view, 1, MarketView.REFRESH_INTERVAL_S * 0.4)
	assert_eq(_view.row_of(BUY, BREAD).second_text(), bread_before, "Dentro do intervalo a tela ainda mostra a leitura antiga.")
	simulate(_view, 1, MarketView.REFRESH_INTERVAL_S * 0.7)
	_assert_screen_matches_the_bridge()
	assert_ne(_view.row_of(BUY, BREAD).second_text(), bread_before, "Passado o intervalo a tela mostra a nova.")
	assert_eq([_view.selected_good_id(), get_viewport().gui_get_focus_owner()], [WOOD, _view.row_of(BUY, WOOD)], "A escolha e o foco sobrevivem à atualização.")


func test_a_good_in_shortage_writes_the_shortage_in_words_and_in_the_warning_tone() -> void:
	_view = _make_view(ShortageBridge.new(_host, _terrain, _places), _actor_id)
	_view.open(_market_id)
	for row: Node in _view.layout().sells_list.get_children():
		var buy_row: Market2Row = row as Market2Row
		assert_eq(buy_row.second_text(), _text("ui.market.shortage", {"stock": _market_row(buy_row.good_id).stock}), "A célula de estoque de %s mostra a falta, com o estoque real." % buy_row.good_id)
		assert_eq(buy_row.second_variation(), Inventory2Theme.WARN_SMALL, "E o tom de aviso reforça a palavra.")
