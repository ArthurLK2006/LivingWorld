extends GutTest
## As teclas do Livro do mercador (`Inventory2View`) com nós de verdade para parar: o que fica parado atrás do livro e volta ao fechar, o I e o Esc, e o I como LETRA quando o foco está na busca (clicando
## nela ou chegando pelo Tab). A tela vai num `SubViewport` e o mundo é o real, na mesma montagem de `test_inventory2_activation.gd`. Sem janela de verdade.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1483
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
const QUALITY: int = 60
const CANCEL: StringName = &"ui_cancel"
const NEXT: StringName = &"ui_focus_next"
const VIEW_SIZE: Vector2i = Vector2i(1152, 648)
const FRAMES_TO_SETTLE: int = 3
## Bem mais do que os controles do livro: se o Tab não chegar à busca em tantos toques, ela está fora do caminho.
const MAX_TABS: int = 80

var _texts: UiText
var _terrain: TerrainData
var _places: Array[Place] = []
var _market_position: Vector3
var _economy_setup: EconomySetup
var _character_setup: CharacterSetup
var _host: SimulationHostNode
var _bridge: SimBridge
var _actor_id: int = 0


func before_all() -> void:
	var loaded_texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded_texts.result.ok, loaded_texts.result.message)
	_texts = loaded_texts.texts
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	_places = settlements.places
	for place: Place in _places:
		if place.id == MARKET_PLACE_ID:
			_market_position = place.position
	_economy_setup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(_economy_setup.result.ok, _economy_setup.result.message)
	_character_setup = CharacterSetup.from_dir()
	assert_true(_character_setup.result.ok, _character_setup.result.message)


func before_each() -> void:
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	_bridge = SimBridge.new(_host, _terrain, _places)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok)
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	assert_true(_bridge.request_pause(false).ok)
	assert_true(_host.character.request_create_item(_actor_id, SWORD, QUALITY).result.ok, "A espada de apoio.")


func after_each() -> void:
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func test_the_frozen_nodes_stop_while_the_book_is_open_and_get_their_own_mode_back() -> void:
	var body: Node = add_child_autofree(Node.new())
	var camera: Node = add_child_autofree(Node.new())
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	var view: Inventory2View = await _view([body, camera])
	view.open()
	assert_eq(body.process_mode, Node.PROCESS_MODE_DISABLED, "Com o livro aberto o personagem não anda atrás dele.")
	assert_eq(camera.process_mode, Node.PROCESS_MODE_DISABLED)
	view.close()
	assert_eq(body.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_eq(camera.process_mode, Node.PROCESS_MODE_ALWAYS, "Cada nó volta ao modo que tinha.")


func test_a_book_that_leaves_the_scene_open_gives_the_frozen_nodes_back() -> void:
	var body: Node = add_child_autofree(Node.new())
	var view: Inventory2View = await _view([body])
	view.open()
	view.get_parent().remove_child(view)
	assert_eq(body.process_mode, Node.PROCESS_MODE_INHERIT, "Sem o livro, ninguém fica parado para sempre.")
	view.free()


func test_the_inventory_key_opens_and_closes_and_escape_closes() -> void:
	var view: Inventory2View = await _view([])
	_tap_action(view, InputActions.INVENTORY_TOGGLE)
	await _settle()
	assert_true(view.is_open(), "A tecla abre.")
	_tap_action(view, InputActions.INVENTORY_TOGGLE)
	assert_false(view.is_open(), "E fecha.")
	_tap_action(view, InputActions.INVENTORY_TOGGLE)
	await _settle()
	_tap_action(view, CANCEL)
	assert_false(view.is_open(), "O Esc fecha.")


func test_typing_in_the_search_writes_the_letter_of_the_inventory_key_and_keeps_the_book_open() -> void:
	var view: Inventory2View = await _view([])
	view.open()
	await _settle()
	var search: LineEdit = view.find_child("Inv2Search", true, false) as LineEdit
	search.grab_focus()
	search.edit()
	_type_inventory_key(view)
	assert_true(view.is_open(), "Digitando, a tecla do inventário é letra.")
	assert_eq(search.text, "i", "E a letra entra na busca.")


func test_a_search_reached_by_tab_takes_the_letter_too() -> void:
	var view: Inventory2View = await _view([])
	view.open()
	await _settle()
	var search: LineEdit = view.find_child("Inv2Search", true, false) as LineEdit
	for tab: int in MAX_TABS:
		if view.get_viewport().gui_get_focus_owner() == search:
			break
		_tap_action(view, NEXT)
	assert_eq(view.get_viewport().gui_get_focus_owner(), search, "O Tab chega à busca.")
	_type_inventory_key(view)
	assert_true(view.is_open(), "Com o foco na busca, o I não fecha o livro.")
	assert_eq(search.text, "i", "E a letra entra na busca.")


## A tela montada (fechada) num `SubViewport`, com os nós que ela deve parar.
func _view(frozen: Array) -> Inventory2View:
	var port: SubViewport = SubViewport.new()
	port.size = VIEW_SIZE
	add_child_autofree(port)
	var view: Inventory2View = Inventory2View.new()
	port.add_child(view)
	var nodes: Array[Node] = []
	nodes.assign(frozen)
	assert_true(view.setup(_bridge, _texts, _actor_id, nodes))
	await _settle()
	return view


## A tecla da ação (a primeira do InputMap): o aperto e a soltura.
func _tap_action(view: Node, action: StringName) -> void:
	for is_press: bool in [true, false]:
		var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate() as InputEventKey
		event.pressed = is_press
		view.get_viewport().push_input(event)


## A tecla do inventário como o teclado a entrega a um campo de texto: com a letra junto.
func _type_inventory_key(view: Node) -> void:
	for is_press: bool in [true, false]:
		var event: InputEventKey = InputMap.action_get_events(InputActions.INVENTORY_TOGGLE)[0].duplicate() as InputEventKey
		event.pressed = is_press
		event.keycode = KEY_I
		event.unicode = "i".unicode_at(0)
		view.get_viewport().push_input(event)


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame
