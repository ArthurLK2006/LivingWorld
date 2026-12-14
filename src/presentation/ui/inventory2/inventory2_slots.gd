class_name Inventory2Slots
extends Container
## Uma coluna de lugares do boneco: cada um é uma placa QUADRADA com a legenda embaixo. A placa cresce com a altura da coluna, até o teto, sem aumentar o mínimo que a janela pede. Os filhos vêm aos pares (placa, legenda).

## Medidas [HIP] (px).
const PLATE_MIN_PX: float = 54.0
const PLATE_MAX_PX: float = 68.0
const GAP_PX: float = 2.0
const ART_MARGIN_PX: int = 6
const PLATE_FONT_PX: int = 12


## Põe mais um lugar no fim: a placa "Inv2Slot_<id>" (com a imagem "Inv2SlotIcon_<id>" e a palavra de peça quebrada "Inv2SlotBroken", escondida) e a legenda "Inv2SlotName_<id>".
func add_slot(slot: String) -> void:
	var plate: Button = Inventory2Nodes.add(self, Button.new(), "Inv2Slot_" + slot) as Button
	plate.theme_type_variation = Inventory2Theme.SLOT
	plate.draw.connect(Inventory2Ornaments.unavailable_outline.bind(plate))
	plate.add_theme_font_size_override(&"font_size", PLATE_FONT_PX)
	var art: Inventory2Icon = Inventory2Nodes.icon(plate, "Inv2SlotIcon_" + slot, Inventory2Icon.UNKNOWN, 0.0)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, ART_MARGIN_PX)
	var broken: Label = Inventory2Nodes.label(plate, "Inv2SlotBroken", Inventory2Theme.WARN_SMALL)
	broken.add_theme_font_size_override(&"font_size", Inventory2Tiles.BROKEN_FONT_PX)
	broken.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	broken.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	broken.offset_top = -Inventory2Tiles.BROKEN_HEIGHT_PX
	broken.visible = false
	Inventory2Nodes.label(self, "Inv2SlotName_" + slot, Inventory2Theme.CAPTION).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Marca a placa de uma peça quebrada: a palavra no pé dela e a imagem apagada, acima da palavra. `word` vazia = inteira (a cor da imagem fica a que a tela deu).
static func mark_broken(plate: Button, art: Inventory2Icon, word: String) -> void:
	var broken: Label = plate.get_node("Inv2SlotBroken") as Label
	broken.text = word
	broken.visible = not word.is_empty()
	art.offset_bottom = -(Inventory2Tiles.BROKEN_HEIGHT_PX if broken.visible else float(ART_MARGIN_PX))
	if broken.visible:
		art.modulate = Inventory2Tiles.BROKEN_TINT


func _get_minimum_size() -> Vector2:
	var heights: float = 0.0
	var pairs: int = 0
	for index: int in range(0, get_child_count(), 2):
		heights += PLATE_MIN_PX + _caption_height(index)
		pairs += 1
	return Vector2(PLATE_MAX_PX, heights + GAP_PX * maxf(pairs - 1, 0.0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()


func _arrange() -> void:
	var captions: float = 0.0
	var pairs: int = 0
	for index: int in range(0, get_child_count(), 2):
		captions += _caption_height(index)
		pairs += 1
	if pairs == 0:
		return
	var gaps: float = GAP_PX * (pairs - 1)
	var side: float = clampf(floorf((size.y - captions - gaps) / pairs), PLATE_MIN_PX, PLATE_MAX_PX)
	var top: float = floorf(maxf(size.y - captions - gaps - side * pairs, 0.0) * 0.5)
	for index: int in range(0, get_child_count(), 2):
		var line: float = _caption_height(index)
		fit_child_in_rect(get_child(index) as Control, Rect2(floorf((size.x - side) * 0.5), top, side, side))
		fit_child_in_rect(get_child(index + 1) as Control, Rect2(0.0, top + side, size.x, line))
		top += side + line + GAP_PX


## A altura da legenda do par que começa em `index`.
func _caption_height(index: int) -> float:
	return (get_child(index + 1) as Control).get_combined_minimum_size().y
