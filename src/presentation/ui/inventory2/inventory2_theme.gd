class_name Inventory2Theme
extends RefCounted
## O estilo das telas de gestão em um lugar: a direção R3 "Clareira" que Arthur escolheu em 11/12/2026 (capa azul-esverdeada, páginas claras, linhas finas, cantos arredondados e botão principal coral), sobre a mesma organização do "Livro do mercador". Fontes em `assets/ui/` (registro em `docs/uxui/MANIFESTO_LICENCAS_UI.md`). Inventário e Oficina usam este arquivo.

## Papéis de rótulo, de botão e de painel (`theme_type_variation`).
const WINDOW: StringName = &"Inv2Window"
const COVER: StringName = &"Inv2Cover"
const PAGE: StringName = &"Inv2Page"
const INSET: StringName = &"Inv2Inset"
const PILL: StringName = &"Inv2Pill"
const KEYCAP: StringName = &"Inv2KeyCap"
## Só do livro (inventário): a janela e a capa começam abaixo do alto do controle, para os marcadores saltarem para fora como na maquete R3.
const BOOK_WINDOW: StringName = &"Inv2BookWindow"
const BOOK_COVER: StringName = &"Inv2BookCover"
## Rótulos: o título de página, o nome do item, o texto pequeno e o apagado, o aviso, o dourado das moedas, o estado em destaque, o nome de uma linha chave/valor, o valor dela, a legenda, o título de grupo e o texto sobre a capa.
const TITLE: StringName = &"Inv2Title"
## O título das páginas do livro, maior que os títulos das outras telas.
const BOOK_TITLE: StringName = &"Inv2BookTitle"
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
## O ✕ do alto do livro.
const CLOSE_MARK: StringName = &"Inv2CloseMark"

const FONT_TITLE_PATH: String = "res://assets/ui/fontes/Lora-wght.ttf"
const FONT_TEXT_PATH: String = "res://assets/ui/fontes/Figtree-wght.ttf"
## O texto apagado e as dicas: a mesma letra do texto (a R3 não usa itálico).
const FONT_SOFT_PATH: String = FONT_TEXT_PATH
const WEIGHT_TITLE: int = 600
const WEIGHT_TEXT: int = 500
const WEIGHT_BOLD: int = 700

