extends GutTest
## A oficina com o quadro de receitas (`Workshop2View`) numa partida real: cartões, Fabricar com o quadro aberto, andamento no cartão, indicador sobre a forja, Cancelar, Concluir, afastamento e teclado; e, na cena principal, quem o jogo monta.
## [LIM] Sem janela não há pixel: desenho e cor não são conferidos.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const CLASSIC_ENV: String = "LW_WORKSHOP_CLASSIC"
const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const SWORD_RECIPE: String = "forge_sword"
const SWORD: String = "item_sword"
const METAL: String = "metal"
const HELD: int = 6
const RECIPES_DIR: String = "res://data/character"
const BESIDE_M: float = 2.0
const FAR_M: float = 80.0
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4
const BASE_SIZE: Vector2i = Vector2i(1152, 648)

var _texts: UiText
## A receita da espada vem dos dados: quantidade de metal e tempo mudam sem o teste precisar mudar.
var _recipe: ForgeRecipeDef
var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _body: PlayerBody
var _workshop: Workshop2View
var _actor_id: int = 0
var _old_size: Vector2i


func before_all() -> void:
	_texts = UiText.from_file(UiText.DEFAULT_PATH).texts
	for recipe: ForgeRecipeDef in ForgeRecipeLoader.load_dir(RECIPES_DIR).recipes:
		if recipe.id == SWORD_RECIPE:
			_recipe = recipe


func before_each() -> void:
	_old_size = get_tree().root.size
	get_tree().root.size = BASE_SIZE
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	var terrain: TerrainView = TerrainView.new()
	add_child_autofree(terrain)
	terrain.setup(_bridge)
	terrain.set_focus(_forge())
	terrain.process_budget(HUGE_BUDGET_MS)
	for _frame: int in COLLISION_FRAMES:
		await get_tree().physics_frame
	var reference: Node3D = Node3D.new()
	add_child_autofree(reference)
	_body = PlayerBody.new()
	add_child_autofree(_body)
	assert_true(_body.setup(_bridge, terrain, reference))
	_body.set_physics_process(false)
	_actor_id = _body.get_actor_id()
	_stand_at(_forge() + Vector3(-BESIDE_M, 0.0, 0.0))
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, METAL, HELD).ok)
	_workshop = Workshop2View.new()
	add_child_autofree(_workshop)
	assert_true(_workshop.setup(_bridge, _texts, _actor_id, []))
	_workshop.set_process(false)


func after_each() -> void:
	_app.free()
	_host.runner.finish()
	_host.free()
	get_tree().root.size = _old_size


func test_the_board_has_a_card_per_recipe_with_the_real_numbers_and_fits_the_screen() -> void:
	_workshop.activate()
	await get_tree().process_frame
	await get_tree().process_frame
	var model: WorkshopViewModel = _model()
	for recipe: WorkshopViewModel.RecipeRow in model.recipes():
		var card: Workshop2Card = _workshop.card_of(recipe.recipe_id)
		assert_not_null(card, recipe.recipe_id)
		assert_eq(card.make_button().disabled, not recipe.is_known or recipe.held < recipe.quantity, recipe.recipe_id)
	assert_eq(_card_text("Wk2Value1"), _texts.get_text("ui.craft.card_held", {"held": HELD}))
	var panel: Control = _node(WorkshopLayout.PANEL_NAME)
	assert_true(Rect2(Vector2.ZERO, panel.get_viewport_rect().size).encloses(panel.get_global_rect()), "O quadro cabe na tela.")
	var scroll: ScrollContainer = _node("Workshop2Scroll") as ScrollContainer
	assert_false(scroll.get_h_scroll_bar().visible, "Três cartões cabem sem rolar.")


func test_the_focus_starts_on_the_first_recipe_and_the_world_cross_never_takes_it() -> void:
	_workshop.activate()
	assert_eq(get_viewport().gui_get_focus_owner(), _workshop.card_of(SWORD_RECIPE).make_button())
	var cross: Button = _node(ActivityIndicator.STOP_NAME) as Button
	assert_eq([cross.focus_mode, cross.button_mask], [Control.FOCUS_NONE, MOUSE_BUTTON_MASK_LEFT])


