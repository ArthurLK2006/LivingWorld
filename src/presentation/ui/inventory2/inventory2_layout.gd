class_name Inventory2Layout
extends RefCounted
## A criação dos nós do Inventário 2.0 no estilo B (`docs/uxui/DIRECAO_VISUAL_B.md`): a moldura verde-azulada com a barra de cima (a marca, as abas, as moedas e o ✕), a placa do título, duas páginas de creme com faixas-título e cantos de cobre (à esquerda o boneco, os atributos e a carga; à direita a mochila) e, embaixo, só a linha do resultado da última ação. Só monta e entrega por campos; quem escreve os textos e liga os sinais é a `Inventory2View`. As casas e as linhas são dinâmicas (`reset_tiles`, `add_tile`, `add_row`, `add_group`, `fill_blanks`) e `arrange` troca entre a grade e o livro-razão.

const LEFT_SLOTS: Array[String] = ["head", "shoulders", "cape", "armor"]
const RIGHT_SLOTS: Array[String] = ["weapon", "hands", "legs", "boots"]
const ATTRIBUTES: Array[String] = ["health", "defense", "attack", "movement"]
const STAT_GLYPHS: Dictionary[String, String] = {"health": "heart", "defense": "shield", "attack": "sword", "movement": "boot"}
const STAT_COLORS: Dictionary[String, Color] = {"health": Inventory2ThemeB.COLOR_HEALTH, "defense": Inventory2ThemeB.COLOR_DEFENSE, "attack": Inventory2ThemeB.COLOR_ATTACK, "movement": Inventory2ThemeB.COLOR_MOVEMENT}
## Os marcadores de categoria, na ordem em que aparecem, e a figura de cada um.
const BOOKMARKS: Array[int] = [Inventory2Entries.Category.ALL, Inventory2Entries.Category.EQUIPMENT, Inventory2Entries.Category.CONSUMABLES, Inventory2Entries.Category.RESOURCES, Inventory2Entries.Category.MISSION]
const CATEGORY_GLYPHS: Dictionary[int, String] = {
	Inventory2Entries.Category.ALL: "grid",
	Inventory2Entries.Category.EQUIPMENT: "swords",
	Inventory2Entries.Category.CONSUMABLES: "potion",
	Inventory2Entries.Category.RESOURCES: "cubes",
	Inventory2Entries.Category.MISSION: "flag",
}
## As abas da barra de cima, na ordem, e a figura de cada uma. Só a do inventário existe: as outras ficam apagadas, com o "em breve".
const NAV_TABS: Array[String] = ["inventory", "equipment", "abilities", "missions", "map", "journal"]
const NAV_GLYPHS: Dictionary[String, String] = {"inventory": "backpack", "equipment": "sword", "abilities": "star", "missions": "scroll", "map": "pin", "journal": "book"}
const GRID_COLUMNS: int = 5
## A grade é completada com casas vazias até este número.
const GRID_CELLS: int = 15
## A altura (px) que a frase de "nada para mostrar" toma das casas vazias.
const EMPTY_NOTE_PX: float = 24.0
## Medidas [HIP] (px), pensadas para a janela de ~1129 x 628 que a tela de 1152 x 648 recebe (`Inventory2Window`).
const COVER_MARGIN_PX: int = 10
const PAGE_GAP_PX: int = 12
const LEFT_STRETCH: float = 0.455
const RIGHT_STRETCH: float = 0.545
## O boneco divide a largura da página assim: a coluna de lugares de cada lado e a personagem no meio.
const SLOTS_STRETCH: float = 0.31
const CENTER_STRETCH: float = 0.38
const HEADER_GAP_PX: int = 6
const NAV_ICON_PX: float = 17.0
const PURSE_COIN_PX: float = 22.0
const CLOSE_BUTTON_PX: float = 38.0
const CLOSE_ICON_PX: float = 18.0
const PLAQUE_HEIGHT_PX: float = 34.0
const PLAQUE_SIDE_PX: int = 62
const BANNER_HEIGHT_PX: float = 42.0
const BANNER_BADGE_X_PX: int = 8
const BANNER_BADGE_PX: float = 26.0
const BANNER_GAP_PX: int = 8
const BANNER_TAIL_PX: int = 28
const MODE_WIDTH_PX: float = 52.0
const PILL_HEIGHT_PX: float = 28.0
const ORDER_WIDTH_PX: float = 150.0
const CHIP_HEIGHT_PX: float = 30.0
const CHIP_ICON_PX: float = 14.0
const ORDER_ICON_PX: float = 12.0
const SEARCH_ICON_PX: float = 16.0
const SEARCH_ICON_LEFT_PX: float = 12.0
const GRID_GAP_PX: int = 6
const STAT_GAP_PX: int = 8
const STAT_ICON_PX: float = 26.0
const STAT_BAR_PX: float = 6.0
## O rodapé da carga: a folga entre as partes (px), a altura da barra e os lados da bolsa e da moeda.
const FOOTER_GAP_PX: int = 10
const LOAD_ICON_PX: float = 20.0
const LOAD_BAR_PX: float = 9.0
const LOAD_BAR_MIN_PX: float = 60.0
const COIN_PX: float = 18.0

