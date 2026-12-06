extends GutTest
## LW-151 C-4: o `CombatController`, o `TrainingDummyView` e as `CombatInputRules` com o JOGO REAL (`SimulationHostNode` com o `character` e o `combat`, a ponte real, o alvo de treino `training_target_01` e a espada), sem janela: eventos sintéticos entram em `_unhandled_input` e o clique passa pelo raio de uma câmera de verdade.
## Confere: o primeiro clique SELECIONA sem atacar, o segundo liga o automático e o terceiro o desliga, clique no vazio e Esc soltam (o Esc só é consumido com alvo), a tecla 2 inicia o `quick_strike` com o ator perto, as recusas saem em `refused` com o código do módulo (sem alvo, fora do alcance) e `COMBAT_TOO_FAR` sem chamar a ponte, o botão direito e a órbita apertada não fazem nada, bloqueado ignora a entrada, a leitura é UMA por quadro e leitura que falha avisa uma vez.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1514
const TARGET: String = "training_target_01"
const SWORD: String = "item_sword"
const SWORD_QUALITY: int = 50
const QUICK: String = "quick_strike"
const NO_SKILL_SLOT: StringName = InputActions.COMBAT_SKILL_4
const IDLE: int = BridgePlayerCombatReplies.PHASE_IDLE
const PREPARING: int = BridgePlayerCombatReplies.PHASE_PREPARING
## O alvo de treino (data/combat) e onde o ator fica: 2 m à frente (dentro dos 2,5 m da espada), 7 m (dentro dos 40 m de soltura, fora do alcance da espada) e 77 m (além da soltura).
const TARGET_X_M: float = 277.0
const TARGET_Z_M: float = 542.0
const NEAR_X_M: float = 279.0
const OUT_OF_REACH_X_M: float = 270.0
const BEYOND_X_M: float = 200.0
## Afastamentos na DIAGONAL (cada eixo sozinho cabe nos 40 m de soltura; juntos, nem sempre): 14 + 14 dá ~20 m (dentro) e 29 + 29 dá ~41 m (fora).
const DIAGONAL_NEAR_M: float = 14.0
const DIAGONAL_FAR_M: float = 29.0
## A câmera de teste: acima e atrás do boneco, olhando o peito dele (o centro da tela é o clique que acerta).
const CAMERA_UP_M: float = 4.0
const CAMERA_BACK_M: float = 6.0
const CHEST_M: float = 0.9
const CORNER: Vector2 = Vector2(2.0, 2.0)

var _terrain: TerrainData
var _character_setup: CharacterSetup
var _host: SimulationHostNode
var _bridge: CountingBridge
var _actor_id: int = 0
var _player: Node3D
var _dummies: TrainingDummyView
var _controller: CombatController
var _camera: Camera3D
var _hosts: Array[SimulationHostNode] = []


## A ponte real que conta as leituras do combate (o controlador lê UMA por quadro).
class CountingBridge:
	extends SimBridge

	var hud_reads: int = 0

	func peek_combat_hud(actor_id: int) -> BridgePlayerCombatReplies.CombatHudReply:
		hud_reads += 1
		return super(actor_id)


## A ponte cuja leitura do combate sempre falha.
class BrokenBridge:
	extends SimBridge

	func peek_combat_hud(_actor_id: int) -> BridgePlayerCombatReplies.CombatHudReply:
		return BridgePlayerCombatReplies.CombatHudReply.new(Result.failure("BRIDGE_NO_COMBAT", "sem combate"))


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	_character_setup = CharacterSetup.from_dir()
	assert_true(_character_setup.result.ok, _character_setup.result.message)


## O jogo real com o ator de espada 2 m à frente do alvo, o jogador, os bonecos, o controlador e uma câmera olhando o boneco; já com a primeira leitura (o primeiro quadro).
func before_each() -> void:
	_host = SimulationHostNode.new()
	_hosts.append(_host)
	_host.start_new_game(SEED, _terrain, [], null, 0, null, null, _character_setup)
	_bridge = CountingBridge.new(_host, _terrain)
	_actor_id = _bridge.request_spawn_character().actor_id
	var sword: ItemCreateResult = _host.character.request_create_item(_actor_id, SWORD, SWORD_QUALITY)
	assert_true(sword.result.ok, sword.result.message)
	assert_true(_host.character.request_equip(_actor_id, sword.item_id).ok)
	_player = Node3D.new()
	add_child_autofree(_player)
	_stand_at(NEAR_X_M)
	_dummies = TrainingDummyView.new()
	add_child_autofree(_dummies)
	assert_true(_dummies.setup(_bridge))
	_controller = CombatController.new()
	add_child_autofree(_controller)
	assert_true(_controller.setup(_bridge, _actor_id, _player, _dummies))
	_camera = Camera3D.new()
	add_child_autofree(_camera)
	var ground_m: float = _bridge.peek_height(TARGET_X_M, TARGET_Z_M).height_m
	_camera.global_position = Vector3(TARGET_X_M, ground_m + CAMERA_UP_M, TARGET_Z_M + CAMERA_BACK_M)
	_camera.look_at(Vector3(TARGET_X_M, ground_m + CHEST_M, TARGET_Z_M))
	_camera.make_current()
	watch_signals(_controller)
	_controller.refresh()


