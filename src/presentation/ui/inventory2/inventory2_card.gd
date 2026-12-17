class_name Inventory2Card
extends PanelContainer
## A ficha da peça ou do bem escolhido, em dois arranjos das MESMAS partes (`arrange`): o cartão COMPACTO, embaixo da grade (a imagem à esquerda; à direita o nome, o estado e a raridade, as linhas chave/valor em duas colunas e, no pé, a comparação e o botão), e a ficha GRANDE do livro-razão (o nome como título sobre um filete, a placa grande com o carimbo, o estado, as linhas, a comparação e o botão, um embaixo do outro). Só monta os nós e mostra o que mandarem: não conhece regra nem texto de catálogo.

## As linhas chave/valor, na ordem em que aparecem, duas por vez (a tela liga só as que a peça ou o bem tem).
const FIELDS: Array[String] = ["type", "weight", "quality", "durability", "quantity"]
## Medidas [HIP] (px): o tamanho da imagem, o lado do losango e as folgas.
const ICON_SIZE: Vector2 = Vector2(72.0, 92.0)
## A altura FIXA do arranjo compacto: se mudasse conforme a escolha, a rolagem da grade se mexeria sob o ponteiro entre os dois cliques de um duplo clique.
const HEIGHT_PX: float = 132.0
const GEM_PX: float = 10.0
const PICTURE_GAP_PX: int = 10
const FIELD_GAP_PX: int = 12
const LINE_GAP_PX: int = 1
const RULE_PX: int = 2
## Ficha grande [HIP] (px): as folgas, a largura do botão e as alturas reservadas ao estado, à comparação e ao botão, para a placa e o botão não se mexerem quando a escolha muda.
const BIG_FIELD_GAP_PX: int = 28
const BIG_GAP_PX: int = 4
const BIG_ACTION_PX: float = 220.0
const BIG_STATE_PX: float = 21.0
const BIG_COMPARE_PX: float = 36.0
const BIG_ACTION_SLOT_PX: float = 34.0
const BIG_PLATE_MARGIN_PX: int = 8

var is_large: bool = false
## O estilo B: o cartão compacto é uma placa clara de cantos redondos (a do tema, `Inventory2ThemeB.CARD`) e a imagem fica num retrato; sem isso, é o filete do Livro do mercador.
var is_framed: bool = false
var stamp: Label
var icon: Inventory2Icon
var title: Label
var action: Button
var _plate: PanelContainer
var _state: Label
var _rarity: HBoxContainer
var _gem: Inventory2Icon
var _pill: Label
var _compare: VBoxContainer
var _compare_title: Label
var _compare_values: HFlowContainer
var _rows: Dictionary[String, HBoxContainer] = {}
var _keys: Dictionary[String, Label] = {}
var _values: Dictionary[String, Label] = {}
var _row: HBoxContainer
var _column: VBoxContainer
var _state_line: HBoxContainer
var _table: GridContainer
var _foot: HBoxContainer
var _big: VBoxContainer
var _stage: Inventory2Stage
var _compare_slot: VBoxContainer
var _action_slot: VBoxContainer


func _init() -> void:
	custom_minimum_size = Vector2(0.0, HEIGHT_PX)
	add_theme_stylebox_override(&"panel", _ruled_box())
	_row = _put(self, HBoxContainer.new(), "Inv2CardRow") as HBoxContainer
	_row.add_theme_constant_override(&"separation", PICTURE_GAP_PX)
	_build_picture(_row)
	_column = _put(_row, VBoxContainer.new(), "Inv2CardColumn") as VBoxContainer
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_theme_constant_override(&"separation", LINE_GAP_PX)
	title = _text(_column, "Inv2DetailName", Inventory2Theme.HEADING)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_state(_column)
	_build_fields(_column)
	var spacer: Control = _put(_column, Control.new(), "Inv2CardSpacer") as Control
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_foot(_column)
	_build_large()
	_reset()


