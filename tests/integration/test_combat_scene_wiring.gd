extends GutTest
## LW-151 C-4b (revisão independente): a FIAÇÃO do `CombatController` na cena principal REAL (`res://scenes/main.tscn`), sem janela: o mercado, a oficina e a mochila BLOQUEIAM o controlador ao abrir e o devolvem ao fechar (sem isso, o clique e as teclas 1 a 4 valeriam com a tela aberta).
## Molde: `test_workshop_scene_wiring.gd`. O jogo do autoload `GameApp` VIVE entre os testes (nada aqui supõe o estado dele): o teste despausa, põe o corpo junto ao primeiro mercado e devolve a posição guardada.

const WORLD_DIR: String = "res://data/world"
const MAIN_SCENE: String = "res://scenes/main.tscn"

var _market_position: Vector3
var _main: Node
var _bridge: SimBridge
var _player: PlayerBody
var _controller: CombatController
var _was_paused: bool = false
var _original_position: Vector3


func before_all() -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, terrain.terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	for place: Place in settlements.places:
		if place.kind == Place.KIND_MARKET:
			_market_position = place.position
			break
	assert_ne(_market_position, Vector3.ZERO, "Pré-condição dos dados: há mercado.")


func before_each() -> void:
	_bridge = (get_node("/root/GameApp") as GameAppNode).peek_bridge()
	_was_paused = _bridge.peek_time().is_paused
	assert_true(_bridge.request_pause(false).ok)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_player = _main.get_node("PlayerBody") as PlayerBody
	_player.set_physics_process(false)
	_original_position = _player.global_position
	_controller = _main.get_node_or_null("CombatController") as CombatController
	assert_not_null(_controller, "A cena monta o CombatController.")
	_stand_at(_market_position)


func after_each() -> void:
	_stand_at(_original_position)
	assert_true(_bridge.request_pause(_was_paused).ok)
	remove_child(_main)
	_main.free()
	_main = null


func _stand_at(position: Vector3) -> void:
	_player.global_position = position
	assert_true(_bridge.request_report_position(_player.get_actor_id(), position, 0.0).ok)


func test_the_controller_starts_free() -> void:
	assert_false(_controller._is_blocked)


func test_the_market_blocks_the_controller_on_open_and_gives_it_back_on_close() -> void:
	var market_id: int = _bridge.peek_market_in_reach(_player.get_actor_id()).market_id
	assert_ne(market_id, IdGenerator.NO_ID, "Junto ao mercado há mercado ao alcance.")
	(_main.get_node("InteractionView") as InteractionView).market_requested.emit(market_id)
	var market: MarketView = _main.get_node("MarketView") as MarketView
	assert_true(market.is_open())
	assert_true(_controller._is_blocked, "Com o mercado aberto o controlador não age.")
	market.close()
	assert_false(_controller._is_blocked, "Fechado o mercado, a entrada volta.")


func test_the_workshop_blocks_the_controller_on_open_and_gives_it_back_on_close() -> void:
	var workshop: WorkshopView = _main.get_node("WorkshopView") as WorkshopView
	workshop.open()
	assert_true(workshop.is_open())
	assert_true(_controller._is_blocked, "Com a oficina aberta o controlador não age.")
	workshop.close()
	assert_false(_controller._is_blocked, "Fechada a oficina, a entrada volta.")


func test_the_inventory_blocks_the_controller_on_open_and_gives_it_back_on_close() -> void:
	var inventory: InventoryView = _main.get_node("InventoryView") as InventoryView
	inventory.open()
	assert_true(inventory.is_open())
	assert_true(_controller._is_blocked, "Com a mochila aberta o controlador não age.")
	inventory.close()
	assert_false(_controller._is_blocked, "Fechada a mochila, a entrada volta.")
