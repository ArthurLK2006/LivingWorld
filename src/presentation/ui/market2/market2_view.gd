class_name Market2View
extends MarketView
## A tela de mercado do jogador no estilo B (UI-B4; desenho em docs/uxui/MERCADO_B.md): a moldura comum do visual B com as abas "Mercado", "Contratos" e "Vender equipamento", e, na aba do mercado, duas páginas ("O mercado vende" e "Você leva") com uma linha por bem e a barra de pedido embaixo.
## Mesmo contrato da `MarketView` (`setup`, `open`, `close`, `refresh`, `buy`, `sell`, o sinal `closed`, as regras de abrir e fechar, o Esc e o interagir que fecham, o relógio parado), de quem herda o que não muda: o congelamento do mundo, a atualização a cada segundo, as páginas de contratos e de venda de hoje (penduradas na caixa `legacy`)
## e o envio dos pedidos delas. É a ÚNICA que envia pedidos (`request_trade` aqui). NÃO tem regra de jogo: o modelo (`Market2Model`) lê a ponte e cota a ordem, o apresentador (`Market2Presenter`) escreve as frases e a recusa final é sempre a da resposta de `request_trade`.
## Escolher um bem é clicar na linha dele ou apertar Enter nela (a página da esquerda compra; a da direita vende), e isso leva o foco à quantidade; só passar o foco pelas linhas (Tab, setas) NÃO muda o pedido, porque o Tab atravessa as duas listas a caminho da quantidade. `LW_MARKET_CLASSIC=1` volta à tela de hoje.

const KEY_PAGE_SELLS: String = "ui.market.page_sells"
const KEY_PAGE_CARRY: String = "ui.market.page_carry"
const KEY_COLUMN_NAME: String = "ui.market.column_name"
const KEY_COLUMN_PAY: String = "ui.market.column_pay"
const KEY_COLUMN_STOCK: String = "ui.market.column_stock"
const KEY_COLUMN_OWNED: String = "ui.market.column_owned"
const KEY_COLUMN_RECEIVE: String = "ui.market.column_receive"
const KEY_NOTHING: String = "ui.market.nothing_to_sell"
const KEY_CASH: String = "ui.market.merchant_cash"
const KEY_MAX: String = "ui.market.max"
const KEY_ORDER_TOTAL: String = "ui.market.order_total"
const KEY_ORDER_FUNDS: String = "ui.market.order_funds"
## O relógio parado, lido a cada atualização (a barra de pedido o usa para apagar o botão).
var _is_paused: bool = false
## O pedido em montagem: o bem escolhido e o lado (comprar, na página da esquerda; vender, na da direita).
var _good_id: String = ""
var _side: String = Market2Model.SIDE_BUY
var _book: Market2Model = Market2Model.new()
var _rows: Dictionary[String, Market2Row] = {}
## A página mostrada (a ordem do Tab da lista só vale na página do mercado).
var _page: int = PAGE_MARKET


func setup(bridge: SimBridge, texts: UiText, actor_id: int, frozen: Array[Node]) -> bool:
	if bridge == null or texts == null:
		push_error("Market2View.setup: ponte ou textos nulos; esperado os dois.")
		return false
	_bridge = bridge
	_texts = texts
	_actor_id = actor_id
	_frozen.assign(frozen)
	var root: Control = Control.new()
	root.name = ROOT_NAME
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var board: Market2Layout = Market2Layout.new()
	_layout = board
	board.build(root)
	_write_fixed_texts(board)
	board.close_button.pressed.connect(close)
	board.order.action_pressed.connect(func() -> void: _trade(_side))
	board.order.max_pressed.connect(_set_max)
	board.order.quantity_changed.connect(func(_value: int) -> void: _show_order())
	board.order.quantity_box().get_line_edit().text_submitted.connect(func(_text: String) -> void: board.order.action_button().grab_focus())
	_setup_contracts()
	_setup_sale()
	_show_page(PAGE_MARKET)
	return true


## Abre a tela sobre o mercado `market_id`: para os nós de `frozen`, mostra, volta à aba "Mercado" com a quantidade em 1, limpa a linha de resultado, refaz as consultas e dá o foco à linha escolhida. Já aberta, só troca de mercado e refaz as consultas. Sem `setup`: nada acontece.
func open(market_id: int) -> void:
	if _bridge == null:
		return
	if market_id != _market_id:
		_clear_lists()
		_good_id = ""
	_market_id = market_id
	if not visible:
		_side = Market2Model.SIDE_BUY
		for node: Node in _frozen:
			if is_instance_valid(node):
				_previous_modes[node] = node.process_mode
				node.process_mode = Node.PROCESS_MODE_DISABLED
		visible = true
		set_process(true)
	_layout.result.text = ""
	_contracts.open()
	_sale.open()
	_board().order.set_quantity(MarketLayout.QUANTITY_DEFAULT)
	_show_page(PAGE_MARKET)
	refresh()
	_focus_choice()


