extends GutTest
## LW-148 T6 (revisão independente, I1): a FIAÇÃO da cena principal REAL (`res://scenes/main.tscn`) com a oficina, SEM janela: o que `MainWorldView` liga entre a `InteractionView` e a `WorkshopView` (o sinal da tecla, o bloqueio com o painel aberto e a lista `frozen` com o jogador e a câmera). A tecla passa pelo viewport como a do teclado.
## O jogo do autoload `GameApp` VIVE entre os testes (o corpo ADOTA o personagem que já existe, LW-176b): nada aqui supõe o estado dele. Depois de montar, o teste despausa, cancela a atividade que tenha sobrado e põe a posição guardada junto à oficina pela PONTE; no fim devolve a posição, a pausa e solta a cena.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const WORKSHOP_POI: String = "poi_workshop_a"

var _main: Node
var _bridge: SimBridge
var _player: PlayerBody
var _actor_id: int = 0
var _was_paused: bool = false
var _original_position: Vector3


func before_each() -> void:
	_bridge = (get_node("/root/GameApp") as GameAppNode).peek_bridge()
	_was_paused = _bridge.peek_time().is_paused
	assert_true(_bridge.request_pause(false).ok)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_player = _main.get_node("PlayerBody") as PlayerBody
	_player.set_physics_process(false)
	_actor_id = _player.get_actor_id()
	_original_position = _player.global_position
	assert_true(_bridge.request_cancel_craft(_actor_id).ok, "Nenhuma atividade sobra de outro teste.")
	_stand_at(_workshop_position())


func after_each() -> void:
	_stand_at(_original_position)
	assert_true(_bridge.request_cancel_craft(_actor_id).ok)
	assert_true(_bridge.request_pause(_was_paused).ok)
	remove_child(_main)
	_main.free()
	_main = null


func _workshop_position() -> Vector3:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == WORKSHOP_POI:
			return Vector3(point.x, point.y, point.z)
	assert_true(false, "O ponto %s existe nos dados reais." % WORKSHOP_POI)
	return Vector3.ZERO


## Põe o corpo em `position` e relata a posição guardada pela PONTE.
func _stand_at(position: Vector3) -> void:
	_player.global_position = position
	assert_true(_bridge.request_report_position(_actor_id, position, 0.0).ok)


## A tecla de verdade: o evento passa pelo viewport como o do teclado (o `_input` das telas e depois o `_unhandled_input` da `InteractionView`).
func _press_interact() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = InputActions.INTERACT
	event.pressed = true
	get_viewport().push_input(event)


func test_the_key_opens_the_panel_freezes_player_and_camera_hides_the_prompt_and_closing_gives_it_all_back() -> void:
	var workshop: WorkshopView = _main.get_node_or_null("WorkshopView") as WorkshopView
	assert_not_null(workshop, "A cena monta a WorkshopView.")
	var interaction: InteractionView = _main.get_node("InteractionView") as InteractionView
	var camera: Node = _main.get_node("Camera")
	var prompt: Label = _main.get_node("HUD/InteractionPrompt") as Label
	interaction.refresh()
	assert_true(prompt.visible, "Junto à oficina há aviso.")
	assert_eq(prompt.text, "[E] Oficina", "O da oficina, com a cena ligada ao sinal da tecla.")
	var player_mode: Node.ProcessMode = _player.process_mode
	var camera_mode: Node.ProcessMode = camera.process_mode
	assert_ne(player_mode, Node.PROCESS_MODE_DISABLED, "Antes o jogador está solto.")
	assert_ne(camera_mode, Node.PROCESS_MODE_DISABLED, "E a câmera também.")
	_press_interact()
	assert_true(workshop.is_open(), "E abre o painel da oficina pela cena.")
	assert_eq([_player.process_mode, camera.process_mode], [Node.PROCESS_MODE_DISABLED, Node.PROCESS_MODE_DISABLED], "O jogador e a câmera param (a lista `frozen` da cena).")
	interaction.refresh()
	assert_false(prompt.visible, "Com o painel aberto o aviso some (a `InteractionView` fica bloqueada).")
	assert_false(interaction.interact(), "E ela não age com a tecla.")
	_press_interact()
	assert_false(workshop.is_open(), "A mesma tecla fecha o painel e não o reabre.")
	assert_eq([_player.process_mode, camera.process_mode], [player_mode, camera_mode], "Fechar devolve o jogador e a câmera ao que eram.")
	interaction.refresh()
	assert_true(prompt.visible, "A `InteractionView` foi liberada.")
	assert_eq(prompt.text, "[E] Oficina")
