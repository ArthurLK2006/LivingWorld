extends GutTest
## UI-G6 (coleta: achar): a seta da coleta no HUD (`GatherPointerView`) na CENA PRINCIPAL REAL (`res://scenes/main.tscn`) a 1152x648, SEM janela, com o jogo REAL (`GameAppNode.start_default_game`: pontos, nós de recurso e textos de verdade), no molde de `test_inventory_real_scene.gd`.
## Confere: a cena cria a seta sob o HUD com UMA linha por tipo de coleta (madeira e minério, com a figura e o nome do bem); ela cabe no canto de cima à direita, dentro da janela, sem texto cortado, sem sobreposição e longe dos textos do HUD; a distância anda de 5 em 5 m e vira "aqui" ao alcance; a seta gira pela direção da câmera (à frente, à direita, à esquerda, atrás); a linha sem estoque aparece apagada e com o aviso; sem nós não há linha; mochila, oficina e mercado abertos escondem a seta e fechados a devolvem; nenhuma chave de texto ausente; e ler a ponte nunca muda o `state_hash`.

const MAIN_SCENE: String = "res://scenes/main.tscn"
## O nome do nó que a cena principal dá à seta (`main_world_view.gd`), sob o `HUD`.
const POINTER_PATH: String = "HUD/GatherPointerView"
const WIDTH_SETTING: String = "display/window/size/viewport_width"
const HEIGHT_SETTING: String = "display/window/size/viewport_height"
const WINDOW_SIZE: Vector2i = Vector2i(1152, 648)
const SETTLEMENT: String = "test_settlement_a"
const WOOD: String = "wood"
const ORE: String = "ore"
const WOOD_POI: String = "poi_wood_a"
const ORE_POI: String = "poi_ore_b"
const WOOD_NODE: String = "node_wood_a"
const KEY_GOOD_NAME: String = "good.%s.name"
const KEY_DISTANCE: String = "ui.pointer.distance"
const KEY_HERE: String = "ui.pointer.here"
const KEY_NAME_EMPTY: String = "ui.pointer.name_empty"
const KEY_FOR_MISSING_TEXT: String = "\\[[a-z_]+(\\.[a-z_]+)+\\]"
const SOUTH_OF_WOOD_M: float = 40.0
const MAX_STOCK: int = 40
const TOLERANCE: float = 0.001
const MARGIN_PX: float = 16.0
const SLACK_PX: float = 1.0
const SETTLE_FRAMES: int = 3

var _texts: UiText
var _app: GameAppNode
var _original_host: SimulationHostNode
var _original_size: Vector2i
var _host: SimulationHostNode
var _main: Node
var _player: PlayerBody
var _camera: ThirdPersonCamera
var _pointer: GatherPointerView
var _bridge: SimBridge


func before_all() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	_texts = loaded.texts


func before_each() -> void:
	_app = get_node("/root/GameApp") as GameAppNode
	_original_host = _app._host
	_host = SimulationHostNode.new()
	_app.bind_host(_host)
	_app._bridge = null
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	_original_size = get_tree().root.size
	get_tree().root.size = Vector2i(int(ProjectSettings.get_setting(WIDTH_SETTING)), int(ProjectSettings.get_setting(HEIGHT_SETTING)))
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_player = _main.get_node("PlayerBody") as PlayerBody
	_player.set_physics_process(false)
	_camera = _main.get_node("Camera") as ThirdPersonCamera
	_pointer = _main.get_node_or_null(POINTER_PATH) as GatherPointerView
	await _settle()


func after_each() -> void:
	remove_child(_main)
	_main.free()
	_main = null
	get_tree().root.size = _original_size
	_app.bind_host(_original_host)
	_app._bridge = null
	await get_tree().process_frame
	_host.runner.finish()


func test_the_scene_makes_one_row_per_gathering_good() -> void:
	assert_not_null(_pointer, "a cena principal cria a seta sob o HUD")
	if _pointer == null:
		return
	assert_eq(get_tree().root.size, WINDOW_SIZE, "o jogo roda a 1152x648")
	assert_eq(_pointer.row_count(), 2, "um tipo de coleta por linha: madeira e minério")
	for good: String in [WOOD, ORE]:
		var row: GatherPointerRow = _pointer.row_of(good)
		assert_not_null(row, "linha de %s" % good)
		if row == null:
			continue
		assert_eq(row.icon.icon_id, good, "a figura é a do bem")
		assert_eq(row.name_label.text, _texts.get_text(KEY_GOOD_NAME % good), "o nome é o da chave do bem")
	assert_true(UiProbe.is_shown(_pointer), "a seta está sempre à vista (sem sistema de descoberta)")