## Cores [HIP] da maquete R3 aprovada.
const COLOR_TEXT: Color = Color("2b2b35")
const COLOR_TITLE: Color = Color("245e66")
const COLOR_MUTED: Color = Color("656270")
const COLOR_BORDER: Color = Color("d9d0bd")
## Os enfeites finos (filetes, cantoneiras, pontilhado) e a sombra sob a personagem.
const COLOR_ORNAMENT: Color = Color("e6ddcb")
const COLOR_FIGURE_SHADOW: Color = Color(0.27, 0.18, 0.08, 0.18)
const COLOR_ACCENT: Color = Color("2e7d73")
const COLOR_CREAM: Color = Color("f4fbf8")
const COLOR_TRIM: Color = Color("f6c9a8")
const COLOR_WARN: Color = Color("bf3b30")
## O aviso de perto do limite (a barra de peso).
const COLOR_AMBER: Color = Color("c9820f")
const COLOR_GOLD: Color = Color("9a610b")
## A página (a superfície onde se lê), o tom mais fundo dela e a beirada que dá a pilha de folhas; a capa, a faixa clara e o filete dela, a lombada e o véu sobre o mundo.
const COLOR_WINDOW: Color = Color("fffdf7")
const COLOR_BACK: Color = Color("efe8da")
## A parte vazia da barra de peso: mais escura que a linha comum, para aparecer sobre o rodapé.
const COLOR_TRACK: Color = Color("d2c8b2")
const COLOR_PANEL: Color = COLOR_WINDOW
const COLOR_PAGE_EDGE: Color = Color("e0d7c2")
const COLOR_COVER: Color = Color("3a808a")
const COLOR_COVER_BAND: Color = Color("4f929a")
const COLOR_COVER_EDGE: Color = Color("cfe9e2")
const COLOR_SPINE: Color = Color("2a5c64")
const COLOR_VEIL: Color = Color(0.07, 0.094, 0.07, 0.42)
const COLOR_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.45)
## A sombra curta de um quadro sob o mouse ou escolhido: dá a impressão de que ele se levanta.
const COLOR_LIFT: Color = Color(0.16, 0.12, 0.06, 0.18)
const COLOR_BUTTON: Color = Color("ffffff")
const COLOR_HOVER: Color = Color("eef7f3")
const COLOR_SELECTED: Color = COLOR_ACCENT
## O botão principal: coral, com o "degrau" mais escuro embaixo que some quando apertado.
const COLOR_ACTION: Color = Color("d9694a")
const COLOR_ACTION_HOVER: Color = Color("e27a5b")
const COLOR_ACTION_PRESSED: Color = Color("c25638")
const COLOR_ACTION_LIP: Color = Color("a2442b")
const COLOR_DISABLED_FILL: Color = Color("ebe6da")
const COLOR_DISABLED: Color = Color("6b6773")
const COLOR_PLATE: Color = Color("f6f2e7")
const COLOR_TILE: Color = Color("ffffff")
const COLOR_TILE_SELECTED: Color = Color("e6f3ef")
const COLOR_BOOKMARK: Color = Color("efe8da")
const COLOR_MODE: Color = Color("245560")
const COLOR_MODE_HOVER: Color = Color("2f6b74")
## A película que o foco do teclado põe sobre o botão: esverdeada nos botões claros, clara nos escuros. Com a borda, o foco se vê também no botão escolhido.
const COLOR_FOCUS_TINT: Color = Color(0.18, 0.49, 0.45, 0.16)
const COLOR_FOCUS_LIGHT: Color = Color(1.0, 1.0, 1.0, 0.28)
## A cor do losango de cada raridade; a que ainda não tem cor própria cai na comum.
const COLOR_RARITY_COMMON: Color = Color("656270")
const COLOR_RARITY_RARE: Color = Color("2d5a8e")
const RARITY_COLORS: Dictionary[String, Color] = {"common": COLOR_RARITY_COMMON, "rare": COLOR_RARITY_RARE}
## A cor do número de qualidade por faixa (`data/character/quality_tiers.json`).
const COLOR_TIER_COMMON: Color = Color("656270")
const COLOR_TIER_WELL_MADE: Color = Color("2e7d4f")
const COLOR_TIER_EXCELLENT: Color = Color("9a610b")
const TIER_COLORS: Dictionary[String, Color] = {"common": COLOR_TIER_COMMON, "well_made": COLOR_TIER_WELL_MADE, "excellent": COLOR_TIER_EXCELLENT}

## Lora e Figtree são mais largas que as letras anteriores: os corpos são um ponto menores.
const FONT_TITLE: int = 23
## O título das páginas do livro: os 30 px da maquete (1280 de largura) na área virtual de 1152.
const FONT_BOOK_TITLE: int = 27
## Quanto a capa do livro começa abaixo do alto da janela.
const BOOK_TAB_OVERHANG_PX: int = 18
const FONT_HEADING: int = 18
const FONT_BODY: int = 14
const FONT_SMALL: int = 12
## Os títulos das colunas da lista: com um ponto a mais, "Durab." e "Peso" não cabiam na largura da coluna.
const FONT_COLUMN: int = 13
const FONT_STAMP: int = 19
const MARGIN_PX: int = 8
const SEPARATION_PX: int = 6
const TIGHT_PX: int = 4
## Cantos arredondados: raio de botão, de painel e de janela, e os segmentos de cada curva.
const RADIUS_PX: int = 9
const PANEL_RADIUS_PX: int = 11
const WINDOW_RADIUS_PX: int = 24
const CORNER_DETAIL: int = 8
const WINDOW_BORDER_PX: int = 3
const COVER_EDGE_PX: int = 2
const PAGE_EDGE_PX: int = 3
const SHADOW_SIZE_PX: int = 18
const SHADOW_OFFSET: Vector2 = Vector2(0.0, 10.0)
const LIFT_SIZE_PX: int = 5
const LIFT_OFFSET: Vector2 = Vector2(0.0, 2.0)
const BUTTON_PADDING_PX: int = 4
## A borda de um botão marcado ou com o foco é mais grossa que a de repouso.
const SELECTED_BORDER_PX: int = 2
## A altura do degrau do botão principal e quanto o texto desce quando ele é apertado.
const LIP_PX: int = 3
const PRESS_PX: int = 2
## A folga (px) do conteúdo dentro de uma página.
const PAGE_PADDING_X_PX: int = 16
const PAGE_PADDING_Y_PX: int = 10
const PILL_RADIUS_PX: int = 9
const PILL_PADDING_X_PX: int = 8
const PILL_PADDING_Y_PX: int = 1
const KEYCAP_PADDING_X_PX: int = 6
## Raio grande o bastante para a caixa de busca virar uma cápsula.
const CAPSULE_RADIUS_PX: int = 64


