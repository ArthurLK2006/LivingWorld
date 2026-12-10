class_name Inventory2Worn
extends PanelContainer
## "Vestindo agora", no pé da ficha grande: uma mini placa por lugar que opera, com a imagem do que está nele, o nome do lugar e a faixa com o número da peça (ou "vazio"). Só monta e mostra: os textos e o clique são da `Inventory2View`.

const SLOTS: Array[String] = ["weapon", "armor"]
## Medidas [HIP] (px). O título quebra em duas linhas para tudo caber numa fileira na janela mínima.
const PLATE_PX: float = 48.0
const ART_MARGIN_PX: int = 4
const GAP_PX: int = 14
const TITLE_WIDTH_PX: float = 70.0
const RULE_PX: int = 2
const TOP_PX: int = 6

var title: Label
var plates: Dictionary[String, Button] = {}
var names: Dictionary[String, Label] = {}
var _icons: Dictionary[String, Inventory2Icon] = {}
var _notes: Dictionary[String, Label] = {}


func _init() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Inventory2Theme.COLOR_BORDER
	box.border_width_top = RULE_PX
	box.content_margin_top = TOP_PX
	add_theme_stylebox_override(&"panel", box)
	var line: HBoxContainer = Inventory2Nodes.add(self, HBoxContainer.new(), "Inv2WornLine") as HBoxContainer
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override(&"separation", GAP_PX)
	title = Inventory2Nodes.wrapped(line, "Inv2WornTitle", Inventory2Theme.CAPTION)
	title.custom_minimum_size = Vector2(TITLE_WIDTH_PX, 0.0)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for slot: String in SLOTS:
		_build_slot(line, slot)


## O que está no lugar `slot` agora: a imagem (apagada quando vazio) e a linha de baixo do nome.
func show_slot(slot: String, icon_id: String, tint: Color, note: String, note_color: Color, tooltip: String) -> void:
	_icons[slot].icon_id = icon_id
	_icons[slot].modulate = tint
	_notes[slot].text = note
	_notes[slot].add_theme_color_override(&"font_color", note_color)
	plates[slot].tooltip_text = tooltip


func _build_slot(parent: Node, slot: String) -> void:
	var pair: Node = Inventory2Nodes.add(parent, HBoxContainer.new(), "Inv2WornPair_" + slot)
	plates[slot] = Inventory2Nodes.add(pair, Button.new(), "Inv2Worn_" + slot) as Button
	plates[slot].theme_type_variation = Inventory2Theme.SLOT
	plates[slot].custom_minimum_size = Vector2(PLATE_PX, PLATE_PX)
	_icons[slot] = Inventory2Nodes.icon(plates[slot], "Inv2WornIcon_" + slot, Inventory2Icon.UNKNOWN, 0.0)
	_icons[slot].set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, ART_MARGIN_PX)
	var words: VBoxContainer = Inventory2Nodes.add(pair, VBoxContainer.new(), "Inv2WornWords_" + slot) as VBoxContainer
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 0)
	names[slot] = Inventory2Nodes.label(words, "Inv2WornName_" + slot, Inventory2Theme.CAPTION)
	_notes[slot] = Inventory2Nodes.label(words, "Inv2WornNote_" + slot, Inventory2Theme.SMALL)
