extends GutTest
## A coleta com a barra sobre o recurso (`Gather2View`, sem cartão) numa partida real: tecla perto do bosque, tempo da simulação, entrega, parada e recusa; e, na cena principal, quem o jogo monta.
## [LIM] Sem janela não há pixel: desenho e cor não são conferidos.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const CLASSIC_ENV: String = "LW_GATHER_CLASSIC"
const SETTLEMENT: String = "test_settlement_a"
const WOOD_POI: String = "poi_wood_a"
const WOOD: String = "wood"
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
## A duração e o rendimento são regra da simulação (o balanceamento muda): lidos logo depois de começar.
var _duration: int = 0
var _yield: int = 0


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


func test_the_bar_only_exists_while_gathering_and_follows_the_progress() -> void:
	assert_false(_row().visible, "Parado não há nada na tela.")
	_start_gathering()
	assert_true(_row().visible)
	assert_true((_gather.find_child(ActivityIndicator.STOP_NAME, true, false) as Button).visible)
	_advance(1)
	_gather.refresh()
	assert_almost_eq((_gather.find_child(ActivityIndicator.BAR_NAME, true, false) as ProgressBar).value, 1.0 / float(_duration), 0.001)
	assert_eq(_gather.indicator().gain_count(), 0, "Nada entrou ainda: nada sobe.")


func test_the_bar_sits_above_the_resource_on_screen() -> void:
	var camera: Camera3D = Camera3D.new()
	add_child_autofree(camera)
	camera.global_position = _wood_position() + Vector3(0.0, 6.0, 12.0)
	camera.look_at(_wood_position() + Vector3(0.0, ActivityIndicator.HEIGHT_M, 0.0))
	_gather.follow(camera)
	_start_gathering()
	var expected: Vector2 = camera.unproject_position(_wood_position() + Vector3(0.0, ActivityIndicator.HEIGHT_M, 0.0))
	assert_almost_eq(_gather.indicator().screen_position(), expected, Vector2.ONE, "A barra fica sobre o bosque.")


func test_the_part_done_so_far_shows_beside_the_bar_and_leaves_with_it() -> void:
	_start_gathering()
	var count: Label = _gather.find_child(ActivityIndicator.COUNT_NAME, true, false) as Label
	_advance(_half())
	_gather.refresh()
	assert_eq([count.visible, count.text], [true, _texts.get_text(Gather2View.KEY_SO_FAR, {"done": 1, "quantity": _yield})], "Na metade do tempo, uma unidade já cumprida.")
	assert_eq(_floated(), _owned(WOOD), "Só sobe o que de fato entrou na mochila.")
	_press_stop()
	assert_false(count.is_visible_in_tree(), "Sem a barra, sem a contagem.")


func test_delivery_happens_once_and_only_what_came_in_floats_up() -> void:
	_start_gathering()
	_advance(_duration)
	_gather.refresh()
	assert_eq(_owned(WOOD), _yield, "A madeira entra na mochila.")
	assert_eq(_floated(), _yield, "O que sobe soma exatamente o que entrou.")
	assert_false(_row().visible, "Acabou: a barra some.")
	assert_false((_gather.find_child(ActivityIndicator.MESSAGE_NAME, true, false) as Label).visible, "Veio tudo: sem aviso.")
	var floats: int = _gather.indicator().gain_count()
	_gather.refresh()
	assert_eq([_owned(WOOD), _gather.indicator().gain_count()], [_yield, floats], "Reler não entrega nem anuncia de novo.")
	_gather.tick(ActivityIndicator.GAIN_SECONDS + 0.1)
	assert_eq(_gather.indicator().gain_count(), 0, "O +N sobe e some.")


func test_minute_by_minute_what_floats_up_is_exactly_what_entered() -> void:
	_start_gathering()
	for minute: int in _duration:
		_advance(1)
		_gather.refresh()
		assert_eq(_floated(), _owned(WOOD), "Minuto %d: cada unidade sobe quando entra, uma vez só." % (minute + 1))
	assert_eq([_floated(), _bridge.peek_gather(_actor_id).active], [_yield, false])