func after_each() -> void:
	Input.action_release(InputActions.CAMERA_ORBIT)
	for host: SimulationHostNode in _hosts:
		if host.runner != null:
			host.runner.finish()
		host.free()
	_hosts.clear()


func _stand_at(x_m: float, z_m: float = TARGET_Z_M) -> void:
	assert_true(_bridge.request_report_position(_actor_id, Vector3(x_m, 0.0, z_m), 0.0).ok)
	_player.global_position = Vector3(x_m, 0.0, z_m)


func _screen_center() -> Vector2:
	return get_viewport().get_visible_rect().size / 2.0


func _hud() -> BridgePlayerCombatReplies.CombatHudReply:
	var hud: BridgePlayerCombatReplies.CombatHudReply = _bridge.peek_combat_hud(_actor_id)
	assert_true(hud.result.ok, hud.result.message)
	return hud


## Um clique do botão `button`: no centro da tela, onde está o boneco (`on_dummy`), ou no canto, onde não há nada.
func _click(button: MouseButton = MOUSE_BUTTON_LEFT, on_dummy: bool = true) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = _screen_center() if on_dummy else CORNER
	_controller._unhandled_input(event)
	_controller.refresh()


## O Esc entregue como o jogo entrega (`_unhandled_input`): diz se o evento ficou marcado como tratado no viewport (antes, um evento em branco zera a marca do anterior).
func _escape_handled() -> bool:
	get_viewport().push_input(InputEventAction.new())
	var event: InputEventAction = InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	_controller._unhandled_input(event)
	return get_viewport().is_input_handled()


## Uma ação apertada (tecla de habilidade ou `ui_cancel`); `consumed`: o que o `handle_event` diz do mesmo evento.
func _press(action: StringName) -> bool:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	var consumed: bool = _controller.handle_event(event)
	_controller.refresh()
	return consumed


func test_the_first_click_selects_the_dummy_without_attacking_and_the_next_ones_toggle_the_automatic() -> void:
	_click()
	var selected: BridgePlayerCombatReplies.CombatHudReply = _hud()
	assert_eq([selected.has_target, selected.target_def_id, selected.auto_attack_on, selected.phase], [true, TARGET, false, IDLE])
	_click()
	assert_true(_hud().auto_attack_on, "O segundo clique liga o ataque automático.")
	_click()
	assert_false(_hud().auto_attack_on, "O terceiro o desliga.")
	assert_true(_hud().has_target, "Alternar o automático não solta o alvo.")
	assert_signal_not_emitted(_controller, "refused")


func test_a_click_on_the_empty_and_the_escape_release_the_target_and_only_the_escape_is_consumed_with_one() -> void:
	_click()
	_click(MOUSE_BUTTON_LEFT, false)
	assert_false(_hud().has_target, "O clique no vazio solta.")
	assert_false(_press(&"ui_cancel"), "Esc sem alvo não é consumido.")
	_click()
	assert_true(_press(&"ui_cancel"), "Esc com alvo é consumido.")
	assert_false(_hud().has_target, "O Esc solta.")
	assert_signal_not_emitted(_controller, "refused")


func test_key_2_starts_the_quick_strike_with_the_actor_in_reach_and_an_empty_slot_is_ignored() -> void:
	_click()
	_press(InputActions.COMBAT_SKILL_2)
	var hud: BridgePlayerCombatReplies.CombatHudReply = _hud()
	assert_eq([hud.phase, hud.strike_skill_id], [PREPARING, QUICK])
	_press(NO_SKILL_SLOT)
	assert_signal_not_emitted(_controller, "refused", "Slot sem habilidade: ignorado, sem recusa.")


func test_a_key_without_target_or_out_of_reach_is_refused_with_the_code_of_the_module() -> void:
	_press(InputActions.COMBAT_SKILL_2)
	assert_signal_emitted_with_parameters(_controller, "refused", ["COMBAT_NO_TARGET"])
	_click()
	_stand_at(OUT_OF_REACH_X_M)
	_press(InputActions.COMBAT_SKILL_2)
	assert_signal_emitted_with_parameters(_controller, "refused", ["COMBAT_OUT_OF_RANGE"])
	assert_eq(_hud().phase, IDLE, "A recusa não inicia golpe.")


func test_a_click_on_a_dummy_beyond_the_disengage_distance_is_refused_without_calling_the_bridge() -> void:
	_stand_at(BEYOND_X_M)
	_click()
	assert_signal_emitted_with_parameters(_controller, "refused", ["COMBAT_TOO_FAR"])
	assert_false(_hud().has_target, "Nada foi selecionado.")


func test_the_right_button_and_the_pressed_orbit_do_nothing() -> void:
	_click(MOUSE_BUTTON_RIGHT)
	assert_false(_hud().has_target, "O botão direito é só da câmera.")
	Input.action_press(InputActions.CAMERA_ORBIT)
	_click()
	assert_false(_hud().has_target, "Com a órbita apertada o clique esquerdo é ignorado.")
	Input.action_release(InputActions.CAMERA_ORBIT)
	_click()
	assert_true(_hud().has_target, "Solta a órbita, o clique volta a valer.")
	assert_signal_not_emitted(_controller, "refused")


