class_name InventoryView
extends CanvasLayer
## A interface da MOCHILA e do EQUIPAMENTO do jogador (LW-148b, parte 2; contrato em docs/modules/presentation.md, P8, e docs/modules/bridge.md, B4): liga o `InventoryViewModel` (dados) ao `InventoryLayout` (nós, criados EM CÓDIGO como os da oficina; o estilo é o `MarketTheme`, posto SÓ no `Control` raiz) e escreve os textos (só por chave, `UiText`). A tecla da ação `InputActions.INVENTORY_TOGGLE` abre e fecha o painel e `ui_cancel` o fecha (o evento é dado como tratado, como no mercado).
## Aberto, os nós de `frozen` ficam parados (cada `process_mode` é guardado e devolvido ao fechar) e a cena bloqueia a `InteractionView`; o painel NÃO pausa o tempo. Relê a ponte ao abrir, logo depois de cada pedido e a cada `REFRESH_INTERVAL_S` enquanto aberto, mas só REFAZ os nós quando algo mudou (um clique em andamento não perde o botão) e devolve o foco ao mesmo botão. É a ÚNICA que envia `request_equip` e `request_unequip`; NÃO tem regra de jogo: quem pode equipar é o `character` e a recusa volta como veio (a tela só diz "quebrada" se a leitura dizia quebrada, ou a frase genérica).
## Com o relógio da simulação PAUSADO nada é enviado (a regra do mercado e da oficina) e os botões ficam desativados. Peça quebrada: o botão Equipar fica desativado e a linha traz a marca. Leitura que falha: sem listas e com "indisponível". Nasce escondida; `setup` só uma vez.

## Valores [HIP]: a camada (acima da oficina) e de quanto em quanto tempo se lê a ponte (s).
const LAYER_INDEX: int = 7
const REFRESH_INTERVAL_S: float = 0.25
## A ação padrão do Godot que fecha o painel.
const ACTION_CANCEL: StringName = &"ui_cancel"
const ROOT_NAME: String = "InventoryRoot"
## O que separa as partes do texto de uma peça.
const PART_SEPARATOR: String = " · "
## Chaves de texto usadas aqui (as frases moram em data/text/pt_br.json).
const KEY_TITLE: String = "ui.inventory.title"
const KEY_SLOT: String = "ui.inventory.slot.%s"
const KEY_EMPTY_SLOT: String = "ui.inventory.empty_slot"
const KEY_PIECE: String = "ui.inventory.piece"
const KEY_BROKEN_TAG: String = "ui.inventory.broken_tag"
const KEY_WEIGHT: String = "ui.inventory.weight"
const KEY_WEIGHT_OVER: String = "ui.inventory.weight_over"
const KEY_BACKPACK: String = "ui.inventory.backpack"
const KEY_BACKPACK_EMPTY: String = "ui.inventory.backpack_empty"
const KEY_GOODS: String = "ui.inventory.goods"
const KEY_GOODS_EMPTY: String = "ui.inventory.goods_empty"
const KEY_GOOD: String = "ui.inventory.good"
const KEY_EQUIP: String = "ui.inventory.equip"
const KEY_UNEQUIP: String = "ui.inventory.unequip"
const KEY_CLOSE: String = "ui.inventory.close"
const KEY_HINTS: String = "ui.inventory.hints"
const KEY_PAUSED: String = "ui.inventory.paused"
const KEY_UNAVAILABLE: String = "ui.inventory.unavailable"
const KEY_EQUIPPED: String = "ui.inventory.equipped"
const KEY_SWAPPED: String = "ui.inventory.swapped"
const KEY_ALREADY: String = "ui.inventory.already"
const KEY_UNEQUIPPED: String = "ui.inventory.unequipped"
const KEY_BROKEN_REFUSED: String = "ui.inventory.broken_refused"
const KEY_FAILED: String = "ui.inventory.failed"
const KEY_QUALITY_TIER: String = "quality_tier.%s.name"

## Saem uma vez cada vez que o painel abre e fecha (a cena bloqueia e libera a `InteractionView` com eles).
signal opened
signal closed

var _bridge: SimBridge
var _texts: UiText
var _actor_id: int = IdGenerator.NO_ID
var _frozen: Array[Node] = []
var _previous_modes: Dictionary[Node, Node.ProcessMode] = {}
var _layout: InventoryLayout = InventoryLayout.new()
var _model: InventoryViewModel = InventoryViewModel.new()
var _refresh_left_s: float = 0.0
var _is_blocked: bool = false
var _is_paused: bool = false
## A frase do último pedido (vazia ao abrir) e o resumo do que os nós mostram agora (para só refazê-los se mudar).
var _message: String = ""
var _shown: String = ""


