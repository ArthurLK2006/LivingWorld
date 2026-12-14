class_name Workshop2View
extends WorkshopView
## A oficina do jogo: o QUADRO DE RECEITAS (formato B) que FICA ABERTO enquanto fabrica (direção de Arthur de 11/12/2026): o andamento, quanto falta, Cancelar e Concluir vão no cartão da receita. Fechando o quadro, a fabricação segue e só um indicador pequeno fica sobre a forja (barra com × de cancelar; pronta, o aviso de como concluir). Com o quadro aberto, E conclui quando a peça está pronta e, senão, fecha; Esc sempre fecha. Faz à ponte os mesmos pedidos da base; o painel anterior volta com `LW_WORKSHOP_CLASSIC=1`.

const KEY_CANCEL: String = "ui.craft.cancel"
const KEY_CANCEL_NOTE: String = "ui.craft.cancel_note"
const KEY_CANCELLED_BY_PLAYER: String = "ui.craft.cancelled_by_player"
const KEY_READY: String = "ui.craft.ready"
const KEY_READY_AWAY: String = "ui.craft.ready_away"
const KEY_FINISH: String = "ui.craft.finish"
const KEY_CARD_HINTS: String = "ui.craft.card_hints"
const KEY_READY_HINTS: String = "ui.craft.ready_hints"
const INDICATOR_NAME: String = "Workshop2Indicator"
const WORKSHOP_KIND: String = "workshop"

var _cards: Dictionary[String, Workshop2Card] = {}
var _shown: Dictionary[String, String] = {}
var _indicator: ActivityIndicator
## Onde ficam as forjas e quem está jogando: o indicador vai sobre a forja mais perto.
var _forges: Array[Vector3] = []
var _player: Node3D


func _init() -> void:
	super()
	_layout = Workshop2Layout.new()
	_indicator = ActivityIndicator.new()
	_indicator.name = INDICATOR_NAME
	add_child(_indicator)
	_indicator.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_indicator.stop_pressed.connect(cancel_craft)


func setup(bridge: SimBridge, texts: UiText, actor_id: int, frozen: Array[Node]) -> bool:
	if not super(bridge, texts, actor_id, frozen):
		return false
	_indicator.theme = Inventory2Theme.build()
	for point: BridgeReplies.PointReply in bridge.peek_points_of_interest().points:
		if point.kind == WORKSHOP_KIND:
			_forges.append(Vector3(point.x, point.y, point.z))
	return true


## A câmera e o corpo do jogador, para o indicador aparecer sobre a forja.
func follow(camera: Camera3D, player: Node3D) -> void:
	_player = player
	_indicator.follow(camera)


func card_of(recipe_id: String) -> Workshop2Card:
	return _cards.get(recipe_id) as Workshop2Card


func indicator() -> ActivityIndicator:
	return _indicator


func open() -> void:
	var was_open: bool = is_open()
	super()
	if is_open() and not was_open:
		_indicator.hide_progress()
		_indicator.hide_message()


func close() -> void:
	var was_open: bool = is_open()
	super()
	if was_open:
		refresh()


func refresh() -> void:
	super()
	_hide_old_tracking()


func tick(delta_seconds: float) -> void:
	super(delta_seconds)
	_hide_old_tracking()
	_indicator.tick(delta_seconds)


## Começa a fabricar SEM fechar o quadro.
func start_craft(recipe_id: String) -> void:
	var recipe: WorkshopViewModel.RecipeRow = _model.recipe_row(recipe_id)
	if not is_open() or recipe == null or not recipe.is_known or _is_game_paused():
		return
	var reply: BridgePlayerCraftingReplies.StartCraftReply = _bridge.request_start_craft(_actor_id, recipe_id)
	refresh()
	_say(_texts.get_text(reply.text_key))
	if reply.result.ok:
		# O foco vai para o Fechar: um Enter a mais não cancela o que acabou de começar.
		_layout.close_button.grab_focus()


func finish_craft() -> void:
	var was_ready: bool = _model.is_done()
	super()
	if was_ready and is_open() and not _model.is_active():
		_focus_first()


func cancel_craft() -> void:
	if not _model.is_active() or _is_game_paused() or not _bridge.request_cancel_craft(_actor_id).ok:
		return
	# Foi o jogador que cancelou: o aviso de "você se afastou" da base não vale para esta.
	_was_active = false
	refresh()
	_say(_texts.get_text(KEY_CANCELLED_BY_PLAYER))
	if is_open():
		_focus_first()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed(ACTION_CANCEL):
		close()
	elif event.is_action_pressed(InputActions.INTERACT):
		if _model.is_done():
			finish_craft()
		else:
			close()
	else:
		return
	get_viewport().set_input_as_handled()


