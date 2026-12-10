extends GutTest
## LW-148b (PR 2 do inventário): a FIAÇÃO da cena principal REAL (`res://scenes/main.tscn`) com a tela de mochila e equipamento, SEM janela: o que `MainWorldView` liga entre a `InventoryView`, a `InteractionView`, a oficina e o mercado (a tecla `inventory_toggle` abre e fecha, o painel aberto para o jogador e a câmera e bloqueia a `InteractionView`; mercado ou oficina abertos bloqueiam o inventário e, com o inventário aberto, a tecla `interact` não abre nenhum dos dois; fechar libera). A tecla passa pelo viewport como a do teclado.
## O jogo do autoload `GameApp` VIVE entre os testes (o corpo ADOTA o personagem que já existe, LW-176b): nada aqui supõe o estado dele. Depois de montar, o teste despausa, cancela a atividade que tenha sobrado e põe a posição guardada junto à oficina pela PONTE; no fim devolve a posição, a pausa e solta a cena. Nenhum teste muda peça, bem ou dinheiro: só abre e fecha telas. O mercado abre pelo MESMO sinal que a `InteractionView` emite com a tecla (`market_requested`), para o resultado não depender de NPC ou ponto por perto.

const MAIN_SCENE: String = "res://scenes/main.tscn"
## A variável que traz o painel anterior: o teste a tira (a mochila aqui é a do jogo, o livro) e a devolve no fim.
const CLASSIC_ENV: String = "LW_INVENTORY_CLASSIC"
const WORLD_DIR: String = "res://data/world"
const WORKSHOP_POI: String = "poi_workshop_a"
const MARKET_PLACE_ID: String = "a_market_01"
const WORKSHOP_PROMPT: String = "[E] Oficina"

var _main: Node
var _bridge: SimBridge
var _player: PlayerBody
var _camera: Node
var _interaction: InteractionView
var _inventory: InventoryView
var _workshop: WorkshopView
var _market: MarketView
var _prompt: Label
var _actor_id: int = 0
var _was_paused: bool = false
var _had_env: bool = false
var _old_env: String = ""
var _original_position: Vector3
var _market_position: Vector3


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, loaded.terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	for place: Place in settlements.places:
		if place.id == MARKET_PLACE_ID:
			_market_position = place.position


func before_each() -> void:
	_had_env = OS.has_environment(CLASSIC_ENV)
	_old_env = OS.get_environment(CLASSIC_ENV)
	OS.unset_environment(CLASSIC_ENV)
	_bridge = (get_node("/root/GameApp") as GameAppNode).peek_bridge()
	_was_paused = _bridge.peek_time().is_paused
	assert_true(_bridge.request_pause(false).ok)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_player = _main.get_node("PlayerBody") as PlayerBody
	_player.set_physics_process(false)
	_actor_id = _player.get_actor_id()
	_original_position = _player.global_position
	_camera = _main.get_node("Camera")
	_interaction = _main.get_node("InteractionView") as InteractionView
	_inventory = _main.get_node_or_null("InventoryView") as InventoryView
	_workshop = _main.get_node("WorkshopView") as WorkshopView
	_market = _main.get_node("MarketView") as MarketView
	_prompt = _main.get_node("HUD/InteractionPrompt") as Label
	assert_true(_bridge.request_cancel_craft(_actor_id).ok, "Nenhuma atividade sobra de outro teste.")
	_stand_at(_workshop_position())


func after_each() -> void:
	_stand_at(_original_position)
	assert_true(_bridge.request_cancel_craft(_actor_id).ok)
	assert_true(_bridge.request_pause(_was_paused).ok)
	remove_child(_main)
	_main.free()
	_main = null
	if _had_env:
		OS.set_environment(CLASSIC_ENV, _old_env)
	else:
		OS.unset_environment(CLASSIC_ENV)


func _workshop_position() -> Vector3:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == WORKSHOP_POI:
			return Vector3(point.x, point.y, point.z)
	assert_true(false, "O ponto %s existe nos dados reais." % WORKSHOP_POI)
	return Vector3.ZERO


