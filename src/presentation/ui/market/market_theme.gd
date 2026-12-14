class_name MarketTheme
extends RefCounted
## TODO o estilo da tela de mercado, em UM lugar (LW-106d1; contrato em docs/modules/presentation.md, "Interface de mercado"): o visual R3 "Clareira" das telas de gestão (`Inventory2Theme`), na mesma disposição de antes (14/12/2026).
## Nenhum outro componente da tela define cor, fonte, margem ou StyleBox: os layouts só apontam o papel de cada nó pelas variações de tipo abaixo e a `MarketView` põe o `Theme` no `Control` raiz.

## Variações de tipo de `Label`: o PAPEL do nó, usado pelo layout em `theme_type_variation`. `VARIATIONS` lista todas (o `build` e os testes a percorrem).
const TITLE: StringName = &"MarketTitle"
const STATUS: StringName = &"MarketStatus"
const RESULT: StringName = &"MarketResult"
const HINT: StringName = &"MarketHint"
const VARIATIONS: Array[StringName] = [TITLE, STATUS, RESULT, HINT]
## Variação de `Button`: o botão coral das telas de gestão, para o que fecha um negócio (comprar, vender, aceitar, entregar).
const ACTION: StringName = Inventory2Theme.PRIMARY
const BUTTON_VARIATIONS: Array[StringName] = [ACTION]

## Cores: as do `Inventory2Theme`, com os nomes que a tela e os testes já usam.
const COLOR_PANEL: Color = Inventory2Theme.COLOR_WINDOW
const COLOR_FRAME: Color = Inventory2Theme.COLOR_COVER
const COLOR_TABLE: Color = Inventory2Theme.COLOR_TILE
const COLOR_HEADER: Color = Inventory2Theme.COLOR_BACK
const COLOR_BUTTON: Color = Inventory2Theme.COLOR_BUTTON
const COLOR_BUTTON_HOVER: Color = Inventory2Theme.COLOR_HOVER
const COLOR_BUTTON_PRESSED: Color = Inventory2Theme.COLOR_TILE_SELECTED
const COLOR_BUTTON_DISABLED: Color = Inventory2Theme.COLOR_DISABLED_FILL
const COLOR_BORDER: Color = Inventory2Theme.COLOR_BORDER
const COLOR_ACCENT: Color = Inventory2Theme.COLOR_ACCENT
const COLOR_SELECTION: Color = Inventory2Theme.COLOR_TILE_SELECTED
const COLOR_TEXT: Color = Inventory2Theme.COLOR_TEXT
const COLOR_TITLE: Color = Inventory2Theme.COLOR_TITLE
const COLOR_RESULT: Color = Inventory2Theme.COLOR_TITLE
const COLOR_MUTED: Color = Inventory2Theme.COLOR_MUTED
const COLOR_DISABLED: Color = Inventory2Theme.COLOR_DISABLED

## Tamanhos [HIP], em pixels: fontes, margem do painel, separação entre filhos, bordas, cantos, respiro interno dos botões e das células da tabela e separação entre as linhas.
const FONT_SIZE_TITLE: int = 23
const FONT_SIZE_BODY: int = 15
const FONT_SIZE_SMALL: int = 13
const MARGIN_PX: int = 16
const SEPARATION_PX: int = 8
const BORDER_PX: int = 1
const FOCUS_BORDER_PX: int = 2
const FRAME_BORDER_PX: int = 6
const CORNER_RADIUS_PX: int = Inventory2Theme.RADIUS_PX
const BUTTON_PADDING_PX: int = 8
const CELL_PADDING_PX: int = 3
const ROW_SEPARATION_PX: int = 1
const RESULT_PADDING_PX: int = 2


