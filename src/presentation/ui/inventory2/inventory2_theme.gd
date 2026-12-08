class_name Inventory2Theme
extends RefCounted
## O estilo do Inventário 2.0 em um lugar: o "Livro do mercador" que Arthur escolheu em 07/12/2026 (capa de couro, páginas de pergaminho, IM Fell English SC nos títulos e EB Garamond no texto, vinho no destaque). Fontes e texturas em `assets/ui/` (registro em `docs/uxui/MANIFESTO_LICENCAS_UI.md`). Os cantos continuam cortados, o desenho facetado do jogo.

## Papéis de rótulo, de botão e de painel (`theme_type_variation`).
const WINDOW: StringName = &"Inv2Window"
const COVER: StringName = &"Inv2Cover"
const PAGE: StringName = &"Inv2Page"
const INSET: StringName = &"Inv2Inset"
const PILL: StringName = &"Inv2Pill"
const KEYCAP: StringName = &"Inv2KeyCap"
## Rótulos: o título de página, o nome do item, o texto pequeno e o apagado, o aviso, o dourado das moedas, o estado em destaque, o nome de uma linha chave/valor, o valor dela, a legenda em versalete, o título de grupo e o texto sobre o couro.
const TITLE: StringName = &"Inv2Title"
const HEADING: StringName = &"Inv2Heading"
const SMALL: StringName = &"Inv2Small"
const MUTED: StringName = &"Inv2Muted"
const WARN: StringName = &"Inv2Warn"
const WARN_SMALL: StringName = &"Inv2WarnSmall"
const GOLD: StringName = &"Inv2Gold"
const ACCENT_TEXT: StringName = &"Inv2AccentText"
const KEY: StringName = &"Inv2Key"
const VALUE: StringName = &"Inv2Value"
const CAPTION: StringName = &"Inv2Caption"
const GROUP: StringName = &"Inv2Group"
const ON_COVER: StringName = &"Inv2OnCover"
const STAMP: StringName = &"Inv2Stamp"
## Botões: a placa de um slot, o quadro da grade, a linha do livro-razão, o cabeçalho de coluna, o marcador de categoria, o modo Grade/Lista e o botão principal.
const SLOT: StringName = &"Inv2Slot"
const TILE: StringName = &"Inv2Tile"
const ROW: StringName = &"Inv2Row"
const COLUMN_HEAD: StringName = &"Inv2ColumnHead"
const BOOKMARK: StringName = &"Inv2Bookmark"
const MODE: StringName = &"Inv2Mode"
const PRIMARY: StringName = &"Inv2Primary"

const FONT_TITLE_PATH: String = "res://assets/ui/fontes/IMFeENsc28P.ttf"
const FONT_TEXT_PATH: String = "res://assets/ui/fontes/EBGaramond-wght.ttf"
const FONT_ITALIC_PATH: String = "res://assets/ui/fontes/EBGaramond-Italic-wght.ttf"
const PARCHMENT_PATH: String = "res://assets/ui/texturas/pergaminho.webp"
const LEATHER_PATH: String = "res://assets/ui/texturas/couro.webp"
const WEIGHT_TEXT: int = 500
const WEIGHT_BOLD: int = 700

