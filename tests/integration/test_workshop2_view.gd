extends GutTest
## A oficina com o quadro de receitas (`Workshop2View`) numa partida real: cartões, Fabricar, acompanhamento, Cancelar, Concluir, afastamento e teclado; e, na cena principal, quem o jogo monta.
## [LIM] Sem janela não há pixel: desenho e cor não são conferidos.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const CLASSIC_ENV: String = "LW_WORKSHOP_CLASSIC"
const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const SWORD_RECIPE: String = "forge_sword"
const SWORD: String = "item_sword"
const METAL: String = "metal"
const HELD: int = 6
const SWORD_METAL: int = 3
const SWORD_MINUTES: int = 20
const BESIDE_M: float = 2.0
const FAR_M: float = 80.0
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4
const BASE_SIZE: Vector2i = Vector2i(1152, 648)

var _texts: UiText
var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _body: PlayerBody
var _workshop: Workshop2View
var _actor_id: int = 0
var _old_size: Vector2i


func before_all() -> void:
	_texts = UiText.from_file(UiText.DEFAULT_PATH).texts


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


func test_the_focus_starts_on_the_first_recipe_and_the_world_buttons_never_take_it() -> void:
	_workshop.activate()
	assert_eq(get_viewport().gui_get_focus_owner(), _workshop.card_of(SWORD_RECIPE).make_button())
	for button_name: String in [Workshop2Layout.CANCEL_NAME, Workshop2Layout.FINISH_NAME]:
		var button: Button = _node(button_name) as Button
		assert_eq([button.focus_mode, button.button_mask], [Control.FOCUS_NONE, MOUSE_BUTTON_MASK_LEFT], button_name)


func test_make_closes_the_board_and_the_tracking_offers_only_cancel() -> void:
	_make_a_sword()
	assert_false(_workshop.is_open())
	assert_true(_node(WorkshopLayout.STATUS_NAME).visible)
	assert_true(_node(Workshop2Layout.CANCEL_NAME).visible)
	assert_false(_node(Workshop2Layout.FINISH_NAME).visible)
	assert_eq((_node(Workshop2Layout.NOTE_NAME) as Label).text, _texts.get_text("ui.craft.cancel_note"))


func test_cancel_keeps_the_material_and_says_it_was_the_player() -> void:
	_make_a_sword()
	(_node(Workshop2Layout.CANCEL_NAME) as Button).pressed.emit()
	assert_false(_bridge.peek_craft(_actor_id).active, "A simulação cancelou.")
	assert_eq(_held(METAL), HELD, "Cancelar não gasta o material.")
	_workshop.refresh()
	assert_eq((_node(WorkshopLayout.NOTICE_NAME) as Label).text, _texts.get_text("ui.craft.cancelled_by_player"))
	assert_false(_node(Workshop2Layout.CANCEL_NAME).get_parent().visible)


func test_when_ready_finish_delivers_one_sword() -> void:
	var swords: int = _swords()
	_make_a_sword()
	_advance(SWORD_MINUTES)
	_workshop.refresh()
	assert_eq((_node(WorkshopLayout.PROGRESS_NAME) as Label).text, _texts.get_text("ui.craft.ready", {"item": _texts.get_text("item.item_sword.name")}))
	var finish: Button = _node(Workshop2Layout.FINISH_NAME) as Button
	assert_true(finish.visible)
	finish.pressed.emit()
	finish.pressed.emit()
	assert_eq([_swords(), _held(METAL)], [swords + 1, HELD - SWORD_METAL], "Uma espada, e o metal dela.")
	assert_false(finish.get_parent().visible)


func test_walking_away_cancels_with_the_distance_notice() -> void:
	_make_a_sword()
	_stand_at(_forge() + Vector3(-FAR_M, 0.0, 0.0))
	_advance(1)
	_workshop.refresh()
	assert_eq((_node(WorkshopLayout.NOTICE_NAME) as Label).text, _texts.get_text("ui.craft.cancelled"))
	assert_eq(_held(METAL), HELD)


func test_reopening_while_crafting_hides_the_tracking_and_blocks_the_cards() -> void:
	_make_a_sword()
	_workshop.open()
	assert_false(_node(WorkshopLayout.STATUS_NAME).visible)
	assert_true(_workshop.card_of(SWORD_RECIPE).make_button().disabled)
	_workshop.close()
	assert_true(_node(WorkshopLayout.STATUS_NAME).visible, "Fechado o quadro, o acompanhamento volta na hora.")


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


func _make_a_sword() -> void:
	_workshop.activate()
	_workshop.card_of(SWORD_RECIPE).make_button().pressed.emit()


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