func _init() -> void:
	layer = LAYER_INDEX
	visible = false


func _ready() -> void:
	set_process(false)


## Liga a tela à ponte, aos textos, ao jogador (`actor_id`) e aos nós que ficam parados enquanto o painel está aberto (`frozen`; a cena passa o `PlayerBody` e a câmera), cria os nós e lê a ponte já uma vez. Ponte ou textos nulos: push_error e falso.
func setup(bridge: SimBridge, texts: UiText, actor_id: int, frozen: Array[Node]) -> bool:
	if bridge == null or texts == null:
		push_error("InventoryView.setup: ponte ou textos nulos; esperado os dois.")
		return false
	_bridge = bridge
	_texts = texts
	_actor_id = actor_id
	_frozen.assign(frozen)
	var root: Control = Control.new()
	root.name = ROOT_NAME
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = MarketTheme.build()
	add_child(root)
	_layout.build(root)
	_layout.title.text = _texts.get_text(KEY_TITLE)
	_layout.backpack_title.text = _texts.get_text(KEY_BACKPACK)
	_layout.goods_title.text = _texts.get_text(KEY_GOODS)
	_layout.close_button.text = _texts.get_text(KEY_CLOSE)
	_layout.close_button.pressed.connect(close)
	refresh()
	return true


func is_open() -> bool:
	return visible


## Bloqueada pela cena (mercado ou oficina abertos), a tela não abre; fechar continua valendo. Não fecha um painel já aberto.
func set_blocked(blocked: bool) -> void:
	_is_blocked = blocked


## Abre se está fechada, e fecha se está aberta (a tecla do inventário).
func toggle() -> void:
	if is_open():
		close()
	else:
		open()


## Abre o painel: para os nós de `frozen` (guarda o `process_mode` de cada um), mostra, limpa a linha de resultado, refaz a leitura e dá o foco ao primeiro botão ativo (ou ao Fechar). Já aberto, bloqueado ou sem `setup`: nada acontece.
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
	_show_key_hints()
	refresh()
	_focus_first()
	opened.emit()


## Fecha o painel: devolve o `process_mode` guardado a cada nó de `frozen`, esconde e emite `closed`. Fechado, não faz nada.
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


## Refaz a leitura (modelo e pausa) e atualiza os nós. Leitura que falha: sem listas e com "indisponível".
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


## Pede EQUIPAR a peça `item_id` (o botão Equipar). Só com o painel aberto, a peça na última leitura e o relógio andando; senão não envia nada. A recusa é a do `character` (a tela não a traduz): peça quebrada na leitura vira `broken_refused`, o resto `failed`.
func equip(item_id: int) -> void:
	var row: InventoryViewModel.ItemRow = _model.item_row(item_id)
	if not is_open() or row == null or _is_game_paused():
		return
	var reply: BridgePlayerEquipmentReplies.EquipReply = _bridge.request_equip(_actor_id, item_id)
	_message = _equip_message(reply, row)
	refresh()


## Pede GUARDAR a peça do slot `slot` (o botão Guardar). Só com o painel aberto e o relógio andando; senão não envia nada.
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


## `_input` e não `_unhandled_input`, como no mercado: a tecla do inventário alterna e `ui_cancel` fecha o painel aberto; o evento só é dado como tratado se a tela mudou (bloqueada ou sem `setup`, a tecla segue adiante).
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.INVENTORY_TOGGLE):
		var was_open: bool = is_open()
		toggle()
		if is_open() != was_open:
			get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed(ACTION_CANCEL):
		close()
		get_viewport().set_input_as_handled()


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


## Escreve o modelo nos nós: refaz cartões e linhas só se algo mudou; o peso e o resultado sempre.
func _show() -> void:
	var digest: String = _model.signature() + str(_is_paused)
	if digest != _shown:
		_shown = digest
		_rebuild()
	_layout.weight.visible = _model.is_valid()
	if _model.is_valid():
		var key: String = KEY_WEIGHT_OVER if _model.is_over_capacity() else KEY_WEIGHT
		_layout.weight.text = _texts.get_text(key, {"weight": _model.total_weight(), "capacity": _model.capacity()})
	_layout.result.text = _result_text()