## Liga o estilo B (ver `is_framed`).
func use_framed_look() -> void:
	is_framed = true
	_dress()


## Troca o arranjo movendo os mesmos nós (nada é criado nem copiado). Chame antes de mostrar a entrada.
func arrange(large: bool) -> void:
	if large == is_large:
		return
	is_large = large
	if large:
		_move(title, _big, 0)
		_move(_plate, _stage, 0)
		_move(_state_line, _big, 3)
		_move(_table, _big, 4)
		_move(_compare, _compare_slot, 0)
		_move(action, _action_slot, 0)
	else:
		_move(_plate, _row, 0)
		_move(title, _column, 0)
		_move(_state_line, _column, 1)
		_move(_table, _column, 2)
		_move(_compare, _foot, 0)
		_move(action, _foot, 1)
	_dress()


## O cartão sem nada escolhido: só a frase, apagada.
func show_nothing(text: String) -> void:
	_reset()
	title.text = text
	title.theme_type_variation = Inventory2Theme.KEY


## Uma entrada escolhida: a imagem e o nome. O resto é ligado depois, só o que ela tem.
func show_entry(icon_id: String, entry_name: String) -> void:
	_reset()
	icon.icon_id = icon_id
	icon.visible = true
	_plate.visible = true
	title.text = entry_name
	title.theme_type_variation = Inventory2Theme.BOOK_TITLE if is_large else Inventory2Theme.HEADING


## O estado em destaque; quando a peça está quebrada, em vermelho e com a imagem apagada como na grade.
func show_state(text: String, is_warning: bool) -> void:
	_state.text = text
	_state.theme_type_variation = Inventory2Theme.WARN if is_warning else Inventory2Theme.ACCENT_TEXT
	_state.visible = true
	icon.modulate = Inventory2Tiles.BROKEN_TINT if is_warning else Color.WHITE


## O carimbo sobre a placa grande (no cartão compacto não aparece).
func show_stamp(text: String) -> void:
	stamp.text = text
	stamp.visible = true


## A raridade: o losango na cor dela e a pílula com o nome.
func show_rarity(text: String, rarity: String) -> void:
	_gem.modulate = Inventory2Theme.rarity_color(rarity)
	_pill.text = text
	_rarity.visible = true


## Liga uma linha chave/valor; a cor do valor é a do texto, salvo pedido.
func set_field(field: String, key_text: String, value_text: String, value_color: Color = Inventory2Theme.COLOR_TEXT) -> void:
	_keys[field].text = key_text
	_values[field].text = value_text
	_values[field].add_theme_color_override(&"font_color", value_color)
	_rows[field].visible = true


## Liga a comparação, com o título e sem nada nela: cada resultado entra por `add_comparison`.
func show_comparison(title_text: String) -> void:
	_clear_comparison()
	_compare_title.text = title_text
	_compare.visible = true


func add_comparison(text: String, color: Color) -> void:
	var value: Label = _text(_compare_values, "Inv2CompareValue_%d" % _compare_values.get_child_count(), Inventory2Theme.SMALL)
	value.add_theme_color_override(&"font_color", color)
	value.text = text


## O botão de ação, com o texto e se pode ser usado agora.
func show_action(text: String, is_enabled: bool) -> void:
	action.text = text
	action.disabled = not is_enabled
	action.visible = true


func _build_picture(parent: Node) -> void:
	_plate = _put(parent, PanelContainer.new(), "Inv2DetailPlate") as PanelContainer
	_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon = _put(_plate, Inventory2Icon.new(), "Inv2DetailIcon") as Inventory2Icon
	icon.custom_minimum_size = ICON_SIZE


