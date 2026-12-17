class_name Inventory2Slots
extends Container
## Uma coluna de lugares do boneco (estilo B): cada lugar é um cartão largo com a figura à esquerda e, ao lado, o nome do lugar e o estado ("vazio" ou "em breve") ou, com peça, o nome dela e a qualidade. Os cartões dividem a altura da coluna, entre o mínimo e o teto, sem aumentar o mínimo que a janela pede. Os filhos são os próprios cartões.

## Medidas [HIP] (px).
const CARD_MIN: Vector2 = Vector2(104.0, 46.0)
const CARD_MAX_HEIGHT_PX: float = 76.0
const GAP_PX: float = 6.0
const ART_PX: float = 30.0
const PAD_X_PX: float = 6.0
const PAD_Y_PX: float = 4.0
const INNER_GAP_PX: int = 5
const GEM_PX: float = 9.0
const STATE_FONT_PX: int = 12
## O nome (do lugar ou da peça) é um pouco menor que o das legendas: a palavra mais longa ("Armadura") tem de caber na coluna de texto do cartão da janela mínima.
const NAME_FONT_PX: int = 13
## O nome da peça quebra em até este número de linhas (o cartão é estreito na janela mínima).
const NAME_LINES: int = 2


## Põe mais um lugar no fim: o cartão "Inv2Slot_<id>", com a figura "Inv2SlotIcon_<id>", o nome "Inv2SlotName_<id>", o estado "Inv2SlotState_<id>", a linha da qualidade "Inv2SlotQuality_<id>" (escondida) e, no lugar dela quando a peça está quebrada, a palavra "Inv2SlotBroken_<id>" (escondida).
func add_slot(slot: String) -> void:
	var card: Button = Inventory2Nodes.add(self, Button.new(), "Inv2Slot_" + slot) as Button
	card.theme_type_variation = Inventory2Theme.SLOT
	var row: HBoxContainer = Inventory2Nodes.add(card, HBoxContainer.new(), "Inv2SlotRow") as HBoxContainer
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = PAD_X_PX
	row.offset_top = PAD_Y_PX
	row.offset_right = -PAD_X_PX
	row.offset_bottom = -PAD_Y_PX
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", INNER_GAP_PX)
	var art: Inventory2Icon = Inventory2Nodes.icon(row, "Inv2SlotIcon_" + slot, "slot_" + slot, ART_PX)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lines: VBoxContainer = Inventory2Nodes.add(row, VBoxContainer.new(), "Inv2SlotText") as VBoxContainer
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override(&"separation", 0)
	var title: Label = Inventory2Nodes.label(lines, "Inv2SlotName_" + slot, Inventory2Theme.CAPTION)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = NAME_LINES
	title.add_theme_font_size_override(&"font_size", NAME_FONT_PX)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var state: Label = _trimmed(Inventory2Nodes.label(lines, "Inv2SlotState_" + slot, Inventory2Theme.MUTED))
	state.add_theme_font_size_override(&"font_size", STATE_FONT_PX)
	var quality: HBoxContainer = Inventory2Nodes.add(lines, HBoxContainer.new(), "Inv2SlotQuality_" + slot) as HBoxContainer
	quality.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quality.add_theme_constant_override(&"separation", 3)
	quality.visible = false
	Inventory2Nodes.gem(quality, "common", GEM_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Inventory2Nodes.label(quality, "Inv2SlotQualityNumber", Inventory2Theme.VALUE).add_theme_font_size_override(&"font_size", STATE_FONT_PX)
	var broken: Label = Inventory2Nodes.label(lines, "Inv2SlotBroken_" + slot, Inventory2Theme.WARN_SMALL)
	broken.add_theme_font_size_override(&"font_size", STATE_FONT_PX)
	broken.visible = false


## Os textos do cartão: a linha de cima (o nome do lugar ou, com peça, o dela) e a de baixo (o estado: "vazio" ou "em breve"; com peça, nenhum, e a linha some).
static func show_texts(plate: Button, slot: String, title: String, state: String) -> void:
	(plate.find_child("Inv2SlotName_" + slot, true, false) as Label).text = title
	var line: Label = plate.find_child("Inv2SlotState_" + slot, true, false) as Label
	line.text = state
	line.visible = not state.is_empty()


## A qualidade da peça no cartão: o losango na cor da raridade e o número na cor da faixa. Sem peça (`number` vazio), a linha some.
static func show_quality(plate: Button, slot: String, number: String, tier_color: Color, rarity_color: Color) -> void:
	var line: HBoxContainer = plate.find_child("Inv2SlotQuality_" + slot, true, false) as HBoxContainer
	line.visible = not number.is_empty()
	if number.is_empty():
		return
	(line.get_node("Inv2Gem") as Inventory2Icon).modulate = rarity_color
	var label: Label = line.get_node("Inv2SlotQualityNumber") as Label
	label.text = number
	label.add_theme_color_override(&"font_color", tier_color)


## Marca o cartão de uma peça quebrada: a palavra no lugar da qualidade (que segue no cartão de detalhes) e a imagem apagada. `word` vazia = inteira (a cor da imagem fica a que a tela deu e a linha da qualidade é a que `show_quality` deixou).
static func mark_broken(plate: Button, slot: String, art: Inventory2Icon, word: String) -> void:
	var broken: Label = plate.find_child("Inv2SlotBroken_" + slot, true, false) as Label
	broken.text = word
	broken.visible = not word.is_empty()
	if broken.visible:
		plate.find_child("Inv2SlotQuality_" + slot, true, false).visible = false
		art.modulate = Inventory2Tiles.BROKEN_TINT


func _get_minimum_size() -> Vector2:
	var count: int = get_child_count()
	return Vector2(CARD_MIN.x, CARD_MIN.y * count + GAP_PX * maxf(count - 1.0, 0.0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()


func _arrange() -> void:
	var count: int = get_child_count()
	if count == 0:
		return
	var gaps: float = GAP_PX * (count - 1)
	var height: float = clampf(floorf((size.y - gaps) / count), CARD_MIN.y, CARD_MAX_HEIGHT_PX)
	var top: float = floorf(maxf(size.y - (height * count + gaps), 0.0) * 0.5)
	for index: int in count:
		fit_child_in_rect(get_child(index) as Control, Rect2(0.0, top + index * (height + GAP_PX), size.x, height))


## Um rótulo que, sem lugar, corta o texto com reticências em vez de alargar o cartão.
static func _trimmed(label: Label) -> Label:
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	return label
