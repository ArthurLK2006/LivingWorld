class_name Inventory2Chrome
extends RefCounted
## A MOLDURA do estilo B (`docs/uxui/DIRECAO_VISUAL_B.md`), a mesma do inventário, como peça comum das telas de estação (oficina e mercado): o véu, a janela com a capa verde-azulada, a barra de cima (a marca, uma cápsula no meio, as moedas e o ✕), a placa com o título e o corpo, onde entram as páginas de creme com faixa-título. Só cria nós, dá nomes e papéis de tema; não escreve texto, não lê a ponte e não decide nada.
## As medidas são as do inventário (conferidas na imagem de Arthur). O inventário ainda monta a sua; passa a usar esta numa troca à parte, conferida pela árvore de controles. O `prefix` põe nos nomes dos nós a marca de cada tela, para duas telas na mesma cena não repetirem nome.

const COVER_MARGIN_PX: int = 10
const PAGE_GAP_PX: int = 12
const HEADER_GAP_PX: int = 6
const NAV_ICON_PX: float = 17.0
const CHIP_PAD_PX: int = 8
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

var back: ColorRect
var window: PanelContainer
var brand: Inventory2Brand
## A cápsula verde-azulada do meio da barra e a linha dentro dela, onde cada tela põe as abas (`add_tab`) ou um aviso fixo (`add_chip`).
var capsule: PanelContainer
var capsule_line: HBoxContainer
## As moedas do alto: só existem com `with_purse`.
var purse: PanelContainer
var coins: Label
## O ✕ redondo do alto: é o botão de fechar da tela.
var close_button: Button
var plaque_title: Label
var column: VBoxContainer
## Onde entram as páginas (`add_page`).
var body: HBoxContainer
var _prefix: String = ""


## O véu escurece o mundo (que continua visível) e segura o mouse; a janela fica por cima, no retângulo de `Inventory2Window` (`fit_window`).
func build(parent: Control, prefix: String, with_purse: bool) -> void:
	_prefix = prefix
	back = Inventory2Nodes.add(parent, ColorRect.new(), prefix + "Back") as ColorRect
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.color = Inventory2ThemeB.COLOR_VEIL
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	window = Inventory2Nodes.add(parent, PanelContainer.new(), prefix + "Window") as PanelContainer
	window.theme_type_variation = Inventory2Theme.BOOK_WINDOW
	var cover: PanelContainer = Inventory2Nodes.add(window, PanelContainer.new(), prefix + "Cover") as PanelContainer
	cover.theme_type_variation = Inventory2Theme.BOOK_COVER
	var margin: MarginContainer = Inventory2Nodes.add(cover, MarginContainer.new(), prefix + "Margin") as MarginContainer
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, COVER_MARGIN_PX)
	column = Inventory2Nodes.add(margin, VBoxContainer.new(), prefix + "Column") as VBoxContainer
	_build_header(with_purse)
	_build_plaque()
	body = Inventory2Nodes.add(column, HBoxContainer.new(), prefix + "Body") as HBoxContainer
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", PAGE_GAP_PX)


## Põe a janela no retângulo que a tela de `viewport` px pede. O retângulo vai nas MARGENS (offsets) e não em `position` e `size`: o `size` é limitado ao mínimo do conteúdo.
func fit_window(viewport: Vector2) -> void:
	var rect: Rect2 = Inventory2Window.rect_for(viewport)
	window.offset_left = rect.position.x
	window.offset_top = rect.position.y
	window.offset_right = rect.end.x
	window.offset_bottom = rect.end.y


## Uma aba na cápsula, ao modo das do inventário: botão de alternar com a figura à esquerda; o texto quem põe é a tela.
func add_tab(node_name: String, glyph: String) -> Button:
	var button: Button = Inventory2Nodes.add(capsule_line, Button.new(), node_name) as Button
	button.theme_type_variation = Inventory2ThemeB.NAV_TAB
	button.toggle_mode = true
	Inventory2Glyphs.put_icon(button, glyph, NAV_ICON_PX)
	return button