## Refaz os cartões, a mochila e os bens (nenhum nó velho sobra) e devolve o foco ao mesmo botão, se ele ainda existe. Os botões só ficam ativos com leitura boa e o relógio andando (Equipar, também sem a peça quebrada).
func _rebuild() -> void:
	var focus_key: String = _focused_key()
	_layout.reset_rows()
	var can_act: bool = _model.is_valid() and not _is_paused
	for slot: String in _model.slots():
		var card: InventoryLayout.CardNodes = _layout.add_card(slot)
		var piece: InventoryViewModel.ItemRow = _model.equipped_in(slot)
		card.title_label.text = _texts.get_text(KEY_SLOT % slot)
		card.piece_label.text = _piece_text(piece) if piece != null else _texts.get_text(KEY_EMPTY_SLOT)
		card.unequip_button.text = _texts.get_text(KEY_UNEQUIP)
		card.unequip_button.disabled = piece == null or not can_act
		card.unequip_button.pressed.connect(unequip.bind(slot))
	for row: InventoryViewModel.ItemRow in _model.backpack_rows():
		var nodes: InventoryLayout.RowNodes = _layout.add_row(row.item_id)
		nodes.piece_label.text = _piece_text(row)
		nodes.equip_button.text = _texts.get_text(KEY_EQUIP)
		nodes.equip_button.disabled = row.is_broken or not can_act
		nodes.equip_button.pressed.connect(equip.bind(row.item_id))
	for good: InventoryViewModel.GoodRow in _model.goods():
		var good_name: String = _texts.get_text(good.name_key)
		_layout.add_good(good.good_id).text = _texts.get_text(KEY_GOOD, {"good": good_name, "quantity": good.quantity, "weight": good.weight})
	if _model.is_valid() and _model.backpack_rows().is_empty():
		_layout.add_note(_layout.backpack, InventoryLayout.BACKPACK_EMPTY_NAME).text = _texts.get_text(KEY_BACKPACK_EMPTY)
	if _model.is_valid() and _model.goods().is_empty():
		_layout.add_note(_layout.goods, InventoryLayout.GOODS_EMPTY_NAME).text = _texts.get_text(KEY_GOODS_EMPTY)
	if not focus_key.is_empty():
		var again: Button = _layout.buttons.get(focus_key) as Button
		if again != null and not again.disabled:
			again.grab_focus()
		else:
			_focus_first()


## "Espada · Comum (60) · durabilidade 100/100 · peso 5", com a marca de quebrada no fim: só chaves de texto e o separador.
func _piece_text(row: InventoryViewModel.ItemRow) -> String:
	var values: Dictionary = {"item": _name_of(row), "tier": _texts.get_text(KEY_QUALITY_TIER % row.quality_tier), "quality": row.quality, "durability": row.durability, "durability_max": row.durability_max, "weight": row.weight}
	var text: String = _texts.get_text(KEY_PIECE, values)
	if row.is_broken:
		text += PART_SEPARATOR + _texts.get_text(KEY_BROKEN_TAG)
	return text


## O nome da peça (a chave de nome que a ponte trouxe); sem peça, vazio.
func _name_of(row: InventoryViewModel.ItemRow) -> String:
	return _texts.get_text(row.name_key) if row != null else ""


## A chave do botão Guardar ou Equipar que tem o foco agora (vazia se o foco está em outro lugar ou em nenhum).
func _focused_key() -> String:
	if not is_inside_tree():
		return ""
	var focused: Control = get_viewport().gui_get_focus_owner()
	for key: String in _layout.buttons:
		if _layout.buttons[key] == focused:
			return key
	return ""


## O foco vai ao primeiro botão ativo (de cima para baixo) ou, se nenhum, ao Fechar.
func _focus_first() -> void:
	for key: String in _layout.buttons:
		var button: Button = _layout.buttons[key]
		if not button.disabled:
			button.grab_focus()
			return
	_layout.close_button.grab_focus()


## As dicas de teclas do pé do painel, com as teclas que o InputMap tem agora. A tela 2.0 desenha as dela de outro modo.
func _show_key_hints() -> void:
	_layout.hints.text = _texts.get_text(KEY_HINTS, {"toggle_key": _key_of(InputActions.INVENTORY_TOGGLE), "cancel_key": _key_of(ACTION_CANCEL)})


## Tecla da ação para a linha de dicas, lida do InputMap (primeira palavra do texto do evento, ex.: "I"), como o mercado e a oficina fazem.
static func _key_of(action: StringName) -> String:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	return events[0].as_text().get_slice(" ", 0) if not events.is_empty() else "?"
