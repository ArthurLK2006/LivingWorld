class_name Market2Order
extends PanelContainer
## A barra de pedido do mercado no estilo B (UI-B4), sob as duas páginas: a imagem e o nome do bem com a média por unidade, a quantidade (campo e "Máx."), o total, o dinheiro antes e depois e o botão de Comprar ou Vender; na linha de baixo, o aviso (ou, sem aviso, a nota de que o preço muda com a quantidade).
## Só escreve o que o `Market2Presenter` entrega (`show_order`) e avisa o que o jogador faz (sinais); quem envia o pedido é a `Market2View`. Com aviso, o botão fica apagado E a frase aparece: nunca só a cor.

## O jogador apertou o botão do pedido, apertou "Máx." ou mudou a quantidade (campo, setas ou clique).
signal action_pressed
signal max_pressed
signal quantity_changed(value: int)

const ART_PX: float = 44.0
const PAD_PX: int = 10
const PAD_V_PX: int = 2
const FIELD_GAP_PX: int = 16
const NAME_WIDTH_PX: float = 150.0
const QUANTITY_WIDTH_PX: float = 92.0
const TOTAL_WIDTH_PX: float = 70.0
const FUNDS_WIDTH_PX: float = 150.0
const ACTION_SIZE_PX: Vector2 = Vector2(116.0, 42.0)
const INFO_HEIGHT_PX: float = 20.0
const TEXT_LINE_PX: float = 18.0

var _art: Inventory2Icon
var _title: Label
var _average: Label
var _quantity_caption: Label
var _quantity: SpinBox
var _max: Button
var _total_caption: Label
var _total: Label
var _funds_caption: Label
var _funds: Label
var _info: Label
var _action: Button


func _init() -> void:
	theme_type_variation = Inventory2Theme.PAGE
	var margin: MarginContainer = Inventory2Nodes.add(self, MarginContainer.new(), "Mk2OrderMargin") as MarginContainer
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, PAD_PX)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, PAD_V_PX)
	var column: VBoxContainer = Inventory2Nodes.add(margin, VBoxContainer.new(), "Mk2OrderColumn") as VBoxContainer
	column.add_theme_constant_override(&"separation", 2)
	var line: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), "Mk2OrderLine") as HBoxContainer
	line.add_theme_constant_override(&"separation", FIELD_GAP_PX)
	_art = Inventory2Nodes.icon(line, "Mk2OrderArt", Inventory2Icon.UNKNOWN, ART_PX)
	_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var who: VBoxContainer = _field(line, "Mk2OrderWho", NAME_WIDTH_PX)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = _text(who, "Mk2OrderName", Inventory2Theme.HEADING)
	_average = _text(who, "Mk2OrderAverage", Inventory2Theme.SMALL)
	var quantity_field: VBoxContainer = _field(line, "Mk2OrderQuantityField", 0.0)
	_quantity_caption = _text(quantity_field, "Mk2OrderQuantityCaption", Inventory2Theme.MUTED)
	var quantity_line: HBoxContainer = Inventory2Nodes.add(quantity_field, HBoxContainer.new(), "Mk2OrderQuantityLine") as HBoxContainer
	quantity_line.add_theme_constant_override(&"separation", 6)
	_quantity = Inventory2Nodes.add(quantity_line, SpinBox.new(), "Mk2Quantity") as SpinBox
	_quantity.min_value = MarketLayout.QUANTITY_MIN
	_quantity.max_value = MarketLayout.QUANTITY_MAX
	_quantity.step = MarketLayout.QUANTITY_STEP
	_quantity.value = MarketLayout.QUANTITY_DEFAULT
	_quantity.select_all_on_focus = true
	_quantity.custom_minimum_size = Vector2(QUANTITY_WIDTH_PX, 0.0)
	_quantity.value_changed.connect(func(value: float) -> void: quantity_changed.emit(int(value)))
	_max = Inventory2Nodes.add(quantity_line, Button.new(), "Mk2Max") as Button
	_max.theme_type_variation = Inventory2Theme.BOOKMARK
	_max.pressed.connect(func() -> void: max_pressed.emit())
	var total_field: VBoxContainer = _field(line, "Mk2OrderTotalField", TOTAL_WIDTH_PX)
	_total_caption = _text(total_field, "Mk2OrderTotalCaption", Inventory2Theme.MUTED)
	_total = _text(total_field, "Mk2OrderTotal", Inventory2Theme.HEADING)
	var funds_field: VBoxContainer = _field(line, "Mk2OrderFundsField", FUNDS_WIDTH_PX)
	_funds_caption = _text(funds_field, "Mk2OrderFundsCaption", Inventory2Theme.MUTED)
	_funds = _text(funds_field, "Mk2OrderFunds", Inventory2Theme.SMALL)
	_action = Inventory2Nodes.add(line, Button.new(), "Mk2Action") as Button
	_action.theme_type_variation = Inventory2Theme.PRIMARY
	_action.custom_minimum_size = ACTION_SIZE_PX
	_action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_action.pressed.connect(func() -> void: action_pressed.emit())
	_info = Inventory2Nodes.wrapped(column, "Mk2OrderInfo", Inventory2Theme.MUTED)
	_info.clip_text = true
	_info.max_lines_visible = 1
	_info.custom_minimum_size = Vector2(0.0, INFO_HEIGHT_PX)
	show_order(Market2Presenter.Order.new())