## Um aviso fixo na cápsula (figura e texto, sem clique), para a tela que não tem abas. Devolve o rótulo; o texto quem põe é a tela.
func add_chip(node_name: String, glyph: String) -> Label:
	var margin: MarginContainer = Inventory2Nodes.add(capsule_line, MarginContainer.new(), node_name + "Margin") as MarginContainer
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, CHIP_PAD_PX)
	var line: HBoxContainer = Inventory2Nodes.add(margin, HBoxContainer.new(), node_name + "Line") as HBoxContainer
	line.add_theme_constant_override(&"separation", HEADER_GAP_PX)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Inventory2Nodes.icon(line, node_name + "Icon", glyph, NAV_ICON_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label: Label = Inventory2Nodes.label(line, node_name, Inventory2ThemeB.NAV_TEXT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


## Uma página de creme com os cantos de cobre no corpo; as páginas dividem a largura pela razão dada. Devolve a coluna de dentro.
func add_page(node_name: String, stretch: float) -> VBoxContainer:
	var page: PanelContainer = Inventory2Nodes.add(body, PanelContainer.new(), node_name) as PanelContainer
	page.theme_type_variation = Inventory2Theme.PAGE
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_stretch_ratio = stretch
	page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	page.draw.connect(Inventory2Ornaments.brackets.bind(page))
	return Inventory2Nodes.add(page, VBoxContainer.new(), node_name + "Column") as VBoxContainer


## A faixa-título: o fundo vetorial, o emblema à esquerda e o título. Devolve o rótulo do título (a faixa é o pai do pai dele: `banner_of`).
static func banner(parent: Node, node_name: String, glyph: String, title_name: String) -> Label:
	var made: Inventory2Backdrop = Inventory2Nodes.add(parent, Inventory2Backdrop.new("banner"), node_name) as Inventory2Backdrop
	made.set_margins(BANNER_BADGE_X_PX, 1, BANNER_TAIL_PX, 3)
	made.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.custom_minimum_size = Vector2(0.0, BANNER_HEIGHT_PX)
	var line: HBoxContainer = Inventory2Nodes.add(made, HBoxContainer.new(), node_name + "Line") as HBoxContainer
	line.add_theme_constant_override(&"separation", BANNER_GAP_PX)
	Inventory2Nodes.icon(line, node_name + "Badge", glyph, BANNER_BADGE_PX).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title: Label = Inventory2Nodes.label(line, title_name, Inventory2ThemeB.BANNER_TITLE)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return title


static func banner_of(title: Label) -> Control:
	return title.get_parent().get_parent() as Control


## Um espaço que se estica, para empurrar o que vem depois.
static func gap(parent: Node, node_name: String) -> Control:
	var made: Control = Inventory2Nodes.add(parent, Control.new(), node_name) as Control
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


func _build_header(with_purse: bool) -> void:
	var header: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), _prefix + "Header") as HBoxContainer
	header.add_theme_constant_override(&"separation", HEADER_GAP_PX)
	brand = Inventory2Nodes.add(header, Inventory2Brand.new(), _prefix + "Brand") as Inventory2Brand
	gap(header, _prefix + "HeaderGapLeft")
	capsule = Inventory2Nodes.add(header, PanelContainer.new(), _prefix + "Nav") as PanelContainer
	capsule.theme_type_variation = Inventory2ThemeB.NAV
	capsule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	capsule_line = Inventory2Nodes.add(capsule, HBoxContainer.new(), _prefix + "NavTabs") as HBoxContainer
	capsule_line.add_theme_constant_override(&"separation", 0)
	gap(header, _prefix + "HeaderGapRight")
	if with_purse:
		purse = Inventory2Nodes.add(header, PanelContainer.new(), _prefix + "TopPurse") as PanelContainer
		purse.theme_type_variation = Inventory2ThemeB.NAV
		purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pocket: HBoxContainer = Inventory2Nodes.add(purse, HBoxContainer.new(), _prefix + "TopPurseLine") as HBoxContainer
		pocket.add_theme_constant_override(&"separation", HEADER_GAP_PX)
		var coin: Inventory2Icon = Inventory2Nodes.icon(pocket, _prefix + "TopCoin", Inventory2Icon.COIN, PURSE_COIN_PX)
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		coins = Inventory2Nodes.label(pocket, _prefix + "TopCoins", Inventory2ThemeB.NAV_TEXT)
	# O ✕ é desenhado, não escrito: não depende de a fonte ter o glifo.
	close_button = Inventory2Nodes.add(header, Button.new(), _prefix + "Close") as Button
	close_button.theme_type_variation = Inventory2Theme.CLOSE_MARK
	close_button.custom_minimum_size = Vector2(CLOSE_BUTTON_PX, CLOSE_BUTTON_PX)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Inventory2Nodes.icon(close_button, _prefix + "CloseIcon", Inventory2Icon.CLOSE, CLOSE_ICON_PX).set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


## A placa de madeira com o título da tela, no meio, sob a barra.
func _build_plaque() -> void:
	var row: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), _prefix + "PlaqueRow") as HBoxContainer
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var plaque: Inventory2Backdrop = Inventory2Nodes.add(row, Inventory2Backdrop.new("plaque"), _prefix + "Plaque") as Inventory2Backdrop
	plaque.set_margins(PLAQUE_SIDE_PX, 2, PLAQUE_SIDE_PX, 4)
	plaque.custom_minimum_size = Vector2(0.0, PLAQUE_HEIGHT_PX)
	plaque_title = Inventory2Nodes.label(plaque, _prefix + "PlaqueTitle", Inventory2ThemeB.PLAQUE_TITLE)
	plaque_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plaque_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
