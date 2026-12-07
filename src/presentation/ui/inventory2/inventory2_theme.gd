class_name Inventory2Theme
extends RefCounted
## O estilo do PROTÓTIPO do Inventário 2.0 em um lugar: painéis azul-petróleo (referência de Arthur). Os ícones têm a paleta deles (`Inventory2Icon`).

## Papéis de rótulo, de botão e de painel (`theme_type_variation`).
const WINDOW: StringName = &"Inv2Window"
const TITLE: StringName = &"Inv2Title"
const SMALL: StringName = &"Inv2Small"
const MUTED: StringName = &"Inv2Muted"
const WARN: StringName = &"Inv2Warn"
const SLOT: StringName = &"Inv2Slot"
const TAB_ICON: StringName = &"Inv2TabIcon"
## O painel escuro, mais fundo que a janela (o rodapé de peso e moedas), o rótulo dourado (as moedas) e o aviso pequeno em vermelho.
const INSET: StringName = &"Inv2Inset"
const GOLD: StringName = &"Inv2Gold"
const WARN_SMALL: StringName = &"Inv2WarnSmall"
## O cartão do item: o nome em destaque, o texto de estado na cor de destaque, o nome de uma linha chave/valor (apagado), a pílula da raridade e o botão principal.
const HEADING: StringName = &"Inv2Heading"
const ACCENT_TEXT: StringName = &"Inv2AccentText"
const KEY: StringName = &"Inv2Key"
const PILL: StringName = &"Inv2Pill"
const PRIMARY: StringName = &"Inv2Primary"
## A tecla das dicas do pé da janela: uma plaquinha com borda que leva o nome da tecla.
const KEYCAP: StringName = &"Inv2KeyCap"
## Cores e medidas [HIP] do protótipo.
const COLOR_BACK: Color = Color(0.020, 0.055, 0.072, 1.0)
## O véu sobre o mundo (o mundo continua visível) e a janela por cima dele, com sombra.
const COLOR_VEIL: Color = Color(0.016, 0.070, 0.102, 0.52)
const COLOR_WINDOW: Color = Color(0.031, 0.090, 0.114, 0.98)
const COLOR_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.55)
const COLOR_PANEL: Color = Color(0.050, 0.112, 0.140, 0.97)
const COLOR_BUTTON: Color = Color(0.070, 0.160, 0.195)
const COLOR_HOVER: Color = Color(0.095, 0.225, 0.265)
const COLOR_SELECTED: Color = Color(0.085, 0.320, 0.360)
## O botão principal com o mouse em cima: um pouco mais claro que o selecionado.
const COLOR_PRIMARY_HOVER: Color = Color(0.110, 0.400, 0.450)
const COLOR_DISABLED_FILL: Color = Color(0.055, 0.095, 0.112, 0.70)
## A película clara que o foco do teclado põe sobre o botão principal: a borda do foco sozinha quase não se distingue da de destaque que ele já tem, então o botão também clareia.
const COLOR_FOCUS_TINT: Color = Color(1.0, 1.0, 1.0, 0.14)
const COLOR_BORDER: Color = Color(0.160, 0.340, 0.390)
const COLOR_ACCENT: Color = Color(0.380, 0.870, 0.920)
const COLOR_TEXT: Color = Color(0.900, 0.940, 0.950)
const COLOR_MUTED: Color = Color(0.560, 0.670, 0.700)
const COLOR_DISABLED: Color = Color(0.380, 0.465, 0.495)
const COLOR_WARN: Color = Color(1.000, 0.420, 0.380)
## O âmbar do aviso de peso perto do limite e o dourado das moedas (o da moeda desenhada, `Inventory2Icon.COIN`).
const COLOR_AMBER: Color = Color(0.847, 0.635, 0.290)
const COLOR_GOLD: Color = Color(0.878, 0.690, 0.290)
## A cor do losango e da barra de qualidade de cada raridade; a que ainda não tem cor própria cai na comum.
const COLOR_RARITY_COMMON: Color = Color(0.624, 0.706, 0.737)
const COLOR_RARITY_RARE: Color = Color(0.380, 0.640, 1.000)
const RARITY_COLORS: Dictionary[String, Color] = {"common": COLOR_RARITY_COMMON, "rare": COLOR_RARITY_RARE}
const FONT_TITLE: int = 22
const FONT_HEADING: int = 18
const FONT_BODY: int = 14
const FONT_SMALL: int = 12
const MARGIN_PX: int = 8
const SEPARATION_PX: int = 6
const TIGHT_PX: int = 4
## Os cantos são CORTADOS (um segmento só por canto), o desenho facetado do jogo: raio de botão, de painel e de janela.
const RADIUS_PX: int = 6
const PANEL_RADIUS_PX: int = 10
const WINDOW_RADIUS_PX: int = 12
const CHAMFER_DETAIL: int = 1
const WINDOW_BORDER_PX: int = 2
const SHADOW_SIZE_PX: int = 16
const SHADOW_OFFSET: Vector2 = Vector2(0.0, 8.0)
const BUTTON_PADDING_PX: int = 5
## A borda de um botão marcado (aba, filtro, quadro escolhido) e a de um com o foco são mais grossas que a de repouso.
const SELECTED_BORDER_PX: int = 2
## Espaço à esquerda do texto de um slot e de uma aba com ícone, onde fica o ícone.
const SLOT_ICON_SPACE_PX: int = 40
const TAB_ICON_SPACE_PX: int = 28
## A pílula da raridade: o corte do canto e a folga do texto (px).
const PILL_RADIUS_PX: int = 8
const PILL_PADDING_X_PX: int = 8
const PILL_PADDING_Y_PX: int = 1
## A tecla das dicas: a folga dos lados (a de cima e de baixo é a da pílula).
const KEYCAP_PADDING_X_PX: int = 6