static func build() -> Theme:
	# Parte do tema das telas de gestão (letras, botão principal, rolagem, dica ao pousar) e ajusta o que o mercado tem de próprio.
	var theme: Theme = Inventory2Theme.build()
	var title_font: Font = theme.get_font(&"font", Inventory2Theme.TITLE)
	theme.default_font_size = FONT_SIZE_BODY
	theme.set_stylebox(&"panel", &"PanelContainer", _frame())
	for side: String in ["left", "top", "right", "bottom"]:
		theme.set_constant("margin_" + side, &"MarginContainer", MARGIN_PX)
		theme.set_constant("inner_item_margin_" + side, &"Tree", CELL_PADDING_PX)
	for box_type: StringName in [&"VBoxContainer", &"HBoxContainer"]:
		theme.set_constant(&"separation", box_type, SEPARATION_PX)
	theme.set_constant(&"v_separation", &"Tree", ROW_SEPARATION_PX)
	theme.set_font_size(&"font_size", &"Label", FONT_SIZE_BODY)
	theme.set_color(&"font_color", &"Label", COLOR_TEXT)
	theme.set_stylebox(&"normal", &"Label", StyleBoxEmpty.new())
	_label_role(theme, TITLE, FONT_SIZE_TITLE, COLOR_TITLE, title_font)
	_label_role(theme, STATUS, FONT_SIZE_BODY, COLOR_TEXT, theme.default_font)
	_label_role(theme, RESULT, FONT_SIZE_BODY, COLOR_RESULT, theme.default_font)
	# O fundo da linha de resultado tem a cor do painel: não aparece no uso comum e vira um realce rosado quando o matiz de perigo tinge o aviso.
	var result_box: StyleBoxFlat = _box(COLOR_PANEL, COLOR_PANEL, RESULT_PADDING_PX, 0)
	theme.set_stylebox(&"normal", RESULT, result_box)
	_label_role(theme, HINT, FONT_SIZE_SMALL, COLOR_MUTED, theme.default_font)
	_style_buttons(theme)
	_style_table(theme, title_font)
	_style_field(theme)
	return theme


static func _box(fill: Color, border: Color, padding: int, border_px: int = BORDER_PX) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_px)
	box.set_corner_radius_all(CORNER_RADIUS_PX)
	box.set_content_margin_all(padding)
	return box


## A moldura da janela: a capa azul-esverdeada em volta da página clara, com a sombra sobre o mundo.
static func _frame() -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(COLOR_PANEL, COLOR_FRAME, FRAME_BORDER_PX, FRAME_BORDER_PX)
	box.set_corner_radius_all(Inventory2Theme.WINDOW_RADIUS_PX)
	box.shadow_color = Inventory2Theme.COLOR_SHADOW
	box.shadow_size = Inventory2Theme.SHADOW_SIZE_PX
	box.shadow_offset = Inventory2Theme.SHADOW_OFFSET
	return box


static func _label_role(theme: Theme, role: StringName, font_size: int, color: Color, font: Font) -> void:
	theme.set_type_variation(role, &"Label")
	theme.set_font_size(&"font_size", role, font_size)
	theme.set_color(&"font_color", role, color)
	theme.set_font(&"font", role, font)


## O botão comum é claro; marcado (a aba escolhida) fica verde-claro com borda de destaque. O coral vem da variação `ACTION`, já no tema.
static func _style_buttons(theme: Theme) -> void:
	theme.set_font_size(&"font_size", &"Button", FONT_SIZE_BODY)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(color_name, &"Button", COLOR_TEXT)
	theme.set_color(&"font_disabled_color", &"Button", COLOR_DISABLED)
	theme.set_stylebox(&"normal", &"Button", _box(COLOR_BUTTON, COLOR_BORDER, BUTTON_PADDING_PX))
	theme.set_stylebox(&"hover", &"Button", _box(COLOR_BUTTON_HOVER, COLOR_ACCENT, BUTTON_PADDING_PX))
	var marked: StyleBoxFlat = _box(COLOR_BUTTON_PRESSED, COLOR_ACCENT, BUTTON_PADDING_PX, FOCUS_BORDER_PX)
	theme.set_stylebox(&"pressed", &"Button", marked)
	theme.set_stylebox(&"hover_pressed", &"Button", marked)
	theme.set_stylebox(&"disabled", &"Button", _box(COLOR_BUTTON_DISABLED, COLOR_BORDER, BUTTON_PADDING_PX))
	theme.set_stylebox(&"focus", &"Button", _box(Color.TRANSPARENT, COLOR_TEXT, BUTTON_PADDING_PX, FOCUS_BORDER_PX))


