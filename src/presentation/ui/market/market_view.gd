class_name MarketView
extends CanvasLayer
## A ORQUESTRAÇÃO da tela de mercado do jogador (LW-106d2; contrato em docs/modules/presentation.md, "Interface de mercado (LW-106)"): liga o `MarketViewModel` (dados), o `MarketLayout` (nós) e o `MarketTheme` (estilo, posto SÓ no
## `Control` raiz), escreve os textos (só por chave, `UiText`) e decide quando abrir, fechar, atualizar, comprar e vender. É a ÚNICA que envia pedidos (`request_trade` e, desde a LW-107e2b, `request_contract_accept` e `request_contract_deliver`, e, desde a LW-107f4c, `request_contract_abandon`) e a única que mexe em outros nós: os de `frozen` ficam parados
## (`process_mode` desligado) enquanto a tela está aberta e voltam ao valor anterior ao fechar. NÃO tem regra de jogo, não calcula total nem distância: só consultas e esses pedidos, e a recusa é o `text_key` da resposta. O tempo
## do mundo continua andando (a tela não pausa nada). Nasce FECHADA; `setup` só uma vez.
## LW-107e1, e2a e e2b (contrato em "Quadro de contratos (LW-107)"): a tela tem a aba "Contratos" e a página dela é do `ContractsPage` (dados, nós, textos, listas, detalhe, escolha e as regras dos botões Aceitar e Entregar). Aqui ficam o cabeçalho "Mercado | Contratos", que troca a
## página só por `visible` (ao abrir, a aba "Mercado" vem escolhida), e as chamadas da página: `open` ao abrir e `refresh` no MESMO ritmo da tela (junto do `refresh`, esteja a aba escolhida ou não, com a pausa do relógio). A `MarketView` é também a ÚNICA que ENVIA `request_contract_accept` e
## `request_contract_deliver` e, desde a LW-107f4c, `request_contract_abandon` (`_send_contract`, ligado aos sinais `accept_requested`, `deliver_requested` e `abandon_requested` da página; relógio pausado ou tela fechada: não envia nada): mostra a resposta pela página (`show_reply`) e refaz as consultas. Fechar, na aba, fecha a tela como o do mercado: a página só o pede (`close_requested`).
## LW-148c C5-T5 (contrato em "Aba de venda de equipamento (LW-148c C5-T5)"): a TERCEIRA aba, "Vender equipamento", é da `SalePage` (a lista das peças, o botão Vender e a confirmação, que a venda não se desfaz). Aqui ficam a aba no cabeçalho, a página mostrada (`_show_page`) e a ÚNICA chamada de `request_sell_item` (`_send_sale`, ligada ao `sell_requested` da página, que só sai DEPOIS da confirmação; mesmas condições: relógio pausado ou tela fechada, nada é enviado).

## Valores [HIP]: a camada (acima do HUD) e o intervalo das consultas com a tela aberta (preço, estoque e dinheiro mudam sozinhos).
const LAYER_INDEX: int = 10
const REFRESH_INTERVAL_S: float = 1.0
## A ação padrão do Godot que fecha a tela (a outra é `InputActions.INTERACT`).
const ACTION_CANCEL: StringName = &"ui_cancel"
const ROOT_NAME: String = "MarketRoot"
## Chaves de texto usadas aqui (as frases moram em data/text/pt_br.json).
const KEY_TITLE: String = "ui.market.title"
const KEY_FUNDS: String = "ui.market.funds"
const KEY_WEIGHT: String = "ui.market.weight"
const KEY_BUY: String = "ui.market.buy"
const KEY_SELL: String = "ui.market.sell"
const KEY_CLOSE: String = "ui.market.close"
const KEY_SHORTAGE: String = "ui.market.shortage"
const KEY_TOTAL: String = "ui.market.total"
const KEY_UNAVAILABLE: String = "ui.market.unavailable"
const KEY_QUANTITY_PREFIX: String = "ui.market.quantity_prefix"
const KEY_HINTS: String = "ui.market.hints"
const KEY_GOOD_NAME: String = "good.%s.name"
## Chaves do cabeçalho de abas (LW-107e1); as chaves da página de contratos são do `ContractsPage`.
const KEY_TAB_MARKET: String = "ui.contracts.tab_market"
const KEY_TAB_CONTRACTS: String = "ui.contracts.tab_contracts"
const KEY_TAB_SALE: String = "ui.market.tab_sale"
## As três páginas do cabeçalho de abas (`_show_page`).
const PAGE_MARKET: int = 0
const PAGE_CONTRACTS: int = 1
const PAGE_SALE: int = 2
## O separador do detalhe da página de contratos é do `ContractsPage`; o nome fica aqui porque `tests/integration/test_contracts_tab.gd` o lê da tela.
const FACT_SEPARATOR: String = ContractsPage.FACT_SEPARATOR
const COLUMN_KEYS: Dictionary[int, String] = {
	MarketLayout.COLUMN_NAME: "ui.market.column_name",
	MarketLayout.COLUMN_ASK: "ui.market.column_ask",
	MarketLayout.COLUMN_BID: "ui.market.column_bid",
	MarketLayout.COLUMN_STOCK: "ui.market.column_stock",
	MarketLayout.COLUMN_OWNED: "ui.market.column_owned",
}

