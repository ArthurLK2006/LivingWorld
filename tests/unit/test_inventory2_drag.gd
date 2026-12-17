extends GutTest
## O arrasto do Inventário 2.0 (estilo B): a peça da mochila arrastada até o cartão do lugar dela equipa; a peça do cartão arrastada até a mochila guarda. O que a tela leva (`drag_data_of_entry`, `drag_data_of_slot`) e o que aceita (`can_drop_on_slot`, `can_drop_on_pack`) é conferido direto; a ligação com o mouse, com o botão esquerdo apertado, andando e solto num `SubViewport` (sem janela de verdade). O equipar e o guardar são os de sempre (`equip`, `unequip` herdados): peça quebrada, jogo pausado e a frase de resultado seguem as regras deles.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1483
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
const ARMOR: String = "item_armor_light"
const QUALITY: int = 60
const BREAD: String = "bread"
const BREAD_UNITS: int = 3
const FOOD: String = "food"
const VIEW_SIZE: Vector2i = Vector2i(1152, 648)
const FRAMES_TO_SETTLE: int = 3
## O limite do arrasto no Godot é de 10 px: o teste anda 3 passos de 12.
const DRAG_STEP_PX: float = 12.0
const DRAG_STEPS: int = 3
## Um ponto da janela que não aceita nada (a moldura do canto): soltar ali cancela.
const NOWHERE: Vector2 = Vector2(4.0, 4.0)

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


## O jogo real com o jogador nascido, a conta aberta, o relógio ANDANDO, duas espadas e uma armadura na mochila.
func before_each() -> void:
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	_bridge = GoodsBridge.new(_host, _terrain, _places)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok)
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	assert_true(_bridge.request_pause(false).ok)
	for def_id: String in [SWORD, SWORD, ARMOR]:
		assert_true(_host.character.request_create_item(_actor_id, def_id, QUALITY).result.ok, "A peça %s de apoio." % def_id)


func after_each() -> void:
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func test_the_piece_carries_where_it_came_from_which_place_it_fits_and_its_picture() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	var from_pack: Variant = view.drag_data_of_entry(Inventory2Entries.ITEM_KEY % sword)
	assert_eq([from_pack["from"], from_pack["item_id"], from_pack["slot"], from_pack["icon"]], [Inventory2View.DRAG_FROM_PACK, sword, "weapon", SWORD], "Da mochila: de onde veio, a peça, o lugar dela e a imagem.")
	view.equip(sword)
	var from_place: Variant = view.drag_data_of_slot("weapon")
	assert_eq([from_place["from"], from_place["item_id"], from_place["slot"], from_place["icon"]], [Inventory2View.DRAG_FROM_SLOT, sword, "weapon", SWORD], "Do cartão: o mesmo, marcado como vindo do lugar.")


func test_a_good_an_empty_place_and_a_closed_place_have_nothing_to_drag() -> void:
	var view: Inventory2View = await _open_in()
	assert_null(view.drag_data_of_entry(Inventory2Entries.GOOD_KEY % BREAD), "O bem não se veste: não há o que arrastar.")
	assert_null(view.drag_data_of_entry("sem_essa_entrada"), "Entrada que não existe: nada.")
	assert_null(view.drag_data_of_slot("weapon"), "O cartão vazio não leva nada.")
	assert_null(view.drag_data_of_slot("head"), "O lugar que ainda não opera (Em breve) também não.")