func test_a_blocked_controller_ignores_the_input_but_keeps_reading() -> void:
	_controller.set_blocked(true)
	_click()
	_press(InputActions.COMBAT_SKILL_2)
	_controller.use_special()
	assert_false(_hud().has_target)
	assert_eq(_hud().phase, IDLE)
	assert_signal_not_emitted(_controller, "refused")
	_host.advance(0.25)
	_controller.refresh()
	assert_eq(_controller.last_reply().now_ms, _hud().now_ms, "Bloqueado, a leitura segue o jogo.")
	_controller.set_blocked(false)
	_click()
	assert_true(_hud().has_target, "Desbloqueado, a entrada volta.")


func test_the_special_is_ready_and_has_no_key() -> void:
	_click()
	_controller.use_special()
	var hud: BridgePlayerCombatReplies.CombatHudReply = _hud()
	assert_eq([hud.phase, hud.strike_skill_id], [PREPARING, hud.special_skill_id])
	assert_false(hud.special_skill_id.is_empty())


func test_the_frame_reads_the_hud_once_and_gives_it_to_the_dummies() -> void:
	var before: int = _bridge.hud_reads
	_controller._process(0.016)
	assert_eq(_bridge.hud_reads, before + 1, "UMA leitura por quadro.")
	assert_true(_controller.last_reply().result.ok)
	assert_eq(_dummies.pick(_camera.project_ray_origin(_screen_center()), _camera.project_ray_normal(_screen_center())), TARGET, "O boneco da leitura está sob o centro da tela.")


func test_a_failing_read_does_nothing_and_warns_once_and_a_null_bridge_is_refused() -> void:
	var controller: CombatController = autofree(CombatController.new())
	add_child(controller)
	var dummies: TrainingDummyView = autofree(TrainingDummyView.new())
	assert_true(controller.setup(BrokenBridge.new(null, null), _actor_id, _player, dummies))
	controller.refresh()
	controller.refresh()
	assert_false(controller.last_reply().result.ok)
	assert_false(controller.handle_event(InputEventAction.new()), "Sem leitura boa, a entrada é ignorada.")
	assert_push_warning_count(1, "UM aviso, não um por quadro.")
	assert_false(autofree(CombatController.new()).setup(null, _actor_id, _player, dummies))
	assert_push_error("nulos")


func test_the_distance_to_the_dummy_is_the_real_horizontal_one() -> void:
	_stand_at(TARGET_X_M - DIAGONAL_NEAR_M, TARGET_Z_M - DIAGONAL_NEAR_M)
	_click()
	assert_true(_hud().has_target, "A ~20 m, dentro dos 40 m de soltura, o clique seleciona.")
	assert_signal_not_emitted(_controller, "refused")
	_click(MOUSE_BUTTON_LEFT, false)
	_stand_at(TARGET_X_M - DIAGONAL_FAR_M, TARGET_Z_M - DIAGONAL_FAR_M)
	_click()
	assert_signal_emitted_with_parameters(_controller, "refused", ["COMBAT_TOO_FAR"])
	assert_false(_hud().has_target, "A ~41 m, acima da soltura (cada eixo sozinho cabe nos 40 m), nada é selecionado.")


func test_only_an_escape_that_released_a_target_marks_the_event_as_handled() -> void:
	assert_false(_escape_handled(), "Sem alvo o Esc segue adiante (o menu, por exemplo).")
	_click()
	assert_true(_escape_handled(), "Com alvo o Esc solta e o evento fica tratado.")
	assert_false(_hud().has_target)


func test_a_click_without_a_current_camera_does_nothing() -> void:
	_camera.clear_current()
	_click()
	assert_false(_hud().has_target)
	assert_signal_not_emitted(_controller, "refused")


func test_a_setup_without_player_or_dummies_is_refused_and_a_setup_before_entering_the_tree_still_processes() -> void:
	var refused: CombatController = autofree(CombatController.new())
	assert_false(refused.setup(_bridge, _actor_id, null, _dummies))
	assert_false(refused.setup(_bridge, _actor_id, _player, null))
	assert_push_error_count(2, "Um erro por argumento nulo.")
	var early: CombatController = autofree(CombatController.new())
	assert_true(early.setup(_bridge, _actor_id, _player, _dummies))
	add_child(early)
	assert_true(early.is_processing(), "O `_ready` não desliga quem já foi ligado.")
	var idle: CombatController = autofree(CombatController.new())
	add_child(idle)
	assert_false(idle.is_processing(), "Sem `setup`, não lê.")


func test_an_event_before_the_first_read_is_ignored() -> void:
	var fresh: CombatController = autofree(CombatController.new())
	add_child(fresh)
	assert_true(fresh.setup(_bridge, _actor_id, _player, _dummies))
	var escape: InputEventAction = InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	assert_false(fresh.handle_event(escape), "Sem leitura, nada a fazer e nada quebra.")
	assert_null(fresh.last_reply())