func test_the_pointer_fits_the_top_right_corner_without_covering_the_hud() -> void:
	var window: Vector2 = Vector2(WINDOW_SIZE)
	var rect: Rect2 = UiProbe.screen_rect(_pointer)
	assert_lte(rect.end.x, window.x - MARGIN_PX + SLACK_PX, "encostada na margem direita")
	assert_gte(rect.position.y, 0.0)
	assert_gte(rect.position.x, window.x * 0.5, "na metade direita")
	assert_lt(rect.end.y, window.y * 0.33, "perto do topo")
	var controls: Array[Control] = UiProbe.visible_controls(_pointer)
	var rows: Array[String] = []
	for good: String in [WOOD, ORE]:
		rows.append("%s %s" % [good, UiProbe.screen_rect(_pointer.row_of(good))])
	gut.p("MEDIDA seta: janela %s, seta %s, linhas %s, %d controles" % [get_viewport().get_visible_rect().size, rect, "; ".join(rows), controls.size()])
	assert_gt(controls.size(), 8, "há o que conferir: as linhas, as setas, as figuras e os textos")
	var outside: Array[String] = UiProbe.outside_window(controls)
	assert_eq(outside.size(), 0, "fora da janela: %s" % "; ".join(outside))
	var cut: Array[String] = UiProbe.cut_texts(controls)
	assert_eq(cut.size(), 0, "texto cortado: %s" % "; ".join(cut))
	var over: Array[String] = UiProbe.overlaps(controls)
	assert_eq(over.size(), 0, "sobreposição: %s" % "; ".join(over))
	for hud_name: String in ["StatusLabel", "InteractionPrompt", "InteractionText"]:
		var label: Control = _main.get_node("HUD/" + hud_name) as Control
		assert_false(rect.intersects(UiProbe.screen_rect(label)), "não cobre %s do HUD" % hud_name)


func test_distance_goes_in_steps_of_five_and_becomes_here_within_reach() -> void:
	var wood_at: Vector2 = _ground_of(WOOD_POI)
	_put_player(Vector2(wood_at.x, wood_at.y + SOUTH_OF_WOOD_M))
	var wood: GatherPointerRow = _pointer.row_of(WOOD)
	assert_eq(wood.distance_label.text, _texts.get_text(KEY_DISTANCE, {"meters": 40}), "40 m ao sul do bosque")
	assert_eq(wood.arrow.self_modulate.a, 1.0, "longe, a seta aparece")
	var ore: GatherPointerRow = _pointer.row_of(ORE)
	var player_at: Vector2 = Vector2(wood_at.x, wood_at.y + SOUTH_OF_WOOD_M)
	var expected: int = GatherPointerModel.rounded_meters(player_at.distance_to(_ground_of(ORE_POI)))
	assert_eq(ore.distance_label.text, _texts.get_text(KEY_DISTANCE, {"meters": expected}), "a distância do minério também")
	_put_player(wood_at)
	assert_eq(wood.distance_label.text, _texts.get_text(KEY_HERE), "em cima do ponto: aqui")
	assert_eq(wood.arrow.self_modulate.a, 0.0, "e a seta some")
	_put_player(Vector2(wood_at.x, wood_at.y + 2.0))
	assert_eq(wood.distance_label.text, _texts.get_text(KEY_HERE), "a 2 m ainda alcança (o alcance é 3 m)")
	_put_player(Vector2(wood_at.x, wood_at.y + 6.0))
	assert_eq(wood.distance_label.text, _texts.get_text(KEY_DISTANCE, {"meters": 5}), "a 6 m já não alcança: 5 m")


func test_the_arrow_turns_with_the_camera() -> void:
	var wood_at: Vector2 = _ground_of(WOOD_POI)
	_put_player(Vector2(wood_at.x, wood_at.y + SOUTH_OF_WOOD_M))
	var wood: GatherPointerRow = _pointer.row_of(WOOD)
	_look(0.0)
	assert_almost_eq(wood.arrow.angle, 0.0, TOLERANCE, "olhando o norte, o bosque está à frente")
	_look(-PI / 2.0)
	assert_almost_eq(wood.arrow.angle, -PI / 2.0, TOLERANCE, "olhando o leste, o bosque fica à esquerda")
	_look(PI / 2.0)
	assert_almost_eq(wood.arrow.angle, PI / 2.0, TOLERANCE, "olhando o oeste, o bosque fica à direita")
	_look(PI)
	assert_almost_eq(absf(wood.arrow.angle), PI, TOLERANCE, "olhando o sul, o bosque fica atrás")


func test_blocked_hides_the_pointer_and_unblocked_brings_it_back() -> void:
	_pointer.set_blocked(true)
	assert_true(_pointer.is_blocked())
	assert_false(_pointer.visible, "bloqueada, some")
	assert_false(_pointer.is_processing(), "e não gasta quadro")
	_pointer.set_blocked(false)
	assert_true(_pointer.visible, "liberada, volta")
	assert_true(_pointer.is_processing())
	assert_eq(_pointer.row_count(), 2, "com as linhas de volta")