static func build() -> Theme:
	var theme: Theme = Theme.new()
	var text_font: Font = _font(FONT_TEXT_PATH, WEIGHT_TEXT)
	var bold_font: Font = _font(FONT_TEXT_PATH, WEIGHT_BOLD)
	var soft_font: Font = _font(FONT_SOFT_PATH, WEIGHT_TEXT)
	var title_font: Font = _font(FONT_TITLE_PATH, WEIGHT_TITLE)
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
	_label_role(theme, BOOK_TITLE, FONT_BOOK_TITLE, COLOR_TITLE, title_font)
	_label_role(theme, HEADING, FONT_HEADING, COLOR_TEXT, title_font)
	_label_role(theme, SMALL, FONT_SMALL, COLOR_TEXT, text_font)
	_label_role(theme, MUTED, FONT_SMALL, COLOR_MUTED, soft_font)
	_label_role(theme, WARN, FONT_BODY, COLOR_WARN, bold_font)
	_label_role(theme, WARN_SMALL, FONT_SMALL, COLOR_WARN, bold_font)
	_label_role(theme, GOLD, FONT_BODY, COLOR_GOLD, bold_font)
	_label_role(theme, ACCENT_TEXT, FONT_BODY, COLOR_ACCENT, soft_font)
	_label_role(theme, KEY, FONT_BODY, COLOR_MUTED, text_font)
	_label_role(theme, VALUE, FONT_BODY, COLOR_TEXT, bold_font)
	_label_role(theme, CAPTION, FONT_BODY, COLOR_TEXT, title_font)
	_label_role(theme, GROUP, FONT_BODY, COLOR_ACCENT, title_font)
	_label_role(theme, ON_COVER, FONT_SMALL, COLOR_CREAM, soft_font)
	_label_role(theme, STAMP, FONT_STAMP, COLOR_WARN, title_font)
	theme.set_stylebox(&"normal", STAMP, _stamp_box())
	_style_buttons(theme, text_font, bold_font, soft_font, title_font)
	_style_inputs(theme, soft_font)
	_style_tooltips(theme, text_font)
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


