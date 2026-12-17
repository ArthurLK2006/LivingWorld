class_name Inventory2ThemeB
extends RefCounted
## O estilo B, a direção visual que Arthur mandou em 15/12/2026 (`docs/uxui/DIRECAO_VISUAL_B.md`): moldura verde-azulada escura com cobre, páginas cor de creme, faixas-título, pílulas douradas e ícones vetoriais. Usa os MESMOS nomes de papel de `Inventory2Theme` onde o papel é o mesmo (a tela escolhe o tema que põe na raiz; as outras telas continuam com `Inventory2Theme.build()` até migrarem) e acrescenta os que só existem aqui. As cores são [HIP], lidas da imagem de Arthur; a raridade e a faixa de qualidade continuam as de `Inventory2Theme`.

## Papéis que só existem neste estilo.
const NAV: StringName = &"Inv2Nav"
const NAV_TAB: StringName = &"Inv2NavTab"
const CHIP: StringName = &"Inv2Chip"
const SORT: StringName = &"Inv2Sort"
const SLOT_ON: StringName = &"Inv2SlotOn"
const SLOT_DROP: StringName = &"Inv2SlotDrop"
const CARD: StringName = &"Inv2CardPanel"
const PORTRAIT: StringName = &"Inv2Portrait"
const BRAND: StringName = &"Inv2Brand"
const PLAQUE_TITLE: StringName = &"Inv2PlaqueTitle"
const BANNER_TITLE: StringName = &"Inv2BannerTitle"
const STAT_NAME: StringName = &"Inv2StatName"
const STAT_VALUE: StringName = &"Inv2StatValue"
const NAV_TEXT: StringName = &"Inv2NavText"
const GOOD: StringName = &"Inv2Good"
const LOAD_TITLE: StringName = &"Inv2LoadTitle"

## A moldura: o verde-azulado escuro, a beirada; o cobre dos cantos.
const COLOR_FRAME: Color = Color("1d4a49")
const COLOR_FRAME_EDGE: Color = Color("0d2a2c")
const COLOR_COPPER: Color = Color("c47a3c")
const COLOR_COPPER_LIGHT: Color = Color("eaa868")
const COLOR_COPPER_DARK: Color = Color("6e3d1c")
## A barra de cima: o fundo escuro, o filete e o texto; a aba escolhida em dourado.
const COLOR_NAV: Color = Color("153e40")
const COLOR_NAV_EDGE: Color = Color("2f7068")
const COLOR_NAV_HOVER: Color = Color("215755")
const COLOR_NAV_TEXT: Color = Color("f4ead2")
const COLOR_NAV_DIM: Color = Color(0.957, 0.918, 0.824, 0.5)
const COLOR_GOLD: Color = Color("f6c767")
const COLOR_GOLD_EDGE: Color = Color("c98b2c")
const COLOR_GOLD_TEXT: Color = Color("3a2410")
## A placa de madeira e as faixas-título.
const COLOR_WOOD_EDGE: Color = Color("3d1c0b")
const COLOR_BANNER_EDGE: Color = Color("0a3335")
const COLOR_BANNER_TEXT: Color = Color("fff8e6")
## As páginas, os painéis e as casas, de claro a mais fundo.
const COLOR_PAGE: Color = Color("fdf0dc")
const COLOR_PAGE_EDGE: Color = Color("e6cfa6")
const COLOR_PANEL: Color = Color("f6e6c8")
const COLOR_CARD: Color = Color("fbebd2")
const COLOR_CARD_EDGE: Color = Color("e3cba3")
const COLOR_CARD_HOVER: Color = Color("fff4e2")
const COLOR_TILE: Color = Color("fff1de")
const COLOR_TILE_EDGE: Color = Color("ead7b9")
const COLOR_TILE_SELECTED: Color = Color("e8efc3")
const COLOR_TILE_SELECTED_EDGE: Color = Color("d9951a")
const COLOR_GLOW: Color = Color(0.965, 0.784, 0.349, 0.55)
const COLOR_LIFT: Color = Color(0.43, 0.27, 0.1, 0.2)
const COLOR_ORNAMENT: Color = Color("e2c999")
const COLOR_FIGURE_SHADOW: Color = Color(0.27, 0.18, 0.08, 0.22)
## Texto: escuro e quente; o apagado; o destaque verde-azulado; bom e ruim; o dourado sobre a página.
const COLOR_TEXT: Color = Color("2b2118")
const COLOR_MUTED: Color = Color("86735c")
const COLOR_ACCENT: Color = Color("2b6e68")
const COLOR_ACCENT_DARK: Color = Color("164a47")
const COLOR_GOOD: Color = Color("2e7d32")
const COLOR_BAD: Color = Color("c0392b")
const COLOR_GOLD_ON_PAGE: Color = Color("9a610b")
## Os quatro atributos e a barra de carga.
const COLOR_HEALTH: Color = Color("c4453a")
const COLOR_DEFENSE: Color = Color("4a7f8c")
const COLOR_ATTACK: Color = Color("e8a02f")
const COLOR_MOVEMENT: Color = Color("5c8a35")
const COLOR_LOAD: Color = Color("ed8613")
const COLOR_LOAD_NEAR: Color = Color("d4501b")
const COLOR_LOAD_TRACK: Color = Color("dcc7a0")
const COLOR_VEIL: Color = Color(0.04, 0.08, 0.07, 0.55)
const COLOR_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.5)