## Escreve os rótulos fixos (o texto vem da tela, por chave).
func name_fields(quantity_caption: String, max_text: String, total_caption: String, funds_caption: String) -> void:
	_quantity_caption.text = quantity_caption
	_max.text = max_text
	_total_caption.text = total_caption
	_funds_caption.text = funds_caption


## Escreve o pedido: o bem, a média, o total, o dinheiro antes e depois, o botão e, embaixo, o aviso (em vermelho) ou, sem aviso, a nota de preço (apagada).
func show_order(order: Market2Presenter.Order) -> void:
	_art.icon_id = order.image_id if not order.image_id.is_empty() else Inventory2Icon.UNKNOWN
	_title.text = order.title
	_average.text = order.average
	_total.text = order.total
	_funds.text = order.funds_change
	_action.text = order.action_text
	_action.disabled = not order.can_act
	_info.text = order.warning if not order.warning.is_empty() else order.note
	_info.theme_type_variation = Inventory2Theme.WARN if not order.warning.is_empty() else Inventory2Theme.MUTED


## A quantidade do campo.
func quantity() -> int:
	return int(_quantity.value)


## Muda a quantidade sem avisar (a tela já sabe: foi ela quem mudou).
func set_quantity(value: int) -> void:
	_quantity.set_value_no_signal(clampi(value, MarketLayout.QUANTITY_MIN, MarketLayout.QUANTITY_MAX))


## Os controles, para a tela ligar o foco e os testes lerem.
func quantity_box() -> SpinBox:
	return _quantity


func max_button() -> Button:
	return _max


func action_button() -> Button:
	return _action


func info_text() -> String:
	return _info.text


func info_variation() -> StringName:
	return _info.theme_type_variation


func total_text() -> String:
	return _total.text


func funds_text() -> String:
	return _funds.text


func average_text() -> String:
	return _average.text


func title_text() -> String:
	return _title.text


func art_id() -> String:
	return _art.icon_id


static func _field(parent: Node, node_name: String, width: float) -> VBoxContainer:
	var made: VBoxContainer = Inventory2Nodes.add(parent, VBoxContainer.new(), node_name) as VBoxContainer
	made.add_theme_constant_override(&"separation", 0)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.custom_minimum_size = Vector2(width, 0.0)
	return made


## Um texto de uma linha: sem `clip_text` ele pediria largura demais; a altura da linha é a fixa.
static func _text(parent: Node, node_name: String, role: StringName) -> Label:
	var made: Label = Inventory2Nodes.label(parent, node_name, role)
	made.clip_text = true
	made.custom_minimum_size = Vector2(0.0, TEXT_LINE_PX)
	return made