## Sai uma vez cada vez que a tela fecha (só se estava aberta).
signal closed

var _bridge: SimBridge
var _texts: UiText
var _actor_id: int = IdGenerator.NO_ID
var _market_id: int = IdGenerator.NO_ID
var _frozen: Array[Node] = []
var _previous_modes: Dictionary[Node, Node.ProcessMode] = {}
var _layout: MarketLayout = MarketLayout.new()
var _model: MarketViewModel = MarketViewModel.new()
var _contracts: ContractsPage = ContractsPage.new()
var _sale: SalePage = SalePage.new()
var _items: Dictionary[String, TreeItem] = {}
var _refresh_left_s: float = 0.0


func _init() -> void:
	layer = LAYER_INDEX
	visible = false


func _ready() -> void:
	set_process(false)


## Liga a tela à ponte, aos textos, ao jogador (`actor_id`) e aos nós que ficam parados enquanto ela está aberta (`frozen`; a cena passa o `PlayerBody` e a câmera), e cria os nós. Ponte ou textos nulos: push_error e falso.
func setup(bridge: SimBridge, texts: UiText, actor_id: int, frozen: Array[Node]) -> bool:
	if bridge == null or texts == null:
		push_error("MarketView.setup: ponte ou textos nulos; esperado os dois.")
		return false
	_bridge = bridge
	_texts = texts
	_actor_id = actor_id
	_frozen.assign(frozen)
	var root: Control = Control.new()
	root.name = ROOT_NAME
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = MarketTheme.build()
	add_child(root)
	_layout.build(root)
	_layout.title.text = _texts.get_text(KEY_TITLE)
	_layout.buy_button.text = _texts.get_text(KEY_BUY)
	_layout.sell_button.text = _texts.get_text(KEY_SELL)
	_layout.close_button.text = _texts.get_text(KEY_CLOSE)
	_layout.quantity.prefix = _texts.get_text(KEY_QUANTITY_PREFIX)
	for column: int in COLUMN_KEYS:
		_layout.goods.set_column_title(column, _texts.get_text(COLUMN_KEYS[column]))
	_layout.buy_button.pressed.connect(buy)
	_layout.sell_button.pressed.connect(sell)
	_layout.close_button.pressed.connect(close)
	_setup_contracts()
	_setup_sale()
	_show_page(PAGE_MARKET)
	return true


func is_open() -> bool:
	return visible


## Abre a tela sobre o mercado `market_id`: para os nós de `frozen` (guarda o `process_mode` de cada um), mostra, escolhe a aba "Mercado", limpa as linhas de resultado, refaz as consultas e dá o foco à tabela, com a primeira linha
## escolhida se nenhuma estava. Já aberta, só troca de mercado, volta à aba "Mercado" e refaz as consultas. Sem `setup`: nada acontece.
func open(market_id: int) -> void:
	if _bridge == null:
		return
	if market_id != _market_id:
		_clear_rows()
	_market_id = market_id
	if not visible:
		for node: Node in _frozen:
			if is_instance_valid(node):
				_previous_modes[node] = node.process_mode
				node.process_mode = Node.PROCESS_MODE_DISABLED
		visible = true
		set_process(true)
	_layout.result.text = ""
	_contracts.open()
	_sale.open()
	_layout.hints.text = _texts.get_text(KEY_HINTS, {"cancel_key": _key_of(ACTION_CANCEL), "interact_key": _key_of(InputActions.INTERACT)})
	_show_page(PAGE_MARKET)
	refresh()
	_layout.goods.grab_focus()


## Fecha a tela: devolve o `process_mode` guardado a cada nó de `frozen`, esconde e emite `closed`. Fechada, não faz nada.
func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	for node: Node in _previous_modes:
		if is_instance_valid(node):
			node.process_mode = _previous_modes[node]
	_previous_modes.clear()
	closed.emit()