const FONT_BANNER: int = 22
const FONT_HEADING: int = 19
const FONT_BODY: int = 13
const FONT_SMALL: int = 12
const FONT_STAT: int = 17
const FONT_NAV: int = 13
const RADIUS_FRAME_PX: int = 22
const RADIUS_PAGE_PX: int = 16
const RADIUS_PANEL_PX: int = 12
const RADIUS_CARD_PX: int = 13
const RADIUS_PILL_PX: int = 64
const WEIGHT_SEMIBOLD: int = 600
const WEIGHT_BOLD: int = 700
const FRAME_BORDER_PX: int = 3
## A folga do texto nos botões em pílula e a que a aba da barra deixa para o ícone.
const PILL_PADDING_X_PX: int = 12
## Os marcadores de categoria e os botões de arranjo e de ordem são mais justos que as pílulas da barra.
const CHIP_PADDING_X_PX: int = 6
const NAV_PADDING_X_PX: int = 8


static func build() -> Theme:
	var theme: Theme = Theme.new()
	var text_font: Font = _font(Inventory2Theme.FONT_TEXT_PATH, Inventory2Theme.WEIGHT_TEXT)
	var semi_font: Font = _font(Inventory2Theme.FONT_TEXT_PATH, WEIGHT_SEMIBOLD)
	var bold_font: Font = _font(Inventory2Theme.FONT_TEXT_PATH, WEIGHT_BOLD)
	var title_font: Font = _font(Inventory2Theme.FONT_TITLE_PATH, WEIGHT_BOLD)
	theme.default_font = text_font
	theme.default_font_size = FONT_BODY
	_panels(theme)
	theme.set_constant(&"separation", &"VBoxContainer", Inventory2Theme.TIGHT_PX)
	theme.set_constant(&"separation", &"HBoxContainer", Inventory2Theme.SEPARATION_PX)
	for axis: StringName in [&"h_separation", &"v_separation"]:
		theme.set_constant(axis, &"HFlowContainer", Inventory2Theme.SEPARATION_PX)
		theme.set_constant(axis, &"GridContainer", Inventory2Theme.SEPARATION_PX)
	for side: String in ["left", "top", "right", "bottom"]:
		theme.set_constant("margin_" + side, &"MarginContainer", Inventory2Theme.MARGIN_PX)
	theme.set_color(&"font_color", &"Label", COLOR_TEXT)
	_labels(theme, text_font, semi_font, bold_font, title_font)
	_buttons(theme, text_font, semi_font, title_font)
	_inputs(theme, text_font)
	_tooltips(theme, text_font)
	return theme


## A fonte do arquivo, no peso pedido; sem o arquivo, a do motor.
static func _font(path: String, weight: int) -> Font:
	var base: Font = load(path) as Font if ResourceLoader.exists(path) else ThemeDB.fallback_font
	var variation: FontVariation = FontVariation.new()
	variation.base_font = base
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return variation