## A janela é a capa (faixa clara na beirada e sombra sobre o mundo), a capa por dentro leva o filete, e as páginas são folhas claras com a beirada de baixo.
static func _style_panels(theme: Theme) -> void:
	theme.set_stylebox(&"panel", &"PanelContainer", _box(COLOR_PANEL, COLOR_BORDER, 0, PANEL_RADIUS_PX))
	theme.set_type_variation(WINDOW, &"PanelContainer")
	var window: StyleBoxFlat = _box(COLOR_COVER, COLOR_COVER_BAND, WINDOW_BORDER_PX, WINDOW_RADIUS_PX)
	window.set_border_width_all(WINDOW_BORDER_PX)
	window.shadow_color = COLOR_SHADOW
	window.shadow_size = SHADOW_SIZE_PX
	window.shadow_offset = SHADOW_OFFSET
	theme.set_stylebox(&"panel", WINDOW, window)
	theme.set_type_variation(COVER, &"PanelContainer")
	var cover: StyleBoxFlat = _box(COLOR_COVER, COLOR_COVER_EDGE, 0, WINDOW_RADIUS_PX - WINDOW_BORDER_PX)
	cover.set_border_width_all(COVER_EDGE_PX)
	theme.set_stylebox(&"panel", COVER, cover)
	for pair: Array in [[BOOK_WINDOW, window], [BOOK_COVER, cover]]:
		theme.set_type_variation(pair[0], &"PanelContainer")
		var lowered: StyleBoxFlat = (pair[1] as StyleBoxFlat).duplicate() as StyleBoxFlat
		lowered.expand_margin_top = -BOOK_TAB_OVERHANG_PX
		theme.set_stylebox(&"panel", pair[0], lowered)
	theme.set_type_variation(PAGE, &"PanelContainer")
	var page: StyleBoxFlat = _box(COLOR_WINDOW, COLOR_PAGE_EDGE, 0, PANEL_RADIUS_PX)
	page.set_border_width_all(0)
	page.border_width_bottom = PAGE_EDGE_PX
	page.content_margin_left = PAGE_PADDING_X_PX
	page.content_margin_right = PAGE_PADDING_X_PX
	page.content_margin_top = PAGE_PADDING_Y_PX
	page.content_margin_bottom = PAGE_PADDING_Y_PX
	theme.set_stylebox(&"panel", PAGE, page)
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
	theme.set_stylebox(&"panel", &"TooltipPanel", _box(COLOR_BUTTON, COLOR_BORDER, BUTTON_PADDING_PX))
	theme.set_color(&"font_color", &"TooltipLabel", COLOR_TEXT)


static func _style_buttons(theme: Theme, text_font: Font, bold_font: Font, soft_font: Font, title_font: Font) -> void:
	for type: StringName in [&"Button", &"OptionButton"]:
		_style_button(theme, type, COLOR_BUTTON, COLOR_HOVER, COLOR_SELECTED, COLOR_TEXT, COLOR_CREAM)
	for role: StringName in [SLOT, TILE, ROW, COLUMN_HEAD, BOOKMARK, MODE, PRIMARY]:
		theme.set_type_variation(role, &"Button")
	_style_button(theme, SLOT, COLOR_PLATE, COLOR_HOVER, COLOR_TILE_SELECTED, COLOR_TEXT, COLOR_TEXT)
	_style_button(theme, TILE, COLOR_TILE, COLOR_HOVER, COLOR_TILE_SELECTED, COLOR_TEXT, COLOR_TEXT)
	for role: StringName in [SLOT, TILE]:
		for state: StringName in [&"hover", &"pressed", &"hover_pressed"]:
			_lift(theme.get_stylebox(state, role) as StyleBoxFlat)
	_style_button(theme, ROW, COLOR_WINDOW, COLOR_HOVER, COLOR_TILE_SELECTED, COLOR_TEXT, COLOR_TEXT)
	for state: StringName in [&"normal", &"disabled"]:
		var row: StyleBoxFlat = theme.get_stylebox(state, ROW) as StyleBoxFlat
		row.bg_color = Color(COLOR_WINDOW, 0.0)
		row.set_border_width_all(0)
		row.set_corner_radius_all(0)
		row.border_width_bottom = 1
	_style_button(theme, COLUMN_HEAD, Color(COLOR_WINDOW, 0.0), COLOR_HOVER, Color(COLOR_WINDOW, 0.0), COLOR_TEXT, COLOR_ACCENT)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var head: StyleBoxFlat = theme.get_stylebox(state, COLUMN_HEAD) as StyleBoxFlat
		var is_sorted: bool = state in [&"pressed", &"hover_pressed"]
		head.set_border_width_all(0)
		head.set_corner_radius_all(0)
		head.border_width_bottom = SELECTED_BORDER_PX + 1 if is_sorted else SELECTED_BORDER_PX
		head.border_color = COLOR_ACCENT if is_sorted else COLOR_BORDER
	theme.set_font(&"font", COLUMN_HEAD, title_font)
	theme.set_font_size(&"font_size", COLUMN_HEAD, FONT_COLUMN)
	_style_button(theme, BOOKMARK, COLOR_BOOKMARK, COLOR_HOVER, COLOR_SELECTED, COLOR_TEXT, COLOR_CREAM)
	theme.set_font(&"font", BOOKMARK, bold_font)
	_style_button(theme, MODE, COLOR_MODE, COLOR_MODE_HOVER, COLOR_TRIM, COLOR_CREAM, COLOR_TEXT)
	var mode_focus: StyleBoxFlat = theme.get_stylebox(&"focus", MODE) as StyleBoxFlat
	mode_focus.border_color = COLOR_CREAM
	mode_focus.bg_color = COLOR_FOCUS_LIGHT
	theme.set_font(&"font", MODE, title_font)
	theme.set_font_size(&"font_size", MODE, FONT_BODY + 1)
	for role: StringName in [BOOKMARK, MODE]:
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
			_tab(theme.get_stylebox(state, role) as StyleBoxFlat)
	for role: StringName in [SLOT, TILE, ROW]:
		theme.set_font(&"font", role, text_font)
		theme.set_font_size(&"font_size", role, FONT_SMALL)
	theme.set_font(&"font", SLOT, soft_font)
	# A casa sem uso é só o tracejado (desenhado pela própria casa), sem fundo.
	var unused: StyleBoxFlat = theme.get_stylebox(&"disabled", SLOT) as StyleBoxFlat
	unused.draw_center = false
	unused.set_border_width_all(0)
	# Menos folga: na janela mínima a placa é pequena e o texto não pode alargá-la além de um quadrado.
	unused.set_content_margin_all(TIGHT_PX / 2.0)
	_style_primary(theme, title_font)
	_style_close_mark(theme)


