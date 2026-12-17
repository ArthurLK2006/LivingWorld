class_name InventoryView
extends CanvasLayer
## O COMPORTAMENTO da mochila e do equipamento do jogador (LW-148b; contrato em docs/modules/presentation.md, P8, e docs/modules/bridge.md, B4). Quem desenha é o `Inventory2View` (o Livro do mercador), que estende esta classe: aqui não há nó de tela. A tecla da ação `InputActions.INVENTORY_TOGGLE` abre e fecha e `ui_cancel` fecha (o evento é dado como tratado, como no mercado).
## Aberta, os nós de `frozen` ficam parados (cada `process_mode` é guardado e devolvido ao fechar) e a cena bloqueia a `InteractionView`; a tela NÃO pausa o tempo. Relê a ponte ao abrir, logo depois de cada pedido e a cada `REFRESH_INTERVAL_S` enquanto aberta. É a ÚNICA que envia `request_equip` e `request_unequip`; NÃO tem regra de jogo: quem pode equipar é o `character` e a recusa volta como veio (a tela só diz "quebrada" se a leitura dizia quebrada, ou a frase genérica).
## Com o relógio da simulação PAUSADO nada é enviado (a regra do mercado e da oficina). Nasce escondida; o `setup` é de quem desenha.

## Valores [HIP]: a camada (acima da oficina) e de quanto em quanto tempo se lê a ponte (s).
const LAYER_INDEX: int = 7
const REFRESH_INTERVAL_S: float = 0.25
## A ação padrão do Godot que fecha a tela.
const ACTION_CANCEL: StringName = &"ui_cancel"
const ROOT_NAME: String = "InventoryRoot"
## Chaves de texto do comportamento (as frases moram em data/text/pt_br.json).
const KEY_PAUSED: String = "ui.inventory.paused"
const KEY_UNAVAILABLE: String = "ui.inventory.unavailable"
const KEY_EQUIPPED: String = "ui.inventory.equipped"
const KEY_SWAPPED: String = "ui.inventory.swapped"
const KEY_ALREADY: String = "ui.inventory.already"
const KEY_UNEQUIPPED: String = "ui.inventory.unequipped"
const KEY_BROKEN_REFUSED: String = "ui.inventory.broken_refused"
const KEY_FAILED: String = "ui.inventory.failed"
const KEY_QUALITY_TIER: String = "quality_tier.%s.name"

## Saem uma vez cada vez que a tela abre e fecha (a cena bloqueia e libera a `InteractionView` com eles).
signal opened
signal closed

var _bridge: SimBridge
var _texts: UiText
var _actor_id: int = IdGenerator.NO_ID
var _frozen: Array[Node] = []
var _previous_modes: Dictionary[Node, Node.ProcessMode] = {}
var _model: InventoryViewModel = InventoryViewModel.new()
var _refresh_left_s: float = 0.0
var _is_blocked: bool = false
var _is_paused: bool = false
## A frase do último pedido (vazia ao abrir).
var _message: String = ""


func _init() -> void:
	layer = LAYER_INDEX
	visible = false


func _ready() -> void:
	set_process(false)


func is_open() -> bool:
	return visible


## Bloqueada pela cena (mercado ou oficina abertos), a tela não abre; fechar continua valendo. Não fecha uma tela já aberta.
func set_blocked(blocked: bool) -> void:
	_is_blocked = blocked


## Abre se está fechada, e fecha se está aberta (a tecla do inventário).
func toggle() -> void:
	if is_open():
		close()
	else:
		open()


## Abre a tela: para os nós de `frozen` (guarda o `process_mode` de cada um), mostra, limpa a linha de resultado, refaz a leitura e dá o foco (`_focus_first`). Já aberta, bloqueada ou sem `setup`: nada acontece.
func open() -> void:
	if _bridge == null or _is_blocked or is_open():
		return
	for node: Node in _frozen:
		if is_instance_valid(node):
			_previous_modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_DISABLED
	visible = true
	set_process(true)
	_message = ""
	refresh()
	_focus_first()
	opened.emit()


## Fecha a tela: devolve o `process_mode` guardado a cada nó de `frozen`, esconde e emite `closed`. Fechada, não faz nada.
func close() -> void:
	if not is_open():
		return
	visible = false
	set_process(false)
	for node: Node in _previous_modes:
		if is_instance_valid(node):
			node.process_mode = _previous_modes[node]
	_previous_modes.clear()
	closed.emit()