## O estado e, ao lado dele, a raridade.
func _build_state(parent: Node) -> void:
	_state_line = _put(parent, HBoxContainer.new(), "Inv2DetailStateLine") as HBoxContainer
	_state = _text(_state_line, "Inv2DetailState", Inventory2Theme.ACCENT_TEXT)
	_rarity = _put(_state_line, HBoxContainer.new(), "Inv2DetailRarity") as HBoxContainer
	_gem = _put(_rarity, Inventory2Icon.new(), "Inv2DetailGem") as Inventory2Icon
	_gem.icon_id = Inventory2Icon.GEM
	_gem.custom_minimum_size = Vector2(GEM_PX, GEM_PX)
	_gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pill: PanelContainer = _put(_rarity, PanelContainer.new(), "Inv2DetailPill") as PanelContainer
	pill.theme_type_variation = Inventory2Theme.PILL
	_pill = _text(pill, "Inv2DetailPillText", Inventory2Theme.SMALL)


func _build_fields(parent: Node) -> void:
	_table = _put(parent, GridContainer.new(), "Inv2Fields") as GridContainer
	_table.columns = 2
	_table.add_theme_constant_override(&"h_separation", FIELD_GAP_PX)
	_table.add_theme_constant_override(&"v_separation", LINE_GAP_PX)
	for field: String in FIELDS:
		_rows[field] = _put(_table, HBoxContainer.new(), "Inv2Field_" + field) as HBoxContainer
		_rows[field].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_keys[field] = _text(_rows[field], "Inv2FieldKey", Inventory2Theme.KEY)
		_put(_rows[field], Inventory2Ornaments.Leader.new(), "Inv2FieldLeader")
		_values[field] = _text(_rows[field], "Inv2FieldValue", Inventory2Theme.VALUE)
		_values[field].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## O pé: a comparação à esquerda e o botão à direita (que fica à direita mesmo sem comparação).
func _build_foot(parent: Node) -> void:
	_foot = _put(parent, HBoxContainer.new(), "Inv2CardFoot") as HBoxContainer
	_foot.alignment = BoxContainer.ALIGNMENT_END
	_compare = _put(_foot, VBoxContainer.new(), "Inv2Compare") as VBoxContainer
	_compare.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_compare.size_flags_vertical = Control.SIZE_SHRINK_END
	_compare.add_theme_constant_override(&"separation", 0)
	_compare_title = _text(_compare, "Inv2CompareTitle", Inventory2Theme.MUTED)
	_compare_values = _put(_compare, HFlowContainer.new(), "Inv2CompareValues") as HFlowContainer
	_compare_values.add_theme_constant_override(&"v_separation", 0)
	action = _put(_foot, Button.new(), "Inv2Action") as Button
	action.theme_type_variation = Inventory2Theme.PRIMARY
	action.size_flags_vertical = Control.SIZE_SHRINK_END


## O esqueleto da ficha grande, escondido: o filete, o palco com o carimbo e os lugares reservados; as partes chegam por `arrange`.
func _build_large() -> void:
	_big = _put(self, VBoxContainer.new(), "Inv2CardBig") as VBoxContainer
	_big.add_theme_constant_override(&"separation", BIG_GAP_PX)
	_big.visible = false
	_put(_big, Inventory2Ornaments.Divider.new(), "Inv2DetailRule")
	_stage = _put(_big, Inventory2Stage.new(), "Inv2Stage") as Inventory2Stage
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stamp = _text(_stage, "Inv2Stamp", Inventory2Theme.STAMP)
	_compare_slot = _put(_big, VBoxContainer.new(), "Inv2CompareSlot") as VBoxContainer
	_compare_slot.custom_minimum_size = Vector2(0.0, BIG_COMPARE_PX)
	_action_slot = _put(_big, VBoxContainer.new(), "Inv2ActionSlot") as VBoxContainer
	_action_slot.custom_minimum_size = Vector2(0.0, BIG_ACTION_SLOT_PX)


