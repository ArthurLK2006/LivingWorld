class_name Inventory2Layout
extends RefCounted
## A criação dos nós do protótipo do Inventário 2.0, em código: só monta e entrega por campos; quem escreve os textos e liga os sinais é a `Inventory2View`. As entradas da grade e da lista são dinâmicas (`reset_tiles`, `add_tile`, `add_row`).

const LEFT_SLOTS: Array[String] = ["head", "shoulders", "cape", "armor", "hands", "belt", "legs", "boots"]
const RIGHT_SLOTS: Array[String] = ["weapon", "accessory_1", "accessory_2", "cosmetic", "extra"]
const DETAIL_LINES: Array[String] = ["type", "state", "quality", "durability", "quantity", "weight", "rarity"]
const ATTRIBUTES: Array[String] = ["health", "defense", "attack", "movement"]
## Medidas [HIP] (px), pensadas para a janela de 1088 x 596 que a tela de 1152 x 648 recebe (`Inventory2Window`). A prévia fica com o que sobra dos slots.
const EQUIPMENT_RATIO: float = 0.44
const BACKPACK_RATIO: float = 0.56
const SLOT_HEIGHT_PX: float = 44.0
## A coluna da direita tem nomes mais curtos: o que sobra vai para a prévia.
const LEFT_SLOT_WIDTH_PX: float = 146.0
const RIGHT_SLOT_WIDTH_PX: float = 122.0
const SLOT_ICON_PX: float = 30.0
const CARD_WIDTH_PX: float = 200.0
const TILE_SIZE: Vector2 = Vector2(100.0, 108.0)
const TILE_ICON_PX: float = 46.0
const ROW_HEIGHT_PX: float = 34.0
const BADGE_PX: float = 16.0
const INSET_PX: float = 4.0
## A folga (px) entre a borda do quadro e o que fica dentro dele: o ícone em cima, o losango e o ícone da aba.
const PAD_PX: float = 6.0
const DETAIL_ICON_PX: float = 56.0
const CLOSE_BUTTON_PX: float = 30.0
const CLOSE_ICON_PX: float = 14.0
const TAB_ICON_PX: float = 20.0
const GEM_PX: float = 10.0
## O rodapé do peso: a folga entre o peso, a capacidade e as moedas (px), a altura da barra de peso e o lado da moeda.
const FOOTER_GAP_PX: int = 16
const WEIGHT_BAR_PX: float = 6.0
const COIN_PX: float = 16.0
## A barra de qualidade do quadro (qualidade vai de 1 a 100): altura, margem dos lados e a faixa reservada embaixo do nome, onde ela fica no meio.
const QUALITY_MAX: float = 100.0
const QUALITY_BAR_PX: float = 5.0
const QUALITY_MARGIN_PX: float = 10.0
const QUALITY_ROOM_PX: float = 15.0
## O desenho de cada aba de categoria.
const CATEGORY_ICONS: Dictionary[int, String] = {Inventory2Entries.Category.EQUIPMENT: "item_sword", Inventory2Entries.Category.CONSUMABLES: "bread", Inventory2Entries.Category.RESOURCES: "ore", Inventory2Entries.Category.MISSION: Inventory2Icon.LOCK}

var window: PanelContainer
var title: Label
var close_top: Button
var tab_equipment: Button
var tab_appearance: Button
var slots: Dictionary[String, Button] = {}
var slot_icons: Dictionary[String, Inventory2Icon] = {}
var preview: Inventory2Preview
var preview_note: Label
var attributes: Dictionary[String, Label] = {}
var attributes_note: Label
## Por `Inventory2Entries.Category` e `Inventory2Entries.Subfilter`.
var categories: Dictionary[int, Button] = {}
var category_icons: Dictionary[int, Inventory2Icon] = {}
var subfilters: Dictionary[int, Button] = {}
var subfilter_bar: HBoxContainer
var search: LineEdit
var order: OptionButton
var mode: Button
var grid: HFlowContainer
var list: VBoxContainer
var empty: Label
var detail_icon: Inventory2Icon
var detail_name: Label
var detail: Dictionary[String, Label] = {}
var action: Button
var footer: PanelContainer
var weight: Label
var over_note: Label
var weight_bar: Inventory2Bar
var capacity: Label
var coins: Label
var result: Label
var hints: Label
var close_button: Button
## Os botões das entradas de agora, pela chave da entrada.
var tiles: Dictionary[String, Button] = {}