func test_make_keeps_the_board_open_and_the_card_tracks_the_craft() -> void:
	_make_a_sword()
	assert_true(_workshop.is_open(), "Fabricar não fecha o quadro.")
	var card: Workshop2Card = _workshop.card_of(SWORD_RECIPE)
	assert_true(card.is_tracking())
	assert_false(card.make_button().visible)
	assert_eq(_card_text(Workshop2Card.LEFT_NAME), _texts.get_text("ui.craft.remaining", {"minutes": _recipe.duration_minutes}))
	assert_true(_card_node(Workshop2Card.CANCEL_NAME).visible)
	assert_false(_card_node(Workshop2Card.FINISH_NAME).visible)
	assert_ne(get_viewport().gui_get_focus_owner(), _card_node(Workshop2Card.CANCEL_NAME), "Um Enter a mais não cancela.")
	assert_false(_node(WorkshopLayout.STATUS_NAME).visible, "Sem o cartão grande no alto.")
	var half: int = floori(_recipe.duration_minutes / 2.0)
	_advance(half)
	_workshop.refresh()
	assert_almost_eq((_card_node(Workshop2Card.BAR_NAME) as ProgressBar).value, float(half) / _recipe.duration_minutes, 0.001)


func test_cancel_in_the_card_keeps_the_material_and_says_it_was_the_player() -> void:
	_make_a_sword()
	(_card_node(Workshop2Card.CANCEL_NAME) as Button).pressed.emit()
	assert_false(_bridge.peek_craft(_actor_id).active, "A simulação cancelou.")
	assert_eq(_held(METAL), HELD, "Cancelar não gasta o material.")
	assert_eq((_node(WorkshopLayout.RESULT_NAME) as Label).text, _texts.get_text("ui.craft.cancelled_by_player"))
	assert_false(_workshop.card_of(SWORD_RECIPE).is_tracking())
	assert_true(_workshop.card_of(SWORD_RECIPE).make_button().visible)


func test_when_ready_finish_in_the_card_delivers_one_sword() -> void:
	var swords: int = _swords()
	_make_a_sword()
	_advance(_recipe.duration_minutes)
	_workshop.refresh()
	assert_eq(_card_text(Workshop2Card.LEFT_NAME), _texts.get_text("ui.craft.ready", {"item": _texts.get_text("item.item_sword.name")}))
	var finish: Button = _card_node(Workshop2Card.FINISH_NAME) as Button
	assert_true(finish.visible)
	finish.pressed.emit()
	finish.pressed.emit()
	assert_eq([_swords(), _held(METAL)], [swords + 1, HELD - _recipe.quantity], "Uma espada, e o metal dela.")
	assert_true(_workshop.is_open(), "O quadro segue aberto mostrando o resultado.")
	assert_false(_workshop.card_of(SWORD_RECIPE).is_tracking())


func test_closed_board_leaves_only_a_small_bar_over_the_forge() -> void:
	_make_a_sword()
	_workshop.close()
	var row: Control = _node(ActivityIndicator.ROW_NAME)
	assert_true(row.visible)
	assert_false(_node(WorkshopLayout.STATUS_NAME).visible)
	_advance(_recipe.duration_minutes)
	_workshop.refresh()
	assert_true(_workshop.indicator().is_message_pinned())
	assert_eq((_node(ActivityIndicator.MESSAGE_NAME) as Label).text, _texts.get_text("ui.craft.ready_away", {"item": _texts.get_text("item.item_sword.name"), "interact_key": "E"}))
	assert_false(_node(ActivityIndicator.STOP_NAME).visible, "Pronta, não há × para jogar fora a peça.")
	_workshop.open()
	assert_false(row.is_visible_in_tree() and row.visible, "Aberto o quadro, o indicador sai.")


func test_the_cross_over_the_forge_cancels_and_keeps_the_material() -> void:
	_make_a_sword()
	_workshop.close()
	(_node(ActivityIndicator.STOP_NAME) as Button).pressed.emit()
	assert_false(_bridge.peek_craft(_actor_id).active)
	assert_eq(_held(METAL), HELD)
	assert_eq((_node(ActivityIndicator.MESSAGE_NAME) as Label).text, _texts.get_text("ui.craft.cancelled_by_player"))
	assert_false(_node(ActivityIndicator.ROW_NAME).visible)


