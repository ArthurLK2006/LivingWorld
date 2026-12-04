class_name InventoryLayout
extends RefCounted
## A CRIAÇÃO dos nós da interface da mochila e do equipamento, em código (LW-148b, parte 2; contrato em docs/modules/presentation.md, P8): sob o `Control` raiz que a `InventoryView` entrega, monta o PAINEL centralizado (`PanelContainer` > `MarginContainer` > `VBoxContainer`) com o título, a faixa dos cartões de slot, a lista rolável da mochila (a rolagem segue o foco do teclado), os bens em grade de `GOODS_COLUMNS` colunas, a linha do peso, a do resultado, a de dicas e o botão Fechar, e os entrega por CAMPOS nomeados e tipados.
## Os cartões (um por slot), as linhas das peças e as dos bens são DINÂMICOS: `reset_rows` os remove e `add_card`, `add_row`, `add_good` e `add_note` criam os novos (nenhum nó velho sobra). NÃO escreve texto (rótulos e botões ficam vazios: quem escreve é a tela), NÃO lê a ponte, NÃO tem regra de jogo e NÃO define estilo: só aponta o papel de cada rótulo por `theme_type_variation`, com os nomes do `MarketTheme` (o `Theme` é posto pela `InventoryView` no `Control` raiz). A ordem de Tab é a ordem de criação: os Guardar, os Equipar e, por último, o Fechar.

## Valores [HIP]: a largura do painel (px), a altura da lista rolável da mochila, a largura mínima de um cartão de slot e as colunas da grade dos bens. O pior caso (os 10 bens e a mochila cheia) precisa caber na janela padrão (1152 x 648): `tests/integration/test_inventory_real_scene.gd`.
const PANEL_WIDTH_PX: float = 720.0
const LIST_HEIGHT_PX: float = 140.0
const CARD_MIN_WIDTH_PX: float = 300.0
const GOODS_COLUMNS: int = 4
## O respiro do texto dentro do cartão do slot (px): dos lados e em cima e embaixo (a altura do pior caso é apertada).
const CARD_PADDING_X_PX: int = 8
const CARD_PADDING_Y_PX: int = 4
## Nomes fixos dos nós (os testes os procuram por eles; os dinâmicos levam o slot, o `item_id` ou o `good_id` no fim).
const PANEL_NAME: String = "InventoryPanel"
const TITLE_NAME: String = "InventoryTitle"
const SLOTS_NAME: String = "InventorySlots"
const BACKPACK_TITLE_NAME: String = "InventoryBackpackTitle"
const BACKPACK_NAME: String = "InventoryBackpack"
const BACKPACK_EMPTY_NAME: String = "InventoryBackpackEmpty"
const GOODS_TITLE_NAME: String = "InventoryGoodsTitle"
const GOODS_NAME: String = "InventoryGoods"
const GOODS_EMPTY_NAME: String = "InventoryGoodsEmpty"
const WEIGHT_NAME: String = "InventoryWeight"
const RESULT_NAME: String = "InventoryResult"
const HINTS_NAME: String = "InventoryHints"
const CLOSE_NAME: String = "InventoryClose"
const CARD_PREFIX: String = "InventoryCard_"
const SLOT_TITLE_PREFIX: String = "InventorySlotTitle_"
const SLOT_PIECE_PREFIX: String = "InventorySlotPiece_"
const UNEQUIP_PREFIX: String = "InventoryUnequip_"
const ROW_PREFIX: String = "InventoryRow_"
const PIECE_PREFIX: String = "InventoryPiece_"
const EQUIP_PREFIX: String = "InventoryEquip_"
const GOOD_PREFIX: String = "InventoryGood_"


## Os nós do cartão de UM slot: o título do slot, a linha da peça equipada (ou "vazio") e o botão Guardar.
class CardNodes:
	extends RefCounted

	var card: PanelContainer
	var title_label: Label
	var piece_label: Label
	var unequip_button: Button


## Os nós da linha de UMA peça da mochila: o texto dela e o botão Equipar.
class RowNodes:
	extends RefCounted

	var row: HBoxContainer
	var piece_label: Label
	var equip_button: Button


var panel: PanelContainer
var title: Label
var slots: HBoxContainer
var backpack_title: Label
var backpack: VBoxContainer
var goods_title: Label
var goods: GridContainer
var weight: Label
var result: Label
var hints: Label
var close_button: Button
## Os botões Guardar e Equipar de agora, pelo nome do nó (`UNEQUIP_PREFIX + slot`, `EQUIP_PREFIX + item_id`), na ordem de criação: a tela os usa para o foco.
var buttons: Dictionary[String, Button] = {}
var _backpack_scroll: ScrollContainer