## Refaz as consultas (modelo, textos e linhas), PRESERVANDO a escolha (por `good_id`) e o foco: as linhas são atualizadas no lugar. Falhou (sem jogo ou sem conta): sem linhas, com `ui.market.unavailable` na linha de resultado.
## Comprar e Vender só ficam ativos com a tela válida e o relógio andando. Refaz também a consulta de contratos da aba (LW-107e1), no mesmo ritmo, esteja ela escolhida ou não, e lhe diz se o relógio está pausado (Aceitar e Entregar, LW-107e2b).
func refresh() -> void:
	if _bridge == null:
		return
	_refresh_left_s = REFRESH_INTERVAL_S
	var is_valid: bool = _model.refresh(_bridge, _actor_id, _market_id)
	if is_valid:
		_layout.funds.text = _texts.get_text(KEY_FUNDS, {"funds": _model.funds()})
		_layout.weight.text = _texts.get_text(KEY_WEIGHT, {"weight": _model.weight(), "capacity": _model.capacity()})
		_show_rows(_model.rows())
	else:
		_layout.funds.text = ""
		_layout.weight.text = ""
		_clear_rows()
		_layout.result.text = _texts.get_text(KEY_UNAVAILABLE)
	var is_paused: bool = _is_game_paused()
	_layout.buy_button.disabled = not is_valid or is_paused
	_layout.sell_button.disabled = _layout.buy_button.disabled
	_contracts.refresh(_market_id, is_paused)
	_sale.refresh(_market_id, is_paused, _model.funds())


## Pede a COMPRA do bem escolhido, na quantidade do campo. Sem bem escolhido, tela inválida, relógio pausado ou tela fechada: não envia nada.
func buy() -> void:
	_trade(BridgePlayerEconomyReplies.SIDE_BUY)


## Pede a VENDA do bem escolhido, na quantidade do campo (mesmas condições de `buy`).
func sell() -> void:
	_trade(BridgePlayerEconomyReplies.SIDE_SELL)


func _process(delta: float) -> void:
	_refresh_left_s -= delta
	if _refresh_left_s <= 0.0:
		refresh()


## `_input` e não `_unhandled_input`: o campo de quantidade tem o foco e consumiria a tecla antes. LW-107f4c: com o painel de confirmação do abandono aberto, `ui_cancel` e `interact` só o cancelam (`consume_cancel`, no INÍCIO): o evento é dado como tratado e a tela CEDE A VEZ, segue aberta e só fecha com o painel já fechado. Sem painel aberto, a tela aberta fecha
## com `ui_cancel` e `interact` e o evento é dado como tratado; fechada, nada é tocado (a `InteractionView` ainda lê a tecla).
func _input(event: InputEvent) -> void:
	if _contracts.consume_cancel(event) or _sale.consume_cancel(event):
		get_viewport().set_input_as_handled()
	elif visible and (event.is_action_pressed(ACTION_CANCEL) or event.is_action_pressed(InputActions.INTERACT)):
		close()
		get_viewport().set_input_as_handled()


func _trade(side: String) -> void:
	var good_id: String = _selected_good_id()
	if not visible or good_id.is_empty() or not _model.is_valid() or _is_game_paused():
		return
	var reply: BridgePlayerEconomyReplies.PlayerTradeReply = _bridge.request_trade(_actor_id, _market_id, good_id, int(_layout.quantity.value), side)
	var message: String = _texts.get_text(reply.text_key)
	if reply.result.ok:
		message = "%s %s" % [message, _texts.get_text(KEY_TOTAL, {"total": reply.total})]
	_layout.result.text = message
	refresh()


## Pausa do relógio, lida pela ponte; hora indisponível conta como não pausado.
func _is_game_paused() -> bool:
	var time: BridgeReplies.TimeSnapshot = _bridge.peek_time()
	return time.result.ok and time.is_paused


func _selected_good_id() -> String:
	var item: TreeItem = _layout.goods.get_selected()
	return str(item.get_metadata(MarketLayout.COLUMN_NAME)) if item != null else ""


## Uma linha por bem, cada uma criada uma vez e depois atualizada no lugar (a escolha, o foco e a rolagem da tabela sobrevivem); a primeira linha é escolhida se nenhuma está.
func _show_rows(rows: Array[MarketViewModel.Row]) -> void:
	var tree: Tree = _layout.goods
	if tree.get_root() == null:
		tree.create_item()
	for row: MarketViewModel.Row in rows:
		var item: TreeItem = _items.get(row.good_id) as TreeItem
		if item == null:
			item = tree.create_item(tree.get_root())
			_items[row.good_id] = item
		item.set_metadata(MarketLayout.COLUMN_NAME, row.good_id)
		item.set_text(MarketLayout.COLUMN_NAME, _texts.get_text(KEY_GOOD_NAME % row.good_id))
		item.set_text(MarketLayout.COLUMN_ASK, str(row.ask))
		item.set_text(MarketLayout.COLUMN_BID, str(row.bid))
		item.set_text(MarketLayout.COLUMN_STOCK, _texts.get_text(KEY_SHORTAGE, {"stock": row.stock}) if row.is_in_shortage else str(row.stock))
		item.set_text(MarketLayout.COLUMN_OWNED, str(row.owned))
	var first: TreeItem = tree.get_root().get_first_child()
	if tree.get_selected() == null and first != null:
		first.select(MarketLayout.COLUMN_NAME)


