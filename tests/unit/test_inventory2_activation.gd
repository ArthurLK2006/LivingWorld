extends GutTest
## O Enter e o duplo clique nas entradas do Inventário 2.0 (`Inventory2View.activate`): ambos escolhem e equipam a peça; o clique simples só escolhe; o bem só é escolhido; peça quebrada e jogo pausado seguem as regras do `equip` herdado.
## A tela vai num `SubViewport` e o mundo é o real, na mesma montagem de `test_inventory2_view.gd`. Sem janela de verdade: a cor do foco não é conferida (isso é do teste do tema).

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1483
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
const QUALITY: int = 60
const BREAD: String = "bread"
const BREAD_UNITS: int = 3
## Um segundo bem, que vem antes do pão na ordem por nome (a entrada escolhida ao abrir não é o pão).
const GRAIN: String = "grain"
const SWORD_WEIGHT: int = 4
const FOOD: String = "food"
const ACCEPT: StringName = &"ui_accept"
const CANCEL: StringName = &"ui_cancel"
const NEXT: StringName = &"ui_focus_next"
## A ação do Enter que equipa (sem o Espaço).
const SUBMIT: StringName = &"ui_text_submit"
## Teclas de apoio, para conferir que as dicas acompanham a troca (devolvidas no fim do teste).
const OTHER_KEYS: Array[int] = [KEY_J, KEY_K, KEY_L, KEY_M]
const VIEW_SIZE: Vector2i = Vector2i(1152, 648)
const FRAMES_TO_SETTLE: int = 3

var _texts: UiText
var _terrain: TerrainData
var _places: Array[Place] = []
var _market_position: Vector3
var _economy_setup: EconomySetup
var _character_setup: CharacterSetup
var _host: SimulationHostNode
var _bridge: GoodsBridge
var _actor_id: int = 0


## A ponte real, só que a mochila lida traz um pão a mais (o mundo de teste não dá bens ao jogador).
class GoodsBridge:
	extends SimBridge

	func peek_inventory_view(actor_id: int) -> BridgePlayerEquipmentReplies.InventoryViewReply:
		var reply: BridgePlayerEquipmentReplies.InventoryViewReply = super(actor_id)
		reply.goods.append(BridgePlayerEquipmentReplies.InventoryGoodEntry.new(BREAD, BREAD_UNITS, BREAD_UNITS, FOOD))
		reply.goods.append(BridgePlayerEquipmentReplies.InventoryGoodEntry.new(GRAIN, 1, 2, FOOD))
		return reply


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


## O jogo real com o jogador nascido, a conta aberta, o relógio ANDANDO e duas espadas na mochila.
func before_each() -> void:
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	_bridge = GoodsBridge.new(_host, _terrain, _places)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok)
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	assert_true(_bridge.request_pause(false).ok)
	for copy: int in 2:
		assert_true(_host.character.request_create_item(_actor_id, SWORD, QUALITY).result.ok, "A espada %d de apoio." % copy)


func after_each() -> void:
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func test_enter_on_the_focused_piece_chooses_and_equips_it_and_says_so() -> void:
	var view: Inventory2View = await _open_in()
	var other: int = _item(SWORD, 1)
	_entry(view, Inventory2Entries.ITEM_KEY % other).grab_focus()
	_press(view, ACCEPT, true)
	await _settle()
	assert_eq(_slot_of(other), "", "Com o Alt junto não é o Enter: não equipa.")
	_press(view, ACCEPT)
	await _settle()
	assert_eq(_slot_of(other), "weapon", "O Enter equipa a peça que tem o foco.")
	assert_eq((_node(view, "Inv2DetailState") as Label).text, _texts.get_text("ui.inventory2.state.equipped"), "O cartão passa a ser o dela, já equipada.")
	assert_eq(_result(view), _texts.get_text("ui.inventory.equipped", {"item": _sword_name()}), "E a linha de resultado diz o que foi feito.")


func test_enter_again_on_an_equipped_piece_does_not_take_it_back() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	_entry(view, Inventory2Entries.ITEM_KEY % sword).grab_focus()
	_press(view, ACCEPT)
	await _settle()
	_press(view, ACCEPT)
	await _settle()
	assert_eq(_slot_of(sword), "weapon", "O segundo Enter não desequipa: desequipar é pelo botão do cartão.")
	assert_eq(_result(view), _texts.get_text("ui.inventory.already", {"item": _sword_name()}), "Só diz que já está equipada.")


