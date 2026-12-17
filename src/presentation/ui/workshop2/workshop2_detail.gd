class_name Workshop2Detail
extends VBoxContainer
## O detalhe da receita escolhida, na página da direita da oficina (estilo B): a imagem grande, o que ela faz, o que gasta (a figura de cada material e quanto o jogador tem), a qualidade e o tempo, o motivo quando não dá e o botão grande Fabricar. O texto rola; o botão fica fixo no pé, à vista com qualquer número de materiais.

signal make_pressed

const PORTRAIT_PX: float = 88.0
const INPUT_ICON_PX: float = 30.0
const MAKE_HEIGHT_PX: float = 46.0
const GAP_PX: int = 8
const ROW_GAP_PX: int = 6

var _portrait: Inventory2Icon
var _produces: Label
var _inputs: VBoxContainer
var _facts: VBoxContainer
var _reason: Label
var _make: Button


func _init() -> void:
	add_theme_constant_override(&"separation", GAP_PX)
	var scroll: ScrollContainer = Inventory2Nodes.add(self, ScrollContainer.new(), "Wk2DetailScroll") as ScrollContainer
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var content: VBoxContainer = Inventory2Nodes.add(scroll, VBoxContainer.new(), "Wk2DetailContent") as VBoxContainer
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override(&"separation", GAP_PX)
	var center: HBoxContainer = Inventory2Nodes.add(content, HBoxContainer.new(), "Wk2PortraitRow") as HBoxContainer
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	var plate: PanelContainer = Inventory2Nodes.add(center, PanelContainer.new(), "Wk2Portrait") as PanelContainer
	plate.theme_type_variation = Inventory2ThemeB.PORTRAIT
	_portrait = Inventory2Nodes.icon(plate, "Wk2PortraitIcon", Inventory2Icon.UNKNOWN, PORTRAIT_PX)
	_produces = Inventory2Nodes.wrapped(content, "Wk2Produces", Inventory2Theme.HEADING)
	_produces.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Inventory2Nodes.add(content, Inventory2Ornaments.Divider.new(), "Wk2DetailRule")
	_inputs = _table(content, "Wk2Inputs")
	_facts = _table(content, "Wk2Facts")
	_reason = Inventory2Nodes.wrapped(content, "Wk2Reason", Inventory2Theme.MUTED)
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_make = Inventory2Nodes.add(self, Button.new(), "Wk2Make") as Button
	_make.theme_type_variation = Inventory2Theme.PRIMARY
	_make.custom_minimum_size = Vector2(0.0, MAKE_HEIGHT_PX)
	_make.disabled = true
	_make.pressed.connect(func() -> void: make_pressed.emit())


func make_button() -> Button:
	return _make


## Escreve a receita: a imagem, o que faz, os materiais, a qualidade e o tempo, o motivo e o botão (só liga se a receita está PRONTA). O botão leva o nome da receita (`make_name`), como o da tela de hoje.
func show_recipe(data: Workshop2RecipeData, make_name: String) -> void:
	_portrait.icon_id = data.image_id
	_produces.text = data.produces
	_fill(_inputs, data.inputs, "Wk2Input_")
	_fill(_facts, data.facts, "Wk2Fact_")
	_reason.text = data.reason
	_reason.visible = not data.reason.is_empty()
	var is_problem: bool = data.state == Workshop2RecipeData.State.LACKS or data.state == Workshop2RecipeData.State.LOCKED
	_reason.theme_type_variation = Inventory2Theme.WARN if is_problem else Inventory2Theme.MUTED
	_make.name = make_name
	_make.text = data.make_text
	_make.disabled = data.state != Workshop2RecipeData.State.READY


## A tela ficou sem receita para mostrar (a leitura falhou): nada de número velho.
func clear() -> void:
	_portrait.icon_id = Inventory2Icon.UNKNOWN
	_produces.text = ""
	_fill(_inputs, [], "Wk2Input_")
	_fill(_facts, [], "Wk2Fact_")
	_reason.visible = false
	_make.disabled = true


## Refaz as linhas de uma tabela: cada uma sai do pai antes de ser liberada, para os nomes novos não colidirem com os velhos.
func _fill(table: VBoxContainer, rows: Array, prefix: String) -> void:
	for old: Node in table.get_children():
		table.remove_child(old)
		old.queue_free()
	for index: int in rows.size():
		var row: Workshop2RecipeData.Row = rows[index]
		if row.icon_id.is_empty():
			_fact_line(table, row, prefix + str(index))
		else:
			_input_line(table, row, prefix + str(index))


## Uma linha de material: a figura do bem, a legenda e, à direita, quanto o jogador tem (em aviso quando falta).
func _input_line(table: VBoxContainer, row: Workshop2RecipeData.Row, node_name: String) -> void:
	var line: HBoxContainer = Inventory2Nodes.add(table, HBoxContainer.new(), node_name) as HBoxContainer
	line.add_theme_constant_override(&"separation", ROW_GAP_PX)
	var icon: Inventory2Icon = Inventory2Nodes.icon(line, node_name + "Icon", row.icon_id, INPUT_ICON_PX)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var caption: Label = Inventory2Nodes.label(line, node_name + "Caption", Inventory2Theme.KEY)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.text = row.caption
	var value: Label = _value(line, node_name + "Value", row)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## Uma linha de dado (qualidade, tempo): a legenda, o pontilhado e o valor.
func _fact_line(table: VBoxContainer, row: Workshop2RecipeData.Row, node_name: String) -> void:
	var line: HBoxContainer = Inventory2Nodes.add(table, HBoxContainer.new(), node_name) as HBoxContainer
	line.add_theme_constant_override(&"separation", ROW_GAP_PX)
	Inventory2Nodes.label(line, node_name + "Caption", Inventory2Theme.KEY).text = row.caption
	Inventory2Nodes.add(line, Inventory2Ornaments.Leader.new(), node_name + "Leader")
	_value(line, node_name + "Value", row)


func _value(line: Node, node_name: String, row: Workshop2RecipeData.Row) -> Label:
	var value: Label = Inventory2Nodes.label(line, node_name, Inventory2Theme.VALUE)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.text = row.value
	if row.is_lacking:
		value.add_theme_color_override(&"font_color", Inventory2Theme.COLOR_WARN)
	return value


func _table(parent: Node, node_name: String) -> VBoxContainer:
	var table: VBoxContainer = Inventory2Nodes.add(parent, VBoxContainer.new(), node_name) as VBoxContainer
	table.add_theme_constant_override(&"separation", ROW_GAP_PX)
	return table