func test_the_book_open_hides_the_pointer_and_closing_it_brings_it_back() -> void:
	var inventory: InventoryView = _main.get_node("InventoryView") as InventoryView
	assert_true(UiProbe.is_shown(_pointer))
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(inventory.is_open(), "a tecla abre a mochila")
	await _settle()
	assert_false(_pointer.is_visible_in_tree(), "a seta some com a mochila aberta")
	_press(&"ui_cancel")
	assert_false(inventory.is_open())
	await _settle()
	assert_true(UiProbe.is_shown(_pointer), "fechada a mochila, a seta volta")


func test_the_workshop_open_hides_the_pointer_and_closing_it_brings_it_back() -> void:
	var workshop: WorkshopView = _main.get_node("WorkshopView") as WorkshopView
	workshop.open()
	assert_true(workshop.is_open())
	assert_false(_pointer.is_visible_in_tree(), "a seta some com a oficina aberta")
	workshop.close()
	assert_true(UiProbe.is_shown(_pointer), "fechada a oficina, a seta volta")


func test_the_market_open_hides_the_pointer_and_closing_it_brings_it_back() -> void:
	var market: MarketView = _main.get_node("MarketView") as MarketView
	var interaction: InteractionView = _main.get_node("InteractionView") as InteractionView
	interaction.market_requested.emit(_host.economy.peek_market_of(SETTLEMENT).market_id)
	assert_true(market.is_open())
	assert_false(_pointer.is_visible_in_tree(), "a seta some com o mercado aberto")
	market.close()
	assert_true(UiProbe.is_shown(_pointer), "fechado o mercado, a seta volta")


func test_a_good_without_stock_is_dimmed_and_says_so() -> void:
	var empty: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [BridgePlayerGatheringReplies.GatherNodeEntry.new(WOOD_NODE, WOOD_POI, WOOD, 0, MAX_STOCK, true)]
	_pointer.show_nodes(empty)
	assert_eq(_pointer.row_count(), 1, "só o bem que ainda tem nó")
	var row: GatherPointerRow = _pointer.row_of(WOOD)
	assert_eq(row.name_label.text, _texts.get_text(KEY_NAME_EMPTY, {"good": _texts.get_text(KEY_GOOD_NAME % WOOD)}), "o nome leva o aviso de sem estoque")
	assert_lt(row.modulate.a, 1.0, "a linha fica apagada")
	assert_false(row.target.has_stock)
	var full: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [BridgePlayerGatheringReplies.GatherNodeEntry.new(WOOD_NODE, WOOD_POI, WOOD, 7, MAX_STOCK, true)]
	_pointer.show_nodes(full)
	assert_eq(row.name_label.text, _texts.get_text(KEY_GOOD_NAME % WOOD), "com estoque de novo, só o nome")
	assert_eq(row.modulate.a, 1.0, "e a linha volta ao normal")


func test_no_nodes_means_no_rows_and_a_hidden_pointer() -> void:
	var none: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = []
	_pointer.show_nodes(none)
	assert_eq(_pointer.row_count(), 0)
	assert_false(_pointer.visible, "sem nada a apontar a seta não aparece")
	_pointer.refresh()
	assert_eq(_pointer.row_count(), 2, "relida a ponte, as linhas voltam")
	assert_true(_pointer.visible)


func test_no_text_key_is_missing() -> void:
	var missing: RegEx = RegEx.create_from_string(KEY_FOR_MISSING_TEXT)
	for control: Control in UiProbe.visible_controls(_pointer):
		var label: Label = control as Label
		if label != null:
			assert_null(missing.search(label.text), "texto sem chave em %s: %s" % [label.name, label.text])


func test_reading_the_bridge_never_changes_the_state_hash() -> void:
	var before: String = _host.runner.world.state_hash()
	for step: int in 3:
		_pointer.refresh()
		await get_tree().process_frame
	assert_eq(_host.runner.world.state_hash(), before, "a seta só lê a ponte")
	assert_eq(_bridge.peek_gather_nodes().nodes.size(), 2)


## O x e o z do ponto de interesse, como a ponte os dá.
func _ground_of(poi_id: String) -> Vector2:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == poi_id:
			return Vector2(point.x, point.z)
	fail_test("ponto %s não existe" % poi_id)
	return Vector2.ZERO


## Põe o jogador no chão em (x, z) e faz a seta reler na hora (sem esperar o quadro).
func _put_player(ground: Vector2) -> void:
	_player.global_position = Vector3(ground.x, 0.0, ground.y)
	_pointer.refresh()


## Gira a câmera no eixo vertical e faz a seta reler na hora, no mesmo quadro (a câmera de verdade se acerta sozinha no quadro seguinte).
func _look(yaw: float) -> void:
	_camera.global_rotation = Vector3(0.0, yaw, 0.0)
	_pointer.refresh()


func _settle() -> void:
	for frame: int in SETTLE_FRAMES:
		await get_tree().process_frame


## A tecla de verdade: a primeira que o InputMap liga à ação, passada pelo viewport.
func _press(action: StringName) -> void:
	var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = true
	get_viewport().push_input(event)