static func _panels(theme: Theme) -> void:
	theme.set_stylebox(&"panel", &"PanelContainer", _flat(COLOR_PAGE, COLOR_PAGE_EDGE, 1, RADIUS_PANEL_PX))
	# A janela só guarda o lugar: a moldura é a capa.
	for role: StringName in [Inventory2Theme.WINDOW, Inventory2Theme.BOOK_WINDOW]:
		theme.set_type_variation(role, &"PanelContainer")
		theme.set_stylebox(&"panel", role, StyleBoxEmpty.new())
	var frame: StyleBoxFlat = _flat(COLOR_FRAME, COLOR_FRAME_EDGE, 0, RADIUS_FRAME_PX)
	frame.set_border_width_all(FRAME_BORDER_PX)
	frame.shadow_color = COLOR_SHADOW
	frame.shadow_size = Inventory2Theme.SHADOW_SIZE_PX
	frame.shadow_offset = Inventory2Theme.SHADOW_OFFSET
	for role: StringName in [Inventory2Theme.COVER, Inventory2Theme.BOOK_COVER]:
		theme.set_type_variation(role, &"PanelContainer")
		theme.set_stylebox(&"panel", role, frame)
	theme.set_type_variation(Inventory2Theme.PAGE, &"PanelContainer")
	var page: StyleBoxFlat = _flat(COLOR_PAGE, COLOR_PAGE_EDGE, 0, RADIUS_PAGE_PX)
	page.set_border_width_all(3)
	page.content_margin_left = 14.0
	page.content_margin_right = 14.0
	page.content_margin_top = 8.0
	page.content_margin_bottom = 12.0
	page.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	page.shadow_size = 6
	page.shadow_offset = Vector2(0.0, 3.0)
	theme.set_stylebox(&"panel", Inventory2Theme.PAGE, page)
	theme.set_type_variation(Inventory2Theme.INSET, &"PanelContainer")
	var inset: StyleBoxFlat = _flat(COLOR_PANEL, COLOR_CARD_EDGE, 0, RADIUS_PANEL_PX)
	inset.set_border_width_all(2)
	inset.content_margin_left = 12.0
	inset.content_margin_right = 12.0
	inset.content_margin_top = 6.0
	inset.content_margin_bottom = 6.0
	theme.set_stylebox(&"panel", Inventory2Theme.INSET, inset)
	var tag: StyleBoxFlat = _flat(COLOR_PANEL, COLOR_CARD_EDGE, 0, RADIUS_PILL_PX)
	tag.set_border_width_all(1)
	tag.content_margin_left = 8.0
	tag.content_margin_right = 8.0
	tag.content_margin_top = 1.0
	tag.content_margin_bottom = 1.0
	for role: StringName in [Inventory2Theme.PILL, Inventory2Theme.KEYCAP]:
		theme.set_type_variation(role, &"PanelContainer")
		theme.set_stylebox(&"panel", role, tag)
	# O cartão de detalhe e o quadro da imagem da peça.
	theme.set_type_variation(CARD, &"PanelContainer")
	var card: StyleBoxFlat = _flat(COLOR_CARD, COLOR_CARD_EDGE, 0, RADIUS_CARD_PX)
	card.set_border_width_all(2)
	card.content_margin_left = 10.0
	card.content_margin_right = 12.0
	card.content_margin_top = 8.0
	card.content_margin_bottom = 8.0
	theme.set_stylebox(&"panel", CARD, card)
	theme.set_type_variation(PORTRAIT, &"PanelContainer")
	var portrait: StyleBoxFlat = _flat(Color("fff8ec"), COLOR_CARD_EDGE, 0, RADIUS_CARD_PX)
	portrait.set_border_width_all(2)
	portrait.set_content_margin_all(6.0)
	theme.set_stylebox(&"panel", PORTRAIT, portrait)
	# A barra de cima e as pílulas ao lado dela: fundo escuro com um filete.
	theme.set_type_variation(NAV, &"PanelContainer")
	var nav: StyleBoxFlat = _flat(COLOR_NAV, COLOR_NAV_EDGE, 0, RADIUS_PILL_PX)
	nav.set_border_width_all(2)
	nav.content_margin_left = 6.0
	nav.content_margin_right = 6.0
	nav.content_margin_top = 3.0
	nav.content_margin_bottom = 3.0
	nav.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	nav.shadow_size = 6
	nav.shadow_offset = Vector2(0.0, 3.0)
	theme.set_stylebox(&"panel", NAV, nav)
	theme.set_stylebox(&"panel", &"TooltipPanel", _flat(COLOR_PAGE, COLOR_PAGE_EDGE, Inventory2Theme.MARGIN_PX, RADIUS_PANEL_PX))