var window: PanelContainer
var brand: Inventory2Brand
## Por aba (`NAV_TABS`).
var nav_tabs: Dictionary[String, Button] = {}
var top_coins: Label
var plaque_title: Label
## O ✕ redondo do alto: é o botão de fechar da tela.
var close_button: Button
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
## O nome e o valor de cada atributo e a barra dele (por `ATTRIBUTES`).
var attributes: Dictionary[String, Label] = {}
var attribute_values: Dictionary[String, Label] = {}
var attribute_bars: Dictionary[String, Inventory2Bar] = {}
var attributes_note: Label
var search: LineEdit
var order: Button
## A página da mochila (a da direita), por inteiro: o que se solta nela volta para a mochila.
var backpack_page: PanelContainer
var scroll: ScrollContainer
var grid: GridContainer
var list: VBoxContainer
var empty: Label
var card: Inventory2Card
var footer: PanelContainer
var load_title: Label
var weight: Label
var over_note: Label
var weight_bar: Inventory2Bar
var coins: Label
var result: Label
## O `open` herdado escreve o texto das dicas num rótulo: este fica escondido (o estilo B não tem a barra de dicas).
var hints: Label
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
var _chips: Node
var _heads_bar: MarginContainer
## O que só a grade mostra e o que só o livro-razão mostra.
var _grid_only: Array[Control] = []
var _ledger_only: Array[Control] = []


## O véu escurece o mundo (que continua visível) e segura o mouse; a janela fica por cima, no retângulo de `Inventory2Window` (`fit_window`).
func build(parent: Control) -> void:
	var back: ColorRect = Inventory2Nodes.add(parent, ColorRect.new(), "Inv2Back") as ColorRect
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.color = Inventory2ThemeB.COLOR_VEIL
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	window = Inventory2Nodes.add(parent, PanelContainer.new(), "Inv2Window") as PanelContainer
	window.theme_type_variation = Inventory2Theme.BOOK_WINDOW
	var cover: PanelContainer = Inventory2Nodes.add(window, PanelContainer.new(), "Inv2Cover") as PanelContainer
	cover.theme_type_variation = Inventory2Theme.BOOK_COVER
	var margin: MarginContainer = Inventory2Nodes.add(cover, MarginContainer.new(), "Inv2Margin") as MarginContainer
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, COVER_MARGIN_PX)
	var column: Node = Inventory2Nodes.add(margin, VBoxContainer.new(), "Inv2Column")
	_build_header(column)
	_build_plaque(column)
	var body: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), "Inv2Body") as HBoxContainer
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", PAGE_GAP_PX)
	_left = _page(body, "Inv2LeftPage", LEFT_STRETCH)
	_build_equipment(_left)
	_right = _page(body, "Inv2RightPage", RIGHT_STRETCH)
	backpack_page = _right.get_parent() as PanelContainer
	_build_backpack(_right)
	_build_bottom(column)


## Põe a janela no retângulo que a tela de `viewport` px pede. O retângulo vai nas MARGENS (offsets) e não em `position` e `size`: o `size` é limitado ao mínimo do conteúdo no momento da conta e guardaria a janela esticada quando o ajuste cai com o livro fechado (os textos com quebra de linha ainda não têm largura e pedem uma linha por letra, como ao maximizar a janela do jogo antes da primeira abertura). Nas margens fica o que se quer: se o mínimo estica a janela, ela volta ao retângulo sozinha quando o mínimo volta ao normal.
func fit_window(viewport: Vector2) -> void:
	var rect: Rect2 = Inventory2Window.rect_for(viewport)
	window.offset_left = rect.position.x
	window.offset_top = rect.position.y
	window.offset_right = rect.end.x
	window.offset_bottom = rect.end.y