## O véu escurece o mundo (que continua visível) e segura o mouse; a janela fica por cima, no retângulo de `Inventory2Window` (`fit_window`).
func build(parent: Control) -> void:
	var back: ColorRect = _add(parent, ColorRect.new(), "Inv2Back") as ColorRect
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.color = Inventory2Theme.COLOR_VEIL
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	window = _add(parent, PanelContainer.new(), "Inv2Window") as PanelContainer
	window.theme_type_variation = Inventory2Theme.WINDOW
	var column: Node = _add(_add(window, MarginContainer.new(), "Inv2Margin"), VBoxContainer.new(), "Inv2Column")
	var header: Node = _add(column, HBoxContainer.new(), "Inv2Header")
	title = _label(header, "Inv2Title", Inventory2Theme.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# O ✕ é só do mouse (o teclado fecha com a tecla, o Esc e o Fechar de baixo) e é desenhado, não escrito: não depende de a fonte ter o glifo.
	close_top = _add(header, Button.new(), "Inv2CloseTop") as Button
	close_top.focus_mode = Control.FOCUS_NONE
	close_top.custom_minimum_size = Vector2(CLOSE_BUTTON_PX, CLOSE_BUTTON_PX)
	_icon(close_top, "Inv2CloseIcon", Inventory2Icon.CLOSE, CLOSE_ICON_PX).set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	var body: HBoxContainer = _add(column, HBoxContainer.new(), "Inv2Body") as HBoxContainer
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_equipment(_panel_column(body, "Inv2Equipment", EQUIPMENT_RATIO))
	_build_backpack(_panel_column(body, "Inv2Backpack", BACKPACK_RATIO))
	var bottom: Node = _add(column, HBoxContainer.new(), "Inv2Bottom")
	var lines: VBoxContainer = _add(bottom, VBoxContainer.new(), "Inv2Lines") as VBoxContainer
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result = _wrapped(lines, "Inv2Result", Inventory2Theme.SMALL)
	hints = _wrapped(lines, "Inv2Hints", Inventory2Theme.MUTED)
	close_button = _add(bottom, Button.new(), "Inv2Close") as Button
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Põe a janela no retângulo que a tela de `viewport` px pede.
func fit_window(viewport: Vector2) -> void:
	var rect: Rect2 = Inventory2Window.rect_for(viewport)
	window.position = rect.position
	window.size = rect.size


func reset_tiles() -> void:
	for container: Container in [grid, list]:
		for child: Node in container.get_children():
			container.remove_child(child)
			child.queue_free()
	tiles.clear()


## Um quadro da grade: ícone, nome e selo de quantidade (bem). A peça ganha o losango da raridade, a marca de equipado, a de quebrado (texto vazio = sem a marca) e a barra de qualidade.
func add_tile(entry: Inventory2Entries.Entry, badge: String, broken: String) -> Button:
	var item: InventoryViewModel.ItemRow = entry.item
	var tile: Button = _entry_button(grid, entry.key, TILE_SIZE)
	var icon: Inventory2Icon = _icon(tile, "Inv2Icon", entry.icon_id, TILE_ICON_PX)
	icon.position = Vector2((TILE_SIZE.x - TILE_ICON_PX) * 0.5, PAD_PX)
	var name_label: Label = _wrapped(tile, "Inv2Name", Inventory2Theme.SMALL)
	# Sem `clip_text`, o rótulo com quebra mede a altura na largura zero e cai para fora do quadro.
	name_label.clip_text = true
	name_label.max_lines_visible = 2
	name_label.text = entry.name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.position = Vector2(INSET_PX, TILE_ICON_PX + PAD_PX)
	# A peça tem a barra de qualidade embaixo: o nome fica acima da faixa dela.
	name_label.size = Vector2(TILE_SIZE.x - INSET_PX * 2.0, TILE_SIZE.y - TILE_ICON_PX - PAD_PX - (QUALITY_ROOM_PX if item != null else INSET_PX))
	if not badge.is_empty():
		var quantity: Label = _label(tile, "Inv2Quantity", Inventory2Theme.SMALL)
		quantity.text = badge
		quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		quantity.position = Vector2(TILE_SIZE.x * 0.5, INSET_PX)
		quantity.size = Vector2(TILE_SIZE.x * 0.5 - INSET_PX, BADGE_PX)
	if item == null:
		return tile
	_gem(tile, item.rarity).position = Vector2(PAD_PX, PAD_PX)
	if item.is_equipped():
		_icon(tile, "Inv2Equipped", Inventory2Icon.EQUIPPED, BADGE_PX).position = Vector2(TILE_SIZE.x - BADGE_PX - INSET_PX, INSET_PX)
	if not broken.is_empty():
		var mark: Label = _label(tile, "Inv2Broken", Inventory2Theme.WARN)
		mark.add_theme_font_size_override(&"font_size", Inventory2Theme.FONT_SMALL)
		mark.text = broken
		mark.position = Vector2(INSET_PX, TILE_ICON_PX - BADGE_PX)
	var bar: Inventory2Bar = _add(tile, Inventory2Bar.new(), "Inv2Quality") as Inventory2Bar
	bar.position = Vector2(QUALITY_MARGIN_PX, TILE_SIZE.y - (QUALITY_ROOM_PX + QUALITY_BAR_PX) * 0.5)
	bar.size = Vector2(TILE_SIZE.x - QUALITY_MARGIN_PX * 2.0, QUALITY_BAR_PX)
	bar.show_ratio(float(item.quality) / QUALITY_MAX, Inventory2Theme.rarity_color(item.rarity))
	return tile


## Uma linha da lista: o mesmo que o quadro, lado a lado (sem a barra de qualidade).
func add_row(entry: Inventory2Entries.Entry, caption: String, badge: String, broken: String) -> Button:
	var item: InventoryViewModel.ItemRow = entry.item
	var row: Button = _entry_button(list, entry.key, Vector2(0.0, ROW_HEIGHT_PX))
	var line: HBoxContainer = _add(row, HBoxContainer.new(), "Inv2Line") as HBoxContainer
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(INSET_PX))
	_icon(line, "Inv2Icon", entry.icon_id, ROW_HEIGHT_PX - INSET_PX * 2.0)
	if item != null:
		_gem(line, item.rarity)
	var name_label: Label = _label(line, "Inv2Name", Inventory2Theme.SMALL)
	name_label.text = caption
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not broken.is_empty():
		_label(line, "Inv2Broken", Inventory2Theme.WARN).text = broken
	if not badge.is_empty():
		_label(line, "Inv2Quantity", Inventory2Theme.SMALL).text = badge
	if item != null and item.is_equipped():
		_icon(line, "Inv2Equipped", Inventory2Icon.EQUIPPED, BADGE_PX)
	return row