## Cores [HIP] das maquetes.
const COLOR_TEXT: Color = Color("2b2116")
const COLOR_TITLE: Color = Color("3a2415")
const COLOR_MUTED: Color = Color("5a4630")
const COLOR_BORDER: Color = Color("8d7650")
const COLOR_ACCENT: Color = Color("7a2a1a")
const COLOR_CREAM: Color = Color("f6ecd2")
const COLOR_TRIM: Color = Color("d9b98a")
const COLOR_WARN: Color = Color("8e2416")
const COLOR_AMBER: Color = Color("a8620f")
const COLOR_GOLD: Color = Color("80520a")
## O pergaminho (a superfície onde se lê) e o tom mais fundo dele; o couro da capa, a borda dela e o véu sobre o mundo.
const COLOR_WINDOW: Color = Color("e9dab4")
const COLOR_BACK: Color = Color("d9c696")
const COLOR_PANEL: Color = COLOR_WINDOW
const COLOR_COVER: Color = Color("3a2314")
const COLOR_COVER_EDGE: Color = Color("8d6c34")
const COLOR_SPINE: Color = Color("2a170d")
const COLOR_VEIL: Color = Color(0.09, 0.055, 0.03, 0.55)
const COLOR_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.55)
const COLOR_BUTTON: Color = Color("d9c596")
const COLOR_HOVER: Color = Color("e6d6ae")
const COLOR_SELECTED: Color = COLOR_ACCENT
const COLOR_PRIMARY_HOVER: Color = Color("8e3320")
const COLOR_PRIMARY_PRESSED: Color = Color("5e1f12")
const COLOR_DISABLED_FILL: Color = Color("cbbb97")
const COLOR_DISABLED: Color = Color("4d3c27")
const COLOR_PLATE: Color = Color("dcc99a")
const COLOR_TILE: Color = Color("e0cfa2")
const COLOR_TILE_SELECTED: Color = Color("fff7e0")
const COLOR_BOOKMARK: Color = Color("cdb88a")
const COLOR_MODE: Color = Color("3c2415")
## A película clara que o foco do teclado põe sobre o botão: com a borda, o foco se vê também no botão escolhido.
const COLOR_FOCUS_TINT: Color = Color(1.0, 1.0, 1.0, 0.28)
## A cor do losango de cada raridade; a que ainda não tem cor própria cai na comum.
const COLOR_RARITY_COMMON: Color = Color("5a4630")
const COLOR_RARITY_RARE: Color = Color("2d5a8e")
const RARITY_COLORS: Dictionary[String, Color] = {"common": COLOR_RARITY_COMMON, "rare": COLOR_RARITY_RARE}
## A cor do número de qualidade por faixa (`data/character/quality_tiers.json`).
const COLOR_TIER_COMMON: Color = Color("5a4630")
const COLOR_TIER_WELL_MADE: Color = Color("2f5e2a")
const COLOR_TIER_EXCELLENT: Color = Color("80520a")
const TIER_COLORS: Dictionary[String, Color] = {"common": COLOR_TIER_COMMON, "well_made": COLOR_TIER_WELL_MADE, "excellent": COLOR_TIER_EXCELLENT}

const FONT_TITLE: int = 25
const FONT_HEADING: int = 19
const FONT_BODY: int = 15
const FONT_SMALL: int = 13
const FONT_STAMP: int = 21
const MARGIN_PX: int = 8
const SEPARATION_PX: int = 6
const TIGHT_PX: int = 4
## Os cantos são CORTADOS (um segmento só por canto): raio de botão, de painel e de janela.
const RADIUS_PX: int = 4
const PANEL_RADIUS_PX: int = 5
const WINDOW_RADIUS_PX: int = 12
const CHAMFER_DETAIL: int = 1
const WINDOW_BORDER_PX: int = 3
const SHADOW_SIZE_PX: int = 18
const SHADOW_OFFSET: Vector2 = Vector2(0.0, 10.0)
const BUTTON_PADDING_PX: int = 4
## A borda de um botão marcado ou com o foco é mais grossa que a de repouso.
const SELECTED_BORDER_PX: int = 2
## A folga (px) do conteúdo dentro de uma página.
const PAGE_PADDING_X_PX: int = 16
const PAGE_PADDING_Y_PX: int = 10
const PILL_RADIUS_PX: int = 8
const PILL_PADDING_X_PX: int = 8
const PILL_PADDING_Y_PX: int = 1
const KEYCAP_PADDING_X_PX: int = 6