func test_when_less_comes_in_than_announced_it_says_how_much_stayed() -> void:
	_start_gathering()
	_advance(1)
	var wood_weight: int = _weight_of_one(WOOD)
	_fill_pack()
	for _unit: int in MAX_FILL:
		if _free_weight() >= wood_weight:
			break
		assert_true(_host.economy.request_transfer_goods(_actor_id, _market_id, "ore", 1).ok, "Sobra lugar para uma parte só.")
	_advance(_duration - 1)
	_gather.refresh()
	var kept: int = _owned(WOOD)
	assert_between(kept, 1, _yield - 1, "Nem tudo coube.")
	assert_eq(_shown(ActivityIndicator.MESSAGE_NAME), _texts.get_text(Gather2View.KEY_SHORT, {"done": kept, "quantity": _yield}))
	assert_false(_gather.indicator().is_message_pinned(), "É um aviso curto.")


func test_the_stop_button_cancels_in_the_simulation_and_says_so() -> void:
	_start_gathering()
	_press_stop()
	assert_false(_bridge.peek_gather(_actor_id).active, "A simulação cancelou.")
	assert_eq(_shown(ActivityIndicator.MESSAGE_NAME), _texts.get_text("ui.gather.stopped"))
	assert_false(_row().visible)
	_gather.refresh()
	assert_eq(_shown(ActivityIndicator.MESSAGE_NAME), _texts.get_text("ui.gather.stopped"), "O aviso é o da parada, não o de afastamento.")
	assert_eq(_gather.indicator().gain_count(), 0, "Parou no começo: nada entrou, nada sobe.")
	_gather.tick(ActivityIndicator.MESSAGE_SECONDS + 0.1)
	assert_false((_gather.find_child(ActivityIndicator.MESSAGE_NAME, true, false) as Label).visible, "O aviso some sozinho.")


func test_what_entered_the_backpack_by_the_time_of_stopping_floats_up() -> void:
	_start_gathering()
	_advance(_half())
	_press_stop()
	assert_eq(_owned(WOOD), 1, "Quem para na metade fica com a unidade já cumprida.")
	assert_eq(_gather.indicator().gain_count(), 1)
	assert_eq(_floated(), 1)


func test_walking_away_says_the_gathering_stopped() -> void:
	_start_gathering()
	_advance(_half())
	_gather.refresh()
	_stand_at(_wood_position() + Vector3(-FAR_M, 0.0, 0.0))
	_advance(1)
	_gather.refresh()
	assert_false(_bridge.peek_gather(_actor_id).active)
	assert_eq(_shown(ActivityIndicator.MESSAGE_NAME), _texts.get_text(GatherView.KEY_CANCELLED))
	var came: int = _owned(WOOD)
	assert_between(came, 1, _yield - 1, "Afastar-se deixa a parte cumprida, não tudo.")
	assert_eq(_gather.indicator().gain_count(), 1)
	assert_eq(_floated(), came)


func test_a_refused_delivery_stays_on_screen_while_the_gathering_is_pending() -> void:
	_start_gathering()
	_fill_pack()
	_advance(_duration)
	_gather.refresh()
	var refusal: String = _shown(ActivityIndicator.MESSAGE_NAME)
	assert_eq(_owned(WOOD), 0, "Sem espaço, a madeira não vem.")
	assert_false(refusal.is_empty())
	_gather.tick(ActivityIndicator.MESSAGE_SECONDS + 1.0)
	assert_true(_bridge.peek_gather(_actor_id).active, "A coleta segue pendente.")
	assert_true(_gather.indicator().is_message_pinned(), "A recusa não some enquanto a coleta espera.")
	assert_eq(_shown(ActivityIndicator.MESSAGE_NAME), refusal)
	_press_stop()
	assert_false(_gather.indicator().is_message_pinned(), "Parou: a recusa dá lugar ao aviso curto.")


func test_the_stop_button_is_gone_and_sends_nothing_while_the_game_is_paused() -> void:
	_start_gathering()
	_advance(_half())
	assert_true(_bridge.request_pause(true).ok)
	_gather.refresh()
	var stop: Button = _gather.find_child(ActivityIndicator.STOP_NAME, true, false) as Button
	assert_false(stop.visible)
	var held: int = _owned(WOOD)
	_press_stop()
	assert_true(_bridge.peek_gather(_actor_id).active, "Pausado, o × não envia nada.")
	assert_eq(_owned(WOOD), held)
	assert_true(_bridge.request_pause(false).ok)
	_gather.refresh()
	assert_true(stop.visible)


func test_a_delivery_made_by_the_key_still_floats_up() -> void:
	_start_gathering()
	_advance(_duration)
	assert_true(_bridge.request_finish_gather(_actor_id).result.ok)
	_gather.refresh()
	assert_eq(_gather.indicator().gain_count(), 1)
	assert_eq(_floated(), _yield)