func test_a_single_click_only_chooses_and_the_double_click_equips_but_only_with_the_left_button() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	var key: String = Inventory2Entries.ITEM_KEY % sword
	UiProbe.click(_entry(view, key))
	await _settle()
	assert_eq(_slot_of(sword), "", "O clique simples só escolhe.")
	assert_eq((_node(view, "Inv2DetailName") as Label).text, _sword_name(), "E o cartão mostra a peça escolhida.")
	_double_click(_entry(view, key), MOUSE_BUTTON_MIDDLE)
	await _settle()
	assert_eq(_slot_of(sword), "", "O duplo clique com outro botão não equipa.")
	_double_click(_entry(view, key), MOUSE_BUTTON_LEFT)
	await _settle()
	assert_eq(_slot_of(sword), "weapon", "O duplo clique com o botão esquerdo equipa.")
	assert_eq(_result(view), _texts.get_text("ui.inventory.equipped", {"item": _sword_name()}), "E uma vez só: a soltura não pede de novo.")


func test_in_a_scrolled_list_choosing_keeps_the_scroll_and_the_double_click_equips_the_piece_under_the_pointer() -> void:
	while _bridge.peek_inventory_view(_actor_id).total_weight + SWORD_WEIGHT <= _bridge.peek_inventory_view(_actor_id).capacity:
		assert_true(_host.character.request_create_item(_actor_id, SWORD, QUALITY).result.ok, "Mochila cheia de espadas.")
	var view: Inventory2View = await _open_in()
	# A tela começa em "Tudo", onde há bens no fim da lista: este teste é sobre peças.
	view.select_category(Inventory2Entries.Category.EQUIPMENT)
	view.toggle_mode()
	await _settle()
	var scroll: ScrollContainer = _node(view, "Inv2Scroll") as ScrollContainer
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _settle()
	var bottom: int = scroll.scroll_vertical
	assert_gt(bottom, 0, "A lista tem de rolar para o teste valer.")
	var last: Button = _node(view, "Inv2List").get_children().back() as Button
	var item_id: int = int(String(last.name).get_slice("_", 2))
	var point: Vector2 = _center(last)
	_click_at(view.get_viewport(), point, MOUSE_BUTTON_LEFT, false)
	await _settle()
	assert_eq(scroll.scroll_vertical, bottom, "Escolher não faz a rolagem saltar.")
	_click_at(view.get_viewport(), point, MOUSE_BUTTON_LEFT, true)
	await _settle()
	assert_eq(_slot_of(item_id), "weapon", "O duplo clique equipa a peça que estava sob o ponteiro, não outra.")
	assert_eq(scroll.scroll_vertical, bottom, "E equipar também não faz a rolagem saltar.")
	(_node(view, "Inv2List").get_child(0) as Button).grab_focus()
	await _settle()
	assert_lt(scroll.scroll_vertical, bottom, "Depois disso a rolagem volta a acompanhar o foco do teclado.")


func test_space_never_equips_from_an_entry_not_even_right_after_opening() -> void:
	var view: Inventory2View = await _open_in()
	var other: int = _item(SWORD, 1)
	var focused: Control = view.get_viewport().gui_get_focus_owner()
	assert_true(focused != null and String(focused.name).begins_with("Inv2Entry_item_"), "Ao abrir, o foco está numa peça.")
	assert_eq(_slot_of(int(String(focused.name).get_slice("_", 2))), "", "Uma que dá para equipar.")
	var worn: Array = _worn()
	_tap_key(view, KEY_SPACE)
	await _settle()
	assert_eq(_worn(), worn, "Logo que a janela abre o Espaço (o pulo) não equipa nada.")
	_entry(view, Inventory2Entries.ITEM_KEY % other).grab_focus()
	_tap_key(view, KEY_SPACE)
	await _settle()
	assert_eq(_slot_of(other), "", "Numa entrada o Espaço não equipa.")
	assert_true(_entry(view, Inventory2Entries.ITEM_KEY % other).button_pressed, "Só a escolhe, como um clique.")


func test_space_on_the_cards_button_equips_because_the_focus_is_on_the_control_that_does_it() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 1)
	view.select(Inventory2Entries.ITEM_KEY % sword)
	await _settle()
	var action: Button = _node(view, "Inv2Action") as Button
	action.grab_focus()
	_tap_key(view, KEY_SPACE)
	await _settle()
	assert_eq(_slot_of(sword), "weapon", "No botão Equipar do cartão o Espaço equipa.")
	assert_eq(view.get_viewport().gui_get_focus_owner(), action, "E o foco continua nele, agora Desequipar.")


