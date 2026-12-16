class_name Market2Layout
extends MarketLayout
## A montagem dos nós da tela de mercado no estilo B (UI-B4), sob o `Control` raiz que a `Market2View` entrega: a moldura comum (`Inventory2Chrome`: barra de cima com as três abas e a bolsa de moedas do jogador, placa, véu), as duas páginas ("O mercado vende" e "Você leva", cada uma com
## cabeçalho de colunas e uma lista que rola), a barra de pedido e o pé. Entrega os nós por CAMPOS nomeados e tipados, preenchendo também os campos da `MarketLayout` que a `MarketView` base usa (as abas, o título, o dinheiro, a quantidade, o botão do pedido, o fechar, a linha de resultado e a coluna onde as páginas
## de contratos e de venda se penduram). NÃO escreve texto, NÃO lê a ponte, NÃO tem regra de jogo. `goods` (a tabela do mercado de hoje) NÃO existe aqui: a lista é de linhas (`Market2Row`).
## As abas "Contratos" e "Vender equipamento" ainda são as páginas de hoje (`ContractsPage` e `SalePage`), penduradas na caixa `legacy` com o tema antigo do mercado, até terem a vez no estilo B.

const PREFIX: String = "Market"
const TITLE_NAME: String = "MarketTitle"
const RESULT_NAME: String = "MarketResult"
const HINTS_NAME: String = "MarketHints"
const LEGACY_NAME: String = "MarketLegacy"
const LIST_STRETCH: float = 0.5
const TAB_GLYPHS: Array[String] = ["bag", "scroll", "shield"]
const SELLS_GLYPH: String = "bag"
const CARRY_GLYPH: String = "backpack"
const ROW_GAP_PX: int = 2
const FOOTER_GAP_PX: int = 2
const FOOT_HEIGHT_PX: float = 22.0
const LEGACY_PAD_PX: int = 8

var chrome: Inventory2Chrome
var sells_title: Label
var carry_title: Label
## Os três títulos de coluna de cada página (nome, primeiro e segundo valor).
var sells_heads: Array[Label] = []
var carry_heads: Array[Label] = []
var sells_scroll: ScrollContainer
var carry_scroll: ScrollContainer
var sells_list: VBoxContainer
var carry_list: VBoxContainer
## O caixa do mercado (pé da página da esquerda) e a mochila (pé da direita); `nothing` é a frase de quando o jogador não leva nada.
var cash: Label
var nothing: Label
var order: Market2Order
## A caixa das páginas antigas (contratos e venda): só aparece nas outras abas.
var legacy: PanelContainer
var _sells_heads_box: MarginContainer
var _carry_heads_box: MarginContainer


func build(parent: Control) -> void:
	if parent == null:
		push_error("Market2Layout.build: raiz nula; esperado o Control raiz da tela.")
		return
	parent.theme = Inventory2ThemeB.build()
	chrome = Inventory2Chrome.new()
	chrome.build(parent, PREFIX, true)
	panel = chrome.window
	title = chrome.plaque_title
	title.name = TITLE_NAME
	close_button = chrome.close_button
	funds = chrome.coins
	market_tab = chrome.add_tab(PREFIX + "TabMarket", TAB_GLYPHS[0])
	contracts_tab = chrome.add_tab(PREFIX + "TabContracts", TAB_GLYPHS[1])
	sale_tab = chrome.add_tab(PREFIX + "TabSale", TAB_GLYPHS[2])
	_build_sells(chrome.add_page("MarketSellsPage", LIST_STRETCH))
	_build_carry(chrome.add_page("MarketCarryPage", LIST_STRETCH))
	order = Inventory2Nodes.add(chrome.column, Market2Order.new(), "MarketOrder") as Market2Order
	quantity = order.quantity_box()
	buy_button = order.action_button()
	sell_button = order.action_button()
	_build_legacy(chrome.column)
	_build_footer(chrome.column)
	market_page = [chrome.body, order]
	parent.resized.connect(_fit.bind(parent))
	_fit(parent)


## Uma linha no fim da lista do lado (`side`: comprar = página da esquerda; vender = a da direita).
func add_row(side: String, good_id: String) -> Market2Row:
	var list: VBoxContainer = sells_list if side == Market2Model.SIDE_BUY else carry_list
	var made: Market2Row = Inventory2Nodes.add(list, Market2Row.new(), "Mk2Row_%s_%s" % [side, good_id]) as Market2Row
	made.side = side
	made.good_id = good_id
	return made