static func build() -> Theme:
	var theme: Theme = Theme.new()
	var text_font: Font = _font(FONT_TEXT_PATH, WEIGHT_TEXT)
	var bold_font: Font = _font(FONT_TEXT_PATH, WEIGHT_BOLD)
	var italic_font: Font = _font(FONT_ITALIC_PATH, WEIGHT_TEXT)
	var title_font: Font = _font(FONT_TITLE_PATH, 0)
	theme.default_font = text_font
	theme.default_font_size = FONT_BODY
	_style_panels(theme)
	theme.set_constant(&"separation", &"VBoxContainer", TIGHT_PX)
	theme.set_constant(&"separation", &"HBoxContainer", SEPARATION_PX)
	for axis: StringName in [&"h_separation", &"v_separation"]:
		theme.set_constant(axis, &"HFlowContainer", SEPARATION_PX)
		theme.set_constant(axis, &"GridContainer", SEPARATION_PX)
	for side: String in ["left", "top", "right", "bottom"]:
		theme.set_constant("margin_" + side, &"MarginContainer", MARGIN_PX)
	theme.set_color(&"font_color", &"Label", COLOR_TEXT)
	_label_role(theme, TITLE, FONT_TITLE, COLOR_TITLE, title_font)
	_label_role(theme, HEADING, FONT_HEADING, COLOR_TEXT, title_font)
	_label_role(theme, SMALL, FONT_SMALL, COLOR_TEXT, text_font)
	_label_role(theme, MUTED, FONT_SMALL, COLOR_MUTED, italic_font)
	_label_role(theme, WARN, FONT_BODY, COLOR_WARN, bold_font)
	_label_role(theme, WARN_SMALL, FONT_SMALL, COLOR_WARN, bold_font)
	_label_role(theme, GOLD, FONT_BODY, COLOR_GOLD, bold_font)
	_label_role(theme, ACCENT_TEXT, FONT_BODY, COLOR_ACCENT, italic_font)
	_label_role(theme, KEY, FONT_BODY, COLOR_MUTED, text_font)
	_label_role(theme, VALUE, FONT_BODY, COLOR_TEXT, bold_font)
	_label_role(theme, CAPTION, FONT_BODY, COLOR_TEXT, title_font)
	_label_role(theme, GROUP, FONT_BODY, COLOR_ACCENT, title_font)
	_label_role(theme, ON_COVER, FONT_SMALL, COLOR_CREAM, italic_font)
	_label_role(theme, STAMP, FONT_STAMP, COLOR_WARN, title_font)
	theme.set_stylebox(&"normal", STAMP, _stamp_box())
	_style_buttons(theme, text_font, bold_font, italic_font, title_font)
	_style_inputs(theme, italic_font)
	return theme


## A cor da raridade (do losango).
static func rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(rarity, COLOR_RARITY_COMMON)


## A cor do número de qualidade pela faixa.
static func tier_color(tier: String) -> Color:
	return TIER_COLORS.get(tier, COLOR_TIER_COMMON)


## A fonte do arquivo, no peso pedido (0 = a fonte como está); sem o arquivo, a do motor.
static func _font(path: String, weight: int) -> Font:
	var base: Font = load(path) as Font if ResourceLoader.exists(path) else ThemeDB.fallback_font
	if weight == 0:
		return base
	var variation: FontVariation = FontVariation.new()
	variation.base_font = base
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return variation


static func _style_panels(theme: Theme) -> void:
	theme.set_stylebox(&"panel", &"PanelContainer", _box(COLOR_PANEL, COLOR_BORDER, 0, PANEL_RADIUS_PX))
	theme.set_type_variation(WINDOW, &"PanelContainer")
	var window: StyleBoxFlat = _box(COLOR_COVER, COLOR_COVER_EDGE, WINDOW_BORDER_PX, WINDOW_RADIUS_PX)
	window.set_border_width_all(WINDOW_BORDER_PX)
	window.shadow_color = COLOR_SHADOW
	window.shadow_size = SHADOW_SIZE_PX
	window.shadow_offset = SHADOW_OFFSET
	theme.set_stylebox(&"panel", WINDOW, window)
	theme.set_type_variation(COVER, &"PanelContainer")
	theme.set_stylebox(&"panel", COVER, _textured(LEATHER_PATH, COLOR_COVER, 0, 0))
	theme.set_type_variation(PAGE, &"PanelContainer")
	theme.set_stylebox(&"panel", PAGE, _textured(PARCHMENT_PATH, COLOR_WINDOW, PAGE_PADDING_X_PX, PAGE_PADDING_Y_PX))
	theme.set_type_variation(INSET, &"PanelContainer")
	var inset: StyleBoxFlat = _box(COLOR_BACK, COLOR_BORDER, TIGHT_PX, PANEL_RADIUS_PX)
	inset.set_border_width_all(0)
	inset.border_width_top = SELECTED_BORDER_PX
	inset.content_margin_left = MARGIN_PX
	inset.content_margin_right = MARGIN_PX
	theme.set_stylebox(&"panel", INSET, inset)
	theme.set_type_variation(PILL, &"PanelContainer")
	theme.set_stylebox(&"panel", PILL, _tag_box(COLOR_MUTED, PILL_PADDING_X_PX))
	theme.set_type_variation(KEYCAP, &"PanelContainer")
	theme.set_stylebox(&"panel", KEYCAP, _tag_box(COLOR_BORDER, KEYCAP_PADDING_X_PX))
	theme.set_stylebox(&"panel", &"TooltipPanel", _box(COLOR_TILE_SELECTED, COLOR_BORDER, BUTTON_PADDING_PX))
	theme.set_color(&"font_color", &"TooltipLabel", COLOR_TEXT)