func test_a_double_click_on_the_cards_button_equips_and_does_not_take_it_back() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 1)
	view.select(Inventory2Entries.ITEM_KEY % sword)
	await _settle()
	var point: Vector2 = _center(_node(view, "Inv2Action"))
	_click_at(view.get_viewport(), point, MOUSE_BUTTON_LEFT, false)
	await _settle()
	assert_eq(_slot_of(sword), "weapon", "O primeiro clique equipa.")
	_click_at(view.get_viewport(), point, MOUSE_BUTTON_LEFT, true)
	await _settle()
	assert_eq(_slot_of(sword), "weapon", "O segundo de um duplo clique não desequipa.")
	_click_at(view.get_viewport(), point, MOUSE_BUTTON_LEFT, false)
	await _settle()
	assert_eq(_slot_of(sword), "", "Um clique à parte, em Desequipar, desequipa.")


func test_the_keypad_enter_equips_too() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 1)
	_entry(view, Inventory2Entries.ITEM_KEY % sword).grab_focus()
	_tap_key(view, KEY_KP_ENTER)
	await _settle()
	assert_eq(_slot_of(sword), "weapon", "O Enter do teclado numérico equipa.")


func test_the_foot_of_the_window_shows_each_key_as_a_keycap_and_follows_the_input_map() -> void:
	var view: Inventory2View = await _open_in()
	assert_eq(_hints_shown(view), ["[I] [Escape] fecham", "[Tab] muda o foco", "[Enter] equipa", "[duplo clique] equipa"] as Array[String], "As teclas de agora, cada uma numa plaquinha.")
	assert_false((_node(view, "Inv2HintsSink") as Label).visible, "O texto do painel atual fica escondido: o que se vê são as teclas.")
	var actions: Array[StringName] = [InputActions.INVENTORY_TOGGLE, CANCEL, NEXT, SUBMIT]
	var saved: Array[Array] = []
	for index: int in actions.size():
		saved.append(InputMap.action_get_events(actions[index]))
		var other: InputEventKey = InputEventKey.new()
		other.physical_keycode = OTHER_KEYS[index] as Key
		InputMap.action_erase_events(actions[index])
		InputMap.action_add_event(actions[index], other)
	view.close()
	view.open()
	var shown: Array[String] = _hints_shown(view)
	for index: int in actions.size():
		InputMap.action_erase_events(actions[index])
		for event: InputEvent in saved[index]:
			InputMap.action_add_event(actions[index], event)
	assert_eq(shown, ["[J] [K] fecham", "[L] muda o foco", "[M] equipa", "[duplo clique] equipa"] as Array[String], "Trocadas as teclas, as dicas acompanham na abertura seguinte.")


func test_enter_on_a_good_only_chooses_it() -> void:
	var view: Inventory2View = await _open_in()
	view.select_category(Inventory2Entries.Category.CONSUMABLES)
	await _settle()
	assert_ne((_node(view, "Inv2DetailName") as Label).text, _texts.get_text("good.%s.name" % BREAD), "Antes do Enter outro bem está escolhido.")
	_entry(view, Inventory2Entries.GOOD_KEY % BREAD).grab_focus()
	_press(view, ACCEPT)
	await _settle()
	assert_eq((_node(view, "Inv2DetailName") as Label).text, _texts.get_text("good.%s.name" % BREAD), "O bem fica escolhido, com o cartão dele.")
	assert_eq(_result(view), "", "Bem não equipa: nenhuma frase de equipar.")
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		assert_eq(item.equipped_slot, "", "Nenhuma peça foi equipada.")


func test_enter_on_a_broken_piece_is_refused_with_the_broken_message() -> void:
	var sword: int = _item(SWORD, 0)
	_break(sword)
	var view: Inventory2View = await _open_in()
	_entry(view, Inventory2Entries.ITEM_KEY % sword).grab_focus()
	_press(view, ACCEPT)
	await _settle()
	assert_eq(_slot_of(sword), "", "Peça quebrada não equipa.")
	assert_eq(_result(view), _texts.get_text("ui.inventory.broken_refused", {"item": _sword_name()}), "E a frase explica por quê.")