static func _style_table(theme: Theme, title_font: Font) -> void:
	theme.set_font_size(&"font_size", &"Tree", FONT_SIZE_BODY)
	theme.set_font(&"title_button_font", &"Tree", title_font)
	theme.set_font_size(&"title_button_font_size", &"Tree", FONT_SIZE_BODY)
	for color_name: StringName in [&"font_color", &"font_selected_color", &"font_hovered_color", &"font_hovered_selected_color"]:
		theme.set_color(color_name, &"Tree", COLOR_TEXT)
	theme.set_color(&"title_button_color", &"Tree", COLOR_TITLE)
	theme.set_color(&"guide_color", &"Tree", Color(COLOR_BORDER, 0.6))
	theme.set_stylebox(&"panel", &"Tree", _box(COLOR_TABLE, COLOR_BORDER, BORDER_PX))
	theme.set_stylebox(&"focus", &"Tree", _box(Color.TRANSPARENT, COLOR_ACCENT, BORDER_PX, FOCUS_BORDER_PX))
	theme.set_stylebox(&"cursor", &"Tree", _box(Color.TRANSPARENT, COLOR_ACCENT, 0, FOCUS_BORDER_PX))
	theme.set_stylebox(&"cursor_unfocused", &"Tree", _box(Color.TRANSPARENT, COLOR_BORDER, 0, FOCUS_BORDER_PX))
	for selected: StringName in [&"selected", &"selected_focus", &"hovered_selected", &"hovered_selected_focus"]:
		theme.set_stylebox(selected, &"Tree", _box(COLOR_SELECTION, COLOR_SELECTION, 0))
	theme.set_stylebox(&"hovered", &"Tree", _box(COLOR_BUTTON_HOVER, COLOR_BUTTON_HOVER, 0))
	for header: StringName in [&"title_button_normal", &"title_button_hover", &"title_button_pressed"]:
		theme.set_stylebox(header, &"Tree", _box(COLOR_HEADER, COLOR_BORDER, CELL_PADDING_PX))


## O campo de texto do `SpinBox` da quantidade é um `LineEdit`; as setas dele são imagens claras do motor e, no fundo claro, levam a cor do texto.
static func _style_field(theme: Theme) -> void:
	theme.set_color(&"font_color", &"LineEdit", COLOR_TEXT)
	theme.set_color(&"caret_color", &"LineEdit", COLOR_TEXT)
	theme.set_color(&"selection_color", &"LineEdit", COLOR_SELECTION)
	theme.set_stylebox(&"normal", &"LineEdit", _box(COLOR_TABLE, COLOR_BORDER, CELL_PADDING_PX))
	theme.set_stylebox(&"focus", &"LineEdit", _box(COLOR_TABLE, COLOR_ACCENT, CELL_PADDING_PX, FOCUS_BORDER_PX))
	for arrow: String in ["up", "down"]:
		theme.set_color(arrow + "_icon_modulate", &"SpinBox", COLOR_TEXT)
		theme.set_color(arrow + "_hover_icon_modulate", &"SpinBox", COLOR_ACCENT)
		theme.set_color(arrow + "_pressed_icon_modulate", &"SpinBox", COLOR_ACCENT)
		theme.set_color(arrow + "_disabled_icon_modulate", &"SpinBox", COLOR_DISABLED)