## Um botão: repouso, mouse em cima, marcado (borda de destaque), desligado e o foco (borda na cor do texto e película), com a cor da letra de cada estado.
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


## O botão principal (Equipar, Fabricar): coral com o degrau embaixo; apertado o degrau some e o texto desce; com o foco ganha um anel na cor do texto e uma película clara; desligado fica apagado.
static func _style_primary(theme: Theme, title_font: Font) -> void:
	var fills: Dictionary[StringName, Color] = {&"normal": COLOR_ACTION, &"hover": COLOR_ACTION_HOVER, &"pressed": COLOR_ACTION_PRESSED, &"hover_pressed": COLOR_ACTION_PRESSED, &"disabled": COLOR_DISABLED_FILL, &"focus": COLOR_FOCUS_LIGHT}
	for state: StringName in fills:
		var box: StyleBoxFlat = _box(fills[state], COLOR_ACTION_LIP, BUTTON_PADDING_PX)
		box.set_border_width_all(0)
		match state:
			&"normal", &"hover":
				box.border_width_bottom = LIP_PX
			&"pressed", &"hover_pressed":
				box.content_margin_top = BUTTON_PADDING_PX + PRESS_PX
				box.content_margin_bottom = BUTTON_PADDING_PX - PRESS_PX
			&"focus":
				box.set_border_width_all(SELECTED_BORDER_PX)
				box.border_color = COLOR_TEXT
		theme.set_stylebox(state, PRIMARY, box)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		theme.set_color(color_name, PRIMARY, Color.WHITE)
	theme.set_color(&"font_disabled_color", PRIMARY, COLOR_DISABLED)
	theme.set_font(&"font", PRIMARY, title_font)
	theme.set_font_size(&"font_size", PRIMARY, FONT_BODY + 2)


## O ✕ do alto do livro: na cor do destaque, com o filete creme, como na maquete. Não recebe o foco do teclado.
static func _style_close_mark(theme: Theme) -> void:
	theme.set_type_variation(CLOSE_MARK, &"Button")
	var fills: Dictionary[StringName, Color] = {&"normal": COLOR_ACCENT, &"hover": COLOR_ACCENT.lightened(0.14), &"pressed": COLOR_MODE, &"hover_pressed": COLOR_MODE}
	for state: StringName in fills:
		theme.set_stylebox(state, CLOSE_MARK, _box(fills[state], COLOR_TRIM, BUTTON_PADDING_PX, PANEL_RADIUS_PX))