## Os tamanhos, os alinhamentos e as molduras de cada arranjo.
func _dress() -> void:
	_row.visible = not is_large
	_big.visible = is_large
	custom_minimum_size = Vector2(0.0, 0.0 if is_large else HEIGHT_PX)
	size_flags_vertical = Control.SIZE_EXPAND_FILL if is_large else Control.SIZE_FILL
	if is_framed and not is_large:
		theme_type_variation = Inventory2ThemeB.CARD
		remove_theme_stylebox_override(&"panel")
	else:
		theme_type_variation = &""
		var panel: StyleBox = _ruled_box()
		if is_large:
			panel = StyleBoxEmpty.new()
		add_theme_stylebox_override(&"panel", panel)
	icon.custom_minimum_size = Vector2.ZERO if is_large else ICON_SIZE
	_plate.size_flags_vertical = Control.SIZE_FILL if is_large else Control.SIZE_SHRINK_CENTER
	if is_framed:
		_plate.theme_type_variation = Inventory2ThemeB.PORTRAIT
		_plate.remove_theme_stylebox_override(&"panel")
	elif is_large:
		_plate.add_theme_stylebox_override(&"panel", _plate_box())
	else:
		_plate.remove_theme_stylebox_override(&"panel")
	var side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER if is_large else HORIZONTAL_ALIGNMENT_LEFT
	title.horizontal_alignment = side
	_compare_title.horizontal_alignment = side
	_compare_values.alignment = FlowContainer.ALIGNMENT_CENTER if is_large else FlowContainer.ALIGNMENT_BEGIN
	_compare.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if is_large else Control.SIZE_SHRINK_END
	_state_line.alignment = BoxContainer.ALIGNMENT_CENTER if is_large else BoxContainer.ALIGNMENT_BEGIN
	_state_line.custom_minimum_size = Vector2(0.0, BIG_STATE_PX if is_large else 0.0)
	_table.add_theme_constant_override(&"h_separation", BIG_FIELD_GAP_PX if is_large else FIELD_GAP_PX)
	action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if is_large else Control.SIZE_FILL
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER if is_large else Control.SIZE_SHRINK_END
	action.custom_minimum_size = Vector2(BIG_ACTION_PX if is_large else 0.0, 0.0)


## Apaga tudo o que é opcional: cada entrada liga só o que tem.
func _reset() -> void:
	stamp.visible = false
	icon.modulate = Color.WHITE
	icon.visible = false
	_plate.visible = false
	_state.visible = false
	_rarity.visible = false
	for field: String in FIELDS:
		_rows[field].visible = false
	_clear_comparison()
	_compare.visible = false
	action.visible = false
	action.disabled = true


func _clear_comparison() -> void:
	for child: Node in _compare_values.get_children():
		_compare_values.remove_child(child)
		child.queue_free()


## Sem fundo: só o filete que separa o cartão do que está em cima, e a folga.
static func _ruled_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Inventory2Theme.COLOR_BORDER
	box.border_width_top = RULE_PX
	box.content_margin_left = 0.0
	box.content_margin_right = 0.0
	box.content_margin_top = Inventory2Theme.MARGIN_PX
	box.content_margin_bottom = Inventory2Theme.MARGIN_PX
	return box


## A placa da ficha grande: fundo mais escuro que a página, moldura e cantos arredondados.
static func _plate_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Inventory2Theme.COLOR_PLATE
	box.border_color = Inventory2Theme.COLOR_BORDER
	box.set_border_width_all(RULE_PX)
	box.set_corner_radius_all(Inventory2Theme.PANEL_RADIUS_PX)
	box.corner_detail = Inventory2Theme.CORNER_DETAIL
	box.set_content_margin_all(BIG_PLATE_MARGIN_PX)
	return box


static func _move(node: Node, parent: Node, index: int) -> void:
	node.get_parent().remove_child(node)
	parent.add_child(node)
	parent.move_child(node, index)


static func _put(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node


static func _text(parent: Node, node_name: String, role: StringName) -> Label:
	var label: Label = _put(parent, Label.new(), node_name) as Label
	label.theme_type_variation = role
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