static func _style_buttons(theme: Theme, text_font: Font, bold_font: Font, italic_font: Font, title_font: Font) -> void:
	for type: StringName in [&"Button", &"OptionButton"]:
		_style_button(theme, type, COLOR_BUTTON, COLOR_HOVER, COLOR_SELECTED, COLOR_TEXT, COLOR_CREAM)
	for role: StringName in [SLOT, TILE, ROW, COLUMN_HEAD, BOOKMARK, MODE, PRIMARY]:
		theme.set_type_variation(role, &"Button")
	_style_button(theme, SLOT, COLOR_PLATE, COLOR_HOVER, COLOR_TILE_SELECTED, COLOR_TEXT, COLOR_TEXT)
	_style_button(theme, TILE, COLOR_TILE, COLOR_HOVER, COLOR_TILE_SELECTED, COLOR_TEXT, COLOR_TEXT)
	_style_button(theme, ROW, COLOR_WINDOW, COLOR_HOVER, COLOR_TILE_SELECTED, COLOR_TEXT, COLOR_TEXT)
	for state: StringName in [&"normal", &"disabled"]:
		var row: StyleBoxFlat = theme.get_stylebox(state, ROW) as StyleBoxFlat
		row.bg_color = Color(COLOR_WINDOW, 0.0)
		row.set_border_width_all(0)
		row.border_width_bottom = 1
	_style_button(theme, COLUMN_HEAD, Color(COLOR_WINDOW, 0.0), COLOR_HOVER, Color(COLOR_WINDOW, 0.0), COLOR_TEXT, COLOR_ACCENT)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var head: StyleBoxFlat = theme.get_stylebox(state, COLUMN_HEAD) as StyleBoxFlat
		var is_sorted: bool = state in [&"pressed", &"hover_pressed"]
		head.set_border_width_all(0)
		head.border_width_bottom = SELECTED_BORDER_PX + 1 if is_sorted else SELECTED_BORDER_PX
		head.border_color = COLOR_ACCENT if is_sorted else COLOR_MUTED
	theme.set_font(&"font", COLUMN_HEAD, title_font)
	_style_button(theme, BOOKMARK, COLOR_BOOKMARK, COLOR_HOVER, COLOR_SELECTED, COLOR_TEXT, COLOR_CREAM)
	theme.set_font(&"font", BOOKMARK, bold_font)
	_style_button(theme, MODE, COLOR_MODE, Color("55341f"), COLOR_TRIM, COLOR_CREAM, COLOR_TEXT)
	(theme.get_stylebox(&"focus", MODE) as StyleBoxFlat).border_color = COLOR_CREAM
	theme.set_font(&"font", MODE, title_font)
	theme.set_font_size(&"font_size", MODE, FONT_BODY + 1)
	for role: StringName in [SLOT, TILE, ROW]:
		theme.set_font(&"font", role, text_font)
		theme.set_font_size(&"font_size", role, FONT_SMALL)
	theme.set_font(&"font", SLOT, italic_font)
	_style_primary(theme, title_font)