static func build() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font_size = FONT_BODY
	theme.set_stylebox(&"panel", &"PanelContainer", _box(COLOR_PANEL, COLOR_BORDER, 0, PANEL_RADIUS_PX))
	theme.set_type_variation(WINDOW, &"PanelContainer")
	theme.set_stylebox(&"panel", WINDOW, _window_box())
	for side: String in ["left", "top", "right", "bottom"]:
		theme.set_constant("margin_" + side, &"MarginContainer", MARGIN_PX)
	theme.set_constant(&"separation", &"VBoxContainer", TIGHT_PX)
	theme.set_constant(&"separation", &"HBoxContainer", SEPARATION_PX)
	for axis: StringName in [&"h_separation", &"v_separation"]:
		theme.set_constant(axis, &"HFlowContainer", SEPARATION_PX)
	theme.set_color(&"font_color", &"Label", COLOR_TEXT)
	_label_role(theme, TITLE, FONT_TITLE, COLOR_TEXT)
	_label_role(theme, SMALL, FONT_SMALL, COLOR_TEXT)
	_label_role(theme, MUTED, FONT_SMALL, COLOR_MUTED)
	_label_role(theme, WARN, FONT_BODY, COLOR_WARN)
	_label_role(theme, WARN_SMALL, FONT_SMALL, COLOR_WARN)
	_label_role(theme, GOLD, FONT_BODY, COLOR_GOLD)
	_label_role(theme, HEADING, FONT_HEADING, COLOR_TEXT)
	_label_role(theme, ACCENT_TEXT, FONT_BODY, COLOR_ACCENT)
	_label_role(theme, KEY, FONT_BODY, COLOR_MUTED)
	theme.set_type_variation(INSET, &"PanelContainer")
	theme.set_stylebox(&"panel", INSET, _box(COLOR_BACK, COLOR_BORDER, MARGIN_PX, PANEL_RADIUS_PX))
	theme.set_type_variation(PILL, &"PanelContainer")
	theme.set_stylebox(&"panel", PILL, _tag_box(COLOR_MUTED, PILL_PADDING_X_PX))
	theme.set_type_variation(KEYCAP, &"PanelContainer")
	theme.set_stylebox(&"panel", KEYCAP, _tag_box(COLOR_BORDER, KEYCAP_PADDING_X_PX))
	for type: StringName in [&"Button", &"OptionButton"]:
		_style_button(theme, type, BUTTON_PADDING_PX)
	theme.set_type_variation(SLOT, &"Button")
	_style_button(theme, SLOT, SLOT_ICON_SPACE_PX)
	theme.set_font_size(&"font_size", SLOT, FONT_SMALL)
	theme.set_type_variation(TAB_ICON, &"Button")
	_style_button(theme, TAB_ICON, TAB_ICON_SPACE_PX)
	theme.set_type_variation(PRIMARY, &"Button")
	_style_primary(theme)
	theme.set_color(&"font_color", &"LineEdit", COLOR_TEXT)
	theme.set_color(&"font_placeholder_color", &"LineEdit", COLOR_MUTED)
	theme.set_stylebox(&"normal", &"LineEdit", _box(COLOR_BACK, COLOR_BORDER, BUTTON_PADDING_PX))
	theme.set_stylebox(&"focus", &"LineEdit", _box(Color.TRANSPARENT, COLOR_ACCENT, BUTTON_PADDING_PX))
	return theme


