class_name Workshop2Layout
extends WorkshopLayout
## Os nós da OFICINA no estilo B (`docs/uxui/DIRECAO_VISUAL_B.md`), sobre a moldura comum do inventário (`Inventory2Chrome`): a barra de cima com a habilidade da forja, a placa "Oficina", a página das receitas (casas em grade, com rolagem) e a do detalhe (com o botão Fabricar fixo no pé), a faixa do andamento e o pé (resultado e mochila). Preenche os mesmos campos da base, que a tela escreve; não escreve texto nem lê a ponte.
## A janela da moldura É o `panel` da base (a tela abre e fecha por ele); o véu atrás dela é aberto e fechado à parte (`show_veil`). A faixa do andamento é a `status` da base, com a barra, a frase e o tempo que a base já escreve.

const PREFIX: String = "Workshop"
const LIST_STRETCH: float = 0.5
const DETAIL_STRETCH: float = 0.5
const TILE_GAP_PX: int = 8
const FOOTER_GAP_PX: int = 2
const PACK_LINES: int = 2
## Duas linhas do texto pequeno (12 px): o rótulo cortado (`clip_text`) mede altura 1 sozinho, então a altura vem daqui.
const PACK_HEIGHT_PX: float = 32.0
const SKILL_GLYPH: String = "star"
const LIST_GLYPH: String = "book"
const DETAIL_GLYPH: String = "scroll"
const TILE_PREFIX: String = "WorkshopTile_"
const DETAIL_NAME: String = "WorkshopDetail"
const SCROLL_NAME: String = "WorkshopListScroll"

var chrome: Inventory2Chrome
## A cápsula da habilidade (a figura e o rótulo `skill`): a base esconde só o rótulo, e a tela esconde a cápsula junto.
var skill_chip: Control
var recipes_title: Label
var detail_title: Label
## As casas das receitas, uma ao lado da outra, quebrando a linha pela largura da página.
var tiles: HFlowContainer
var detail: Workshop2Detail
var strip: Workshop2Strip


func build(parent: Control) -> void:
	if parent == null:
		push_error("Workshop2Layout.build: raiz nula; esperado o Control raiz da tela.")
		return
	parent.theme = Inventory2ThemeB.build()
	chrome = Inventory2Chrome.new()
	chrome.build(parent, PREFIX, false)
	panel = chrome.window
	title = chrome.plaque_title
	title.name = TITLE_NAME
	close_button = chrome.close_button
	skill = chrome.add_chip(SKILL_NAME, SKILL_GLYPH)
	skill_chip = chrome.capsule_line.get_node(SKILL_NAME + "Margin") as Control
	_build_list(chrome.add_page("WorkshopListPage", LIST_STRETCH))
	_build_detail(chrome.add_page("WorkshopDetailPage", DETAIL_STRETCH))
	_build_strip(chrome.column)
	_build_footer(chrome.column)
	parent.resized.connect(_fit.bind(parent))
	_fit(parent)
	show_veil(false)
	panel.visible = false


## A casa da receita no fim da grade.
func add_tile(recipe_id: String) -> Workshop2Tile:
	var tile: Workshop2Tile = Inventory2Nodes.add(tiles, Workshop2Tile.new(), TILE_PREFIX + recipe_id) as Workshop2Tile
	return tile


## O véu que escurece o mundo atrás da janela.
func show_veil(is_shown: bool) -> void:
	chrome.back.visible = is_shown


func _build_list(page: VBoxContainer) -> void:
	recipes_title = Inventory2Chrome.banner(page, "WorkshopListBanner", LIST_GLYPH, "WorkshopListTitle")
	recipes = Inventory2Nodes.add(page, VBoxContainer.new(), RECIPES_NAME) as VBoxContainer
	recipes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll: ScrollContainer = Inventory2Nodes.add(recipes, ScrollContainer.new(), SCROLL_NAME) as ScrollContainer
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	tiles = Inventory2Nodes.add(scroll, HFlowContainer.new(), "WorkshopTiles") as HFlowContainer
	tiles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tiles.add_theme_constant_override(&"h_separation", TILE_GAP_PX)
	tiles.add_theme_constant_override(&"v_separation", TILE_GAP_PX)


func _build_detail(page: VBoxContainer) -> void:
	detail_title = Inventory2Chrome.banner(page, "WorkshopDetailBanner", DETAIL_GLYPH, "WorkshopDetailTitle")
	detail = Inventory2Nodes.add(page, Workshop2Detail.new(), DETAIL_NAME) as Workshop2Detail
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL


## A faixa do andamento: a da base (`status`) com os campos dela, escondida até haver fabricação em curso.
func _build_strip(column: Node) -> void:
	strip = Inventory2Nodes.add(column, Workshop2Strip.new(), STATUS_NAME) as Workshop2Strip
	status = strip
	progress = strip.progress
	bar = strip.bar
	remaining = strip.remaining
	notice = strip.note


## O pé, sob a capa: a linha de resultado e a da mochila. As dicas de teclas da base ficam escondidas (o estilo B não tem barra de dicas).
func _build_footer(column: Node) -> void:
	var footer: VBoxContainer = Inventory2Nodes.add(column, VBoxContainer.new(), "WorkshopFooter") as VBoxContainer
	footer.add_theme_constant_override(&"separation", FOOTER_GAP_PX)
	result = Inventory2Nodes.wrapped(footer, RESULT_NAME, Inventory2Theme.ON_COVER)
	pack = Inventory2Nodes.wrapped(footer, PACK_NAME, Inventory2Theme.ON_COVER)
	pack.clip_text = true
	pack.max_lines_visible = PACK_LINES
	pack.custom_minimum_size = Vector2(0.0, PACK_HEIGHT_PX)
	hints = Inventory2Nodes.wrapped(footer, HINTS_NAME, Inventory2Theme.MUTED)
	hints.visible = false


func _fit(root: Control) -> void:
	chrome.fit_window(root.size)