## Um botão: repouso, mouse em cima, marcado (borda de destaque), desligado e o foco (borda na cor do texto e película clara), com a cor da letra de cada estado.
static func _style_button(theme: Theme, type: StringName, rest: Color, hover: Color, selected: Color, font: Color, font_selected: Color) -> void:
	var fills: Dictionary[StringName, Color] = {&"normal": rest, &"hover": hover, &"pressed": selected, &"hover_pressed": selected, &"disabled": COLOR_DISABLED_FILL, &"focus": COLOR_FOCUS_TINT}
	for state: StringName in fills:
		var marked: bool = state in [&"pressed", &"hover_pressed", &"focus"]
		var border: Color = COLOR_TEXT if state == &"focus" else (COLOR_ACCENT if marked else COLOR_BORDER)
		var box: StyleBoxFlat = _box(fills[state], border, BUTTON_PADDING_PX)
		if marked:
			box.set_border_width_all(SELECTED_BORDER_PX)
		theme.set_stylebox(state, type, box)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
		theme.set_color(color_name, type, font)
	for color_name: StringName in [&"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(color_name, type, font_selected)
	theme.set_color(&"font_disabled_color", type, COLOR_DISABLED)


## O botão principal (Equipar, Desequipar): vinho com um filete dourado em volta; apertado escurece; com o foco a borda é clara e uma película o clareia; desligado fica apagado.
static func _style_primary(theme: Theme, title_font: Font) -> void:
	var fills: Dictionary[StringName, Color] = {&"normal": COLOR_SELECTED, &"hover": COLOR_PRIMARY_HOVER, &"pressed": COLOR_PRIMARY_PRESSED, &"hover_pressed": COLOR_PRIMARY_PRESSED, &"disabled": COLOR_DISABLED_FILL, &"focus": COLOR_FOCUS_TINT}
	for state: StringName in fills:
		var border: Color = COLOR_BORDER if state == &"disabled" else (COLOR_TEXT if state == &"focus" else COLOR_ACCENT)
		var box: StyleBoxFlat = _box(fills[state], border, BUTTON_PADDING_PX)
		if state != &"disabled":
			box.set_border_width_all(SELECTED_BORDER_PX)
		if state in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			box.shadow_color = COLOR_TRIM
			box.shadow_size = 1
		theme.set_stylebox(state, PRIMARY, box)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		theme.set_color(color_name, PRIMARY, COLOR_CREAM)
	theme.set_color(&"font_disabled_color", PRIMARY, COLOR_DISABLED)
	theme.set_font(&"font", PRIMARY, title_font)
	theme.set_font_size(&"font_size", PRIMARY, FONT_BODY + 2)


## A busca (uma linha com o traço embaixo) e a barra de rolagem.
static func _style_inputs(theme: Theme, italic_font: Font) -> void:
	theme.set_color(&"font_color", &"LineEdit", COLOR_TEXT)
	theme.set_color(&"font_placeholder_color", &"LineEdit", COLOR_MUTED)
	theme.set_color(&"caret_color", &"LineEdit", COLOR_TEXT)
	theme.set_font(&"font", &"LineEdit", italic_font)
	var line: StyleBoxFlat = _box(Color(COLOR_TILE_SELECTED, 0.55), COLOR_MUTED, BUTTON_PADDING_PX)
	line.set_border_width_all(0)
	line.border_width_bottom = 1
	theme.set_stylebox(&"normal", &"LineEdit", line)
	theme.set_stylebox(&"focus", &"LineEdit", _box(Color.TRANSPARENT, COLOR_ACCENT, BUTTON_PADDING_PX))
	for part: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		var grabber: StyleBoxFlat = _box(COLOR_BORDER, COLOR_BORDER, 3)
		theme.set_stylebox(part, &"VScrollBar", grabber)
	theme.set_stylebox(&"scroll", &"VScrollBar", _box(Color(COLOR_BORDER, 0.2), Color(COLOR_BORDER, 0.0), 3))


## A pílula e a tecla das dicas: fundo de pergaminho, moldura fina, canto cortado e pouca folga.
static func _tag_box(border: Color, padding_x: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(COLOR_BACK, border, 0, PILL_RADIUS_PX)
	box.content_margin_left = padding_x
	box.content_margin_right = padding_x
	box.content_margin_top = PILL_PADDING_Y_PX
	box.content_margin_bottom = PILL_PADDING_Y_PX
	return box


## O carimbo da ficha ("Em uso", "Quebrada"): moldura vinho grossa sobre o pergaminho.
static func _stamp_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(Color(COLOR_WINDOW, 0.92), COLOR_WARN, PILL_PADDING_Y_PX)
	box.set_border_width_all(3)
	box.content_margin_left = PILL_PADDING_X_PX + 2
	box.content_margin_right = PILL_PADDING_X_PX + 2
	return box


## Um painel com textura repetida; sem o arquivo, a cor lisa.
static func _textured(path: String, fallback: Color, padding_x: int, padding_y: int) -> StyleBox:
	var box: StyleBox
	if ResourceLoader.exists(path):
		var textured: StyleBoxTexture = StyleBoxTexture.new()
		textured.texture = load(path) as Texture2D
		textured.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		textured.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		box = textured
	else:
		box = _box(fallback, fallback, 0)
	box.content_margin_left = padding_x
	box.content_margin_right = padding_x
	box.content_margin_top = padding_y
	box.content_margin_bottom = padding_y
	return box


static func _box(fill: Color, border: Color, padding: int, radius: int = RADIUS_PX) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.corner_detail = CHAMFER_DETAIL
	box.set_content_margin_all(padding)
	return box


static func _label_role(theme: Theme, role: StringName, font_size: int, color: Color, font: Font) -> void:
	theme.set_type_variation(role, &"Label")
	theme.set_font_size(&"font_size", role, font_size)
	theme.set_color(&"font_color", role, color)
	theme.set_font(&"font", role, font)