## A busca (uma cápsula branca) e a barra de rolagem.
static func _style_inputs(theme: Theme, soft_font: Font) -> void:
	theme.set_color(&"font_color", &"LineEdit", COLOR_TEXT)
	theme.set_color(&"font_placeholder_color", &"LineEdit", COLOR_MUTED)
	theme.set_color(&"caret_color", &"LineEdit", COLOR_TEXT)
	theme.set_font(&"font", &"LineEdit", soft_font)
	var line: StyleBoxFlat = _box(COLOR_BUTTON, COLOR_BORDER, BUTTON_PADDING_PX, CAPSULE_RADIUS_PX)
	line.content_margin_left = MARGIN_PX + TIGHT_PX
	line.content_margin_right = MARGIN_PX + TIGHT_PX
	theme.set_stylebox(&"normal", &"LineEdit", line)
	var focus: StyleBoxFlat = _box(Color.TRANSPARENT, COLOR_ACCENT, BUTTON_PADDING_PX, CAPSULE_RADIUS_PX)
	focus.set_border_width_all(SELECTED_BORDER_PX)
	theme.set_stylebox(&"focus", &"LineEdit", focus)
	for part: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		var grabber: StyleBoxFlat = _box(COLOR_BORDER, COLOR_BORDER, 3)
		theme.set_stylebox(part, &"VScrollBar", grabber)
	theme.set_stylebox(&"scroll", &"VScrollBar", _box(Color(COLOR_BORDER, 0.35), Color(COLOR_BORDER, 0.0), 3))


## A pílula e a tecla das dicas: fundo mais fundo que a página, moldura fina e pouca folga.
static func _tag_box(border: Color, padding_x: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(COLOR_BACK, border, 0, PILL_RADIUS_PX)
	box.content_margin_left = padding_x
	box.content_margin_right = padding_x
	box.content_margin_top = PILL_PADDING_Y_PX
	box.content_margin_bottom = PILL_PADDING_Y_PX
	return box


## O carimbo da ficha ("Em uso", "Quebrada"): moldura vermelha sobre a página.
static func _stamp_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(Color(COLOR_WINDOW, 0.92), COLOR_WARN, PILL_PADDING_Y_PX, PANEL_RADIUS_PX)
	box.set_border_width_all(SELECTED_BORDER_PX)
	box.content_margin_left = PILL_PADDING_X_PX + 2
	box.content_margin_right = PILL_PADDING_X_PX + 2
	return box


## A sombra curta de um quadro que se levanta.
static func _lift(box: StyleBoxFlat) -> void:
	box.shadow_color = COLOR_LIFT
	box.shadow_size = LIFT_SIZE_PX
	box.shadow_offset = LIFT_OFFSET


## Aba: arredondada só em cima.
static func _tab(box: StyleBoxFlat) -> void:
	box.corner_radius_bottom_left = 0
	box.corner_radius_bottom_right = 0


## A dica ao pousar o ponteiro: o mesmo papel claro e a mesma letra, no lugar do balão escuro do motor.
static func _style_tooltips(theme: Theme, text_font: Font) -> void:
	theme.set_stylebox(&"panel", &"TooltipPanel", _box(COLOR_WINDOW, COLOR_BORDER, MARGIN_PX))
	theme.set_font(&"font", &"TooltipLabel", text_font)
	theme.set_font_size(&"font_size", &"TooltipLabel", FONT_SMALL)
	theme.set_color(&"font_color", &"TooltipLabel", COLOR_TEXT)


static func _box(fill: Color, border: Color, padding: int, radius: int = RADIUS_PX) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.corner_detail = CORNER_DETAIL
	box.set_content_margin_all(padding)
	return box


static func _label_role(theme: Theme, role: StringName, font_size: int, color: Color, font: Font) -> void:
	theme.set_type_variation(role, &"Label")
	theme.set_font_size(&"font_size", role, font_size)
	theme.set_color(&"font_color", role, color)
	theme.set_font(&"font", role, font)