func test_a_piece_is_accepted_only_by_the_place_it_fits_and_not_by_the_one_that_already_wears_it() -> void:
	var view: Inventory2View = await _open_in()
	var sword: Variant = view.drag_data_of_entry(Inventory2Entries.ITEM_KEY % _item(SWORD, 0))
	var armor: Variant = view.drag_data_of_entry(Inventory2Entries.ITEM_KEY % _item(ARMOR, 0))
	assert_eq([view.can_drop_on_slot(sword, "weapon"), view.can_drop_on_slot(sword, "armor")], [true, false], "A espada serve na mão e não no tronco.")
	assert_eq([view.can_drop_on_slot(armor, "armor"), view.can_drop_on_slot(armor, "weapon")], [true, false], "A armadura serve no tronco e não na mão.")
	assert_false(view.can_drop_on_slot(sword, "head"), "O lugar que ainda não opera não aceita nada.")
	view.equip(_item(SWORD, 0))
	assert_false(view.can_drop_on_slot(sword, "weapon"), "A peça que já está no lugar não precisa ser solta nele.")
	assert_true(view.can_drop_on_slot(view.drag_data_of_entry(Inventory2Entries.ITEM_KEY % _item(SWORD, 1)), "weapon"), "A outra espada pode trocar com ela.")
	assert_false(view.can_drop_on_slot(null, "weapon"), "Sem nada no ar, nada a aceitar.")
	assert_false(view.can_drop_on_slot({"from": "outra_tela", "item_id": 1}, "weapon"), "O que veio de outra tela não é peça daqui.")


func test_only_a_piece_taken_from_a_place_is_accepted_back_by_the_backpack() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	view.equip(sword)
	assert_true(view.can_drop_on_pack(view.drag_data_of_slot("weapon")), "A peça que saiu do cartão volta para a mochila.")
	assert_false(view.can_drop_on_pack(view.drag_data_of_entry(Inventory2Entries.ITEM_KEY % sword)), "A que já está na mochila não precisa voltar.")
	assert_false(view.can_drop_on_pack(null), "Sem nada no ar, nada a aceitar.")


func test_with_the_game_paused_nothing_is_accepted_anywhere() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	var from_pack: Variant = view.drag_data_of_entry(Inventory2Entries.ITEM_KEY % sword)
	view.equip(sword)
	var from_place: Variant = view.drag_data_of_slot("weapon")
	assert_true(_bridge.request_pause(true).ok)
	assert_false(view.can_drop_on_slot(from_pack, "armor"), "Pausado, o cartão não aceita.")
	assert_false(view.can_drop_on_slot(view.drag_data_of_entry(Inventory2Entries.ITEM_KEY % _item(SWORD, 1)), "weapon"), "Nem a troca de espada.")
	assert_false(view.can_drop_on_pack(from_place), "Nem a mochila.")
	view.drop_on_pack(from_place)
	assert_eq(_slot_of(sword), "weapon", "Soltar com o jogo pausado não pede nada à simulação.")


func test_dragging_a_piece_onto_its_place_with_the_mouse_equips_it_and_says_so() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	_drag(_node(view, "Inv2Entry_" + Inventory2Entries.ITEM_KEY % sword), _node(view, "Inv2Slot_weapon"))
	await _settle()
	assert_eq(_slot_of(sword), "weapon", "A espada solta no cartão da mão fica equipada.")
	assert_eq(_result(view), _texts.get_text("ui.inventory.equipped", {"item": _name_of(SWORD)}), "E a linha de resultado diz o que foi feito.")
	assert_false(view.get_viewport().gui_is_dragging(), "Nada mais no ar.")


func test_dragging_a_second_sword_onto_the_busy_hand_swaps_them() -> void:
	var view: Inventory2View = await _open_in()
	var first: int = _item(SWORD, 0)
	var second: int = _item(SWORD, 1)
	view.equip(first)
	await _settle()
	_drag(_node(view, "Inv2Entry_" + Inventory2Entries.ITEM_KEY % second), _node(view, "Inv2Slot_weapon"))
	await _settle()
	assert_eq([_slot_of(first), _slot_of(second)], ["", "weapon"], "A que estava na mão volta para a mochila e a nova assume.")
	assert_eq(_result(view), _texts.get_text("ui.inventory.swapped", {"item": _name_of(SWORD), "previous": _name_of(SWORD)}), "A linha diz que trocou.")