## Refaz a leitura (modelo e pausa) e atualiza o desenho (`_show`).
func refresh() -> void:
	if _bridge == null:
		return
	_refresh_left_s = REFRESH_INTERVAL_S
	_model.refresh(_bridge, _actor_id)
	_is_paused = _is_game_paused()
	_show()


## Passa o tempo (s): aberta, a cada `REFRESH_INTERVAL_S` lê a ponte de novo.
func tick(delta_seconds: float) -> void:
	if not is_open():
		return
	_refresh_left_s -= delta_seconds
	if _refresh_left_s <= 0.0:
		refresh()


## Pede EQUIPAR a peça `item_id`. Só com a tela aberta, a peça na última leitura e o relógio andando; senão não envia nada. A recusa é a do `character` (a tela não a traduz): peça quebrada na leitura vira `broken_refused`, o resto `failed`.
func equip(item_id: int) -> void:
	var row: InventoryViewModel.ItemRow = _model.item_row(item_id)
	if not is_open() or row == null or _is_game_paused():
		return
	var reply: BridgePlayerEquipmentReplies.EquipReply = _bridge.request_equip(_actor_id, item_id)
	_message = _equip_message(reply, row)
	refresh()


## Pede GUARDAR a peça do slot `slot`. Só com a tela aberta e o relógio andando; senão não envia nada.
func unequip(slot: String) -> void:
	if not is_open() or _is_game_paused():
		return
	var piece: InventoryViewModel.ItemRow = _model.equipped_in(slot)
	var reply: BridgePlayerEquipmentReplies.EquipReply = _bridge.request_unequip(_actor_id, slot)
	if reply.result.ok:
		_message = _texts.get_text(KEY_UNEQUIPPED, {"item": _name_of(piece)})
	else:
		_message = _texts.get_text(KEY_FAILED)
	refresh()


func _process(delta: float) -> void:
	tick(delta)


## `_input` e não `_unhandled_input`, como no mercado: a tecla do inventário alterna e `ui_cancel` fecha a tela aberta; o evento só é dado como tratado se a tela mudou (bloqueada ou sem `setup`, a tecla segue adiante).
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.INVENTORY_TOGGLE):
		var was_open: bool = is_open()
		toggle()
		if is_open() != was_open:
			get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed(ACTION_CANCEL):
		close()
		get_viewport().set_input_as_handled()


## Escreve a leitura na tela; quem desenha é o Livro.
func _show() -> void:
	pass


## Dá o foco à primeira coisa que se pode acionar na tela que acabou de abrir; o Livro escolhe.
func _focus_first() -> void:
	pass


## Pausa do relógio, lida pela ponte; hora indisponível conta como não pausado.
func _is_game_paused() -> bool:
	var time: BridgeReplies.TimeSnapshot = _bridge.peek_time()
	return time.result.ok and time.is_paused


## A frase do equipar: a recusa (quebrada ou genérica) ou, no sucesso, equipou, trocou (com o nome da peça que voltou, lida ANTES do pedido) ou já estava equipada.
func _equip_message(reply: BridgePlayerEquipmentReplies.EquipReply, row: InventoryViewModel.ItemRow) -> String:
	if not reply.result.ok:
		return _texts.get_text(KEY_BROKEN_REFUSED if row.is_broken else KEY_FAILED, {"item": _name_of(row)})
	var previous: InventoryViewModel.ItemRow = _model.item_row(reply.previous_item_id)
	if reply.previous_item_id == row.item_id:
		return _texts.get_text(KEY_ALREADY, {"item": _name_of(row)})
	if reply.previous_item_id == IdGenerator.NO_ID or previous == null:
		return _texts.get_text(KEY_EQUIPPED, {"item": _name_of(row)})
	return _texts.get_text(KEY_SWAPPED, {"item": _name_of(row), "previous": _name_of(previous)})


## A linha do resultado: "indisponível" se a leitura falhou, o aviso de pausa com o relógio parado, ou a frase do último pedido.
func _result_text() -> String:
	if not _model.is_valid():
		return _texts.get_text(KEY_UNAVAILABLE)
	return _texts.get_text(KEY_PAUSED) if _is_paused else _message


## O nome da peça (a chave de nome que a ponte trouxe); sem peça, vazio.
func _name_of(row: InventoryViewModel.ItemRow) -> String:
	return _texts.get_text(row.name_key) if row != null else ""