## A ordem do Tab da página do mercado (MERCADO_2, seção 6): as abas, a lista da esquerda, a da direita, a quantidade, "Máx.", o botão do pedido e o fechar. Cada lista é UMA parada (a linha dada); as setas andam entre as linhas; a quantidade, o "Máx." e o botão do pedido ficam ligados por caminho, sem depender da ordem natural do SpinBox. `carry_stop` nulo = a lista da direita está vazia.
func wire_tab_order(sells_stop: Control, carry_stop: Control) -> void:
	var quantity_edit: LineEdit = order.quantity_box().get_line_edit()
	var after_sells: Control = carry_stop if carry_stop != null else quantity_edit
	var before_quantity: Control = carry_stop if carry_stop != null else sells_stop
	_next(sale_tab, sells_stop)
	for row: Node in sells_list.get_children():
		_next(row as Control, after_sells)
		_previous(row as Control, sale_tab)
	for row: Node in carry_list.get_children():
		_next(row as Control, quantity_edit)
		_previous(row as Control, sells_stop)
	_previous(quantity_edit, before_quantity)
	_next(quantity_edit, order.max_button())
	_previous(order.max_button(), quantity_edit)
	_next(order.max_button(), order.action_button())
	_previous(order.action_button(), order.max_button())
	_next(order.action_button(), close_button)
	_previous(close_button, order.action_button())
	_next(close_button, market_tab)
	_previous(market_tab, close_button)


## Desfaz a ordem do Tab da página do mercado (as outras abas seguem a ordem natural dos nós).
func clear_tab_order() -> void:
	var controls: Array[Control] = [sale_tab, close_button, market_tab, order.max_button(), order.action_button(), order.quantity_box().get_line_edit()]
	for list: VBoxContainer in [sells_list, carry_list]:
		for row: Node in list.get_children():
			controls.append(row as Control)
	for control: Control in controls:
		control.focus_next = NodePath()
		control.focus_previous = NodePath()


static func _next(from: Control, to: Control) -> void:
	if from != null and to != null:
		from.focus_next = from.get_path_to(to)


static func _previous(from: Control, to: Control) -> void:
	if from != null and to != null:
		from.focus_previous = from.get_path_to(to)


func _build_sells(page: VBoxContainer) -> void:
	sells_title = Inventory2Chrome.banner(page, "MarketSellsBanner", SELLS_GLYPH, "MarketSellsTitle")
	_sells_heads_box = _heads_box(page, "MarketSellsHeads")
	sells_heads = _heads(_sells_heads_box, "MarketSellsHead")
	sells_scroll = _scroller(page, "MarketSellsScroll")
	sells_list = _rows_box(sells_scroll, "MarketSellsList")
	_reserve_scrollbar(_sells_heads_box, sells_scroll)
	cash = _foot(page, "MarketCash")


func _build_carry(page: VBoxContainer) -> void:
	carry_title = Inventory2Chrome.banner(page, "MarketCarryBanner", CARRY_GLYPH, "MarketCarryTitle")
	_carry_heads_box = _heads_box(page, "MarketCarryHeads")
	carry_heads = _heads(_carry_heads_box, "MarketCarryHead")
	carry_scroll = _scroller(page, "MarketCarryScroll")
	carry_list = _rows_box(carry_scroll, "MarketCarryList")
	_reserve_scrollbar(_carry_heads_box, carry_scroll)
	nothing = Inventory2Nodes.wrapped(carry_scroll.get_parent(), "MarketNothing", Inventory2Theme.MUTED)
	nothing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nothing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nothing.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nothing.visible = false
	weight = _foot(page, "MarketWeight")


## A caixa das páginas de contratos e de venda de hoje: o tema antigo do mercado só vale aqui dentro; `column` é onde elas se penduram.
func _build_legacy(parent: Node) -> void:
	legacy = Inventory2Nodes.add(parent, PanelContainer.new(), LEGACY_NAME) as PanelContainer
	legacy.theme = MarketTheme.build()
	legacy.size_flags_vertical = Control.SIZE_EXPAND_FILL
	legacy.visible = false
	var margin: MarginContainer = Inventory2Nodes.add(legacy, MarginContainer.new(), "MarketLegacyMargin") as MarginContainer
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, LEGACY_PAD_PX)
	column = Inventory2Nodes.add(margin, VBoxContainer.new(), "MarketLegacyColumn") as VBoxContainer