## Grade: o boneco à esquerda e a mochila com o cartão à direita. Lista (o livro-razão): as categorias, a busca, as colunas e as linhas à esquerda; a ficha grande e o "Vestindo agora" à direita. Os mesmos nós mudam de lugar: nada é criado nem copiado.
func arrange(as_list: bool) -> void:
	if as_list == _is_ledger:
		return
	_is_ledger = as_list
	for part: Control in _grid_only:
		part.visible = not as_list
	for part: Control in _ledger_only:
		part.visible = as_list
	if as_list:
		for part: Node in [_chips, _tools, subfilter_bar]:
			_move(part, _left, _heads_bar.get_index())
		_move(scroll, _left, _heads_bar.get_index() + 1)
	else:
		for part: Node in [_chips, _tools, subfilter_bar, scroll]:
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


## A barra de cima: a marca, as abas, as moedas e o ✕.
func _build_header(column: Node) -> void:
	var header: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), "Inv2Header") as HBoxContainer
	header.add_theme_constant_override(&"separation", HEADER_GAP_PX)
	brand = Inventory2Nodes.add(header, Inventory2Brand.new(), "Inv2Brand") as Inventory2Brand
	_gap(header, "Inv2HeaderGapLeft")
	var nav: PanelContainer = Inventory2Nodes.add(header, PanelContainer.new(), "Inv2Nav") as PanelContainer
	nav.theme_type_variation = Inventory2ThemeB.NAV
	nav.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tabs: HBoxContainer = Inventory2Nodes.add(nav, HBoxContainer.new(), "Inv2NavTabs") as HBoxContainer
	tabs.add_theme_constant_override(&"separation", 0)
	for tab: String in NAV_TABS:
		var button: Button = Inventory2Nodes.add(tabs, Button.new(), "Inv2NavTab_" + tab) as Button
		button.theme_type_variation = Inventory2ThemeB.NAV_TAB
		button.toggle_mode = true
		Inventory2Glyphs.put_icon(button, NAV_GLYPHS[tab], NAV_ICON_PX)
		nav_tabs[tab] = button
	_gap(header, "Inv2HeaderGapRight")
	var purse: PanelContainer = Inventory2Nodes.add(header, PanelContainer.new(), "Inv2TopPurse") as PanelContainer
	purse.theme_type_variation = Inventory2ThemeB.NAV
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pocket: HBoxContainer = Inventory2Nodes.add(purse, HBoxContainer.new(), "Inv2TopPurseLine") as HBoxContainer
	pocket.add_theme_constant_override(&"separation", HEADER_GAP_PX)
	var coin: Inventory2Icon = Inventory2Nodes.icon(pocket, "Inv2TopCoin", Inventory2Icon.COIN, PURSE_COIN_PX)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_coins = Inventory2Nodes.label(pocket, "Inv2TopCoins", Inventory2ThemeB.NAV_TEXT)
	# O ✕ é desenhado, não escrito: não depende de a fonte ter o glifo. O teclado fecha com a tecla do inventário e o Esc; com o foco nele, o Enter também.
	close_button = Inventory2Nodes.add(header, Button.new(), "Inv2Close") as Button
	close_button.theme_type_variation = Inventory2Theme.CLOSE_MARK
	close_button.custom_minimum_size = Vector2(CLOSE_BUTTON_PX, CLOSE_BUTTON_PX)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Inventory2Nodes.icon(close_button, "Inv2CloseIcon", Inventory2Icon.CLOSE, CLOSE_ICON_PX).set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


## A placa de madeira com o título da tela, no meio, sob a barra.
func _build_plaque(column: Node) -> void:
	var row: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), "Inv2PlaqueRow") as HBoxContainer
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var plaque: Inventory2Backdrop = Inventory2Nodes.add(row, Inventory2Backdrop.new("plaque"), "Inv2Plaque") as Inventory2Backdrop
	plaque.set_margins(PLAQUE_SIDE_PX, 2, PLAQUE_SIDE_PX, 4)
	plaque.custom_minimum_size = Vector2(0.0, PLAQUE_HEIGHT_PX)
	plaque_title = Inventory2Nodes.label(plaque, "Inv2PlaqueTitle", Inventory2ThemeB.PLAQUE_TITLE)
	plaque_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plaque_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## A página da esquerda: o boneco (quatro lugares de cada lado da personagem), os atributos e a carga, ou, no livro-razão, o título e as colunas; no pé, nos dois, a carga e as moedas.
