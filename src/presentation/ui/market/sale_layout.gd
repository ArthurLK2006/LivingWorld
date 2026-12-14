class_name SaleLayout
extends RefCounted
## A CRIAÇÃO dos nós da aba "Vender equipamento" da tela de mercado, em código (LW-148c C5-T5; contrato em docs/modules/presentation.md, "Aba de venda de equipamento (LW-148c C5-T5)"; mesmo molde do `ContractsLayout`): sob o `Control` que a `MarketView` entrega (a coluna do painel, onde a página é IRMÃ das outras), monta a página (`VBoxContainer`, ESCONDIDA ao nascer) com o título, o dinheiro do jogador e o do
## mercado, a lista `Tree` das peças (nome, nível de qualidade, valor, o que o mercado paga e a situação), os botões Vender (desativado ao nascer) e Fechar, a linha de resultado e a de dicas, e os entrega por CAMPOS nomeados e tipados. NÃO escreve texto (a página escreve, por chave), NÃO lê a ponte, NÃO tem regra de jogo e NÃO define estilo: só aponta o papel de cada nó por `theme_type_variation`, com os nomes do
## `MarketTheme`; o `Theme` vem do `Control` raiz da tela. A ordem de Tab é a ordem de criação.

## Colunas da lista (a página escreve os títulos e preenche as linhas).
const COLUMN_ITEM: int = 0
const COLUMN_TIER: int = 1
const COLUMN_VALUE: int = 2
const COLUMN_PAID: int = 3
const COLUMN_STATUS: int = 4
const COLUMN_COUNT: int = 5
## Valores [HIP]: altura mínima da lista (cabem umas 6 linhas) e a proporção de cada coluna (o motivo da recusa é a mais larga; o valor é a mais estreita).
const LIST_MIN_HEIGHT: float = 140.0
const COLUMN_RATIOS: Array[int] = [3, 3, 2, 3, 6]

var page: VBoxContainer
var title: Label
var funds: Label
var market_funds: Label
var list: Tree
var sell_button: Button
var close_button: Button
var result: Label
var hints: Label


## Cria todos os nós sob `parent` e preenche os campos. Chamar uma vez por tela. Raiz nula: push_error e nada é criado.
func build(parent: Control) -> void:
	if parent == null:
		push_error("SaleLayout.build: raiz nula; esperado o Control onde a página se pendura.")
		return
	page = _add(parent, VBoxContainer.new(), "SalePage") as VBoxContainer
	page.visible = false
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	title = _label(page, "SaleTitle", MarketTheme.TITLE)
	var status_row: Node = _add(page, HBoxContainer.new(), "SaleStatusRow")
	funds = _label(status_row, "SaleFunds", MarketTheme.STATUS)
	market_funds = _label(status_row, "SaleMarketFunds", MarketTheme.STATUS)
	market_funds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	list = _add(page, Tree.new(), "SaleList") as Tree
	list.columns = COLUMN_COUNT
	list.hide_root = true
	list.select_mode = Tree.SELECT_ROW
	list.column_titles_visible = true
	list.custom_minimum_size.y = LIST_MIN_HEIGHT
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for index: int in COLUMN_COUNT:
		list.set_column_expand_ratio(index, COLUMN_RATIOS[index])
	var action_row: Node = _add(page, HBoxContainer.new(), "SaleActionRow")
	sell_button = _button(action_row, "SaleSell")
	sell_button.disabled = true
	sell_button.theme_type_variation = MarketTheme.ACTION
	close_button = _button(action_row, "SaleClose")
	result = _label(page, "SaleResult", MarketTheme.RESULT)
	hints = _label(page, "SaleHints", MarketTheme.HINT)


## Dá o nome fixo ao nó, pendura-o no pai e o devolve.
static func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node


static func _label(parent: Node, node_name: String, role: StringName) -> Label:
	var label: Label = _add(parent, Label.new(), node_name) as Label
	label.theme_type_variation = role
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


static func _button(parent: Node, node_name: String) -> Button:
	var button: Button = _add(parent, Button.new(), node_name) as Button
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button
