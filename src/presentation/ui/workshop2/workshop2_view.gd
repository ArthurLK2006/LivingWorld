class_name Workshop2View
extends WorkshopView
## A oficina do jogo no estilo B: duas páginas (as receitas em casas com a imagem oficial; o detalhe da escolhida com o botão Fabricar) sobre a moldura do inventário (direção de Arthur de 15 e 16/12/2026). O quadro FICA ABERTO enquanto fabrica (direção de 11/12): o andamento, quanto falta, Cancelar e Concluir vão na faixa sob as páginas, à vista seja qual for a receita escolhida; fechado, uma barra sobre a forja mostra o andamento. Muda só a roupa e o jeito de escolher: a ponte, os pedidos e as regras são os da oficina de hoje.
## Escolher é focar ou clicar numa casa; fabricar é o botão do detalhe (Enter também). `LW_WORKSHOP_CLASSIC=1` volta ao painel de hoje (`main_world_view.gd`).

const KEY_CANCEL: String = "ui.craft.cancel"
const KEY_CANCEL_NOTE: String = "ui.craft.cancel_note"
const KEY_CANCELLED_BY_PLAYER: String = "ui.craft.cancelled_by_player"
const KEY_READY: String = Workshop2Presenter.KEY_READY
const KEY_READY_AWAY: String = "ui.craft.ready_away"
const KEY_FINISH: String = "ui.craft.finish"
const KEY_CARD_HINTS: String = "ui.craft.card_hints"
const KEY_READY_HINTS: String = "ui.craft.ready_hints"
const KEY_RECIPES: String = "ui.craft.recipes"
const KEY_BRAND: String = "ui.inventory2.brand"
const INDICATOR_NAME: String = "Workshop2Indicator"
const WORKSHOP_KIND: String = "workshop"

var _tiles: Dictionary[String, Workshop2Tile] = {}
var _shown: Dictionary[String, String] = {}
var _selected: String = ""
var _shown_detail: String = ""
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
	var board: Workshop2Layout = _board()
	board.chrome.brand.name_label.text = _texts.get_text(KEY_BRAND)
	board.recipes_title.text = _texts.get_text(KEY_RECIPES)
	# O ✕ é desenhado: o texto do botão da base ("Fechar") vai só na dica.
	board.close_button.tooltip_text = board.close_button.text
	board.close_button.text = ""
	board.strip.name_buttons(_texts.get_text(KEY_CANCEL), _texts.get_text(KEY_FINISH))
	board.strip.cancel_pressed.connect(cancel_craft)
	board.strip.finish_pressed.connect(finish_craft)
	board.detail.make_pressed.connect(_on_make_pressed)
	for point: BridgeReplies.PointReply in bridge.peek_points_of_interest().points:
		if point.kind == WORKSHOP_KIND:
			_forges.append(Vector3(point.x, point.y, point.z))
	return true


## A câmera e o corpo do jogador, para o indicador aparecer sobre a forja.
func follow(camera: Camera3D, player: Node3D) -> void:
	_player = player
	_indicator.follow(camera)


func tile_of(recipe_id: String) -> Workshop2Tile:
	return _tiles.get(recipe_id) as Workshop2Tile


func selected_id() -> String:
	return _selected


func detail() -> Workshop2Detail:
	return _board().detail


func strip() -> Workshop2Strip:
	return _board().strip


func indicator() -> ActivityIndicator:
	return _indicator


func open() -> void:
	var was_open: bool = is_open()
	super()
	if is_open() and not was_open:
		_board().show_veil(true)
		_indicator.hide_progress()
		_indicator.hide_message()


func close() -> void:
	var was_open: bool = is_open()
	super()
	if was_open:
		_board().show_veil(false)
		refresh()


func tick(delta_seconds: float) -> void:
	super(delta_seconds)
	_indicator.tick(delta_seconds)