func _build_equipment(page: Node) -> void:
	equipment_title = _banner(page, "Inv2EquipmentBanner", "swords", "Inv2EquipmentTitle")
	var doll: HBoxContainer = Inventory2Nodes.add(page, HBoxContainer.new(), "Inv2Doll") as HBoxContainer
	doll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot_column(doll, "Inv2SlotsLeft", LEFT_SLOTS)
	var center: VBoxContainer = Inventory2Nodes.add(doll, VBoxContainer.new(), "Inv2Center") as VBoxContainer
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_stretch_ratio = CENTER_STRETCH
	preview = Inventory2Nodes.add(center, Inventory2Preview.new(), "Inv2Preview") as Inventory2Preview
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_note = Inventory2Nodes.wrapped(center, "Inv2PreviewNote", Inventory2Theme.MUTED)
	preview_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_column(doll, "Inv2SlotsRight", RIGHT_SLOTS)
	_build_stats(page)
	attributes_note = Inventory2Nodes.wrapped(page, "Inv2AttributesNote", Inventory2Theme.MUTED)
	attributes_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grid_only.assign(page.get_children())
	var ledger_banner: Label = _banner(page, "Inv2LedgerBanner", "scroll", "Inv2LedgerTitle")
	ledger_title = ledger_banner
	heads = Inventory2Ledger.heads(page)
	_heads_bar = page.get_node("Inv2Heads") as MarginContainer
	_ledger_only.assign([_banner_of(ledger_banner), _heads_bar])
	for part: Control in _ledger_only:
		part.visible = false
	_build_footer(page)