## Refaz as consultas (modelo, linhas, barra de pedido e as páginas de hoje), PRESERVANDO a escolha e o foco: as linhas são atualizadas no lugar. Falhou a leitura: sem linhas, com `ui.market.unavailable` na linha de resultado.
func refresh() -> void:
	if _bridge == null:
		return
	_refresh_left_s = REFRESH_INTERVAL_S
	var board: Market2Layout = _board()
	var is_valid: bool = _book.refresh(_bridge, _actor_id, _market_id)
	_is_paused = _is_game_paused()
	if is_valid:
		board.funds.text = str(_book.funds())
		board.weight.text = _texts.get_text(KEY_WEIGHT, {"weight": _book.weight(), "capacity": _book.capacity()})
		board.cash.text = _texts.get_text(KEY_CASH, {"cash": _book.cash()})
		board.title.text = Market2Presenter.title(_book.settlement_id(), _texts)
		_show_lines()
	else:
		board.funds.text = ""
		board.weight.text = ""
		board.cash.text = ""
		board.nothing.visible = false
		board.clear_tab_order()
		_clear_lists()
		_good_id = ""
		_layout.result.text = _texts.get_text(KEY_UNAVAILABLE)
	_contracts.refresh(_market_id, _is_paused)
	_sale.refresh(_market_id, _is_paused, _book.funds())
	_show_order()


## O bem escolhido e o lado, para os testes.
func selected_good_id() -> String:
	return _good_id


func selected_side() -> String:
	return _side


## A linha do bem no lado dado (`Market2Model.SIDE_BUY`: a página da esquerda; `SIDE_SELL`: a da direita), ou nula.
func row_of(side: String, good_id: String) -> Market2Row:
	return _rows.get(_key(side, good_id)) as Market2Row


func order_bar() -> Market2Order:
	return _board().order


func layout() -> Market2Layout:
	return _board()


## Escolhe a linha: marca só ela (o bem e o lado do pedido passam a ser os dela), refaz a barra de pedido e a parada do Tab de cada lista. O foco não muda.
func choose(row: Market2Row) -> void:
	if row == null:
		return
	_good_id = row.good_id
	_side = row.side
	for other: Market2Row in _rows.values():
		other.set_pressed_no_signal(other == row)
	_show_order()
	_wire_tab_order()


## O pedido da tela: comprar ou vender o bem escolhido, na quantidade do campo. Sem bem, tela fechada ou inválida, ou relógio parado: não envia nada. A resposta aparece na linha de resultado.
func _trade(side: String) -> void:
	if not visible or _good_id.is_empty() or not _book.is_valid() or _is_game_paused():
		return
	var reply: BridgePlayerEconomyReplies.PlayerTradeReply = _bridge.request_trade(_actor_id, _market_id, _good_id, _board().order.quantity(), side)
	var message: String = _texts.get_text(reply.text_key)
	if reply.result.ok:
		message = "%s %s" % [message, _texts.get_text(KEY_TOTAL, {"total": reply.total})]
	_layout.result.text = message
	refresh()


## Mostra UMA das três páginas e marca a aba. A do mercado traz as duas listas e a barra de pedido; as outras duas são as páginas de hoje, na caixa `legacy`. Com a tela aberta, o foco vai à lista principal da página.
func _show_page(page: int) -> void:
	_page = page
	var board: Market2Layout = _board()
	for node: Control in board.market_page:
		node.visible = page == PAGE_MARKET
	board.legacy.visible = page != PAGE_MARKET
	_contracts.set_shown(page == PAGE_CONTRACTS)
	_sale.set_shown(page == PAGE_SALE)
	board.market_tab.set_pressed_no_signal(page == PAGE_MARKET)
	board.contracts_tab.set_pressed_no_signal(page == PAGE_CONTRACTS)
	board.sale_tab.set_pressed_no_signal(page == PAGE_SALE)
	if page == PAGE_MARKET:
		_wire_tab_order()
	else:
		board.clear_tab_order()
	if visible:
		if page == PAGE_CONTRACTS:
			_contracts.main_list().grab_focus()
		elif page == PAGE_SALE:
			_sale.main_list().grab_focus()
		else:
			_focus_choice()


## Uma linha por bem em cada lista, cada uma criada uma vez e depois atualizada no lugar (a escolha, o foco e a rolagem sobrevivem). A lista da direita só mostra o que o jogador leva.
func _show_lines() -> void:
	var board: Market2Layout = _board()
	var carries: bool = false
	for line: Market2Model.Line in _book.lines():
		_row_for(Market2Model.SIDE_BUY, line.good_id).show_cells(Market2Presenter.sell_cells(line, _texts))
		var carry: Market2Row = _row_for(Market2Model.SIDE_SELL, line.good_id)
		carry.show_cells(Market2Presenter.carry_cells(line, _texts))
		carry.visible = line.owned > 0
		carries = carries or line.owned > 0
	board.nothing.visible = not carries
	_keep_choice()
	_wire_tab_order()


