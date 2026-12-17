class_name SaleConfirm
extends RefCounted
## O painel de CONFIRMAÇÃO da venda de equipamento (LW-148c C5-T5; contrato em docs/modules/presentation.md, "Aba de venda de equipamento (LW-148c C5-T5)"): a venda NÃO se desfaz (o mercado não guarda a peça e o jogador não a recompra), então o botão Vender da lista só ABRE este painel, e só o "Vender" dele (UMA vez) avisa que a venda foi confirmada. É um painel modal EM LINHA dentro da página de venda, com o tema do `MarketTheme` (NÃO
## uma `Window` do sistema), a frase da venda ("Vender {item} por {paid} moedas? A venda não se desfaz.", preenchida a CADA abertura) e dois botões, "Vender" e "Voltar". Cria os nós, guarda só o que é dele (a peça perguntada, o foco e os sinais) e NÃO lê a ponte nem envia nada: quem ouve `confirmed` é a `SalePage` (que o repassa como `sell_requested`) e quem envia `request_sell_item` é a `MarketView`.
## MESMO MOLDE do `AbandonConfirm` (LW-107f4b: `CenterContainer` `top_level` de tela cheia, que o `BoxContainer` pula, com `mouse_filter` STOP; o foco preso entre os dois botões; o `hidden` do `Control` fecha o painel sozinho e devolve o foco), mas com a frase e as chaves da venda. Foi DUPLICADO de propósito (REGISTRO_DE_ESCOLHAS, "LW-148c C5-T5"): o `AbandonConfirm` tem chaves FIXAS, só recebe um inteiro e seus testes provam um experimento do Godot; extrair uma base arriscaria o que a LW-107f4b já provou.

const KEY_TEXT: String = "ui.sale.confirm_text"
const KEY_YES: String = "ui.sale.confirm_yes"
const KEY_BACK: String = "ui.sale.confirm_back"
## A ação padrão do Godot que cancela (a outra é `InputActions.INTERACT`); nenhuma tecla nova.
const ACTION_CANCEL: StringName = &"ui_cancel"
## Valor [HIP]: largura mínima do painel, para a frase quebrar em poucas linhas.
const PANEL_MIN_WIDTH_PX: float = 360.0

## Saem só por decisão do JOGADOR: `confirmed` pelo botão "Vender" do painel (UMA vez, com a peça perguntada) e `cancelled` por "Voltar", Esc ou `interact`. Fechar por `close` ou por `keep_if` não emite nenhum dos dois.
signal confirmed(item_id: int)
signal cancelled

var _texts: UiText
var _veil: CenterContainer
var _question: Label
var _yes: Button
var _back: Button
var _item_id: int = IdGenerator.NO_ID
var _previous_focus: Control


## Cria os nós sob `parent` (a página de venda), ESCONDIDOS, escreve os rótulos dos botões por chave e liga os cliques. Chamar uma vez. Raiz nula: push_error e nada é criado.
func build(parent: Control, texts: UiText) -> void:
	if parent == null:
		push_error("SaleConfirm.build: raiz nula; esperado o Control onde o painel se pendura.")
		return
	_texts = texts
	_veil = _add(parent, CenterContainer.new(), "SaleConfirm") as CenterContainer
	_veil.top_level = true
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.visible = false
	var panel: Control = _add(_veil, PanelContainer.new(), "SaleConfirmPanel") as Control
	panel.custom_minimum_size.x = PANEL_MIN_WIDTH_PX
	var column: Node = _add(_add(panel, MarginContainer.new(), "SaleConfirmMargin"), VBoxContainer.new(), "SaleConfirmColumn")
	_question = _add(column, Label.new(), "SaleConfirmText") as Label
	_question.theme_type_variation = MarketTheme.STATUS
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row: Node = _add(column, HBoxContainer.new(), "SaleConfirmRow")
	_yes = _button(row, "SaleConfirmYes", _texts.get_text(KEY_YES))
	_yes.theme_type_variation = MarketTheme.ACTION
	_back = _button(row, "SaleConfirmBack", _texts.get_text(KEY_BACK))
	_trap_focus(_yes, _back)
	_trap_focus(_back, _yes)
	_yes.pressed.connect(_confirm)
	_back.pressed.connect(_cancel)
	_veil.hidden.connect(close)


## Abre o painel para a peça `item_id`, com a frase preenchida por `values` (`item` e `paid`), guarda quem tinha o foco e põe o foco em "Voltar" (o Enter acidental não vende). Já aberto, só troca a peça e a frase.
func open(item_id: int, values: Dictionary) -> void:
	if _veil == null:
		return
	if not _veil.visible:
		_previous_focus = _veil.get_viewport().gui_get_focus_owner()
	_item_id = item_id
	_question.text = _texts.get_text(KEY_TEXT, values)
	_veil.visible = true
	_back.grab_focus()


## Fecha SEM enviar e SEM avisar (`cancelled` é só do jogador) e devolve o foco a quem o tinha, se esse controle ainda aparece. Fechado, não faz nada; o `hidden` do `Control` também chama aqui.
func close() -> void:
	if not is_open():
		return
	_item_id = IdGenerator.NO_ID
	_veil.visible = false
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()
	_previous_focus = null


func is_open() -> bool:
	return _veil != null and _veil.visible


## A peça que o painel pergunta agora (`IdGenerator.NO_ID` com o painel fechado).
func asked_item_id() -> int:
	return _item_id


## O painel FECHA sozinho, sem enviar, se `is_allowed` é falso (hoje: o relógio parou); verdadeiro não muda nada.
func keep_if(is_allowed: bool) -> void:
	if not is_allowed:
		close()


## Esc (`ui_cancel`) e `interact` só CANCELAM o painel aberto: devolve verdadeiro se ele estava aberto e cancelou (a `MarketView` então cede a vez: a tela só fecha com o painel já fechado) e falso em qualquer outro caso.
func consume_cancel(event: InputEvent) -> bool:
	if not is_open() or not (event.is_action_pressed(ACTION_CANCEL) or event.is_action_pressed(InputActions.INTERACT)):
		return false
	_cancel()
	return true


## O "Vender" do painel: fecha ANTES de avisar, então um segundo clique (ou a repetição do sinal) não reenvia.
func _confirm() -> void:
	if not is_open():
		return
	var asked: int = _item_id
	close()
	confirmed.emit(asked)


func _cancel() -> void:
	if not is_open():
		return
	close()
	cancelled.emit()


## Dá o nome fixo ao nó, pendura-o no pai e o devolve.
static func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node


static func _button(parent: Node, node_name: String, caption: String) -> Button:
	var button: Button = _add(parent, Button.new(), node_name) as Button
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


## Fecha o foco dentro do painel: Tab, Shift+Tab e as quatro setas de `button` levam SEMPRE ao outro botão (o foco circula entre os dois e nunca sai; o motivo está no `AbandonConfirm`).
static func _trap_focus(button: Button, other: Button) -> void:
	var path: NodePath = button.get_path_to(other)
	button.focus_next = path
	button.focus_previous = path
	button.focus_neighbor_left = path
	button.focus_neighbor_right = path
	button.focus_neighbor_top = path
	button.focus_neighbor_bottom = path
