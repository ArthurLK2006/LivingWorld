extends GutTest
## O Espaço no Inventário 2.0 e o pulo, na CENA PRINCIPAL REAL e sem janela. Com o painel fechado o Espaço faz o corpo pular (prova de que o teste enxerga um pulo); com o painel aberto e o foco numa peça que dá para equipar, nem pula nem equipa; fechar pelo botão Fechar com o Espaço também não pula.
## O Espaço entra por `Input.parse_input_event`, que muda o estado que o corpo do jogador lê (e entrega o evento à tela).

const MAIN_SCENE: String = "res://scenes/main.tscn"
## Sem esta variável a mochila do jogo é o livro; o teste a tira para não herdar a do ambiente.
const CLASSIC_ENV: String = "LW_INVENTORY_CLASSIC"
const SWORD: String = "item_sword"
const QUALITY: int = 60
## Quadros de física: o tempo máximo para assentar no chão, o de olhar um pulo e o de pousar depois dele.
const FLOOR_FRAMES: int = 180
const JUMP_FRAMES: int = 20
const LANDING_FRAMES: int = 90
## Quadros de física com a tecla segurada, ao fechar.
const HELD_FRAMES: int = 3
## Subida (m) que já é um pulo, e a folga (m) de quem ficou parado.
const JUMP_RISE_M: float = 0.3
const STILL_RISE_M: float = 0.01

var _app: GameAppNode
var _original_host: SimulationHostNode
var _host: SimulationHostNode
var _main: Node
var _player: PlayerBody
var _inventory: InventoryView
var _had_env: bool = false
var _old_env: String = ""


func before_each() -> void:
	_had_env = OS.has_environment(CLASSIC_ENV)
	_old_env = OS.get_environment(CLASSIC_ENV)
	OS.unset_environment(CLASSIC_ENV)
	_app = get_node("/root/GameApp") as GameAppNode
	_original_host = _app._host
	_host = SimulationHostNode.new()
	_app.bind_host(_host)
	_app._bridge = null
	_app.start_default_game(_host)
	assert_true(_app.peek_bridge().request_pause(false).ok)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_player = _main.get_node("PlayerBody") as PlayerBody
	_inventory = _main.get_node("InventoryView") as InventoryView


func after_each() -> void:
	_space(false)
	remove_child(_main)
	_main.free()
	_main = null
	if _had_env:
		OS.set_environment(CLASSIC_ENV, _old_env)
	else:
		OS.unset_environment(CLASSIC_ENV)
	_app.bind_host(_original_host)
	_app._bridge = null
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func test_space_neither_jumps_nor_equips_with_the_inventory_open_and_jumps_with_it_closed() -> void:
	var created: ItemCreateResult = _host.character.request_create_item(_player.get_actor_id(), SWORD, QUALITY)
	assert_true(created.result.ok, created.result.message)
	for frame: int in FLOOR_FRAMES:
		if _player.is_on_floor():
			break
		await get_tree().physics_frame
	assert_true(_player.is_on_floor(), "O corpo começa no chão.")
	_space(true)
	assert_gt(await _rise(_player.global_position.y), JUMP_RISE_M, "Com o painel fechado, o Espaço faz pular.")
	_space(false)
	for frame: int in LANDING_FRAMES:
		await get_tree().physics_frame
	_inventory.open()
	await get_tree().process_frame
	var entry: Button = _inventory.find_child("Inv2Entry_item_%d" % created.item_id, true, false) as Button
	entry.grab_focus()
	assert_eq(get_viewport().gui_get_focus_owner(), entry, "O foco está numa peça que dá para equipar.")
	_space(true)
	assert_lt(await _rise(_player.global_position.y), STILL_RISE_M, "Com o painel aberto o corpo não pula.")
	_space(false)
	await get_tree().process_frame
	assert_eq(_slot_of(created.item_id), "", "E a peça em foco não é equipada.")
	(_inventory.find_child("Inv2Close", true, false) as Button).grab_focus()
	assert_true(_player.is_on_floor(), "O corpo está no chão antes de fechar.")
	var ground: float = _player.global_position.y
	_space(true)
	for frame: int in HELD_FRAMES:
		await get_tree().physics_frame
	_space(false)
	await get_tree().process_frame
	assert_false(_inventory.is_open(), "O Espaço no botão Fechar fecha.")
	assert_lt(await _rise(ground), STILL_RISE_M, "E fechar assim, segurando um instante, não faz pular.")


## A tecla do pulo como o teclado a entrega (apertada ou solta).
func _space(is_pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_SPACE
	event.physical_keycode = KEY_SPACE
	event.pressed = is_pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## O quanto o corpo passou da altura `from`, no máximo, até o fim dos próximos quadros de física.
func _rise(from: float) -> float:
	var highest: float = _player.global_position.y
	for frame: int in JUMP_FRAMES:
		await get_tree().physics_frame
		highest = maxf(highest, _player.global_position.y)
	return highest - from


func _slot_of(item_id: int) -> String:
	for item: ItemView in _host.character.peek_inventory(_player.get_actor_id()).items:
		if item.item_id == item_id:
			return item.equipped_slot
	return "?"
