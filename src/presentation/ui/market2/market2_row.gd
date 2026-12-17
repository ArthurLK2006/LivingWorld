class_name Market2Row
extends Button
## Uma linha das listas do mercado no estilo B (UI-B4), no desenho das linhas do inventário: a imagem OFICIAL do bem, o nome e dois valores alinhados à direita. É um botão de alternar: a linha escolhida fica apertada. O que ela mostra vem pronto do `Market2Presenter` (`show_cells`); o lado ("buy" ou "sell") e o bem
## ficam nos campos, para a tela saber o que foi escolhido. Sem regra e sem texto próprio.

const HEIGHT_PX: float = 34.0
const ART_PX: float = 32.0
const INSET_PX: int = 4
const GAP_PX: int = 6
const FIRST_WIDTH_PX: float = 74.0
const SECOND_WIDTH_PX: float = 108.0
const NAME_LINES: int = 2

var good_id: String = ""
var side: String = ""
var _art: Inventory2Icon
var _name: Label
var _first: Label
var _second: Label


func _init() -> void:
	theme_type_variation = Inventory2Theme.ROW
	toggle_mode = true
	custom_minimum_size = Vector2(0.0, HEIGHT_PX)
	var line: HBoxContainer = Inventory2Nodes.add(self, HBoxContainer.new(), "Mk2RowLine") as HBoxContainer
	line.add_theme_constant_override(&"separation", GAP_PX)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = INSET_PX
	line.offset_right = -INSET_PX
	_art = Inventory2Nodes.icon(line, "Mk2RowArt", Inventory2Icon.UNKNOWN, ART_PX)
	_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Sem `clip_text`, o rótulo com quebra mede a altura na largura zero e cai para fora da linha; com ele, a altura é a da linha.
	_name = Inventory2Nodes.wrapped(line, "Mk2RowName", Inventory2Theme.SMALL)
	_name.clip_text = true
	_name.max_lines_visible = NAME_LINES
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_first = _value(line, "Mk2RowFirst", FIRST_WIDTH_PX)
	_second = _value(line, "Mk2RowSecond", SECOND_WIDTH_PX)


## Escreve a linha: imagem, nome, os dois valores e o tom do segundo.
func show_cells(cells: Market2Presenter.Cells) -> void:
	good_id = cells.good_id
	_art.icon_id = cells.image_id
	_name.text = cells.title
	_first.text = cells.first
	_second.text = cells.second
	_second.theme_type_variation = _variation_of(cells.second_tone)


## O que a linha mostra, para os testes.
func art_id() -> String:
	return _art.icon_id


func title_text() -> String:
	return _name.text


func first_text() -> String:
	return _first.text


func second_text() -> String:
	return _second.text


func second_variation() -> StringName:
	return _second.theme_type_variation


static func _value(parent: Node, node_name: String, width: float) -> Label:
	var made: Label = Inventory2Nodes.label(parent, node_name, Inventory2Theme.SMALL)
	made.clip_text = true
	made.custom_minimum_size = Vector2(width, 0.0)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return made


static func _variation_of(tone: Market2Presenter.Tone) -> StringName:
	match tone:
		Market2Presenter.Tone.MUTED:
			return Inventory2Theme.MUTED
		Market2Presenter.Tone.WARN:
			return Inventory2Theme.WARN_SMALL
	return Inventory2Theme.SMALL
