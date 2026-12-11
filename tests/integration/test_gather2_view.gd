extends GutTest
## A coleta com o cartão no canto (`Gather2View`) numa partida real: tecla perto do bosque, tempo da simulação, entrega, parada e recusa; e, na cena principal, quem o jogo monta.
## [LIM] Sem janela não há pixel: desenho e cor não são conferidos.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const CLASSIC_ENV: String = "LW_GATHER_CLASSIC"
const SETTLEMENT: String = "test_settlement_a"
const WOOD_POI: String = "poi_wood_a"
const WOOD: String = "wood"
const WOOD_MINUTES: int = 10
const HALF_MINUTES: int = 5
const WOOD_YIELD: int = 3
const BESIDE_M: float = 2.0
const FAR_M: float = 80.0
const MAX_FILL: int = 80
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4

var _texts: UiText
var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _body: PlayerBody
var _interaction: InteractionView
var _gather: Gather2View
var _actor_id: int = 0
var _market_id: int = 0


func before_all() -> void:
	_texts = UiText.from_file(UiText.DEFAULT_PATH).texts


func before_each() -> void:
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	var terrain: TerrainView = TerrainView.new()
	add_child_autofree(terrain)
	terrain.setup(_bridge)
	terrain.set_focus(_wood_position())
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
	_market_id = _host.economy.peek_market_of(SETTLEMENT).market_id
	var prompt: Label = Label.new()
	var result: Label = Label.new()
	add_child_autofree(prompt)
	add_child_autofree(result)
	_interaction = InteractionView.new()
	add_child_autofree(_interaction)
	assert_true(_interaction.setup(_bridge, _body, terrain, _texts, prompt, result))
	_gather = Gather2View.new()
	add_child_autofree(_gather)
	assert_true(_gather.setup(_bridge, _texts, _actor_id))
	_gather.set_process(false)
	_interaction.gather_requested.connect(_gather.refresh)


func after_each() -> void:
	_app.free()
	_host.runner.finish()
	_host.free()


func test_the_card_only_exists_while_gathering_and_shows_the_real_numbers() -> void:
	assert_false(_gather.card().visible, "Parado não há cartão.")
	_start_gathering()
	assert_true(_gather.card().visible)
	assert_eq(_shown("Ga2Title"), _texts.get_text("good.wood.name"))
	assert_eq(_shown("Ga2Lead"), _texts.get_text("ui.gather.remaining", {"minutes": WOOD_MINUTES, "quantity": WOOD_YIELD}))
	var node: Dictionary = _wood_node()
	assert_eq(_shown("Ga2Note0"), _texts.get_text("ui.gather.stock.wood", {"stock": node["stock"], "max": node["max"]}))
	_advance(HALF_MINUTES)
	_gather.refresh()
	assert_almost_eq((_gather.find_child("Ga2Bar", true, false) as ProgressBar).value, 0.5, 0.001)
	assert_true(_gather.card().stop_button().visible)


func test_delivery_happens_once_and_the_card_says_what_came_in() -> void:
	_start_gathering()
	_advance(WOOD_MINUTES)
	_gather.refresh()
	assert_eq(_owned(WOOD), WOOD_YIELD, "A madeira entra na mochila.")
	assert_eq(_shown("Ga2Title"), _texts.get_text("ui.gather.result", {"quantity": WOOD_YIELD, "good": _texts.get_text("good.wood.name")}))
	var wallet: BridgePlayerEconomyReplies.PlayerEconomyReply = _bridge.peek_player_economy(_actor_id)
	assert_eq(_shown("Ga2Lead"), _texts.get_text("ui.gather.carrying", {"held": WOOD_YIELD, "weight": wallet.carried_weight, "capacity": wallet.capacity}), "O que se carrega é o de depois da entrega.")
	assert_false(_gather.card().stop_button().visible)
	_gather.refresh()
	assert_eq(_owned(WOOD), WOOD_YIELD, "Reler não entrega de novo.")
	_gather.tick(GatherView.RESULT_TEXT_SECONDS + 1.0)
	assert_false(_gather.card().visible, "Passado o aviso, o cartão some.")