## A escolha sobrevive à atualização. Se a linha de VENDER sumiu (o jogador vendeu tudo), o pedido continua sendo o de vender esse bem, com o botão apagado e o aviso de que ele não leva mais, até o jogador escolher outra linha: o botão não vira "Comprar" debaixo do dedo (um duplo clique recompraria, mais caro). Sem escolha, ou com o bem fora do mercado, vale o primeiro bem do mercado, do lado de comprar.
func _keep_choice() -> void:
	var current: Market2Row = row_of(_side, _good_id)
	if current != null and current.visible:
		choose(current)
		return
	if _side == Market2Model.SIDE_SELL and row_of(Market2Model.SIDE_BUY, _good_id) != null:
		_unmark_rows()
		return
	current = row_of(Market2Model.SIDE_BUY, _good_id)
	if current == null:
		var first: Array[Market2Model.Line] = _book.lines()
		current = row_of(Market2Model.SIDE_BUY, first[0].good_id) if not first.is_empty() else null
	if current != null:
		choose(current)


## Nenhuma linha apertada (o pedido é de um bem que o jogador não leva mais).
func _unmark_rows() -> void:
	for other: Market2Row in _rows.values():
		other.set_pressed_no_signal(false)


func _row_for(side: String, good_id: String) -> Market2Row:
	var found: Market2Row = row_of(side, good_id)
	if found != null:
		return found
	found = _board().add_row(side, good_id)
	_rows[_key(side, good_id)] = found
	found.pressed.connect(_on_row_pressed.bind(found))
	return found


## Clicar ou apertar Enter numa linha a escolhe e leva o foco à quantidade.
func _on_row_pressed(row: Market2Row) -> void:
	choose(row)
	_board().order.quantity_box().get_line_edit().grab_focus()


func _set_max() -> void:
	if _good_id.is_empty():
		return
	_board().order.set_quantity(_book.max_quantity(_good_id, _side))
	_show_order()


func _show_order() -> void:
	var order: Market2Presenter.Order = Market2Presenter.order(_book, _good_id, _board().order.quantity(), _side, _texts, _is_paused)
	_board().order.show_order(order)


## O foco vai à linha escolhida (ou à primeira de comprar, sem escolha).
func _focus_choice() -> void:
	var target: Market2Row = row_of(_side, _good_id)
	if target == null or not target.visible:
		target = row_of(Market2Model.SIDE_BUY, _good_id)
	if target != null and target.is_visible_in_tree():
		target.grab_focus()


## Cada lista é uma parada do Tab: a linha escolhida (ou a primeira visível, se a escolhida é da outra lista).
func _wire_tab_order() -> void:
	if _page != PAGE_MARKET:
		return
	var board: Market2Layout = _board()
	board.wire_tab_order(_stop_of(board.sells_list, Market2Model.SIDE_BUY), _stop_of(board.carry_list, Market2Model.SIDE_SELL))


func _stop_of(list: VBoxContainer, side: String) -> Control:
	var chosen: Market2Row = row_of(side, _good_id)
	if _side == side and chosen != null and chosen.visible:
		return chosen
	for row: Node in list.get_children():
		if (row as Control).visible:
			return row as Control
	return null


func _clear_lists() -> void:
	for row: Market2Row in _rows.values():
		row.free()
	_rows.clear()


func _write_fixed_texts(board: Market2Layout) -> void:
	board.title.text = _texts.get_text(KEY_TITLE)
	board.sells_title.text = _texts.get_text(KEY_PAGE_SELLS)
	board.carry_title.text = _texts.get_text(KEY_PAGE_CARRY)
	var sells: Array[String] = [KEY_COLUMN_NAME, KEY_COLUMN_PAY, KEY_COLUMN_STOCK]
	var carry: Array[String] = [KEY_COLUMN_NAME, KEY_COLUMN_OWNED, KEY_COLUMN_RECEIVE]
	for index: int in 3:
		board.sells_heads[index].text = _texts.get_text(sells[index])
		board.carry_heads[index].text = _texts.get_text(carry[index])
	board.nothing.text = _texts.get_text(KEY_NOTHING)
	board.order.name_fields(_texts.get_text(KEY_QUANTITY_PREFIX), _texts.get_text(KEY_MAX), _texts.get_text(KEY_ORDER_TOTAL), _texts.get_text(KEY_ORDER_FUNDS))


func _board() -> Market2Layout:
	return _layout as Market2Layout


static func _key(side: String, good_id: String) -> String:
	return "%s:%s" % [side, good_id]