## Aberto o quadro, o aviso vai no pé dele; fechado, sobre a forja.
func _show_notice(text: String) -> void:
	if is_open():
		_layout.result.text = text
		return
	_notice_left_s = ActivityIndicator.MESSAGE_SECONDS
	_indicator.show_message(text)


func _show() -> void:
	super()
	var is_active: bool = _model.is_active()
	var is_done: bool = is_active and _model.is_done()
	for recipe_id: String in _cards:
		var card: Workshop2Card = _cards[recipe_id]
		if is_active and recipe_id == _model.recipe_id():
			card.show_progress(_model.progress(), _left_text(), "" if is_done else _texts.get_text(KEY_CANCEL_NOTE), is_done, not _is_paused)
		else:
			card.hide_progress()
	if is_open():
		var keys: Dictionary = {"cancel_key": _key_of(ACTION_CANCEL), "interact_key": _key_of(InputActions.INTERACT)}
		_layout.hints.text = _texts.get_text(KEY_READY_HINTS if is_done else KEY_CARD_HINTS, keys)
		return
	_show_indicator(is_active, is_done)


func _show_unavailable() -> void:
	super()
	_indicator.hide_progress()


func _show_recipes() -> void:
	for data: Workshop2CardData in Workshop2Presenter.cards(_model, _texts, _is_paused):
		var card: Workshop2Card = card_of(data.recipe_id)
		if card == null:
			card = _board().add_card(data.recipe_id)
			card.make_pressed.connect(start_craft)
			card.cancel_pressed.connect(cancel_craft)
			card.finish_pressed.connect(finish_craft)
			card.name_track_buttons(_texts.get_text(KEY_CANCEL), _texts.get_text(KEY_FINISH))
			_cards[data.recipe_id] = card
		var values: Array = data.rows.map(func(row: Workshop2CardData.Row) -> String: return row.value)
		var digest: String = str([data.state, data.reason, data.title, values])
		if _shown.get(data.recipe_id, "") != digest:
			_shown[data.recipe_id] = digest
			card.show_recipe(data)


func _focus_first() -> void:
	for recipe: WorkshopViewModel.RecipeRow in _model.recipes():
		var card: Workshop2Card = card_of(recipe.recipe_id)
		if card != null and card.make_button().visible and not card.make_button().disabled:
			card.make_button().grab_focus()
			return
	_layout.close_button.grab_focus()


## Com o quadro fechado: a barra sobre a forja enquanto fabrica; pronta, o aviso fica até concluir.
func _show_indicator(is_active: bool, is_done: bool) -> void:
	if not is_active:
		_indicator.hide_progress()
		if _indicator.is_message_pinned():
			_indicator.hide_message()
		return
	_anchor_forge()
	# Pausado o cancelar não é enviado: o × some.
	_indicator.show_progress(_model.progress(), not is_done and not _is_paused)
	if is_done:
		# Uma recusa recém-dita (peso) fica o tempo dela antes de o aviso de pronta voltar.
		if _notice_left_s <= 0.0:
			_indicator.show_message(_texts.get_text(KEY_READY_AWAY, {"item": _item_name(_model.item_def_id()), "interact_key": _key_of(InputActions.INTERACT)}), 0.0)
	elif _indicator.is_message_pinned():
		_indicator.hide_message()


func _anchor_forge() -> void:
	if _forges.is_empty():
		return
	var nearest: Vector3 = _forges[0]
	if _player != null and is_instance_valid(_player):
		for forge: Vector3 in _forges:
			if forge.distance_squared_to(_player.global_position) < nearest.distance_squared_to(_player.global_position):
				nearest = forge
	_indicator.anchor(nearest)


func _left_text() -> String:
	if _model.is_done():
		return _texts.get_text(KEY_READY, {"item": _item_name(_model.item_def_id())})
	var key: String = KEY_REMAINING_ONE if _model.remaining_minutes() == 1 else KEY_REMAINING
	return _texts.get_text(key, {"minutes": _model.remaining_minutes()})


## O acompanhamento no alto, da base, não aparece nesta tela.
func _hide_old_tracking() -> void:
	if _layout.status != null:
		_layout.status.visible = false


func _board() -> Workshop2Layout:
	return _layout as Workshop2Layout