func test_a_refusal_found_on_the_first_read_stays_on_screen() -> void:
	_interaction.gather_requested.disconnect(_gather.refresh)
	_start_gathering()
	_fill_pack()
	_advance(_duration)
	_gather.refresh()
	assert_eq(_owned(WOOD), 0, "Sem espaço, a madeira não vem.")
	assert_true(_gather.indicator().is_message_pinned(), "A recusa aparece e fica.")


func test_each_unit_that_enters_the_backpack_while_gathering_floats_up() -> void:
	_start_gathering()
	_advance(1)
	_gather.refresh()
	for unit: int in 2:
		# Quando cada unidade entra é regra da simulação; aqui ela entra por fora, com a coleta em andamento.
		assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, WOOD, 1).ok)
		_gather.refresh()
		assert_eq(_gather.indicator().gain_count(), unit + 1, "Um +N por chegada, sem esperar o fim.")
	assert_true(_bridge.peek_gather(_actor_id).active)
	assert_eq(_shown("ActivityGainText"), _texts.get_text("ui.gather.result", {"quantity": 1, "good": _texts.get_text("good.wood.name")}))


func test_what_entered_just_before_the_end_still_floats_up_with_the_rest() -> void:
	_start_gathering()
	_advance(_duration)
	# Uma unidade entra entre a última leitura e o pedido do fim (coleta uma a uma): ela também sobe.
	assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, WOOD, 1).ok)
	_gather.refresh()
	assert_eq(_gather.indicator().gain_count(), 2, "A que já tinha entrado e a entrega do fim.")
	assert_eq(_floated(), _owned(WOOD), "Nada se perde nem se conta duas vezes.")


func test_the_scene_mounts_the_indicator_and_the_variable_brings_the_panel_back() -> void:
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
			var indicator: ActivityIndicator = (view as Gather2View).indicator()
			var stop: Button = indicator.find_child(ActivityIndicator.STOP_NAME, true, false) as Button
			assert_eq([indicator.mouse_filter, stop.focus_mode], [Control.MOUSE_FILTER_IGNORE, Control.FOCUS_NONE], "Não rouba o mouse nem o teclado do jogo.")
		remove_child(main)
		main.free()
	if old.is_empty():
		OS.unset_environment(CLASSIC_ENV)
	else:
		OS.set_environment(CLASSIC_ENV, old)


func _row() -> Control:
	return _gather.find_child(ActivityIndicator.ROW_NAME, true, false) as Control


func _press_stop() -> void:
	(_gather.find_child(ActivityIndicator.STOP_NAME, true, false) as Button).pressed.emit()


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
	var started: BridgePlayerGatheringReplies.GatherViewReply = _bridge.peek_gather(_actor_id)
	_duration = started.ends_minute - started.started_minute
	_yield = started.quantity


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


func _fill_pack() -> void:
	for good_id: String in ["ore", "bread"]:
		for _unit: int in MAX_FILL:
			if not _host.economy.request_transfer_goods(_market_id, _actor_id, good_id, 1).ok:
				break


## Quanto ainda cabe, com as peças equipadas na conta.
func _free_weight() -> int:
	var player: BridgePlayerEconomyReplies.PlayerEconomyReply = _bridge.peek_player_economy(_actor_id)
	return player.capacity - player.carried_weight


func _weight_of_one(good_id: String) -> int:
	var before: int = _free_weight()
	assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, good_id, 1).ok)
	var weight: int = before - _free_weight()
	assert_true(_host.economy.request_transfer_goods(_actor_id, _market_id, good_id, 1).ok)
	return weight


func _half() -> int:
	return floori(_duration / 2.0)


## A soma dos "+N" de madeira que estão na tela (os testes não passam o tempo deles sem dizer).
func _floated() -> int:
	var total: int = 0
	var wood_name: String = _texts.get_text("good.wood.name")
	for label: Node in _gather.find_children("ActivityGainText", "Label", true, false):
		var amount: int = 0
		for candidate: int in range(1, _yield + 2):
			if (label as Label).text == _texts.get_text("ui.gather.result", {"quantity": candidate, "good": wood_name}):
				amount = candidate
		assert_gt(amount, 0, "Um +N que não é de madeira: %s" % (label as Label).text)
		total += amount
	return total


func _owned(good_id: String) -> int:
	for held: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if held["good_id"] == good_id:
			return int(held["quantity"])
	return 0


func _shown(node_name: String) -> String:
	var label: Label = _gather.find_child(node_name, true, false) as Label
	return "" if label == null else label.text