func test_walking_away_cancels_with_the_distance_notice() -> void:
	_make_a_sword()
	_workshop.close()
	_stand_at(_forge() + Vector3(-FAR_M, 0.0, 0.0))
	_advance(1)
	_workshop.refresh()
	assert_eq((_node(ActivityIndicator.MESSAGE_NAME) as Label).text, _texts.get_text("ui.craft.cancelled"))
	assert_eq(_held(METAL), HELD)


func test_e_concludes_when_ready_and_closes_otherwise_and_escape_always_closes() -> void:
	var swords: int = _swords()
	_make_a_sword()
	_press(InputActions.INTERACT)
	assert_false(_workshop.is_open(), "Sem estar pronta, E fecha.")
	_workshop.open()
	_advance(_recipe.duration_minutes)
	_workshop.refresh()
	_press(InputActions.INTERACT)
	assert_eq(_swords(), swords + 1, "Pronta, E conclui.")
	assert_true(_workshop.is_open())
	_press(WorkshopView.ACTION_CANCEL)
	assert_false(_workshop.is_open(), "Esc fecha.")


func test_the_scene_mounts_the_board_and_the_variable_brings_the_panel_back() -> void:
	var old: String = OS.get_environment(CLASSIC_ENV)
	for classic: bool in [false, true]:
		if classic:
			OS.set_environment(CLASSIC_ENV, "1")
		else:
			OS.unset_environment(CLASSIC_ENV)
		var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
		add_child(main)
		await get_tree().process_frame
		assert_eq(main.get_node("WorkshopView") is Workshop2View, not classic, "variável=%s" % classic)
		remove_child(main)
		main.free()
	if old.is_empty():
		OS.unset_environment(CLASSIC_ENV)
	else:
		OS.set_environment(CLASSIC_ENV, old)


func test_a_refused_conclusion_with_the_board_closed_stays_long_enough_to_be_read() -> void:
	_workshop.open()
	_workshop.start_craft(SWORD_RECIPE)
	_workshop.close()
	# O metal sai da mochila antes de concluir: a forja recusa (o material só é cobrado na conclusão).
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(_actor_id, market_id, METAL, HELD).ok)
	_advance(_recipe.duration_minutes)
	_workshop.refresh()
	var ready_notice: String = _away_message()
	_workshop.finish_craft()
	var refusal: String = _away_message()
	assert_ne(refusal, ready_notice, "A forja recusa e diz por quê.")
	assert_true(_model().is_active(), "A fabricação segue pendente.")
	_workshop.refresh()
	assert_eq(_away_message(), refusal, "A leitura seguinte não passa o aviso de pronta por cima.")
	_workshop.tick(ActivityIndicator.MESSAGE_SECONDS + 1.0)
	_workshop.refresh()
	assert_eq(_away_message(), ready_notice, "Depois do tempo dela, volta o aviso de pronta.")


func _away_message() -> String:
	return (_workshop.indicator().find_child(ActivityIndicator.MESSAGE_NAME, true, false) as Label).text


func _make_a_sword() -> void:
	_workshop.activate()
	_workshop.card_of(SWORD_RECIPE).make_button().pressed.emit()


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	_workshop._input(event)


func _card_node(node_name: String) -> Control:
	return _workshop.card_of(SWORD_RECIPE).find_child(node_name, true, false) as Control


func _forge() -> Vector3:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == WORKSHOP_POI:
			return Vector3(point.x, point.y, point.z)
	return Vector3.ZERO


func _stand_at(position: Vector3) -> void:
	_body.global_position = position
	assert_true(_bridge.request_report_position(_actor_id, position, 0.0).ok)


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


func _model() -> WorkshopViewModel:
	var model: WorkshopViewModel = WorkshopViewModel.new()
	assert_true(model.refresh(_bridge, _actor_id))
	return model


func _held(good_id: String) -> int:
	for held: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if held["good_id"] == good_id:
			return int(held["quantity"])
	return 0


func _swords() -> int:
	return _model().items().filter(func(item: WorkshopViewModel.ItemRow) -> bool: return item.def_id == SWORD).size()


func _node(node_name: String) -> Control:
	return _workshop.find_child(node_name, true, false) as Control


func _card_text(node_name: String) -> String:
	return (_workshop.card_of(SWORD_RECIPE).find_child(node_name, true, false) as Label).text