func _build_equipment(column: Node) -> void:
	var tabs: Node = _add(column, HBoxContainer.new(), "Inv2Tabs")
	tab_equipment = _toggle(tabs, "Inv2TabEquipment")
	tab_equipment.button_pressed = true
	tab_appearance = _toggle(tabs, "Inv2TabAppearance")
	tab_appearance.disabled = true
	var middle: HBoxContainer = _add(column, HBoxContainer.new(), "Inv2Doll") as HBoxContainer
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot_column(middle, "Inv2SlotsLeft", LEFT_SLOTS, LEFT_SLOT_WIDTH_PX)
	var center: VBoxContainer = _add(middle, VBoxContainer.new(), "Inv2Center") as VBoxContainer
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview = _add(center, Inventory2Preview.new(), "Inv2Preview") as Inventory2Preview
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_note = _wrapped(center, "Inv2PreviewNote", Inventory2Theme.MUTED)
	preview_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_column(middle, "Inv2SlotsRight", RIGHT_SLOTS, RIGHT_SLOT_WIDTH_PX)
	var strip: Node = _add(column, HBoxContainer.new(), "Inv2Attributes")
	for attribute: String in ATTRIBUTES:
		attributes[attribute] = _label(strip, "Inv2Attribute_" + attribute, Inventory2Theme.MUTED)
		attributes[attribute].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		attributes[attribute].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	attributes_note = _label(column, "Inv2AttributesNote", Inventory2Theme.MUTED)
	attributes_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_backpack(column: Node) -> void:
	var tabs: Node = _add(column, HBoxContainer.new(), "Inv2Categories")
	for category: String in Inventory2Entries.Category:
		var value: int = Inventory2Entries.Category[category]
		var tab: Button = _toggle(tabs, "Inv2Category_%d" % value)
		tab.theme_type_variation = Inventory2Theme.TAB_ICON
		categories[value] = tab
		category_icons[value] = _icon(tab, "Inv2CategoryIcon", CATEGORY_ICONS[value], TAB_ICON_PX)
		category_icons[value].set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_KEEP_SIZE, int(PAD_PX))
	var tools: Node = _add(column, HBoxContainer.new(), "Inv2Tools")
	search = _add(tools, LineEdit.new(), "Inv2Search") as LineEdit
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order = _add(tools, OptionButton.new(), "Inv2Order") as OptionButton
	mode = _add(tools, Button.new(), "Inv2Mode") as Button
	subfilter_bar = _add(column, HBoxContainer.new(), "Inv2Subfilters") as HBoxContainer
	for subfilter: String in Inventory2Entries.Subfilter:
		var value: int = Inventory2Entries.Subfilter[subfilter]
		subfilters[value] = _toggle(subfilter_bar, "Inv2Subfilter_%d" % value)
	var content: HBoxContainer = _add(column, HBoxContainer.new(), "Inv2Content") as HBoxContainer
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll: ScrollContainer = _add(content, ScrollContainer.new(), "Inv2Scroll") as ScrollContainer
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var holder: VBoxContainer = _add(scroll, VBoxContainer.new(), "Inv2Holder") as VBoxContainer
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid = _add(holder, HFlowContainer.new(), "Inv2Grid") as HFlowContainer
	list = _add(holder, VBoxContainer.new(), "Inv2List") as VBoxContainer
	empty = _wrapped(holder, "Inv2Empty", Inventory2Theme.MUTED)
	_build_card(content)
	_build_footer(column)