## Os quatro atributos num painel: a figura, o nome, o valor ("—" enquanto não houver combate) e a barra de cada um.
func _build_stats(page: Node) -> void:
	var panel: PanelContainer = Inventory2Nodes.add(page, PanelContainer.new(), "Inv2Attributes") as PanelContainer
	panel.theme_type_variation = Inventory2Theme.INSET
	var strip: HBoxContainer = Inventory2Nodes.add(panel, HBoxContainer.new(), "Inv2AttributesRow") as HBoxContainer
	strip.add_theme_constant_override(&"separation", STAT_GAP_PX)
	for attribute: String in ATTRIBUTES:
		var stat: VBoxContainer = Inventory2Nodes.add(strip, VBoxContainer.new(), "Inv2Stat_" + attribute) as VBoxContainer
		stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat.add_theme_constant_override(&"separation", 3)
		var head: HBoxContainer = Inventory2Nodes.add(stat, HBoxContainer.new(), "Inv2StatHead_" + attribute) as HBoxContainer
		Inventory2Nodes.icon(head, "Inv2StatIcon_" + attribute, STAT_GLYPHS[attribute], STAT_ICON_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var words: VBoxContainer = Inventory2Nodes.add(head, VBoxContainer.new(), "Inv2StatWords_" + attribute) as VBoxContainer
		words.add_theme_constant_override(&"separation", 0)
		attributes[attribute] = Inventory2Nodes.label(words, "Inv2Attribute_" + attribute, Inventory2ThemeB.STAT_NAME)
		attribute_values[attribute] = Inventory2Nodes.label(words, "Inv2AttributeValue_" + attribute, Inventory2ThemeB.STAT_VALUE)
		var bar: Inventory2Bar = Inventory2Nodes.add(stat, Inventory2Bar.new(), "Inv2StatBar_" + attribute) as Inventory2Bar
		bar.custom_minimum_size = Vector2(0.0, STAT_BAR_PX)
		bar.is_rounded = true
		bar.track_color = Color(STAT_COLORS[attribute], 0.3)
		bar.show_ratio(0.0, STAT_COLORS[attribute])
		attribute_bars[attribute] = bar


## A página da direita: a faixa com a ordem e o arranjo, as categorias, a busca, os subfiltros, a grade (ou a lista) e o cartão.
func _build_backpack(page: Node) -> void:
	var head: HBoxContainer = Inventory2Nodes.add(page, HBoxContainer.new(), "Inv2BackpackHead") as HBoxContainer
	backpack_title = _banner(head, "Inv2BackpackBanner", "backpack", "Inv2BackpackTitle")
	var gap: Control = _gap(head, "Inv2BackpackGap")
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_grid = _mode_button(head, "Inv2ModeGrid")
	mode = _mode_button(head, "Inv2Mode")
	order = Inventory2Nodes.add(head, Button.new(), "Inv2Order") as Button
	order.theme_type_variation = Inventory2ThemeB.SORT
	order.custom_minimum_size = Vector2(ORDER_WIDTH_PX, PILL_HEIGHT_PX)
	order.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Inventory2Glyphs.put_icon(order, "chevron", ORDER_ICON_PX)
	order.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# No livro-razão quem ordena são os cabeçalhos; o título da mochila também não aparece.
	_grid_only.append_array([_banner_of(backpack_title), order])
	var chips: HBoxContainer = Inventory2Nodes.add(page, HBoxContainer.new(), "Inv2Chips") as HBoxContainer
	_chips = chips
	for category: int in BOOKMARKS:
		var chip: Button = _toggle(chips, "Inv2Category_%d" % category)
		chip.theme_type_variation = Inventory2Theme.BOOKMARK
		# Cada um pede o tamanho do próprio nome e a folga da página se divide igual entre eles.
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0.0, CHIP_HEIGHT_PX)
		Inventory2Glyphs.put_icon(chip, CATEGORY_GLYPHS[category], CHIP_ICON_PX)
		categories[category] = chip
	_tools = Inventory2Nodes.add(page, HBoxContainer.new(), "Inv2Tools")
	search = Inventory2Nodes.add(_tools, LineEdit.new(), "Inv2Search") as LineEdit
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lens: Inventory2Icon = Inventory2Nodes.icon(search, "Inv2SearchIcon", "search", SEARCH_ICON_PX)
	lens.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_KEEP_SIZE)
	lens.offset_left = SEARCH_ICON_LEFT_PX
	lens.offset_right = SEARCH_ICON_LEFT_PX + SEARCH_ICON_PX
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
	card.use_framed_look()
	worn = Inventory2Nodes.add(page, Inventory2Worn.new(), "Inv2Worn") as Inventory2Worn
	worn.visible = false
	_ledger_only.append(worn)