## Põe o corpo em `position`, relata a posição guardada pela PONTE e deixa a `InteractionView` com o alvo de agora (sem quadros no teste, ela não reavalia sozinha).
func _stand_at(position: Vector3) -> void:
	_player.global_position = position
	assert_true(_bridge.request_report_position(_actor_id, position, 0.0).ok)
	_interaction.refresh()


## A tecla de verdade: o evento passa pelo viewport como o do teclado (o `_input` das telas e depois o `_unhandled_input` da `InteractionView`).
func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func test_the_key_opens_the_inventory_freezes_player_and_camera_blocks_the_interaction_and_closing_gives_it_all_back() -> void:
	assert_not_null(_inventory, "A cena monta a InventoryView.")
	assert_false(_inventory.is_open(), "Nasce fechada.")
	_interaction.refresh()
	assert_eq(_prompt.text, WORKSHOP_PROMPT, "Junto à oficina há o aviso dela.")
	var player_mode: Node.ProcessMode = _player.process_mode
	var camera_mode: Node.ProcessMode = _camera.process_mode
	assert_ne(player_mode, Node.PROCESS_MODE_DISABLED, "Antes o jogador está solto.")
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_inventory.is_open(), "A tecla abre o inventário pela cena, com mercado e oficina fechados.")
	assert_eq([_player.process_mode, _camera.process_mode], [Node.PROCESS_MODE_DISABLED, Node.PROCESS_MODE_DISABLED], "O jogador e a câmera param (a lista `frozen` da cena).")
	_interaction.refresh()
	assert_false(_prompt.visible, "Aberto, o aviso some (a `InteractionView` fica bloqueada).")
	assert_false(_interaction.interact(), "E ela não age com a tecla.")
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_inventory.is_open(), "A mesma tecla fecha.")
	assert_eq([_player.process_mode, _camera.process_mode], [player_mode, camera_mode], "Fechar devolve o jogador e a câmera ao que eram.")
	_interaction.refresh()
	assert_true(_prompt.visible, "A `InteractionView` foi liberada.")
	assert_eq(_prompt.text, WORKSHOP_PROMPT)


func test_with_the_inventory_open_the_interact_key_opens_nothing_and_closing_it_gives_the_workshop_back() -> void:
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_inventory.is_open())
	_press(InputActions.INTERACT)
	assert_false(_workshop.is_open(), "Com o inventário aberto, a tecla de interação não abre a oficina.")
	_stand_at(_market_position)
	assert_false(_interaction.interact(), "Nem o mercado: a `InteractionView` está bloqueada.")
	assert_false(_market.is_open(), "O mercado continua fechado.")
	_stand_at(_workshop_position())
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_inventory.is_open())
	_press(InputActions.INTERACT)
	assert_true(_workshop.is_open(), "Fechado o inventário, a mesma tecla abre a oficina (a prova de que estava só bloqueada).")


func test_with_the_workshop_open_the_inventory_key_does_not_open_and_closing_the_workshop_frees_it() -> void:
	_press(InputActions.INTERACT)
	assert_true(_workshop.is_open(), "A tecla perto da oficina a abre.")
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_inventory.is_open(), "Com a oficina aberta, a tecla do inventário não abre por cima.")
	assert_true(_workshop.is_open(), "E a oficina continua aberta.")
	_workshop.close()
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_inventory.is_open(), "Fechada a oficina, a tecla abre o inventário.")


func test_with_the_market_open_the_inventory_key_does_not_open_and_closing_the_market_frees_it() -> void:
	_stand_at(_market_position)
	var market_id: int = _bridge.peek_market_in_reach(_actor_id).market_id
	assert_ne(market_id, IdGenerator.NO_ID, "Junto ao mercado a ponte diz qual é.")
	_interaction.market_requested.emit(market_id)
	assert_true(_market.is_open(), "O pedido do mercado abre a tela pela cena.")
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_inventory.is_open(), "Com o mercado aberto, a tecla do inventário não abre por cima.")
	assert_true(_market.is_open(), "E o mercado continua aberto.")
	_market.close()
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_inventory.is_open(), "Fechado o mercado, a tecla abre o inventário.")