## A cor da raridade (do losango e da barra de qualidade).
static func rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(rarity, COLOR_RARITY_COMMON)


## O botão escolhido tem fundo verde-azulado e borda de destaque; o foco do teclado é uma borda na cor do texto e uma película clara por cima: assim se vê o foco também no botão escolhido.
static func _style_button(theme: Theme, type: StringName, left_px: int) -> void:
	var fills: Dictionary[StringName, Color] = {&"normal": COLOR_BUTTON, &"hover": COLOR_HOVER, &"pressed": COLOR_SELECTED, &"hover_pressed": COLOR_SELECTED, &"disabled": COLOR_DISABLED_FILL, &"focus": COLOR_FOCUS_TINT}
	for state: StringName in fills:
		var marked: bool = state in [&"pressed", &"hover_pressed", &"focus"]
		var border: Color = COLOR_TEXT if state == &"focus" else (COLOR_ACCENT if marked else COLOR_BORDER)
		var box: StyleBoxFlat = _box(fills[state], border, BUTTON_PADDING_PX)
		box.content_margin_left = left_px
		if marked:
			box.set_border_width_all(SELECTED_BORDER_PX)
		theme.set_stylebox(state, type, box)
	theme.set_color(&"font_color", type, COLOR_TEXT)
	theme.set_color(&"font_pressed_color", type, COLOR_TEXT)
	theme.set_color(&"font_disabled_color", type, COLOR_DISABLED)


## O botão principal (Equipar, Desequipar): cheio na cor da seleção e com a borda de destaque; apertado escurece (o clique dá retorno); com o foco a borda é a do texto e uma película clara o clareia, para o foco se ver mesmo num botão que já é de destaque; desativado fica apagado.
static func _style_primary(theme: Theme) -> void:
	var fills: Dictionary[StringName, Color] = {&"normal": COLOR_SELECTED, &"hover": COLOR_PRIMARY_HOVER, &"pressed": COLOR_HOVER, &"hover_pressed": COLOR_HOVER, &"disabled": COLOR_DISABLED_FILL, &"focus": COLOR_FOCUS_TINT}
	for state: StringName in fills:
		var border: Color = COLOR_BORDER if state == &"disabled" else (COLOR_TEXT if state == &"focus" else COLOR_ACCENT)
		var box: StyleBoxFlat = _box(fills[state], border, BUTTON_PADDING_PX)
		if state != &"disabled":
			box.set_border_width_all(SELECTED_BORDER_PX)
		theme.set_stylebox(state, PRIMARY, box)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		theme.set_color(color_name, PRIMARY, COLOR_TEXT)
	theme.set_color(&"font_disabled_color", PRIMARY, COLOR_DISABLED)


## A pílula e a tecla das dicas: fundo escuro, moldura fina na cor dada, canto cortado e pouca folga em volta do texto.
static func _tag_box(border: Color, padding_x: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(COLOR_BACK, border, 0, PILL_RADIUS_PX)
	box.content_margin_left = padding_x
	box.content_margin_right = padding_x
	box.content_margin_top = PILL_PADDING_Y_PX
	box.content_margin_bottom = PILL_PADDING_Y_PX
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


## A janela: borda mais grossa e sombra, para se destacar do mundo escurecido.
static func _window_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(COLOR_WINDOW, COLOR_BORDER, 0, WINDOW_RADIUS_PX)
	box.set_border_width_all(WINDOW_BORDER_PX)
	box.shadow_color = COLOR_SHADOW
	box.shadow_size = SHADOW_SIZE_PX
	box.shadow_offset = SHADOW_OFFSET
	return box


static func _label_role(theme: Theme, role: StringName, font_size: int, color: Color) -> void:
	theme.set_type_variation(role, &"Label")
	theme.set_font_size(&"font_size", role, font_size)
	theme.set_color(&"font_color", role, color)
