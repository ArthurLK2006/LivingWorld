extends GutTest
## LW-151 C-6a: o caminho do JOGADOR na cena principal REAL (`res://scenes/main.tscn`), SEM janela e pelo viewport como o jogo entrega os eventos (o clique passa pela interface antes do `_unhandled_input`): o clique esquerdo no boneco de treino SELECIONA (nenhum Control o engole), o segundo liga o ataque automático, a tecla 2 inicia o golpe rápido, o HUD mostra o alvo, o automático e o golpe em curso, e a recusa do controlador (alvo longe demais) chega ao aviso do HUD.
## Molde: `test_inventory_real_scene.gd` (jogo novo no `GameApp`, a janela do projeto, o jogador com a espada equipada). A câmera é a REAL (`ThirdPersonCamera`): o clique vai na posição de tela do peito do boneco, onde a câmera o vê.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const WIDTH_SETTING: String = "display/window/size/viewport_width"
const HEIGHT_SETTING: String = "display/window/size/viewport_height"
const SWORD: String = "item_sword"
const SWORD_QUALITY: int = 50
const TARGET_DEF: String = "training_target_01"
const QUICK: String = "quick_strike"
const IDLE: int = BridgePlayerCombatReplies.PHASE_IDLE
const PREPARING: int = BridgePlayerCombatReplies.PHASE_PREPARING
## O boneco de treino (data/combat) e onde o jogador fica: 2 m dele (dentro dos 2,5 m da espada) e 77 m (além dos 40 m de soltura).
const TARGET_X_M: float = 277.0
const TARGET_Z_M: float = 542.0
const NEAR_X_M: float = 275.0
const FAR_X_M: float = 200.0
const CHEST_M: float = 0.9
const CAMERA_STEPS: int = 4
## A luta no tempo do jogo: 80 quadros de 50 ms (4 s) rodam 2 golpes automáticos (6 de dano a cada 1,5 s, `combat_params.json`).
const FIGHT_FRAME_S: float = 0.05
const FIGHT_FRAMES: int = 80

var _app: GameAppNode
var _original_host: SimulationHostNode
var _original_size: Vector2i
var _host: SimulationHostNode
var _bridge: SimBridge
var _main: Node
var _player: PlayerBody
var _camera: ThirdPersonCamera
var _hud: CombatHudView
var _texts: UiText
var _actor_id: int = 0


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
	_original_size = get_tree().root.size
	get_tree().root.size = Vector2i(int(ProjectSettings.get_setting(WIDTH_SETTING)), int(ProjectSettings.get_setting(HEIGHT_SETTING)))
	_bridge = _app.peek_bridge()
	assert_true(_bridge.request_pause(false).ok)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_player = _main.get_node("PlayerBody") as PlayerBody
	_player.set_physics_process(false)
	_actor_id = _player.get_actor_id()
	_camera = _main.get_node("Camera") as ThirdPersonCamera
	_hud = _main.get_node("CombatHudView") as CombatHudView
	var sword: ItemCreateResult = _host.character.request_create_item(_actor_id, SWORD, SWORD_QUALITY)
	assert_true(sword.result.ok, sword.result.message)
	assert_true(_host.character.request_equip(_actor_id, sword.item_id).ok)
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
	_host.free()


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## O corpo em `x_m` (a posição também vai para a ponte) e a câmera já atrás dele, olhando o boneco.
func _stand_at(x_m: float) -> void:
	var ground_m: float = _bridge.peek_height(x_m, TARGET_Z_M).height_m
	_player.global_position = Vector3(x_m, ground_m, TARGET_Z_M)
	assert_true(_bridge.request_report_position(_actor_id, _player.global_position, 0.0).ok)
	for step: int in CAMERA_STEPS:
		_camera.follow_step(1.0)
		_camera.view_step(1.0)
	await _settle()


## A posição de tela do peito do boneco, vista pela câmera real.
func _dummy_on_screen() -> Vector2:
	var chest: Vector3 = Vector3(TARGET_X_M, _bridge.peek_height(TARGET_X_M, TARGET_Z_M).height_m + CHEST_M, TARGET_Z_M)
	assert_false(_camera.is_position_behind(chest), "O boneco está à frente da câmera.")
	var point: Vector2 = _camera.unproject_position(chest)
	assert_true(get_viewport().get_visible_rect().has_point(point), "O boneco cai dentro da janela: %s." % point)
	return point