func test_with_the_game_paused_enter_equips_nothing() -> void:
	var sword: int = _item(SWORD, 0)
	assert_true(_bridge.request_pause(true).ok)
	var view: Inventory2View = await _open_in()
	_entry(view, Inventory2Entries.ITEM_KEY % sword).grab_focus()
	_press(view, ACCEPT)
	await _settle()
	assert_eq(_slot_of(sword), "", "Pausado, o Enter não pede nada à simulação.")
	assert_eq(_result(view), _texts.get_text("ui.inventory.paused"), "A tela segue dizendo que está pausado.")


## A tela aberta num `SubViewport` (ele some no fim do teste).
func _open_in() -> Inventory2View:
	var port: SubViewport = SubViewport.new()
	port.size = VIEW_SIZE
	add_child_autofree(port)
	var view: Inventory2View = Inventory2View.new()
	port.add_child(view)
	var frozen: Array[Node] = []
	assert_true(view.setup(_bridge, _texts, _actor_id, frozen))
	view.open()
	await _settle()
	return view


## A tecla da ação (a primeira do InputMap) como o sistema a entrega: o aperto, um eco (tecla segurada) e a soltura.
func _press(view: Node, action: StringName, with_alt: bool = false) -> void:
	for state: Array[bool] in [[true, false], [true, true], [false, false]] as Array[Array]:
		var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate() as InputEventKey
		event.pressed = state[0]
		event.echo = state[1]
		event.alt_pressed = with_alt
		view.get_viewport().push_input(event)


## Uma tecla como o teclado a entrega (o aperto e a soltura).
func _tap_key(view: Node, key: Key) -> void:
	for is_press: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = is_press
		view.get_viewport().push_input(event)


## Em que slot está cada peça agora: [id, slot] de todas.
func _worn() -> Array:
	var worn: Array = []
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		worn.append([item.item_id, item.equipped_slot])
	return worn


## O duplo clique no centro do controle.
func _double_click(control: Control, button: MouseButton) -> void:
	_click_at(control.get_viewport(), _center(control), button, true)


## O centro do controle nas coordenadas do viewport dele.
func _center(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * 0.5)


## Um clique num ponto da tela: mexer, apertar (com `double_click` no duplo) e soltar, como o sistema entrega.
func _click_at(viewport: Viewport, point: Vector2, button: MouseButton, is_double: bool) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	viewport.push_input(motion, true)
	for is_press: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = button
		click.pressed = is_press
		click.double_click = is_press and is_double
		click.position = point
		click.global_position = point
		viewport.push_input(click, true)


## O `item_id` da peça `index` (de 0, por `item_id` crescente) que tem essa definição.
func _item(def_id: String, index: int) -> int:
	var found: Array[int] = []
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		if item.def_id == def_id:
			found.append(item.item_id)
	found.sort()
	assert_gt(found.size(), index, "O jogador tem %d peça(s) %s." % [index + 1, def_id])
	return found[index] if found.size() > index else 0


func _slot_of(item_id: int) -> String:
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		if item.item_id == item_id:
			return item.equipped_slot
	return "?"


## Gasta a peça até quebrar (durabilidade zero).
func _break(item_id: int) -> void:
	for def: ItemDef in _character_setup.items.items:
		if def.id == SWORD:
			assert_true(_host.character.request_wear_item(_actor_id, item_id, def.durability_max).result.ok, "A peça quebrada de apoio.")
			return
	assert_true(false, "A definição '%s' deveria constar nos dados." % SWORD)


## As dicas do pé da janela como texto: "[tecla]" para cada plaquinha e o que elas fazem.
func _hints_shown(view: Inventory2View) -> Array[String]:
	var shown: Array[String] = []
	for group: Node in _node(view, "Inv2Hints").get_children():
		var parts: Array[String] = []
		for child: Node in group.get_children():
			parts.append("[%s]" % (child.get_child(0) as Label).text if child is PanelContainer else (child as Label).text)
		shown.append(" ".join(parts))
	return shown


func _sword_name() -> String:
	return _texts.get_text("item.item_sword.name")


func _result(view: Node) -> String:
	return (_node(view, "Inv2Result") as Label).text


func _entry(view: Node, key: String) -> Button:
	return _node(view, "Inv2Entry_" + key) as Button


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame


func _node(view: Node, node_name: String) -> Control:
	return view.find_child(node_name, true, false) as Control