## O pé, sob a capa: a linha de resultado e as dicas de teclas da base, que ficam escondidas (o estilo B não tem barra de dicas).
func _build_footer(parent: Node) -> void:
	var footer: VBoxContainer = Inventory2Nodes.add(parent, VBoxContainer.new(), "MarketFooter") as VBoxContainer
	footer.add_theme_constant_override(&"separation", FOOTER_GAP_PX)
	result = Inventory2Nodes.wrapped(footer, RESULT_NAME, Inventory2Theme.ON_COVER)
	result.clip_text = true
	result.max_lines_visible = 1
	result.custom_minimum_size = Vector2(0.0, FOOT_HEIGHT_PX)
	hints = Inventory2Nodes.wrapped(footer, HINTS_NAME, Inventory2Theme.MUTED)
	hints.visible = false


func _heads_box(page: Node, node_name: String) -> MarginContainer:
	var margin: MarginContainer = Inventory2Nodes.add(page, MarginContainer.new(), node_name) as MarginContainer
	_reserve(margin, 0.0)
	return margin


## Os três títulos de coluna, com as MESMAS larguras das linhas (`Market2Row`), para os números caírem sob o título.
func _heads(box: MarginContainer, node_name: String) -> Array[Label]:
	var line: HBoxContainer = Inventory2Nodes.add(box, HBoxContainer.new(), node_name + "Line") as HBoxContainer
	line.add_theme_constant_override(&"separation", Market2Row.GAP_PX)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art: Control = Inventory2Nodes.add(line, Control.new(), node_name + "Art") as Control
	art.custom_minimum_size = Vector2(Market2Row.ART_PX, 0.0)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var made: Array[Label] = []
	for index: int in 3:
		var head: Label = Inventory2Nodes.label(line, "%s%d" % [node_name, index], Inventory2Theme.MUTED)
		head.clip_text = true
		head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if index == 0:
			head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			head.custom_minimum_size = Vector2(Market2Row.FIRST_WIDTH_PX if index == 1 else Market2Row.SECOND_WIDTH_PX, 0.0)
		made.append(head)
	return made


func _scroller(page: Node, node_name: String) -> ScrollContainer:
	var holder: Control = Inventory2Nodes.add(page, Control.new(), node_name + "Holder") as Control
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size = Vector2(0.0, Market2Row.HEIGHT_PX)
	var scroll: ScrollContainer = Inventory2Nodes.add(holder, ScrollContainer.new(), node_name) as ScrollContainer
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	return scroll


func _rows_box(scroll: ScrollContainer, node_name: String) -> VBoxContainer:
	var box: VBoxContainer = Inventory2Nodes.add(scroll, VBoxContainer.new(), node_name) as VBoxContainer
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", ROW_GAP_PX)
	return box


## O cabeçalho deixa à direita o que a barra de rolagem toma das linhas (só quando ela aparece), para as colunas continuarem alinhadas.
func _reserve_scrollbar(heads: MarginContainer, scroll: ScrollContainer) -> void:
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	var update: Callable = func() -> void: _reserve(heads, bar.get_combined_minimum_size().x if bar.visible else 0.0)
	bar.visibility_changed.connect(update)


## As margens do cabeçalho: a da esquerda é a das linhas (`Market2Row.INSET_PX`) e a da direita soma o que a barra de rolagem toma.
static func _reserve(heads: MarginContainer, scrollbar_px: float) -> void:
	heads.add_theme_constant_override(&"margin_left", Market2Row.INSET_PX)
	heads.add_theme_constant_override(&"margin_right", Market2Row.INSET_PX + int(scrollbar_px))


func _foot(page: Node, node_name: String) -> Label:
	var made: Label = Inventory2Nodes.label(page, node_name, Inventory2Theme.SMALL)
	made.clip_text = true
	made.custom_minimum_size = Vector2(0.0, FOOT_HEIGHT_PX)
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return made


func _fit(root: Control) -> void:
	chrome.fit_window(root.size)