## Cria todos os nós sob `parent` e preenche os campos. O painel é VISÍVEL por si: quem o esconde é a `CanvasLayer` da tela (a `InventoryView` nasce com `visible = false` e só a liga ao abrir). Chamar uma vez por tela. Raiz nula: push_error e nada é criado.
func build(parent: Control) -> void:
	if parent == null:
		push_error("InventoryLayout.build: raiz nula; esperado o Control raiz da tela.")
		return
	panel = _add(parent, PanelContainer.new(), PANEL_NAME) as PanelContainer
	panel.custom_minimum_size = Vector2(PANEL_WIDTH_PX, 0.0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var margin: Node = _add(panel, MarginContainer.new(), "InventoryMargin")
	var column: VBoxContainer = _add(margin, VBoxContainer.new(), "InventoryColumn") as VBoxContainer
	title = _label(column, TITLE_NAME, MarketTheme.TITLE)
	slots = _add(column, HBoxContainer.new(), SLOTS_NAME) as HBoxContainer
	backpack_title = _label(column, BACKPACK_TITLE_NAME, MarketTheme.STATUS)
	var scroll: ScrollContainer = _add(column, ScrollContainer.new(), "InventoryBackpackScroll") as ScrollContainer
	scroll.custom_minimum_size = Vector2(0.0, LIST_HEIGHT_PX)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_backpack_scroll = scroll
	backpack = _add(scroll, VBoxContainer.new(), BACKPACK_NAME) as VBoxContainer
	backpack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goods_title = _label(column, GOODS_TITLE_NAME, MarketTheme.STATUS)
	goods = _add(column, GridContainer.new(), GOODS_NAME) as GridContainer
	goods.columns = GOODS_COLUMNS
	weight = _label(column, WEIGHT_NAME, MarketTheme.STATUS)
	result = _label(column, RESULT_NAME, MarketTheme.RESULT)
	hints = _label(column, HINTS_NAME, MarketTheme.HINT)
	for line: Label in [result, hints]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	close_button = _add(column, Button.new(), CLOSE_NAME) as Button


## Remove TODOS os cartões, linhas e notas (e esquece os botões): os nós saem da árvore na hora, para o nome novo nunca colidir com o velho, e são liberados no fim do quadro (um botão pode estar no meio do próprio clique).
func reset_rows() -> void:
	for container: Container in [slots, backpack, goods]:
		for child: Node in container.get_children():
			container.remove_child(child)
			child.queue_free()
	buttons.clear()


## O cartão do slot `slot` no fim da faixa (vazio de texto); o botão Guardar nasce desabilitado.
func add_card(slot: String) -> CardNodes:
	var nodes: CardNodes = CardNodes.new()
	nodes.card = _add(slots, PanelContainer.new(), CARD_PREFIX + slot) as PanelContainer
	nodes.card.custom_minimum_size = Vector2(CARD_MIN_WIDTH_PX, 0.0)
	nodes.card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var padding: MarginContainer = _add(nodes.card, MarginContainer.new(), CARD_PREFIX + slot + "_Padding") as MarginContainer
	for side: String in ["left", "right"]:
		padding.add_theme_constant_override("margin_" + side, CARD_PADDING_X_PX)
	for side: String in ["top", "bottom"]:
		padding.add_theme_constant_override("margin_" + side, CARD_PADDING_Y_PX)
	var column: VBoxContainer = _add(padding, VBoxContainer.new(), CARD_PREFIX + slot + "_Column") as VBoxContainer
	nodes.title_label = _label(column, SLOT_TITLE_PREFIX + slot, MarketTheme.STATUS)
	nodes.piece_label = _label(column, SLOT_PIECE_PREFIX + slot, MarketTheme.STATUS)
	nodes.piece_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodes.unequip_button = _add(column, Button.new(), UNEQUIP_PREFIX + slot) as Button
	nodes.unequip_button.disabled = true
	buttons[UNEQUIP_PREFIX + slot] = nodes.unequip_button
	return nodes


## A linha da peça `item_id` no fim da lista da mochila (vazia de texto); o botão Equipar nasce desabilitado.
func add_row(item_id: int) -> RowNodes:
	var nodes: RowNodes = RowNodes.new()
	nodes.row = _add(backpack, HBoxContainer.new(), ROW_PREFIX + str(item_id)) as HBoxContainer
	nodes.piece_label = _label(nodes.row, PIECE_PREFIX + str(item_id), MarketTheme.STATUS)
	nodes.piece_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodes.equip_button = _add(nodes.row, Button.new(), EQUIP_PREFIX + str(item_id)) as Button
	nodes.equip_button.disabled = true
	nodes.equip_button.focus_entered.connect(_follow_focus_later, CONNECT_DEFERRED)
	buttons[EQUIP_PREFIX + str(item_id)] = nodes.equip_button
	return nodes


## A linha do bem `good_id` no fim da lista dos bens (vazia de texto).
func add_good(good_id: String) -> Label:
	return _label(goods, GOOD_PREFIX + good_id, MarketTheme.STATUS)


## Uma nota solta (o "nenhuma peça" e o "nenhum bem") no fim da lista `list`.
func add_note(list: Container, node_name: String) -> Label:
	return _label(list, node_name, MarketTheme.HINT)


## Uma releitura que refaz as linhas devolve o foco antes de os nós novos terem posição (o `follow_focus` erraria o alvo): a rolagem se ajusta de novo, adiada para depois do arranjo.
func _follow_focus_later() -> void:
	if not is_instance_valid(_backpack_scroll) or not _backpack_scroll.is_inside_tree():
		return
	var focused: Control = _backpack_scroll.get_viewport().gui_get_focus_owner()
	if focused != null and _backpack_scroll.is_ancestor_of(focused):
		_backpack_scroll.ensure_control_visible(focused)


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