## Clique ESQUERDO de verdade no peito do boneco: movimento, apertar e soltar pelo `push_input` do viewport.
func _click_on_dummy() -> void:
	var point: Vector2 = _dummy_on_screen()
	var viewport: Viewport = get_viewport()
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	viewport.push_input(motion, true)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.position = point
	press.global_position = point
	viewport.push_input(press, true)
	var release: InputEventMouseButton = InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = point
	release.global_position = point
	viewport.push_input(release, true)
	await _settle()


## A tecla de verdade: a primeira que o InputMap liga à ação, passada pelo viewport.
func _press(action: StringName) -> void:
	var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = true
	get_viewport().push_input(event)


func _hud_reading() -> BridgePlayerCombatReplies.CombatHudReply:
	var reading: BridgePlayerCombatReplies.CombatHudReply = _bridge.peek_combat_hud(_actor_id)
	assert_true(reading.result.ok, reading.result.message)
	return reading


func _label(node_name: String) -> Label:
	return _hud.find_child(node_name, true, false) as Label


func test_a_real_click_selects_the_dummy_and_the_next_ones_toggle_the_automatic_attack() -> void:
	await _stand_at(NEAR_X_M)
	await _click_on_dummy()
	var selected: BridgePlayerCombatReplies.CombatHudReply = _hud_reading()
	assert_eq([selected.has_target, selected.target_def_id, selected.auto_attack_on, selected.phase], [true, TARGET_DEF, false, IDLE], "O primeiro clique, pelo viewport, seleciona sem atacar: nenhum Control engole o clique.")
	assert_eq(_label("TargetName").text, _texts.get_text("combat_target.training_target_01.name"), "O HUD mostra o alvo.")
	await _click_on_dummy()
	assert_true(_hud_reading().auto_attack_on, "O segundo clique liga o ataque automático.")
	assert_eq(_label("TargetAuto").text, _texts.get_text(CombatHudView.KEY_AUTO_ON), "E o HUD diz.")


func test_key_2_starts_the_quick_strike_and_the_hud_shows_it_running() -> void:
	await _stand_at(NEAR_X_M)
	await _click_on_dummy()
	_press(InputActions.COMBAT_SKILL_2)
	var running: BridgePlayerCombatReplies.CombatHudReply = _hud_reading()
	assert_eq([running.phase, running.strike_skill_id], [PREPARING, QUICK], "A tecla 2 chega ao módulo pela ponte.")
	_hud.refresh()
	var slot: Node = _hud.find_child("Slot2", true, false)
	assert_not_null(slot, "O espaço 2 existe.")
	assert_string_ends_with((slot.find_child("SlotDetail", true, false) as Label).text, _texts.get_text(CombatHudView.KEY_ACTIVE), "O espaço do golpe em curso diz que está em curso (depois do custo).")
	var other: Node = _hud.find_child("Slot1", true, false)
	assert_string_ends_with((other.find_child("SlotDetail", true, false) as Label).text, _texts.get_text(CombatHudView.KEY_READY), "E o outro espaço segue pronto.")


func test_a_refusal_of_the_controller_reaches_the_notice_of_the_hud() -> void:
	await _stand_at(FAR_X_M)
	await _click_on_dummy()
	assert_false(_hud_reading().has_target, "Longe demais: nada é selecionado.")
	var notice: Label = _label("Refusal")
	assert_true(notice.is_visible_in_tree(), "O aviso aparece.")
	assert_eq(notice.text, _texts.get_text("ui.combat.refuse.combat_too_far"), "Com o texto da recusa de tela.")


func test_the_automatic_attack_takes_life_from_the_dummy_and_the_hud_shows_it() -> void:
	await _stand_at(NEAR_X_M)
	await _click_on_dummy()
	await _click_on_dummy()
	var before: BridgePlayerCombatReplies.CombatHudReply = _hud_reading()
	assert_true(before.auto_attack_on, "O ataque automático está ligado pelo segundo clique.")
	assert_eq(before.target_hp, before.target_hp_max, "O boneco começa com a vida cheia.")
	for frame: int in FIGHT_FRAMES:
		_host.advance(FIGHT_FRAME_S)
	var after: BridgePlayerCombatReplies.CombatHudReply = _hud_reading()
	assert_lt(after.target_hp, before.target_hp, "Em 4 s de luta o boneco perdeu vida.")
	_hud.refresh()
	assert_eq(_label("TargetValue").text, CombatHudView.VALUE_FORMAT % [after.target_hp, after.target_hp_max], "E o HUD mostra a vida que sobrou.")
