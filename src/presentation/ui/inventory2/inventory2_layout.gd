class_name Inventory2Layout
extends RefCounted
## A criação dos nós do Inventário 2.0, o "Livro do mercador": a capa de couro, os botões Grade/Lista e os marcadores, duas páginas de pergaminho com a lombada no meio e o pé sobre o couro. Só monta e entrega por campos; quem escreve os textos e liga os sinais é a `Inventory2View`. As casas e as linhas são dinâmicas (`reset_tiles`, `add_tile`, `add_row`, `add_group`, `fill_blanks`) e `arrange` troca entre a grade e o livro-razão.

const LEFT_SLOTS: Array[String] = ["head", "shoulders", "cape", "armor"]
const RIGHT_SLOTS: Array[String] = ["weapon", "hands", "legs", "boots"]
const ATTRIBUTES: Array[String] = ["health", "defense", "attack", "movement"]
## Os marcadores, na ordem em que aparecem.
const BOOKMARKS: Array[int] = [Inventory2Entries.Category.ALL, Inventory2Entries.Category.EQUIPMENT, Inventory2Entries.Category.CONSUMABLES, Inventory2Entries.Category.RESOURCES, Inventory2Entries.Category.MISSION]
const GRID_COLUMNS: int = 5
## A grade é completada com casas vazias até este número.
const GRID_CELLS: int = 15
## A altura (px) que a frase de "nada para mostrar" toma das casas vazias.
const EMPTY_NOTE_PX: float = 24.0
## Medidas [HIP] (px), pensadas para a janela de 1088 x 596 que a tela de 1152 x 648 recebe (`Inventory2Window`).
const COVER_MARGIN_PX: int = 6
const SPINE_PX: float = 8.0
const RULE_PX: float = 2.0
const MODE_WIDTH_PX: float = 76.0
const CLOSE_BUTTON_PX: float = 30.0
const CLOSE_ICON_PX: float = 14.0
const ORDER_WIDTH_PX: float = 152.0
const GRID_GAP_PX: int = 3
## O rodapé do peso: a folga entre o peso, a capacidade e as moedas (px), a altura da barra de peso e o lado da moeda.
const FOOTER_GAP_PX: int = 10
const WEIGHT_BAR_PX: float = 6.0
const COIN_PX: float = 16.0

var window: PanelContainer
var close_top: Button
var mode_grid: Button
var mode: Button
## Por `Inventory2Entries.Category` e `Inventory2Entries.Subfilter`.
var categories: Dictionary[int, Button] = {}
var subfilters: Dictionary[int, Button] = {}
var subfilter_bar: HBoxContainer
var equipment_title: Label
var backpack_title: Label
var slots: Dictionary[String, Button] = {}
var slot_icons: Dictionary[String, Inventory2Icon] = {}
var slot_names: Dictionary[String, Label] = {}
var preview: Inventory2Preview
var preview_note: Label
var attributes: Dictionary[String, Label] = {}
var attributes_note: Label
var search: LineEdit
var order: Button
var scroll: ScrollContainer
var grid: GridContainer
var list: VBoxContainer
var empty: Label
var card: Inventory2Card
var footer: PanelContainer
var weight: Label
var over_note: Label
var weight_bar: Inventory2Bar
var capacity: Label
var coins: Label
var result: Label
## O `open` herdado escreve o texto das dicas num rótulo: este fica escondido, porque o que se vê é a `hint_bar`.
var hints: Label
var hint_bar: Inventory2Hints
var close_button: Button
## Os botões das entradas de agora, pela chave da entrada.
var tiles: Dictionary[String, Button] = {}
## Do livro-razão: o título da esquerda, os cabeçalhos de coluna (por coluna) e o "Vestindo agora".
var ledger_title: Label
var heads: Dictionary[String, Button] = {}
var worn: Inventory2Worn
var _is_ledger: bool = false
var _reveal_key: String = ""
var _left: Node
var _right: Node
var _tools: Node
var _heads_bar: MarginContainer
## O que só a grade mostra e o que só o livro-razão mostra.
var _grid_only: Array[Control] = []
var _ledger_only: Array[Control] = []