func test_the_stop_button_cancels_in_the_simulation_and_says_so() -> void:
	_start_gathering()
	_gather.card().stop_button().pressed.emit()
	assert_false(_bridge.peek_gather(_actor_id).active, "A simulação cancelou.")
	assert_eq(_shown("Ga2Title"), _texts.get_text("ui.gather.stopped"))
	_gather.refresh()
	assert_eq(_shown("Ga2Title"), _texts.get_text("ui.gather.stopped"), "O aviso é o da parada, não o de afastamento.")
	_advance(WOOD_MINUTES)
	_gather.refresh()
	assert_eq(_owned(WOOD), 0, "Nada vem de uma coleta parada.")


func test_walking_away_says_the_gathering_was_cancelled() -> void:
	_start_gathering()
	_stand_at(_wood_position() + Vector3(-FAR_M, 0.0, 0.0))
	_advance(1)
	_gather.refresh()
	assert_false(_bridge.peek_gather(_actor_id).active)
	assert_eq(_shown("Ga2Title"), _texts.get_text(GatherView.KEY_CANCELLED))


func test_a_refused_delivery_stays_on_screen_while_the_gathering_is_pending() -> void:
	_start_gathering()
	for good_id: String in ["ore", "bread"]:
		for _unit: int in MAX_FILL:
			if not _host.economy.request_transfer_goods(_market_id, _actor_id, good_id, 1).ok:
				break
	_advance(WOOD_MINUTES)
	_gather.refresh()
	var refusal: String = _shown("Ga2Title")
	assert_eq(_owned(WOOD), 0, "Sem espaço, a madeira não vem.")
	assert_false(refusal.is_empty())
	_gather.tick(GatherView.RESULT_TEXT_SECONDS + 1.0)
	assert_true(_bridge.peek_gather(_actor_id).active, "A coleta segue pendente.")
	assert_eq([_gather.card().visible, _shown("Ga2Title")], [true, refusal], "A recusa não some enquanto a coleta espera.")


func test_the_scene_mounts_the_card_and_the_variable_brings_the_panel_back() -> void:
	var old: String = OS.get_environment(CLASSIC_ENV)
	for classic: bool in [false, true]:
		if classic:
			OS.set_environment(CLASSIC_ENV, "1")
		else:
			OS.unset_environment(CLASSIC_ENV)
		var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
		add_child(main)
		await get_tree().process_frame
		var view: Node = main.get_node("GatherView")
		assert_eq(view is Gather2View, not classic, "variável=%s" % classic)
		if not classic:
			var card: Control = (view as Gather2View).card()
			assert_eq([card.mouse_filter, (card as Gather2Card).stop_button().focus_mode], [Control.MOUSE_FILTER_IGNORE, Control.FOCUS_NONE])
		remove_child(main)
		main.free()
	if old.is_empty():
		OS.unset_environment(CLASSIC_ENV)
	else:
		OS.set_environment(CLASSIC_ENV, old)


func _wood_position() -> Vector3:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == WOOD_POI:
			return Vector3(point.x, point.y, point.z)
	return Vector3.ZERO


func _stand_at(position: Vector3) -> void:
	_body.global_position = position
	assert_true(_bridge.request_report_position(_actor_id, position, 0.0).ok)
	_interaction.refresh()


func _start_gathering() -> void:
	assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, "tool", 1).ok)
	_stand_at(_wood_position() + Vector3(-BESIDE_M, 0.0, 0.0))
	assert_true(_interaction.interact(), "A tecla perto do bosque inicia a coleta.")


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


func _owned(good_id: String) -> int:
	for held: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if held["good_id"] == good_id:
			return int(held["quantity"])
	return 0


func _wood_node() -> Dictionary:
	var model: GatherViewModel = GatherViewModel.new()
	model.refresh(_bridge, _actor_id)
	for row: GatherViewModel.NodeRow in model.nodes():
		if row.node_id == model.node_id():
			return {"stock": row.stock, "max": row.max_stock}
	return {}


func _shown(node_name: String) -> String:
	var label: Label = _gather.find_child(node_name, true, false) as Label
	return "" if label == null else label.text