func test_dropping_a_piece_on_the_wrong_place_or_on_nothing_does_not_equip_it() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	var tile: Control = _node(view, "Inv2Entry_" + Inventory2Entries.ITEM_KEY % sword)
	_drag(tile, _node(view, "Inv2Slot_armor"))
	await _settle()
	assert_eq(_slot_of(sword), "", "O cartão do tronco não aceita a espada.")
	_drag(tile, _node(view, "Inv2Slot_head"))
	await _settle()
	assert_eq(_slot_of(sword), "", "O lugar que ainda não opera também não.")
	_drag(tile, null)
	await _settle()
	assert_eq(_slot_of(sword), "", "Soltar fora de qualquer lugar cancela.")
	assert_eq(_result(view), "", "E não há frase de resultado: nada foi pedido.")


func test_a_broken_piece_can_be_dropped_but_is_refused_with_the_broken_message() -> void:
	var sword: int = _item(SWORD, 0)
	_break(sword)
	var view: Inventory2View = await _open_in()
	_drag(_node(view, "Inv2Entry_" + Inventory2Entries.ITEM_KEY % sword), _node(view, "Inv2Slot_weapon"))
	await _settle()
	assert_eq(_slot_of(sword), "", "Peça quebrada não equipa.")
	assert_eq(_result(view), _texts.get_text("ui.inventory.broken_refused", {"item": _name_of(SWORD)}), "E a frase explica por quê, como no botão Equipar.")


func test_dragging_a_worn_piece_onto_the_backpack_puts_it_away_and_says_so() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	var other: int = _item(SWORD, 1)
	view.equip(sword)
	await _settle()
	_drag(_node(view, "Inv2Slot_weapon"), _node(view, "Inv2Entry_" + Inventory2Entries.ITEM_KEY % other))
	await _settle()
	assert_eq(_slot_of(sword), "", "A espada solta sobre uma peça da mochila volta para ela.")
	assert_eq(_result(view), _texts.get_text("ui.inventory.unequipped", {"item": _name_of(SWORD)}), "E a linha diz que guardou.")


func test_the_empty_cells_and_the_page_of_the_backpack_also_take_the_piece_back() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	view.equip(sword)
	await _settle()
	var blanks: Array[Node] = view.find_children("Inv2Blank_*", "Control", true, false)
	assert_gt(blanks.size(), 0, "A grade tem casas vazias.")
	_drag(_node(view, "Inv2Slot_weapon"), blanks[0] as Control)
	await _settle()
	assert_eq(_slot_of(sword), "", "Soltar numa casa vazia da grade guarda.")
	view.equip(sword)
	await _settle()
	_drag(_node(view, "Inv2Slot_weapon"), _node(view, "Inv2RightPage"))
	await _settle()
	assert_eq(_slot_of(sword), "", "Soltar na página da mochila também.")


func test_the_detail_card_of_the_backpack_also_takes_the_piece_back() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	for target: String in ["Inv2Card", "Inv2CardRow", "Inv2DetailName", "Inv2CardSpacer", "Inv2Action"]:
		var part: Control = _node(view, target)
		assert_not_null(part, "%s existe." % target)
		if part == null:
			continue
		assert_gt(part.size.x * part.size.y, 1.0, "%s tem área para receber o mouse." % target)
		view.equip(sword)
		await _settle()
		_drag(_node(view, "Inv2Slot_weapon"), part)
		await _settle()
		assert_eq(_slot_of(sword), "", "Soltar sobre %s guarda a peça." % target)


func test_a_good_and_an_empty_place_do_not_start_a_drag() -> void:
	var view: Inventory2View = await _open_in()
	view.select_category(Inventory2Entries.Category.CONSUMABLES)
	await _settle()
	_drag(_node(view, "Inv2Entry_" + Inventory2Entries.GOOD_KEY % BREAD), _node(view, "Inv2Slot_weapon"), false)
	assert_false(view.get_viewport().gui_is_dragging(), "O pão não se arrasta.")
	_release(view.get_viewport(), NOWHERE)
	_drag(_node(view, "Inv2Slot_weapon"), _node(view, "Inv2RightPage"), false)
	assert_false(view.get_viewport().gui_is_dragging(), "O cartão vazio da mão também não.")
	_release(view.get_viewport(), NOWHERE)