## O véu escurece o mundo (que continua visível) e segura o mouse; a janela fica por cima, no retângulo de `Inventory2Window` (`fit_window`).
func build(parent: Control) -> void:
	var back: ColorRect = Inventory2Nodes.add(parent, ColorRect.new(), "Inv2Back") as ColorRect
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.color = Inventory2Theme.COLOR_VEIL
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	window = Inventory2Nodes.add(parent, PanelContainer.new(), "Inv2Window") as PanelContainer
	window.theme_type_variation = Inventory2Theme.WINDOW
	var cover: PanelContainer = Inventory2Nodes.add(window, PanelContainer.new(), "Inv2Cover") as PanelContainer
	cover.theme_type_variation = Inventory2Theme.COVER
	var margin: MarginContainer = Inventory2Nodes.add(cover, MarginContainer.new(), "Inv2Margin") as MarginContainer
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, COVER_MARGIN_PX)
	var column: Node = Inventory2Nodes.add(margin, VBoxContainer.new(), "Inv2Column")
	_build_header(column)
	var body: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), "Inv2Body") as HBoxContainer
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 0)
	_left = _page(body, "Inv2LeftPage")
	_build_equipment(_left)
	var spine: ColorRect = Inventory2Nodes.add(body, ColorRect.new(), "Inv2Spine") as ColorRect
	spine.color = Inventory2Theme.COLOR_SPINE
	spine.custom_minimum_size = Vector2(SPINE_PX, 0.0)
	spine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right = _page(body, "Inv2RightPage")
	_build_backpack(_right)
	_build_bottom(column)


## Põe a janela no retângulo que a tela de `viewport` px pede. O retângulo vai nas MARGENS (offsets) e não em `position` e `size`: o `size` é limitado ao mínimo do conteúdo no momento da conta e guardaria a janela esticada quando o ajuste cai com o livro fechado (os textos com quebra de linha ainda não têm largura e pedem uma linha por letra, como ao maximizar a janela do jogo antes da primeira abertura). Nas margens fica o que se quer: se o mínimo estica a janela, ela volta ao retângulo sozinha quando o mínimo volta ao normal.
func fit_window(viewport: Vector2) -> void:
	var rect: Rect2 = Inventory2Window.rect_for(viewport)
	window.offset_left = rect.position.x
	window.offset_top = rect.position.y
	window.offset_right = rect.end.x
	window.offset_bottom = rect.end.y


## Grade: o boneco à esquerda e a mochila com o cartão à direita. Lista (o livro-razão): a busca, as colunas e as linhas à esquerda; a ficha grande e o "Vestindo agora" à direita. Os mesmos nós mudam de lugar: nada é criado nem copiado.
func arrange(as_list: bool) -> void:
	if as_list == _is_ledger:
		return
	_is_ledger = as_list
	for part: Control in _grid_only:
		part.visible = not as_list
	for part: Control in _ledger_only:
		part.visible = as_list
	if as_list:
		_move(_tools, _left, _heads_bar.get_index())
		_move(subfilter_bar, _left, _heads_bar.get_index())
		_move(scroll, _left, _heads_bar.get_index() + 1)
	else:
		for part: Node in [_tools, subfilter_bar, scroll]:
			_move(part, _right, card.get_index())
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE if as_list else ScrollContainer.SCROLL_MODE_AUTO
	Inventory2Ledger.reserve(_heads_bar, scroll.get_v_scroll_bar().get_combined_minimum_size().x if as_list else 0.0)
	card.arrange(as_list)


func reset_tiles() -> void:
	for container: Container in [grid, list]:
		for child: Node in container.get_children():
			container.remove_child(child)
			child.queue_free()
	tiles.clear()


## A rolagem de um arranjo não vale no outro: quando as entradas do novo ganham lugar, a de `key` fica à vista.
func reveal(key: String) -> void:
	_reveal_key = key
	var holder: Container = grid
	if _is_ledger:
		holder = list
	if not holder.sort_children.is_connected(_reveal_later):
		holder.sort_children.connect(_reveal_later, CONNECT_ONE_SHOT)


func _reveal_later() -> void:
	_reveal_now.call_deferred()