func _clear_rows() -> void:
	_layout.goods.clear()
	_items.clear()


## A aba "Contratos" (LW-107e1): liga a página (`ContractsPage`: cria os nós sob a coluna do painel, irmã da do mercado, e escreve os textos dela), escreve o texto das duas abas do cabeçalho, liga os cliques das abas e o pedido de fechar da página
## (o MESMO `close` do botão do mercado), liga os avisos de Aceitar, Entregar e (LW-107f4c) Abandonar da página ao envio (`_send_contract`; as regras dos botões são da página e o abandono só chega depois da confirmação do painel) e escolhe a aba "Mercado".
func _setup_contracts() -> void:
	_contracts.setup(_bridge, _texts, _actor_id, _layout.column)
	_layout.market_tab.text = _texts.get_text(KEY_TAB_MARKET)
	_layout.contracts_tab.text = _texts.get_text(KEY_TAB_CONTRACTS)
	_layout.market_tab.pressed.connect(_show_page.bind(PAGE_MARKET))
	_layout.contracts_tab.pressed.connect(_show_page.bind(PAGE_CONTRACTS))
	_contracts.close_requested.connect(close)
	_contracts.accept_requested.connect(_send_contract.bind(_bridge.request_contract_accept))
	_contracts.deliver_requested.connect(_send_contract.bind(_bridge.request_contract_deliver))
	_contracts.abandon_requested.connect(_send_contract.bind(_bridge.request_contract_abandon))


## A aba "Vender equipamento" (LW-148c C5-T5): liga a página (`SalePage`: cria os nós sob a coluna do painel, irmã das outras, e escreve os textos dela), escreve o texto da aba, liga o clique dela e o pedido de fechar da página (o MESMO `close`) e liga o aviso `sell_requested` da página (só depois da confirmação) ao envio (`_send_sale`).
func _setup_sale() -> void:
	_sale.setup(_bridge, _texts, _actor_id, _layout.column)
	_layout.sale_tab.text = _texts.get_text(KEY_TAB_SALE)
	_layout.sale_tab.pressed.connect(_show_page.bind(PAGE_SALE))
	_sale.close_requested.connect(close)
	_sale.sell_requested.connect(_send_sale)


## Envia o pedido de VENDER a peça `item_id` ao mercado da tela (a `MarketView` é a única que envia; a página só avisa DEPOIS da confirmação): mostra a resposta pela página (`show_reply`: o texto da `text_key`, nunca sucesso inventado) e refaz as consultas. Tela fechada ou relógio pausado: não envia nada.
func _send_sale(item_id: int) -> void:
	if not visible or _is_game_paused():
		return
	_sale.show_reply(_bridge.request_sell_item(_actor_id, _market_id, item_id))
	refresh()


## Envia o pedido de ACEITAR, ENTREGAR ou ABANDONAR o contrato `contract_id` (a `MarketView` é a única que envia): `request` é o pedido da ponte que o sinal da página liga a esta ação (LW-107f4c: o abandono, só depois da confirmação do painel). Mostra a resposta na página (o texto da `text_key` e, no sucesso, a recompensa) e refaz as consultas. Tela fechada ou relógio pausado: não envia nada.
func _send_contract(contract_id: int, request: Callable) -> void:
	if not visible or _is_game_paused():
		return
	var reply: BridgePlayerContractsReplies.ContractActionReply = request.call(_actor_id, contract_id)
	_contracts.show_reply(reply)
	refresh()


## Mostra UMA das três páginas (`PAGE_MARKET`, `PAGE_CONTRACTS` ou `PAGE_SALE`), marca a aba escolhida e, com a tela aberta, dá o foco à lista principal da página. Só `visible` muda: nenhum nó muda de pai.
func _show_page(page: int) -> void:
	for node: Control in _layout.market_page:
		node.visible = page == PAGE_MARKET
	_contracts.set_shown(page == PAGE_CONTRACTS)
	_sale.set_shown(page == PAGE_SALE)
	_layout.market_tab.set_pressed_no_signal(page == PAGE_MARKET)
	_layout.contracts_tab.set_pressed_no_signal(page == PAGE_CONTRACTS)
	_layout.sale_tab.set_pressed_no_signal(page == PAGE_SALE)
	if visible:
		var focused: Tree = _layout.goods
		if page == PAGE_CONTRACTS:
			focused = _contracts.main_list()
		elif page == PAGE_SALE:
			focused = _sale.main_list()
		focused.grab_focus()


## Tecla da ação para a linha de dicas, lida do InputMap (primeira palavra do texto do evento, ex.: "E"), como a `InteractionView` faz com `interact`.
static func _key_of(action: StringName) -> String:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	return events[0].as_text().get_slice(" ", 0) if not events.is_empty() else "?"