## O rodapé: o peso e o aviso de excesso sobre a barra (com a marca do limite), a capacidade e as moedas com a moeda desenhada.
func _build_footer(column: Node) -> void:
	footer = _add(column, PanelContainer.new(), "Inv2Footer") as PanelContainer
	footer.theme_type_variation = Inventory2Theme.INSET
	var line: HBoxContainer = _add(footer, HBoxContainer.new(), "Inv2FooterLine") as HBoxContainer
	line.add_theme_constant_override(&"separation", FOOTER_GAP_PX)
	var weight_box: VBoxContainer = _add(line, VBoxContainer.new(), "Inv2Load") as VBoxContainer
	weight_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head: Node = _add(weight_box, HBoxContainer.new(), "Inv2LoadHead")
	weight = _label(head, "Inv2Weight", &"")
	over_note = _label(head, "Inv2OverNote", Inventory2Theme.WARN_SMALL)
	over_note.size_flags_vertical = Control.SIZE_SHRINK_END
	weight_bar = _add(weight_box, Inventory2Bar.new(), "Inv2WeightBar") as Inventory2Bar
	weight_bar.custom_minimum_size = Vector2(0.0, WEIGHT_BAR_PX)
	weight_bar.track_color = Inventory2Theme.COLOR_BORDER
	capacity = _label(line, "Inv2Capacity", &"")
	capacity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var purse: HBoxContainer = _add(line, HBoxContainer.new(), "Inv2Purse") as HBoxContainer
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon(purse, "Inv2Coin", Inventory2Icon.COIN, COIN_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins = _label(purse, "Inv2Coins", Inventory2Theme.GOLD)


func _build_card(content: Node) -> void:
	var card: PanelContainer = _add(content, PanelContainer.new(), "Inv2Card") as PanelContainer
	card.custom_minimum_size = Vector2(CARD_WIDTH_PX, 0.0)
	var column: Node = _add(_add(card, MarginContainer.new(), "Inv2CardMargin"), VBoxContainer.new(), "Inv2CardColumn")
	detail_icon = _icon(column, "Inv2DetailIcon", Inventory2Icon.UNKNOWN, DETAIL_ICON_PX)
	detail_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	detail_name = _wrapped(column, "Inv2DetailName", &"")
	detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for line: String in DETAIL_LINES:
		detail[line] = _wrapped(column, "Inv2Detail_" + line, Inventory2Theme.SMALL)
	var spacer: Control = _add(column, Control.new(), "Inv2CardSpacer") as Control
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action = _add(column, Button.new(), "Inv2Action") as Button


func _slot_column(parent: Node, node_name: String, names: Array[String], width: float) -> void:
	var column: Node = _add(parent, VBoxContainer.new(), node_name)
	for slot: String in names:
		var button: Button = _add(column, Button.new(), "Inv2Slot_" + slot) as Button
		button.theme_type_variation = Inventory2Theme.SLOT
		button.custom_minimum_size = Vector2(width, SLOT_HEIGHT_PX)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		slots[slot] = button
		slot_icons[slot] = _icon(button, "Inv2SlotIcon_" + slot, Inventory2Icon.LOCK, SLOT_ICON_PX)
		slot_icons[slot].position = Vector2(INSET_PX, (SLOT_HEIGHT_PX - SLOT_ICON_PX) * 0.5)


func _panel_column(parent: Node, node_name: String, ratio: float) -> Node:
	var panel: PanelContainer = _add(parent, PanelContainer.new(), node_name) as PanelContainer
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = ratio
	return _add(_add(panel, MarginContainer.new(), node_name + "Margin"), VBoxContainer.new(), node_name + "Column")


func _entry_button(parent: Node, key: String, minimum: Vector2) -> Button:
	var button: Button = _add(parent, Button.new(), "Inv2Entry_" + key) as Button
	button.custom_minimum_size = minimum
	button.toggle_mode = true
	tiles[key] = button
	return button


static func _toggle(parent: Node, node_name: String) -> Button:
	var button: Button = _add(parent, Button.new(), node_name) as Button
	button.toggle_mode = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


## Ícone de lado fixo; o tamanho vale também fora de contêiner.
static func _icon(parent: Node, node_name: String, icon_id: String, side: float) -> Inventory2Icon:
	var icon: Inventory2Icon = _add(parent, Inventory2Icon.new(), node_name) as Inventory2Icon
	icon.icon_id = icon_id
	icon.custom_minimum_size = Vector2(side, side)
	icon.size = Vector2(side, side)
	return icon


## O losango da raridade: o desenho é branco e a cor dela tinge.
static func _gem(parent: Node, rarity: String) -> Inventory2Icon:
	var gem: Inventory2Icon = _icon(parent, "Inv2Gem", Inventory2Icon.GEM, GEM_PX)
	gem.modulate = Inventory2Theme.rarity_color(rarity)
	return gem


static func _wrapped(parent: Node, node_name: String, role: StringName) -> Label:
	var label: Label = _label(parent, node_name, role)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func _label(parent: Node, node_name: String, role: StringName) -> Label:
	var label: Label = _add(parent, Label.new(), node_name) as Label
	label.theme_type_variation = role
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node