## O rodapé da carga: numa linha, a bolsa, a barra, o peso contra o limite e as moedas com a moeda desenhada; embaixo, só quando passa do limite, o aviso de excesso.
func _build_footer(column: Node) -> void:
	footer = Inventory2Nodes.add(column, PanelContainer.new(), "Inv2Footer") as PanelContainer
	footer.theme_type_variation = Inventory2Theme.INSET
	var rows: VBoxContainer = Inventory2Nodes.add(footer, VBoxContainer.new(), "Inv2FooterRows") as VBoxContainer
	rows.add_theme_constant_override(&"separation", 0)
	var line: HBoxContainer = Inventory2Nodes.add(rows, HBoxContainer.new(), "Inv2FooterLine") as HBoxContainer
	line.add_theme_constant_override(&"separation", FOOTER_GAP_PX)
	Inventory2Nodes.icon(line, "Inv2LoadIcon", "bag", LOAD_ICON_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	load_title = Inventory2Nodes.label(line, "Inv2LoadTitle", Inventory2ThemeB.LOAD_TITLE)
	load_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	weight_bar = Inventory2Nodes.add(line, Inventory2Bar.new(), "Inv2WeightBar") as Inventory2Bar
	weight_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weight_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	weight_bar.custom_minimum_size = Vector2(LOAD_BAR_MIN_PX, LOAD_BAR_PX)
	weight_bar.is_rounded = true
	weight_bar.track_color = Inventory2ThemeB.COLOR_LOAD_TRACK
	weight_bar.normal_color = Inventory2ThemeB.COLOR_LOAD
	weight_bar.near_color = Inventory2ThemeB.COLOR_LOAD_NEAR
	weight_bar.over_color = Inventory2ThemeB.COLOR_BAD
	weight = Inventory2Nodes.label(line, "Inv2Weight", &"")
	weight.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var purse: HBoxContainer = Inventory2Nodes.add(line, HBoxContainer.new(), "Inv2Purse") as HBoxContainer
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Inventory2Nodes.icon(purse, "Inv2Coin", Inventory2Icon.COIN, COIN_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins = Inventory2Nodes.label(purse, "Inv2Coins", Inventory2Theme.GOLD)
	over_note = Inventory2Nodes.label(rows, "Inv2OverNote", Inventory2Theme.WARN_SMALL)
	over_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## O pé da janela, sobre a moldura: só o resultado da última ação (o estilo B não tem a barra de dicas nem o Fechar de baixo).
func _build_bottom(column: Node) -> void:
	var bottom: Node = Inventory2Nodes.add(column, HBoxContainer.new(), "Inv2Bottom")
	var lines: VBoxContainer = Inventory2Nodes.add(bottom, VBoxContainer.new(), "Inv2Lines") as VBoxContainer
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result = Inventory2Nodes.wrapped(lines, "Inv2Result", Inventory2Theme.ON_COVER)
	hints = Inventory2Nodes.wrapped(lines, "Inv2HintsSink", Inventory2Theme.MUTED)
	hints.visible = false


func _slot_column(parent: Node, node_name: String, names: Array[String]) -> void:
	var column: Inventory2Slots = Inventory2Nodes.add(parent, Inventory2Slots.new(), node_name) as Inventory2Slots
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = SLOTS_STRETCH
	for slot: String in names:
		column.add_slot(slot)
		slots[slot] = column.get_node("Inv2Slot_" + slot) as Button
		slot_icons[slot] = slots[slot].find_child("Inv2SlotIcon_" + slot, true, false) as Inventory2Icon
		slot_names[slot] = slots[slot].find_child("Inv2SlotName_" + slot, true, false) as Label


static func _move(node: Node, parent: Node, index: int) -> void:
	node.get_parent().remove_child(node)
	parent.add_child(node)
	parent.move_child(node, index)


## Uma página de creme com os cantos de cobre; as duas dividem a largura pela razão dada. Devolve a coluna de dentro.
static func _page(parent: Node, node_name: String, stretch: float) -> Node:
	var page: PanelContainer = Inventory2Nodes.add(parent, PanelContainer.new(), node_name) as PanelContainer
	page.theme_type_variation = Inventory2Theme.PAGE
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_stretch_ratio = stretch
	page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	page.draw.connect(Inventory2Ornaments.brackets.bind(page))
	return Inventory2Nodes.add(page, VBoxContainer.new(), node_name + "Column")


## A faixa-título: o fundo vetorial, o emblema à esquerda e o título. Devolve o rótulo do título (a faixa é o pai do pai dele: `_banner_of`).
static func _banner(parent: Node, node_name: String, glyph: String, title_name: String) -> Label:
	var banner: Inventory2Backdrop = Inventory2Nodes.add(parent, Inventory2Backdrop.new("banner"), node_name) as Inventory2Backdrop
	banner.set_margins(BANNER_BADGE_X_PX, 1, BANNER_TAIL_PX, 3)
	banner.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	banner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner.custom_minimum_size = Vector2(0.0, BANNER_HEIGHT_PX)
	var line: HBoxContainer = Inventory2Nodes.add(banner, HBoxContainer.new(), node_name + "Line") as HBoxContainer
	line.add_theme_constant_override(&"separation", BANNER_GAP_PX)
	Inventory2Nodes.icon(line, node_name + "Badge", glyph, BANNER_BADGE_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title: Label = Inventory2Nodes.label(line, title_name, Inventory2ThemeB.BANNER_TITLE)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return title


static func _banner_of(title: Label) -> Control:
	return title.get_parent().get_parent() as Control


static func _gap(parent: Node, node_name: String) -> Control:
	var gap: Control = Inventory2Nodes.add(parent, Control.new(), node_name) as Control
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


static func _mode_button(parent: Node, node_name: String) -> Button:
	var button: Button = _toggle(parent, node_name)
	button.theme_type_variation = Inventory2Theme.MODE
	button.custom_minimum_size = Vector2(MODE_WIDTH_PX, PILL_HEIGHT_PX)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


static func _toggle(parent: Node, node_name: String) -> Button:
	var button: Button = Inventory2Nodes.add(parent, Button.new(), node_name) as Button
	button.toggle_mode = true
	return button
