class_name Inventory2Ledger
extends RefCounted
## O livro-razão do modo Lista: o cabeçalho das colunas, as linhas e os títulos de grupo. O cabeçalho e as linhas têm as MESMAS larguras de coluna (a do nome fica com o que sobra), para os números caírem embaixo dos títulos. Só monta os nós: quem escreve os títulos e liga os cliques é a `Inventory2View`.

## As colunas depois da imagem, na ordem. Todas ordenam, menos a durabilidade (`ORDERS`).
const COLUMNS: Array[String] = ["name", "quality", "durability", "weight", "quantity"]
const ORDERS: Dictionary[String, int] = {"name": Inventory2Entries.Order.NAME, "quality": Inventory2Entries.Order.QUALITY, "weight": Inventory2Entries.Order.WEIGHT, "quantity": Inventory2Entries.Order.QUANTITY}
## Os grupos da categoria Tudo, na ordem em que aparecem.
const GROUPS: Dictionary[int, String] = {Inventory2Entries.Category.EQUIPMENT: "equipment", Inventory2Entries.Category.CONSUMABLES: "consumables", Inventory2Entries.Category.RESOURCES: "resources"}
## Medidas [HIP] (px): a imagem, as colunas de largura fixa, a altura da linha (a quebrada é mais alta: cabem o nome em duas linhas e a palavra) e as folgas.
const ART_PX: float = 32.0
const WIDTHS: Dictionary[String, float] = {"quality": 82.0, "durability": 52.0, "weight": 38.0, "quantity": 38.0}
const ROW_HEIGHT_PX: float = 38.0
const BROKEN_ROW_HEIGHT_PX: float = 52.0
const INSET_PX: int = 2
const COLUMN_GAP_PX: int = 4
const NAME_GAP_PX: int = 3
const GEM_PX: float = 8.0
const BADGE_PX: float = 16.0
const GROUP_TOP_PX: int = 4


## O grupo (uma `Inventory2Entries.Category`) de uma entrada na categoria Tudo.
static func group_of(entry: Inventory2Entries.Entry) -> int:
	if entry.item != null:
		return Inventory2Entries.Category.EQUIPMENT
	return Inventory2Entries.Category.CONSUMABLES if entry.good.category == Inventory2Entries.FOOD_CATEGORY else Inventory2Entries.Category.RESOURCES


## O cabeçalho "Inv2Heads", com um botão "Inv2Head_<coluna>" por coluna; devolve-os pelo nome da coluna.
static func heads(parent: Node) -> Dictionary[String, Button]:
	var margin: MarginContainer = Inventory2Nodes.add(parent, MarginContainer.new(), "Inv2Heads") as MarginContainer
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 0)
	reserve(margin, 0.0)
	var line: HBoxContainer = Inventory2Nodes.add(margin, HBoxContainer.new(), "Inv2HeadLine") as HBoxContainer
	line.add_theme_constant_override(&"separation", COLUMN_GAP_PX)
	var art: Control = Inventory2Nodes.add(line, Control.new(), "Inv2HeadArt") as Control
	art.custom_minimum_size = Vector2(ART_PX, 0.0)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var made: Dictionary[String, Button] = {}
	for column: String in COLUMNS:
		var head: Button = Inventory2Nodes.add(line, Button.new(), "Inv2Head_" + column) as Button
		head.theme_type_variation = Inventory2Theme.COLUMN_HEAD
		head.alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.toggle_mode = ORDERS.has(column)
		if not ORDERS.has(column):
			head.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.focus_mode = Control.FOCUS_NONE
		_size_column(head, column)
		made[column] = head
	return made


## O cabeçalho deixa à direita o que a barra de rolagem toma das linhas, para as colunas continuarem alinhadas.
static func reserve(head_margin: MarginContainer, scrollbar_px: float) -> void:
	head_margin.add_theme_constant_override(&"margin_left", INSET_PX)
	head_margin.add_theme_constant_override(&"margin_right", INSET_PX + int(scrollbar_px))