## Escolhe a receita: a casa fica apertada (as outras soltas) e o detalhe passa a mostrá-la. Id desconhecido não faz nada.
func select_recipe(recipe_id: String) -> void:
	if not _tiles.has(recipe_id):
		return
	_selected = recipe_id
	for id: String in _tiles:
		_tiles[id].set_pressed_no_signal(id == recipe_id)
	_show_detail()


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
	# A faixa do andamento é só da fabricação em curso (a base a mostraria também por um aviso, que aqui vai no pé).
	_layout.status.visible = is_active
	if is_active:
		if is_done:
			_layout.progress.text = _left_text()
		_board().strip.show_actions(is_done, not _is_paused, "" if is_done else _texts.get_text(KEY_CANCEL_NOTE))
	if is_open():
		var keys: Dictionary = {"cancel_key": _key_of(ACTION_CANCEL), "interact_key": _key_of(InputActions.INTERACT)}
		_layout.hints.text = _texts.get_text(KEY_READY_HINTS if is_done else KEY_CARD_HINTS, keys)
		return
	_show_indicator(is_active, is_done)


func _show_unavailable() -> void:
	super()
	_indicator.hide_progress()
	_board().detail.clear()
	_board().detail_title.text = ""
	_shown_detail = ""


## Uma casa por receita, criada uma vez e reescrita no lugar só quando muda (o foco sobrevive); depois o detalhe da escolhida. Sem escolha válida, vale a primeira receita que dá para fazer ou, não havendo, a primeira.
func _show_recipes() -> void:
	var recipes: Array[Workshop2RecipeData] = Workshop2Presenter.recipes(_model, _texts, _is_paused)
	for data: Workshop2RecipeData in recipes:
		var tile: Workshop2Tile = tile_of(data.recipe_id)
		if tile == null:
			tile = _board().add_tile(data.recipe_id)
			tile.focus_entered.connect(select_recipe.bind(data.recipe_id))
			tile.pressed.connect(_on_tile_pressed.bind(data.recipe_id))
			_tiles[data.recipe_id] = tile
		var digest: String = data.digest()
		if _shown.get(data.recipe_id, "") != digest:
			_shown[data.recipe_id] = digest
			tile.show_recipe(data)
	if not _tiles.has(_selected):
		_selected = _first_choice(recipes)
	select_recipe(_selected)


func _show_detail() -> void:
	var row: WorkshopViewModel.RecipeRow = _model.recipe_row(_selected)
	if row == null:
		return
	var data: Workshop2RecipeData = Workshop2Presenter.recipe(row, _model, _texts, _is_paused)
	var digest: String = data.digest()
	if digest == _shown_detail:
		return
	_shown_detail = digest
	_board().detail_title.text = data.title
	_board().detail.show_recipe(data, WorkshopLayout.MAKE_PREFIX + data.recipe_id)


func _first_choice(recipes: Array[Workshop2RecipeData]) -> String:
	for data: Workshop2RecipeData in recipes:
		if data.state == Workshop2RecipeData.State.READY:
			return data.recipe_id
	return recipes[0].recipe_id if not recipes.is_empty() else ""


## Clicar numa casa (ou Enter nela) escolhe a receita e leva o foco ao botão Fabricar, se ele liga: o segundo Enter fabrica.
func _on_tile_pressed(recipe_id: String) -> void:
	select_recipe(recipe_id)
	var make: Button = _board().detail.make_button()
	if not make.disabled:
		make.grab_focus()


func _on_make_pressed() -> void:
	start_craft(_selected)


## O foco inicial: o botão Fabricar da escolhida, se liga; senão a casa dela; senão o Fechar.
func _focus_first() -> void:
	var make: Button = _board().detail.make_button()
	if not _selected.is_empty() and not make.disabled:
		make.grab_focus()
	elif tile_of(_selected) != null:
		tile_of(_selected).grab_focus()
	else:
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


func _board() -> Workshop2Layout:
	return _layout as Workshop2Layout