func _reveal_now() -> void:
	var entry: Button = tiles.get(_reveal_key) as Button
	if entry != null and entry.is_inside_tree():
		scroll.ensure_control_visible(entry)


## Uma casa da grade (ver `Inventory2Tiles.tile`).
func add_tile(entry: Inventory2Entries.Entry, badge: String, broken: String) -> Button:
	tiles[entry.key] = Inventory2Tiles.tile(grid, entry, badge, broken)
	return tiles[entry.key]


## Uma linha do livro-razão (ver `Inventory2Ledger.row`).
func add_row(entry: Inventory2Entries.Entry, quality: String, durability: String, broken: String) -> Button:
	tiles[entry.key] = Inventory2Ledger.row(list, entry, quality, durability, broken)
	return tiles[entry.key]


func add_group(group_name: String, text: String) -> void:
	Inventory2Ledger.group(list, group_name, text)


## Completa a grade com casas vazias, que não são botões.
func fill_blanks() -> void:
	for index: int in range(tiles.size(), GRID_CELLS):
		Inventory2Tiles.blank(grid, index)
	_trim_blanks()


## As casas vazias só enfeitam e não podem criar rolagem: ficam à vista as linhas que cabem (e as que as entradas já ocupam).
func _trim_blanks() -> void:
	var room: float = scroll.size.y - (EMPTY_NOTE_PX if tiles.is_empty() else 0.0)
	var fitting: int = floori((room + GRID_GAP_PX) / (Inventory2Tiles.TILE_SIZE.y + GRID_GAP_PX))
	var cells: int = mini(GRID_CELLS, maxi(fitting, ceili(float(tiles.size()) / GRID_COLUMNS)) * GRID_COLUMNS)
	for child: Node in grid.get_children():
		if not child is Button:
			(child as Control).visible = child.get_index() < cells


## Os botões do arranjo à esquerda, os marcadores (só texto) e o ✕ à direita.
func _build_header(column: Node) -> void:
	var header: Node = Inventory2Nodes.add(column, HBoxContainer.new(), "Inv2Header")
	mode_grid = _mode_button(header, "Inv2ModeGrid")
	mode = _mode_button(header, "Inv2Mode")
	var gap: Control = Inventory2Nodes.add(header, Control.new(), "Inv2HeaderGap") as Control
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for category: int in BOOKMARKS:
		categories[category] = _toggle(header, "Inv2Category_%d" % category)
		categories[category].theme_type_variation = Inventory2Theme.BOOKMARK
	# O ✕ é só do mouse (o teclado fecha com a tecla, o Esc e o Fechar de baixo) e é desenhado, não escrito: não depende de a fonte ter o glifo.
	close_top = Inventory2Nodes.add(header, Button.new(), "Inv2CloseTop") as Button
	close_top.theme_type_variation = Inventory2Theme.PRIMARY
	close_top.focus_mode = Control.FOCUS_NONE
	close_top.custom_minimum_size = Vector2(CLOSE_BUTTON_PX, CLOSE_BUTTON_PX)
	Inventory2Nodes.icon(close_top, "Inv2CloseIcon", Inventory2Icon.CLOSE, CLOSE_ICON_PX).set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


## A página da esquerda: o boneco (quatro lugares de cada lado da personagem) e os atributos, ou, no livro-razão, o título e as colunas; no pé, nos dois, o peso e as moedas.
func _build_equipment(page: Node) -> void:
	equipment_title = _page_title(page, "Inv2EquipmentTitle")
	var doll: HBoxContainer = Inventory2Nodes.add(page, HBoxContainer.new(), "Inv2Doll") as HBoxContainer
	doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot_column(doll, "Inv2SlotsLeft", LEFT_SLOTS)
	var center: VBoxContainer = Inventory2Nodes.add(doll, VBoxContainer.new(), "Inv2Center") as VBoxContainer
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview = Inventory2Nodes.add(center, Inventory2Preview.new(), "Inv2Preview") as Inventory2Preview
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_note = Inventory2Nodes.wrapped(center, "Inv2PreviewNote", Inventory2Theme.MUTED)
	preview_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_column(doll, "Inv2SlotsRight", RIGHT_SLOTS)
	var strip: Node = Inventory2Nodes.add(page, HBoxContainer.new(), "Inv2Attributes")
	for attribute: String in ATTRIBUTES:
		attributes[attribute] = Inventory2Nodes.label(strip, "Inv2Attribute_" + attribute, Inventory2Theme.SMALL)
		attributes[attribute].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		attributes[attribute].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	attributes_note = Inventory2Nodes.wrapped(page, "Inv2AttributesNote", Inventory2Theme.MUTED)
	attributes_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grid_only.assign(page.get_children())
	ledger_title = _page_title(page, "Inv2LedgerTitle")
	heads = Inventory2Ledger.heads(page)
	_heads_bar = page.get_node("Inv2Heads") as MarginContainer
	_ledger_only.assign([ledger_title, page.get_node("Inv2LedgerTitleRule"), _heads_bar])
	for part: Control in _ledger_only:
		part.visible = false
	_build_footer(page)