## Uma linha: a imagem; o losango, o nome (e a palavra, se quebrada) e o selo de equipada; a qualidade, a durabilidade, o peso e a quantidade. `quality` e `durability` já vêm escritos (o bem traz o travessão); `broken` vazio = inteira.
static func row(parent: Node, entry: Inventory2Entries.Entry, quality: String, durability: String, broken: String) -> Button:
	var item: InventoryViewModel.ItemRow = entry.item
	var button: Button = Inventory2Nodes.add(parent, Button.new(), "Inv2Entry_" + entry.key) as Button
	button.theme_type_variation = Inventory2Theme.ROW
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(0.0, ROW_HEIGHT_PX if broken.is_empty() else BROKEN_ROW_HEIGHT_PX)
	var line: HBoxContainer = Inventory2Nodes.add(button, HBoxContainer.new(), "Inv2Line") as HBoxContainer
	line.add_theme_constant_override(&"separation", COLUMN_GAP_PX)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = INSET_PX
	line.offset_right = -INSET_PX
	var art: Inventory2Icon = Inventory2Nodes.icon(line, "Inv2Icon", entry.icon_id, ART_PX)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not broken.is_empty():
		art.modulate = Inventory2Tiles.BROKEN_TINT
	_name_cell(line, entry, broken)
	var tint: Color = Inventory2Theme.COLOR_MUTED if item == null else Inventory2Theme.tier_color(item.quality_tier)
	_value(line, "quality", quality, tint)
	_value(line, "durability", durability, Inventory2Theme.COLOR_TEXT)
	_value(line, "weight", str(entry.weight), Inventory2Theme.COLOR_TEXT)
	_value(line, "quantity", str(entry.quantity), Inventory2Theme.COLOR_TEXT)
	return button


## O título de um grupo: o nome em destaque sobre um filete.
static func group(parent: Node, group_name: String, text: String) -> void:
	var title: Label = Inventory2Nodes.label(parent, "Inv2Group_" + group_name, Inventory2Theme.GROUP)
	var rule: StyleBoxFlat = StyleBoxFlat.new()
	rule.draw_center = false
	rule.border_color = Inventory2Theme.COLOR_BORDER
	rule.border_width_bottom = 1
	rule.content_margin_top = GROUP_TOP_PX
	title.add_theme_stylebox_override(&"normal", rule)
	title.text = text


static func _name_cell(line: Node, entry: Inventory2Entries.Entry, broken: String) -> void:
	var cell: HBoxContainer = Inventory2Nodes.add(line, HBoxContainer.new(), "Inv2RowName") as HBoxContainer
	cell.add_theme_constant_override(&"separation", NAME_GAP_PX)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_size_column(cell, "name")
	if entry.item != null:
		Inventory2Nodes.gem(cell, entry.item.rarity, GEM_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var words: VBoxContainer = Inventory2Nodes.add(cell, VBoxContainer.new(), "Inv2RowText") as VBoxContainer
	words.add_theme_constant_override(&"separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = Inventory2Nodes.wrapped(words, "Inv2Name", Inventory2Theme.SMALL)
	# Como na grade: sem `clip_text`, o rótulo com quebra mede a altura na largura zero. A linha tem altura para duas linhas de nome.
	title.clip_text = true
	title.max_lines_visible = 2
	title.add_theme_constant_override(&"line_spacing", 0)
	title.size_flags_vertical = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = entry.name
	if not broken.is_empty():
		Inventory2Nodes.label(words, "Inv2Broken", Inventory2Theme.WARN_SMALL).text = broken
	if entry.item != null and entry.item.is_equipped():
		Inventory2Nodes.icon(cell, "Inv2Equipped", Inventory2Icon.EQUIPPED, BADGE_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER


static func _value(line: Node, column: String, text: String, color: Color) -> void:
	var value: Label = Inventory2Nodes.label(line, "Inv2Row" + column.capitalize(), Inventory2Theme.SMALL)
	value.add_theme_color_override(&"font_color", color)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.text = text
	_size_column(value, column)


static func _size_column(cell: Control, column: String) -> void:
	if WIDTHS.has(column):
		cell.custom_minimum_size = Vector2(WIDTHS[column], 0.0)
	else:
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
