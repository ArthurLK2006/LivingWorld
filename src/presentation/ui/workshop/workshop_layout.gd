class_name WorkshopLayout
extends RefCounted
## A CRIAÇÃO dos nós da interface da oficina, em código (LW-148 T6; contrato em docs/modules/presentation.md): sob o `Control` raiz que a `WorkshopView` entrega, monta (1) a CAIXA de estado no topo, no centro (a barra da sessão com o tempo que falta e o aviso do resultado, sempre sem pegar o mouse) e (2) o PAINEL centralizado da oficina (`PanelContainer` > `MarginContainer` > `VBoxContainer`)
## com o título, a linha da habilidade, a lista de receitas (uma linha por receita, criada por `add_recipe_row`), a linha da mochila de equipamentos, a linha de resultado, a de dicas e o botão Fechar, e os entrega por CAMPOS nomeados e tipados. NÃO escreve texto (rótulos e botões ficam vazios: quem escreve é a tela), NÃO lê a ponte, NÃO tem regra de jogo e NÃO define estilo: só aponta o papel
## de cada rótulo por `theme_type_variation`, com os nomes do `MarketTheme` (o mesmo estilo da tela de mercado; o `Theme` é posto pela `WorkshopView` no `Control` raiz). A ordem de Tab é a ordem de criação: os botões Fabricar e, por último, Fechar.

## Valores [HIP]: a largura do painel e da caixa de estado (px), a margem da caixa, a altura da barra, o passo dela e a largura mínima do texto de detalhes da receita (para ele quebrar a linha em vez de afinar).
const PANEL_WIDTH_PX: float = 640.0
const STATUS_WIDTH_PX: float = 380.0
const STATUS_MARGIN_PX: int = 12
const BAR_HEIGHT_PX: float = 18.0
const BAR_STEP: float = 0.001
const DETAILS_MIN_WIDTH_PX: float = 320.0
## Nomes fixos dos nós (os testes os procuram por eles; os da linha de uma receita levam o `recipe_id` no fim).
const STATUS_NAME: String = "WorkshopStatus"
const PROGRESS_NAME: String = "WorkshopProgress"
const BAR_NAME: String = "WorkshopBar"
const REMAINING_NAME: String = "WorkshopRemaining"
const NOTICE_NAME: String = "WorkshopNotice"
const PANEL_NAME: String = "WorkshopPanel"
const TITLE_NAME: String = "WorkshopTitle"
const SKILL_NAME: String = "WorkshopSkill"
const RECIPES_NAME: String = "WorkshopRecipes"
const PACK_NAME: String = "WorkshopPack"
const RESULT_NAME: String = "WorkshopResult"
const HINTS_NAME: String = "WorkshopHints"
const CLOSE_NAME: String = "WorkshopClose"
const ROW_PREFIX: String = "WorkshopRow_"
const NAME_PREFIX: String = "WorkshopName_"
const DETAILS_PREFIX: String = "WorkshopDetails_"
const HINT_PREFIX: String = "WorkshopHint_"
const MAKE_PREFIX: String = "WorkshopMake_"


## Os nós da linha de UMA receita: o nome do item, os detalhes (material, duração e qualidade prevista), a dica da receita travada e o botão Fabricar.
class RecipeNodes:
	extends RefCounted

	var name_label: Label
	var details_label: Label
	var hint_label: Label
	var make_button: Button


var status: PanelContainer
var progress: Label
var bar: ProgressBar
var remaining: Label
var notice: Label
var panel: PanelContainer
var title: Label
var skill: Label
var recipes: VBoxContainer
var pack: Label
var result: Label
var hints: Label
var close_button: Button


## Cria todos os nós sob `parent` e preenche os campos; a caixa de estado e o painel nascem ESCONDIDOS. Chamar uma vez por tela. Raiz nula: push_error e nada é criado.
func build(parent: Control) -> void:
	if parent == null:
		push_error("WorkshopLayout.build: raiz nula; esperado o Control raiz da tela.")
		return
	_build_status(parent)
	_build_panel(parent)


## Cria a linha de uma receita no fim da lista e devolve os nós dela (vazios de texto); o botão nasce desabilitado e a dica, escondida.
func add_recipe_row(recipe_id: String) -> RecipeNodes:
	var row: VBoxContainer = _add(recipes, VBoxContainer.new(), ROW_PREFIX + recipe_id) as VBoxContainer
	var head: HBoxContainer = _add(row, HBoxContainer.new(), ROW_PREFIX + recipe_id + "_Head") as HBoxContainer
	var nodes: RecipeNodes = RecipeNodes.new()
	nodes.name_label = _label(head, NAME_PREFIX + recipe_id, MarketTheme.STATUS)
	nodes.details_label = _label(head, DETAILS_PREFIX + recipe_id, MarketTheme.STATUS)
	nodes.details_label.custom_minimum_size = Vector2(DETAILS_MIN_WIDTH_PX, 0.0)
	nodes.details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodes.make_button = _add(head, Button.new(), MAKE_PREFIX + recipe_id) as Button
	nodes.make_button.disabled = true
	nodes.hint_label = _label(row, HINT_PREFIX + recipe_id, MarketTheme.HINT)
	nodes.hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodes.hint_label.visible = false
	return nodes


## A caixa de estado no topo, no centro: largura fixa (o texto quebra a linha em vez de alargar) e nenhum nó pega o mouse.
func _build_status(parent: Control) -> void:
	status = _add(parent, PanelContainer.new(), STATUS_NAME) as PanelContainer
	status.custom_minimum_size = Vector2(STATUS_WIDTH_PX, 0.0)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = _add(status, VBoxContainer.new(), "WorkshopStatusColumn") as VBoxContainer
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress = _label(column, PROGRESS_NAME, MarketTheme.STATUS)
	bar = _add(column, ProgressBar.new(), BAR_NAME) as ProgressBar
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = BAR_STEP
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, BAR_HEIGHT_PX)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	remaining = _label(column, REMAINING_NAME, MarketTheme.HINT)
	notice = _label(column, NOTICE_NAME, MarketTheme.RESULT)
	for line: Label in [progress, remaining, notice]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.visible = false
	bar.visible = false
	status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, STATUS_MARGIN_PX)
	status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status.visible = false


## O painel centralizado, escondido.
func _build_panel(parent: Control) -> void:
	panel = _add(parent, PanelContainer.new(), PANEL_NAME) as PanelContainer
	panel.custom_minimum_size = Vector2(PANEL_WIDTH_PX, 0.0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var margin: Node = _add(panel, MarginContainer.new(), "WorkshopMargin")
	var column: VBoxContainer = _add(margin, VBoxContainer.new(), "WorkshopColumn") as VBoxContainer
	title = _label(column, TITLE_NAME, MarketTheme.TITLE)
	skill = _label(column, SKILL_NAME, MarketTheme.STATUS)
	recipes = _add(column, VBoxContainer.new(), RECIPES_NAME) as VBoxContainer
	pack = _label(column, PACK_NAME, MarketTheme.STATUS)
	result = _label(column, RESULT_NAME, MarketTheme.RESULT)
	hints = _label(column, HINTS_NAME, MarketTheme.HINT)
	for line: Label in [pack, result, hints]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	close_button = _add(column, Button.new(), CLOSE_NAME) as Button
	panel.visible = false


## Dá o nome fixo ao nó, pendura-o no pai e o devolve.
static func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node


static func _label(parent: Node, node_name: String, role: StringName) -> Label:
	var label: Label = _add(parent, Label.new(), node_name) as Label
	label.theme_type_variation = role
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