## A página da direita: a busca e a ordem, os subfiltros, a grade (ou a lista) e o cartão.
func _build_backpack(page: Node) -> void:
	backpack_title = _page_title(page, "Inv2BackpackTitle")
	_grid_only.append_array([backpack_title, page.get_node("Inv2BackpackTitleRule")])
	var tools: Node = Inventory2Nodes.add(page, HBoxContainer.new(), "Inv2Tools")
	_tools = tools
	search = Inventory2Nodes.add(tools, LineEdit.new(), "Inv2Search") as LineEdit
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order = Inventory2Nodes.add(tools, Button.new(), "Inv2Order") as Button
	order.custom_minimum_size = Vector2(ORDER_WIDTH_PX, 0.0)
	# No livro-razão quem ordena são os cabeçalhos.
	_grid_only.append(order)
	subfilter_bar = Inventory2Nodes.add(page, HBoxContainer.new(), "Inv2Subfilters") as HBoxContainer
	for subfilter: String in Inventory2Entries.Subfilter:
		var value: int = Inventory2Entries.Subfilter[subfilter]
		subfilters[value] = _toggle(subfilter_bar, "Inv2Subfilter_%d" % value)
		subfilters[value].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll = Inventory2Nodes.add(page, ScrollContainer.new(), "Inv2Scroll") as ScrollContainer
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.resized.connect(_trim_blanks)
	var holder: VBoxContainer = Inventory2Nodes.add(scroll, VBoxContainer.new(), "Inv2Holder") as VBoxContainer
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A frase de "nada para mostrar" vem antes das casas vazias: não fica escondida na rolagem.
	empty = Inventory2Nodes.wrapped(holder, "Inv2Empty", Inventory2Theme.MUTED)
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grid = Inventory2Nodes.add(holder, GridContainer.new(), "Inv2Grid") as GridContainer
	grid.columns = GRID_COLUMNS
	for axis: StringName in [&"h_separation", &"v_separation"]:
		grid.add_theme_constant_override(axis, GRID_GAP_PX)
	list = Inventory2Nodes.add(holder, VBoxContainer.new(), "Inv2List") as VBoxContainer
	list.add_theme_constant_override(&"separation", 0)
	card = Inventory2Nodes.add(page, Inventory2Card.new(), "Inv2Card") as Inventory2Card
	worn = Inventory2Nodes.add(page, Inventory2Worn.new(), "Inv2Worn") as Inventory2Worn
	worn.visible = false
	_ledger_only.append(worn)