static func _labels(theme: Theme, text_font: Font, semi_font: Font, bold_font: Font, title_font: Font) -> void:
	_label(theme, Inventory2Theme.TITLE, FONT_HEADING, COLOR_TEXT, title_font)
	# O título grande da ficha do livro-razão fica escuro sobre a página; a faixa-título é a única com letra clara e contorno.
	_label(theme, Inventory2Theme.BOOK_TITLE, FONT_BANNER, COLOR_TEXT, title_font)
	_label(theme, BANNER_TITLE, FONT_BANNER, COLOR_BANNER_TEXT, title_font)
	theme.set_constant(&"outline_size", BANNER_TITLE, 4)
	theme.set_color(&"font_outline_color", BANNER_TITLE, COLOR_BANNER_EDGE)
	_label(theme, Inventory2Theme.HEADING, FONT_HEADING, COLOR_TEXT, title_font)
	_label(theme, Inventory2Theme.SMALL, FONT_SMALL, COLOR_TEXT, text_font)
	_label(theme, Inventory2Theme.MUTED, FONT_SMALL, COLOR_MUTED, text_font)
	_label(theme, Inventory2Theme.WARN, FONT_BODY, COLOR_BAD, bold_font)
	_label(theme, Inventory2Theme.WARN_SMALL, FONT_SMALL, COLOR_BAD, bold_font)
	_label(theme, Inventory2Theme.GOLD, FONT_BODY, COLOR_GOLD_ON_PAGE, bold_font)
	_label(theme, Inventory2Theme.ACCENT_TEXT, FONT_BODY, COLOR_ACCENT, semi_font)
	_label(theme, Inventory2Theme.KEY, FONT_BODY, COLOR_MUTED, text_font)
	_label(theme, Inventory2Theme.VALUE, FONT_BODY, COLOR_TEXT, bold_font)
	_label(theme, Inventory2Theme.CAPTION, FONT_BODY + 1, COLOR_TEXT, title_font)
	_label(theme, Inventory2Theme.GROUP, FONT_BODY, COLOR_ACCENT, title_font)
	_label(theme, Inventory2Theme.ON_COVER, FONT_SMALL, COLOR_NAV_TEXT, text_font)
	_label(theme, Inventory2Theme.STAMP, 19, COLOR_BAD, title_font)
	var stamp: StyleBoxFlat = _flat(Color(COLOR_PAGE, 0.92), COLOR_BAD, 1, RADIUS_PANEL_PX)
	stamp.set_border_width_all(Inventory2Theme.SELECTED_BORDER_PX)
	stamp.content_margin_left = 10.0
	stamp.content_margin_right = 10.0
	theme.set_stylebox(&"normal", Inventory2Theme.STAMP, stamp)
	_label(theme, BRAND, 22, Color("fff3d0"), title_font)
	theme.set_constant(&"outline_size", BRAND, 6)
	theme.set_color(&"font_outline_color", BRAND, Color("1a2f2a"))
	_label(theme, PLAQUE_TITLE, 20, Color("fff0cc"), title_font)
	theme.set_constant(&"outline_size", PLAQUE_TITLE, 3)
	theme.set_color(&"font_outline_color", PLAQUE_TITLE, COLOR_WOOD_EDGE)
	_label(theme, STAT_NAME, FONT_BODY, COLOR_TEXT, title_font)
	_label(theme, STAT_VALUE, FONT_STAT, COLOR_TEXT, bold_font)
	_label(theme, NAV_TEXT, FONT_NAV + 1, COLOR_NAV_TEXT, semi_font)
	_label(theme, GOOD, FONT_BODY, COLOR_GOOD, bold_font)
	_label(theme, LOAD_TITLE, FONT_BODY, COLOR_TEXT, title_font)