func test_while_a_piece_is_in_the_air_the_places_that_take_it_light_up_and_go_back_when_it_is_dropped() -> void:
	var view: Inventory2View = await _open_in()
	var sword: int = _item(SWORD, 0)
	var viewport: Viewport = view.get_viewport()
	_drag(_node(view, "Inv2Entry_" + Inventory2Entries.ITEM_KEY % sword), _node(view, "Inv2RightPage"), false)
	await _settle()
	assert_true(viewport.gui_is_dragging(), "A peça está no ar.")
	assert_not_null(view.find_child("Inv2DragIcon", true, false), "A imagem dela acompanha o mouse.")
	assert_eq((_node(view, "Inv2Slot_weapon") as Button).theme_type_variation, Inventory2ThemeB.SLOT_DROP, "O cartão da mão, que a aceita, ganha a beirada verde.")
	assert_eq((_node(view, "Inv2Slot_armor") as Button).theme_type_variation, Inventory2Theme.SLOT, "O do tronco, que não a aceita, fica como estava.")
	_release(viewport, NOWHERE)
	await _settle()
	assert_false(viewport.gui_is_dragging(), "Soltou: nada no ar.")
	assert_eq((_node(view, "Inv2Slot_weapon") as Button).theme_type_variation, Inventory2Theme.SLOT, "Sem a peça no ar, o cartão volta ao que era.")
	assert_eq(_slot_of(sword), "", "E cancelar não equipou nada.")


func test_a_piece_taken_from_a_place_lights_no_place() -> void:
	var view: Inventory2View = await _open_in()
	view.equip(_item(SWORD, 0))
	await _settle()
	_drag(_node(view, "Inv2Slot_weapon"), _node(view, "Inv2RightPage"), false)
	await _settle()
	assert_true(view.get_viewport().gui_is_dragging(), "A espada está no ar.")
	for slot: String in ["weapon", "armor"]:
		assert_ne((_node(view, "Inv2Slot_" + slot) as Button).theme_type_variation, Inventory2ThemeB.SLOT_DROP, "Quem vem de um cartão vai para a mochila: o cartão %s não acende." % slot)
	_release(view.get_viewport(), NOWHERE)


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


## Arrasta com o botão esquerdo do centro de `from` ao de `to` (`null`: ao canto que não aceita nada), como o sistema entrega: mexe, aperta, anda além do limite do arrasto e chega. Soltar é o último passo; com `release` falso a peça fica no ar.
func _drag(from: Control, to: Control, release: bool = true) -> void:
	var viewport: Viewport = from.get_viewport()
	var point: Vector2 = _center(from)
	_move(viewport, point, Vector2.ZERO, 0)
	_button(viewport, point, true)
	for step: int in DRAG_STEPS:
		point += Vector2(DRAG_STEP_PX, 0.0)
		_move(viewport, point, Vector2(DRAG_STEP_PX, 0.0), MOUSE_BUTTON_MASK_LEFT)
	var target: Vector2 = NOWHERE if to == null else _center(to)
	_move(viewport, target, target - point, MOUSE_BUTTON_MASK_LEFT)
	if release:
		_release(viewport, target)


func _release(viewport: Viewport, point: Vector2) -> void:
	_move(viewport, point, Vector2.ZERO, MOUSE_BUTTON_MASK_LEFT)
	_button(viewport, point, false)


func _move(viewport: Viewport, point: Vector2, relative: Vector2, mask: int) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	motion.relative = relative
	motion.button_mask = mask
	viewport.push_input(motion, true)


func _button(viewport: Viewport, point: Vector2, is_press: bool) -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = is_press
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if is_press else 0
	click.position = point
	click.global_position = point
	viewport.push_input(click, true)


## O centro do controle nas coordenadas do viewport dele.
func _center(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * 0.5)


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


func _name_of(def_id: String) -> String:
	return _texts.get_text("item.%s.name" % def_id)


func _result(view: Node) -> String:
	return (_node(view, "Inv2Result") as Label).text


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame


func _node(view: Node, node_name: String) -> Control:
	return view.find_child(node_name, true, false) as Control