## O rodapé: o peso e o aviso de excesso sobre a barra (com a marca do limite), a capacidade e as moedas com a moeda desenhada.
func _build_footer(column: Node) -> void:
	footer = Inventory2Nodes.add(column, PanelContainer.new(), "Inv2Footer") as PanelContainer
	footer.theme_type_variation = Inventory2Theme.INSET
	var line: HBoxContainer = Inventory2Nodes.add(footer, HBoxContainer.new(), "Inv2FooterLine") as HBoxContainer
	line.add_theme_constant_override(&"separation", FOOTER_GAP_PX)
	var weight_box: VBoxContainer = Inventory2Nodes.add(line, VBoxContainer.new(), "Inv2Load") as VBoxContainer
	weight_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head: Node = Inventory2Nodes.add(weight_box, HBoxContainer.new(), "Inv2LoadHead")
	weight = Inventory2Nodes.label(head, "Inv2Weight", &"")
	over_note = Inventory2Nodes.label(head, "Inv2OverNote", Inventory2Theme.WARN_SMALL)
	over_note.size_flags_vertical = Control.SIZE_SHRINK_END
	weight_bar = Inventory2Nodes.add(weight_box, Inventory2Bar.new(), "Inv2WeightBar") as Inventory2Bar
	weight_bar.custom_minimum_size = Vector2(0.0, WEIGHT_BAR_PX)
	weight_bar.track_color = Inventory2Theme.COLOR_BORDER
	capacity = Inventory2Nodes.label(line, "Inv2Capacity", &"")
	capacity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var purse: HBoxContainer = Inventory2Nodes.add(line, HBoxContainer.new(), "Inv2Purse") as HBoxContainer
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Inventory2Nodes.icon(purse, "Inv2Coin", Inventory2Icon.COIN, COIN_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins = Inventory2Nodes.label(purse, "Inv2Coins", Inventory2Theme.GOLD)


## O pé da janela, sobre o couro: o resultado da última ação, as dicas e o Fechar.
func _build_bottom(column: Node) -> void:
	var bottom: Node = Inventory2Nodes.add(column, HBoxContainer.new(), "Inv2Bottom")
	var lines: VBoxContainer = Inventory2Nodes.add(bottom, VBoxContainer.new(), "Inv2Lines") as VBoxContainer
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result = Inventory2Nodes.wrapped(lines, "Inv2Result", Inventory2Theme.ON_COVER)
	hint_bar = Inventory2Nodes.add(lines, Inventory2Hints.new(), "Inv2Hints") as Inventory2Hints
	hints = Inventory2Nodes.wrapped(lines, "Inv2HintsSink", Inventory2Theme.MUTED)
	hints.visible = false
	close_button = Inventory2Nodes.add(bottom, Button.new(), "Inv2Close") as Button
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _slot_column(parent: Node, node_name: String, names: Array[String]) -> void:
	var column: Inventory2Slots = Inventory2Nodes.add(parent, Inventory2Slots.new(), node_name) as Inventory2Slots
	for slot: String in names:
		column.add_slot(slot)
		slots[slot] = column.get_node("Inv2Slot_" + slot) as Button
		slot_icons[slot] = slots[slot].get_node("Inv2SlotIcon_" + slot) as Inventory2Icon
		slot_names[slot] = column.get_node("Inv2SlotName_" + slot) as Label


static func _move(node: Node, parent: Node, index: int) -> void:
	node.get_parent().remove_child(node)
	parent.add_child(node)
	parent.move_child(node, index)


## Uma página de pergaminho; as duas dividem a largura por igual. Devolve a coluna de dentro.
static func _page(parent: Node, node_name: String) -> Node:
	var page: PanelContainer = Inventory2Nodes.add(parent, PanelContainer.new(), node_name) as PanelContainer
	page.theme_type_variation = Inventory2Theme.PAGE
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Inventory2Nodes.add(page, VBoxContainer.new(), node_name + "Column")


## O título da página, no meio, sobre um filete simples.
static func _page_title(page: Node, node_name: String) -> Label:
	var title: Label = Inventory2Nodes.label(page, node_name, Inventory2Theme.TITLE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rule: ColorRect = Inventory2Nodes.add(page, ColorRect.new(), node_name + "Rule") as ColorRect
	rule.color = Inventory2Theme.COLOR_BORDER
	rule.custom_minimum_size = Vector2(0.0, RULE_PX)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return title


static func _mode_button(parent: Node, node_name: String) -> Button:
	var button: Button = _toggle(parent, node_name)
	button.theme_type_variation = Inventory2Theme.MODE
	button.custom_minimum_size = Vector2(MODE_WIDTH_PX, 0.0)
	return button


static func _toggle(parent: Node, node_name: String) -> Button:
	var button: Button = Inventory2Nodes.add(parent, Button.new(), node_name) as Button
	button.toggle_mode = true
	return button