## Os botões: tudo o que é botão da tela tem aqui o seu papel.
static func _buttons(theme: Theme, text_font: Font, semi_font: Font, title_font: Font) -> void:
	for type: StringName in [&"Button", &"OptionButton"]:
		_button(theme, type, _pill_set(COLOR_CARD, COLOR_CARD_EDGE, COLOR_CARD_HOVER), COLOR_TEXT, COLOR_TEXT)
	for role: StringName in [Inventory2Theme.SLOT, SLOT_ON, SLOT_DROP, Inventory2Theme.TILE, Inventory2Theme.ROW, Inventory2Theme.COLUMN_HEAD, Inventory2Theme.BOOKMARK, Inventory2Theme.MODE, Inventory2Theme.PRIMARY, Inventory2Theme.CLOSE_MARK, NAV_TAB, CHIP, SORT]:
		theme.set_type_variation(role, &"Button")
	# A casa de um lugar do boneco: cartão claro; com peça, a beirada verde-azulada.
	_button(theme, Inventory2Theme.SLOT, _card_set(COLOR_CARD_EDGE), COLOR_TEXT, COLOR_TEXT)
	_button(theme, SLOT_ON, _card_set(COLOR_ACCENT), COLOR_TEXT, COLOR_TEXT)
	# O lugar que aceita a peça que se arrasta: a beirada verde e o fundo claro da casa escolhida.
	_button(theme, SLOT_DROP, _drop_set(), COLOR_TEXT, COLOR_TEXT)
	# A casa da grade: marcada, ganha o dourado e o brilho.
	_button(theme, Inventory2Theme.TILE, _tile_set(), COLOR_TEXT, COLOR_TEXT)
	for role: StringName in [Inventory2Theme.SLOT, SLOT_ON, SLOT_DROP, Inventory2Theme.TILE]:
		theme.set_font(&"font", role, semi_font)
		theme.set_font_size(&"font_size", role, FONT_SMALL)
	# As linhas do livro-razão.
	_button(theme, Inventory2Theme.ROW, _row_set(), COLOR_TEXT, COLOR_TEXT)
	theme.set_font(&"font", Inventory2Theme.ROW, text_font)
	theme.set_font_size(&"font_size", Inventory2Theme.ROW, FONT_SMALL)
	_button(theme, Inventory2Theme.COLUMN_HEAD, _head_set(), COLOR_TEXT, COLOR_ACCENT)
	theme.set_font(&"font", Inventory2Theme.COLUMN_HEAD, title_font)
	theme.set_font_size(&"font_size", Inventory2Theme.COLUMN_HEAD, FONT_BODY)
	# Os marcadores de categoria viram pílulas claras; a escolhida, dourada.
	for role: StringName in [Inventory2Theme.BOOKMARK, CHIP, Inventory2Theme.MODE]:
		_button(theme, role, _chip_set(), COLOR_TEXT, COLOR_GOLD_TEXT)
		theme.set_font(&"font", role, semi_font)
		theme.set_font_size(&"font_size", role, FONT_SMALL)
		theme.set_constant(&"h_separation", role, 4)
	# O botão de ordem (com a seta desenhada).
	_button(theme, SORT, _chip_set(), COLOR_TEXT, COLOR_TEXT)
	theme.set_font(&"font", SORT, semi_font)
	theme.set_font_size(&"font_size", SORT, FONT_SMALL)
	# As abas da barra de cima: texto claro sobre o fundo escuro; a aba aberta em dourado; as que ainda não existem, apagadas.
	_button(theme, NAV_TAB, _nav_set(), COLOR_NAV_TEXT, COLOR_GOLD_TEXT)
	theme.set_color(&"font_disabled_color", NAV_TAB, COLOR_NAV_DIM)
	theme.set_color(&"icon_disabled_color", NAV_TAB, Color(1.0, 1.0, 1.0, 0.55))
	theme.set_font(&"font", NAV_TAB, semi_font)
	theme.set_font_size(&"font_size", NAV_TAB, FONT_NAV)
	theme.set_constant(&"h_separation", NAV_TAB, 5)
	_primary(theme, title_font)
	_close(theme)


