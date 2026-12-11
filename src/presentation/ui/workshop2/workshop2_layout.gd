class_name Workshop2Layout
extends WorkshopLayout
## Os nós do QUADRO DE RECEITAS (formato B, escolhido por Arthur em 08/12/2026) no estilo do Livro do mercador: o quadro de 1040×568 com o cabeçalho (título, perícia, Fechar), um cartão por receita lado a lado (rolam se
## passarem de três) e o pé (mochila, resultado, teclas), dentro da moldura da capa. Preenche os mesmos campos da base, que a tela escreve; não escreve texto nem lê a ponte. O acompanhamento da base (`status`) é montado
## porque a base o preenche, mas a tela nova não o mostra: o andamento vai no cartão da receita e, com o quadro fechado, no indicador do mundo.

## Valores [HIP] (px): o tamanho do quadro (o da proposta aprovada, dentro de 1152×648), a largura do acompanhamento e as alturas.
const BOARD_SIZE: Vector2 = Vector2(1040.0, 568.0)
const TRACK_WIDTH_PX: float = 380.0
const TRACK_BAR_PX: float = 10.0
const CARDS_NAME: String = "Workshop2Cards"
const CARD_PREFIX: String = "Workshop2Card_"
## A largura da moldura da capa em volta da folha do quadro.
const FRAME_PX: int = 9

var cards: HBoxContainer


func build(parent: Control) -> void:
	if parent == null:
		push_error("Workshop2Layout.build: raiz nula; esperado o Control raiz da tela.")
		return
	parent.theme = Inventory2Theme.build()
	_build_tracking(parent)
	_build_board(parent)


## O cartão de uma receita no fim da fileira; o botão Fabricar leva o mesmo nome que na tela anterior.
func add_card(recipe_id: String) -> Workshop2Card:
	var card: Workshop2Card = Inventory2Nodes.add(cards, Workshop2Card.new(), CARD_PREFIX + recipe_id) as Workshop2Card
	card.make_button().name = MAKE_PREFIX + recipe_id
	return card


func _build_tracking(parent: Control) -> void:
	status = Inventory2Nodes.add(parent, PanelContainer.new(), STATUS_NAME) as PanelContainer
	status.theme_type_variation = Inventory2Theme.PAGE
	status.custom_minimum_size = Vector2(TRACK_WIDTH_PX, 0.0)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = Inventory2Nodes.add(status, VBoxContainer.new(), "WorkshopStatusColumn") as VBoxContainer
	progress = Inventory2Nodes.wrapped(column, PROGRESS_NAME, Inventory2Theme.HEADING)
	bar = Inventory2Nodes.bar(column, BAR_NAME, TRACK_BAR_PX)
	remaining = Inventory2Nodes.wrapped(column, REMAINING_NAME, Inventory2Theme.MUTED)
	notice = Inventory2Nodes.wrapped(column, NOTICE_NAME, Inventory2Theme.MUTED)
	for passive: Control in [column, bar]:
		passive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for hidden: Control in [progress, bar, remaining, notice, status]:
		hidden.visible = false
	status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, STATUS_MARGIN_PX)
	status.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _build_board(parent: Control) -> void:
	panel = Inventory2Nodes.add(parent, PanelContainer.new(), PANEL_NAME) as PanelContainer
	panel.theme_type_variation = Inventory2Theme.WINDOW
	panel.custom_minimum_size = BOARD_SIZE
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var frame: MarginContainer = Inventory2Nodes.add(panel, MarginContainer.new(), "Workshop2Frame") as MarginContainer
	for side: String in ["left", "top", "right", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, FRAME_PX)
	var page: PanelContainer = Inventory2Nodes.add(frame, PanelContainer.new(), "Workshop2Page") as PanelContainer
	page.theme_type_variation = Inventory2Theme.PAGE
	var column: VBoxContainer = Inventory2Nodes.add(page, VBoxContainer.new(), "WorkshopColumn") as VBoxContainer
	var head: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), "Workshop2Head") as HBoxContainer
	title = Inventory2Nodes.label(head, TITLE_NAME, Inventory2Theme.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill = Inventory2Nodes.label(head, SKILL_NAME, Inventory2Theme.MUTED)
	close_button = Inventory2Nodes.add(head, Button.new(), CLOSE_NAME) as Button
	recipes = Inventory2Nodes.add(column, VBoxContainer.new(), RECIPES_NAME) as VBoxContainer
	recipes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll: ScrollContainer = Inventory2Nodes.add(recipes, ScrollContainer.new(), "Workshop2Scroll") as ScrollContainer
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	cards = Inventory2Nodes.add(scroll, HBoxContainer.new(), CARDS_NAME) as HBoxContainer
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pack = Inventory2Nodes.wrapped(column, PACK_NAME, Inventory2Theme.MUTED)
	result = Inventory2Nodes.wrapped(column, RESULT_NAME, Inventory2Theme.HEADING)
	hints = Inventory2Nodes.wrapped(column, HINTS_NAME, Inventory2Theme.SMALL)
	panel.visible = false