## Um botão com os estados dados; a cor da letra segue `font` (repouso e apontado) e `font_selected` (marcado).
static func _button(theme: Theme, type: StringName, boxes: Dictionary, font: Color, font_selected: Color) -> void:
	for state: StringName in boxes:
		theme.set_stylebox(state, type, boxes[state])
	if not boxes.has(&"hover_pressed"):
		theme.set_stylebox(&"hover_pressed", type, boxes[&"pressed"])
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
		theme.set_color(color_name, type, font)
	for color_name: StringName in [&"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(color_name, type, font_selected)
	theme.set_color(&"font_disabled_color", type, COLOR_MUTED)


static func _pill_set(fill: Color, edge: Color, hover: Color) -> Dictionary:
	return {
		&"normal": _pill(fill, edge, 1),
		&"hover": _pill(hover, edge, 1),
		&"pressed": _pill(COLOR_GOLD, COLOR_GOLD_EDGE, 2),
		&"disabled": _pill(Color(fill, 0.6), Color(edge, 0.6), 1),
		&"focus": _focus_ring(RADIUS_PILL_PX),
	}


static func _chip_set() -> Dictionary:
	var boxes: Dictionary = _pill_set(COLOR_CARD, COLOR_CARD_EDGE, COLOR_CARD_HOVER)
	var active: StyleBoxFlat = _pill(COLOR_GOLD, COLOR_GOLD_EDGE, 2)
	boxes[&"pressed"] = active
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box: StyleBoxFlat = boxes[state] as StyleBoxFlat
		box.border_width_bottom = 3
		box.content_margin_top = 3.0
		box.content_margin_bottom = 2.0
		box.content_margin_left = float(CHIP_PADDING_X_PX)
		box.content_margin_right = float(CHIP_PADDING_X_PX)
	return boxes


static func _nav_set() -> Dictionary:
	var rest: StyleBoxFlat = _pill(Color(COLOR_NAV, 0.0), Color(COLOR_NAV, 0.0), 0)
	var hover: StyleBoxFlat = _pill(COLOR_NAV_HOVER, Color(COLOR_NAV, 0.0), 0)
	var active: StyleBoxFlat = _pill(COLOR_GOLD, COLOR_GOLD_EDGE, 2)
	active.border_width_bottom = 3
	var off: StyleBoxFlat = _pill(Color(COLOR_NAV, 0.0), Color(COLOR_NAV, 0.0), 0)
	for box: StyleBoxFlat in [rest, hover, active, off]:
		box.content_margin_left = float(NAV_PADDING_X_PX)
		box.content_margin_right = float(NAV_PADDING_X_PX)
		box.content_margin_top = 5.0
		box.content_margin_bottom = 5.0
	return {&"normal": rest, &"hover": hover, &"pressed": active, &"disabled": off, &"focus": _focus_ring(RADIUS_PILL_PX, COLOR_GOLD)}


## O cartão de um lugar do boneco: a beirada na cor dada.
static func _card_set(edge: Color) -> Dictionary:
	var normal: StyleBoxFlat = _flat(COLOR_CARD, edge, 0, RADIUS_CARD_PX)
	normal.set_border_width_all(2)
	normal.shadow_color = Color(COLOR_LIFT, 0.12)
	normal.shadow_size = 2
	normal.shadow_offset = Vector2(0.0, 1.0)
	var raised: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	raised.bg_color = COLOR_CARD_HOVER
	_lift(raised)
	var marked: StyleBoxFlat = raised.duplicate() as StyleBoxFlat
	marked.border_color = COLOR_ACCENT
	var disabled: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(COLOR_CARD, 0.7)
	disabled.shadow_size = 0
	return {&"normal": normal, &"hover": raised, &"pressed": marked, &"disabled": disabled, &"focus": _focus_ring(RADIUS_CARD_PX)}


static func _drop_set() -> Dictionary:
	var boxes: Dictionary = _card_set(COLOR_GOOD)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box: StyleBoxFlat = boxes[state] as StyleBoxFlat
		box.bg_color = COLOR_TILE_SELECTED
		box.border_color = COLOR_GOOD
	return boxes


static func _tile_set() -> Dictionary:
	var normal: StyleBoxFlat = _flat(COLOR_TILE, COLOR_TILE_EDGE, 0, RADIUS_PANEL_PX)
	normal.set_border_width_all(2)
	normal.shadow_color = Color(COLOR_LIFT, 0.1)
	normal.shadow_size = 2
	normal.shadow_offset = Vector2(0.0, 1.0)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = COLOR_CARD_HOVER
	hover.border_color = COLOR_GOLD_EDGE
	_lift(hover)
	var selected: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	selected.bg_color = COLOR_TILE_SELECTED
	selected.border_color = COLOR_TILE_SELECTED_EDGE
	selected.set_border_width_all(3)
	selected.shadow_color = COLOR_GLOW
	selected.shadow_size = 9
	selected.shadow_offset = Vector2.ZERO
	var disabled: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(COLOR_TILE, 0.7)
	return {&"normal": normal, &"hover": hover, &"pressed": selected, &"disabled": disabled, &"focus": _focus_ring(RADIUS_PANEL_PX)}


static func _row_set() -> Dictionary:
	var normal: StyleBoxFlat = _flat(Color(COLOR_PAGE, 0.0), COLOR_ORNAMENT, 0, 0)
	normal.set_border_width_all(0)
	normal.border_width_bottom = 1
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = COLOR_CARD_HOVER
	var selected: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	selected.bg_color = COLOR_TILE_SELECTED
	return {&"normal": normal, &"hover": hover, &"pressed": selected, &"disabled": normal, &"focus": _focus_ring(0)}


static func _head_set() -> Dictionary:
	var normal: StyleBoxFlat = _flat(Color(COLOR_PAGE, 0.0), COLOR_ORNAMENT, 0, 0)
	normal.set_border_width_all(0)
	normal.border_width_bottom = 2
	var sorted: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	sorted.border_color = COLOR_ACCENT
	sorted.border_width_bottom = 3
	return {&"normal": normal, &"hover": normal, &"pressed": sorted, &"disabled": normal, &"focus": _focus_ring(0)}


## O botão principal: verde-azulado em pílula, com o degrau embaixo que some quando apertado.
static func _primary(theme: Theme, title_font: Font) -> void:
	var role: StringName = Inventory2Theme.PRIMARY
	var make: Callable = func(fill: Color, lip: bool) -> StyleBoxFlat:
		var box: StyleBoxFlat = _pill(fill, COLOR_ACCENT_DARK, 0)
		box.set_border_width_all(0)
		box.content_margin_left = 22.0
		box.content_margin_right = 22.0
		box.content_margin_top = 6.0
		box.content_margin_bottom = 6.0
		if lip:
			box.border_width_bottom = Inventory2Theme.LIP_PX
		else:
			box.content_margin_top += float(Inventory2Theme.PRESS_PX)
			box.content_margin_bottom -= float(Inventory2Theme.PRESS_PX)
		return box
	theme.set_stylebox(&"normal", role, make.call(COLOR_ACCENT, true))
	theme.set_stylebox(&"hover", role, make.call(COLOR_ACCENT.lightened(0.12), true))
	theme.set_stylebox(&"pressed", role, make.call(COLOR_ACCENT_DARK, false))
	theme.set_stylebox(&"hover_pressed", role, make.call(COLOR_ACCENT_DARK, false))
	theme.set_stylebox(&"disabled", role, make.call(Color("d9cdb4"), false))
	theme.set_stylebox(&"focus", role, _focus_ring(RADIUS_PILL_PX, COLOR_GOLD))
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		theme.set_color(color_name, role, COLOR_BANNER_TEXT)
	theme.set_color(&"font_disabled_color", role, COLOR_MUTED)
	theme.set_font(&"font", role, title_font)
	theme.set_font_size(&"font_size", role, FONT_BODY + 2)


## O ✕ do alto: redondo, de cobre.
static func _close(theme: Theme) -> void:
	var role: StringName = Inventory2Theme.CLOSE_MARK
	var make: Callable = func(fill: Color) -> StyleBoxFlat:
		var box: StyleBoxFlat = _flat(fill, COLOR_COPPER_DARK, 0, RADIUS_PILL_PX)
		box.set_border_width_all(3)
		box.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		box.shadow_size = 5
		box.shadow_offset = Vector2(0.0, 2.0)
		return box
	theme.set_stylebox(&"normal", role, make.call(COLOR_COPPER))
	theme.set_stylebox(&"hover", role, make.call(COLOR_COPPER_LIGHT))
	theme.set_stylebox(&"pressed", role, make.call(COLOR_COPPER_DARK))
	theme.set_stylebox(&"hover_pressed", role, make.call(COLOR_COPPER_DARK))
	theme.set_stylebox(&"focus", role, _focus_ring(RADIUS_PILL_PX, COLOR_GOLD))


static func _inputs(theme: Theme, text_font: Font) -> void:
	theme.set_color(&"font_color", &"LineEdit", COLOR_TEXT)
	theme.set_color(&"font_placeholder_color", &"LineEdit", COLOR_MUTED)
	theme.set_color(&"caret_color", &"LineEdit", COLOR_TEXT)
	theme.set_font(&"font", &"LineEdit", text_font)
	var line: StyleBoxFlat = _pill(Color("fff8ec"), COLOR_CARD_EDGE, 1)
	line.set_border_width_all(2)
	line.content_margin_left = 34.0
	line.content_margin_right = 14.0
	theme.set_stylebox(&"normal", &"LineEdit", line)
	theme.set_stylebox(&"focus", &"LineEdit", _focus_ring(RADIUS_PILL_PX))
	for part: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		theme.set_stylebox(part, &"VScrollBar", _flat(COLOR_LOAD, COLOR_LOAD, 0, 3))
	theme.set_stylebox(&"scroll", &"VScrollBar", _flat(Color(COLOR_LOAD_TRACK, 0.7), Color(COLOR_LOAD_TRACK, 0.0), 0, 3))


static func _tooltips(theme: Theme, text_font: Font) -> void:
	theme.set_font(&"font", &"TooltipLabel", text_font)
	theme.set_font_size(&"font_size", &"TooltipLabel", FONT_SMALL)
	theme.set_color(&"font_color", &"TooltipLabel", COLOR_TEXT)


## Uma pílula (cantos de meia altura); `border_px` 0 tira a borda.
static func _pill(fill: Color, edge: Color, border_px: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = _flat(fill, edge, 0, RADIUS_PILL_PX)
	box.set_border_width_all(border_px)
	box.content_margin_left = float(PILL_PADDING_X_PX)
	box.content_margin_right = float(PILL_PADDING_X_PX)
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	return box


## O foco do teclado: só um aro, sem fundo.
static func _focus_ring(radius: int, color: Color = COLOR_ACCENT) -> StyleBoxFlat:
	var box: StyleBoxFlat = _flat(Color.TRANSPARENT, color, 0, radius)
	box.draw_center = false
	box.set_border_width_all(Inventory2Theme.SELECTED_BORDER_PX)
	return box


static func _lift(box: StyleBoxFlat) -> void:
	box.shadow_color = COLOR_LIFT
	box.shadow_size = Inventory2Theme.LIFT_SIZE_PX
	box.shadow_offset = Inventory2Theme.LIFT_OFFSET


static func _flat(fill: Color, edge: Color, padding: int, radius: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.corner_detail = Inventory2Theme.CORNER_DETAIL
	box.set_content_margin_all(float(padding))
	return box


static func _label(theme: Theme, role: StringName, font_size: int, color: Color, font: Font) -> void:
	theme.set_type_variation(role, &"Label")
	theme.set_font_size(&"font_size", role, font_size)
	theme.set_color(&"font_color", role, color)
	theme.set_font(&"font", role, font)
