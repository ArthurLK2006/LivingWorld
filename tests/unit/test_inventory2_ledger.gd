extends GutTest
## O "Livro-razão", o modo Lista do Inventário 2.0 (escolha B2): as colunas que ordenam, os grupos da categoria Tudo, as linhas com os números da simulação, a ficha grande com o carimbo, o "Vestindo agora" e a volta à grade. Com a simulação real, dentro de um `SubViewport`; sem janela: cor e desenho vistos não são conferidos, só os dados e os retângulos dos nós.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1483
const MARKET_PLACE_ID: String = "a_market_01"
const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const GOODS: Array[String] = ["grain", "flour", "bread", "wood", "plank", "ore", "metal", "tool", "wool", "fabric"]
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
## A janela mal cabendo no mínimo, a base do jogo e uma tela grande.
const SIZES: Array[Vector2i] = [Vector2i(920, 590), Vector2i(1152, 648), Vector2i(1920, 1080)]
const FRAMES_TO_SETTLE: int = 3
const POOR: int = 20
const FINE: int = 90
## A menor placa (px) da ficha grande, mesmo na janela mínima, e na base do jogo.
const MIN_PLATE_PX: float = 140.0
const BASE_PLATE_PX: float = 180.0
const COLUMNS: Array[String] = ["name", "quality", "durability", "weight", "quantity"]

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
	_texts = UiText.from_file(UiText.DEFAULT_PATH).texts
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	_places = SettlementLoader.load_dir(WORLD_DIR, _terrain).places
	for place: Place in _places:
		if place.id == MARKET_PLACE_ID:
			_market_position = place.position
	_economy_setup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	_character_setup = CharacterSetup.from_dir()


func before_each() -> void:
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	_bridge = SimBridge.new(_host, _terrain, _places)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok)
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	assert_true(_bridge.request_pause(false).ok)


func after_each() -> void:
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func test_the_list_is_a_ledger_on_the_left_and_the_big_sheet_on_the_right() -> void:
	_create(FINE)
	var view: Inventory2View = await _open_ledger(SIZES[1])
	assert_eq((_node(view, "Inv2LedgerTitle") as Label).text, _word("page.ledger"))
	var left: Rect2 = UiProbe.screen_rect(_node(view, "Inv2LeftPage")).grow(UiProbe.SLACK_PX)
	var right: Rect2 = UiProbe.screen_rect(_node(view, "Inv2RightPage")).grow(UiProbe.SLACK_PX)
	for node_name: String in ["Inv2LedgerTitle", "Inv2Search", "Inv2Heads", "Inv2Scroll", "Inv2Footer"]:
		var part: Control = _node(view, node_name)
		assert_true(part.is_visible_in_tree() and left.encloses(UiProbe.screen_rect(part)), "%s na página da esquerda." % node_name)
	for node_name: String in ["Inv2DetailName", "Inv2DetailPlate", "Inv2Action", "Inv2Worn"]:
		var part: Control = _node(view, node_name)
		assert_true(part.is_visible_in_tree() and right.encloses(UiProbe.screen_rect(part)), "%s na página da direita." % node_name)
	for node_name: String in ["Inv2EquipmentTitle", "Inv2Doll", "Inv2Attributes", "Inv2BackpackTitle", "Inv2Order", "Inv2Grid", "Inv2Subfilters"]:
		assert_false(_node(view, node_name).is_visible_in_tree(), "%s não aparece no livro-razão (em Tudo)." % node_name)
	view.select_category(Inventory2Entries.Category.EQUIPMENT)
	await _settle()
	var subfilters: Control = _node(view, "Inv2Subfilters")
	assert_true(subfilters.is_visible_in_tree() and left.encloses(UiProbe.screen_rect(subfilters)), "Nos equipamentos os subfiltros vêm à esquerda.")


func test_the_column_heads_sort_mark_the_order_in_use_and_durability_does_not_sort() -> void:
	var light: String = "Inv2Entry_item_%d" % _create(FINE, LIGHT)
	var heavy: String = "Inv2Entry_item_%d" % _create(POOR, HEAVY)
	var view: Inventory2View = await _open_ledger(SIZES[1])
	view.select_category(Inventory2Entries.Category.EQUIPMENT)
	await _settle()
	var texts: Array[String] = []
	for column: String in COLUMNS:
		texts.append((_node(view, "Inv2Head_" + column) as Button).text)
	assert_eq(texts, [_word("column.item"), _word("column.quality"), _word("column.durability"), _word("column.weight"), _word("column.quantity")] as Array[String])
	assert_eq(_marked(view), ["quality"] as Array[String], "Começa por qualidade.")
	assert_lt(_listed(view).find(light), _listed(view).find(heavy), "A melhor primeiro.")
	for turn: int in 2:
		await _click(_node(view, "Inv2Head_weight") as Button)
		assert_eq(_marked(view), ["weight"] as Array[String], "Reclicar mantém a marca.")
		assert_lt(_listed(view).find(heavy), _listed(view).find(light), "A mais pesada primeiro.")
	await _click(_node(view, "Inv2Head_name") as Button)
	assert_eq(_marked(view), ["name"] as Array[String])
	assert_lt(_listed(view).find(light), _listed(view).find(heavy), "Pelo nome: leve antes de pesada.")
	await _click(_node(view, "Inv2Head_quantity") as Button)
	assert_eq(_marked(view), ["quantity"] as Array[String])
	await _click(_node(view, "Inv2Head_quality") as Button)
	var durability: Button = _node(view, "Inv2Head_durability") as Button
	assert_eq([durability.focus_mode, durability.mouse_filter, durability.toggle_mode], [Control.FOCUS_NONE, Control.MOUSE_FILTER_IGNORE, false])
	UiProbe.click(durability)
	await _settle()
	assert_eq(_marked(view), ["quality"] as Array[String], "A durabilidade não ordena.")


func test_groups_appear_only_in_everything_and_only_those_with_entries() -> void:
	_create(FINE)
	var view: Inventory2View = await _open_ledger(SIZES[1])
	assert_eq(_groups(view), ["Inv2Group_equipment"] as Array[String], "Sem bens, só o grupo das peças.")
	_give(["bread", "ore"])
	view.refresh()
	await _settle()
	assert_eq(_groups(view), ["Inv2Group_equipment", "Inv2Group_consumables", "Inv2Group_resources"] as Array[String])
	for group: String in ["equipment", "consumables", "resources"]:
		var title: Label = _node(view, "Inv2Group_" + group) as Label
		assert_eq([title.text, title.theme_type_variation], [_word("category." + group), Inventory2Theme.GROUP])
	var children: Array[String] = []
	for child: Node in _node(view, "Inv2List").get_children():
		children.append(String(child.name))
	assert_eq(children[0], "Inv2Group_equipment", "O título vem antes das peças.")
	assert_eq(children.slice(-4), ["Inv2Group_consumables", "Inv2Entry_good_bread", "Inv2Group_resources", "Inv2Entry_good_ore"], "Cada bem embaixo do seu grupo.")
	for head: String in ["weight", "name", "quantity"]:
		await _click(_node(view, "Inv2Head_" + head) as Button)
		assert_eq(_groups(view), ["Inv2Group_equipment", "Inv2Group_consumables", "Inv2Group_resources"] as Array[String], "A ordem %s vale dentro dos grupos." % head)
	for category: int in [Inventory2Entries.Category.EQUIPMENT, Inventory2Entries.Category.CONSUMABLES, Inventory2Entries.Category.RESOURCES]:
		view.select_category(category)
		await _settle()
		for child: Node in _node(view, "Inv2List").get_children():
			assert_true(child is Button, "Fora de Tudo a lista só tem linhas: %s." % child.name)
	view.select_category(Inventory2Entries.Category.ALL)
	view.set_query("pao")
	await _settle()
	assert_eq(_groups(view), ["Inv2Group_consumables"] as Array[String], "Só o grupo com o que a busca achou.")


func test_rows_show_the_numbers_of_the_simulation_under_their_heads() -> void:
	var sword: int = _create(FINE)
	var heavy: int = _create(POOR, HEAVY)
	var broken: int = _create(FINE)
	_break(broken, SWORD)
	_give(["bread"])
	var view: Inventory2View = await _open_ledger(SIZES[1])
	view.equip(sword)
	await _settle()
	for item_id: int in [sword, heavy, broken]:
		var entry: BridgePlayerEquipmentReplies.InventoryItemEntry = _entry_of(item_id)
		var row: Control = _node(view, "Inv2Entry_item_%d" % item_id)
		assert_eq((row as Button).theme_type_variation, Inventory2Theme.ROW)
		assert_eq(_cell(row, "Inv2RowQuality"), "%s %d" % [_texts.get_text("quality_tier.%s.name" % entry.quality_tier), entry.quality])
		assert_eq((row.find_child("Inv2RowQuality", true, false) as Label).get_theme_color(&"font_color"), Inventory2Theme.tier_color(entry.quality_tier))
		assert_eq([_cell(row, "Inv2RowDurability"), _cell(row, "Inv2RowWeight"), _cell(row, "Inv2RowQuantity")], ["%d/%d" % [entry.durability, entry.durability_max], str(entry.weight), "1"])
		assert_not_null(row.find_child("Inv2Gem", true, false))
		assert_null(row.find_child("Inv2Quality", true, false), "O número da casa da grade não vem para a linha.")
		assert_eq(row.find_child("Inv2Equipped", true, false) != null, item_id == sword, "O selo só na equipada.")
		assert_eq(row.find_child("Inv2Broken", true, false) != null, item_id == broken, "A palavra só na quebrada.")
		var art: Inventory2Icon = row.find_child("Inv2Icon", true, false) as Inventory2Icon
		assert_eq(art.modulate, Inventory2Tiles.BROKEN_TINT if item_id == broken else Color.WHITE, "A quebrada fica apagada.")
	assert_eq(_cell(_node(view, "Inv2Entry_item_%d" % broken), "Inv2Broken"), _word("broken_mark"))
	var bread: Control = _node(view, "Inv2Entry_good_bread")
	assert_eq([_cell(bread, "Inv2RowQuality"), _cell(bread, "Inv2RowDurability"), _cell(bread, "Inv2RowQuantity")], ["—", "—", "1"])
	assert_null(bread.find_child("Inv2Gem", true, false))
	var heavy_row: Control = _node(view, "Inv2Entry_item_%d" % heavy)
	for column: String in COLUMNS:
		var head: Rect2 = UiProbe.screen_rect(_node(view, "Inv2Head_" + column))
		var cell: Rect2 = UiProbe.screen_rect(heavy_row.find_child("Inv2Row" + column.capitalize(), true, false) as Control)
		assert_almost_eq(cell.position.x, head.position.x, 1.0, "A coluna %s começa embaixo do título." % column)
		assert_almost_eq(cell.size.x, head.size.x, 1.0, "E tem a largura dele: %s." % column)
	(_node(view, "Inv2Entry_item_%d" % heavy) as Button).grab_focus()
	var enter: InputEventKey = InputMap.action_get_events(&"ui_text_submit")[0].duplicate() as InputEventKey
	for pressed: bool in [true, false]:
		enter.pressed = pressed
		view.get_viewport().push_input(enter.duplicate() as InputEvent)
	await _settle()
	assert_eq(_entry_of(heavy).equipped_slot, "armor", "O Enter numa linha equipa.")
	assert_eq(String(view.get_viewport().gui_get_focus_owner().name), "Inv2Entry_item_%d" % heavy, "E o foco fica na linha.")


func test_the_big_sheet_has_the_stamp_the_two_columns_and_what_is_worn() -> void:
	var sword: int = _create(FINE)
	var other: int = _create(POOR)
	var view: Inventory2View = await _open_ledger(SIZES[1])
	view.equip(sword)
	await _choose(view, sword)
	assert_eq((_node(view, "Inv2DetailName") as Label).theme_type_variation, Inventory2Theme.BOOK_TITLE, "O nome é o título da página.")
	var stamp: Label = _node(view, "Inv2Stamp") as Label
	assert_true(stamp.is_visible_in_tree())
	assert_eq([stamp.text, stamp.theme_type_variation], [_word("stamp.equipped"), Inventory2Theme.STAMP])
	assert_ne(stamp.rotation, 0.0, "O carimbo é girado.")
	var plate: Control = _node(view, "Inv2DetailPlate")
	assert_eq(plate.size.x, plate.size.y, "A placa é quadrada.")
	assert_between(plate.size.x, BASE_PLATE_PX, Inventory2Stage.PLATE_MAX_PX, "Placa grande: %s." % plate.size)
	assert_true(UiProbe.screen_rect(plate).grow(Inventory2Stage.STAMP_INSET_PX.x).encloses(UiProbe.screen_rect(stamp)), "O carimbo fica sobre a placa.")
	assert_eq((_node(view, "Inv2Fields") as GridContainer).columns, 2)
	assert_eq(_cell(_node(view, "Inv2Field_durability"), "Inv2FieldKey"), _word("field.durability"))
	var action_at: Vector2 = UiProbe.screen_rect(_node(view, "Inv2Action")).position
	await _choose(view, other)
	assert_false(stamp.is_visible_in_tree(), "Na mochila: sem carimbo.")
	assert_true(_node(view, "Inv2Compare").is_visible_in_tree(), "Com a comparação.")
	assert_eq(UiProbe.screen_rect(_node(view, "Inv2Action")).position.y, action_at.y, "O botão não muda de lugar com a comparação.")
	_break(other, SWORD)
	await _choose(view, other)
	assert_eq(stamp.text, _word("stamp.broken"))
	assert_true(stamp.is_visible_in_tree())
	var worn_title: Label = _node(view, "Inv2WornTitle") as Label
	assert_eq(worn_title.text, _word("worn_now"))
	for word: String in worn_title.text.split(" "):
		var width: float = worn_title.get_theme_font(&"font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, worn_title.get_theme_font_size(&"font_size")).x
		assert_lte(width, worn_title.size.x, "O título quebra entre as palavras, nunca no meio: %s." % word)
	assert_eq([(_node(view, "Inv2WornName_weapon") as Label).text, (_node(view, "Inv2WornName_armor") as Label).text], [_word("slot.weapon"), _word("slot_short.armor")])
	var entry: BridgePlayerEquipmentReplies.InventoryItemEntry = _entry_of(sword)
	var note: Label = _node(view, "Inv2WornNote_weapon") as Label
	assert_eq(note.text, "%s %d" % [_texts.get_text("quality_tier.%s.name" % entry.quality_tier), entry.quality])
	assert_eq((_node(view, "Inv2WornNote_armor") as Label).text, _word("slot_empty"))
	assert_eq((_node(view, "Inv2WornIcon_weapon") as Inventory2Icon).icon_id, SWORD)
	await _click(_node(view, "Inv2Worn_weapon") as Button)
	assert_eq(stamp.text, _word("stamp.equipped"), "A mini placa escolhe a peça vestida.")
	await _click(_node(view, "Inv2Action") as Button)
	assert_eq(_entry_of(sword).equipped_slot, "", "O botão da ficha grande desequipa.")
	assert_eq(note.text, _word("slot_empty"))
	assert_false(stamp.is_visible_in_tree())


func test_the_keyboard_reaches_the_heads_the_rows_the_sheet_and_the_worn_plates() -> void:
	var item_id: int = _create(FINE)
	var view: Inventory2View = await _open_ledger(SIZES[1])
	var tab: InputEventKey = InputMap.action_get_events(&"ui_focus_next")[0].duplicate() as InputEventKey
	tab.pressed = true
	var reached: Dictionary[String, bool] = {}
	for step: int in 60:
		view.get_viewport().push_input(tab.duplicate() as InputEvent)
		await get_tree().process_frame
		var focused: Control = view.get_viewport().gui_get_focus_owner()
		if focused != null:
			reached[String(focused.name)] = true
	for node_name: String in ["Inv2Search", "Inv2Head_name", "Inv2Head_quality", "Inv2Head_weight", "Inv2Head_quantity", "Inv2Entry_item_%d" % item_id, "Inv2Action", "Inv2Worn_weapon", "Inv2Worn_armor", "Inv2Close"]:
		assert_true(reached.has(node_name), "O Tab alcança %s." % node_name)
	for node_name: String in ["Inv2Head_durability", "Inv2Order", "Inv2Slot_weapon"]:
		assert_false(reached.has(node_name), "O Tab não vai a %s no livro-razão." % node_name)


func test_going_back_to_the_grid_restores_the_same_nodes_in_the_same_places() -> void:
	var sword: int = _create(FINE)
	var view: Inventory2View = await _open_in(SIZES[1])
	view.equip(sword)
	await _choose(view, sword)
	var before: Array = _snapshot(view)
	for turn: int in 2:
		view.toggle_mode()
		await _settle()
		assert_eq((_node(view, "Inv2DetailName") as Label).text, _texts.get_text("item.item_sword.name"), "A escolha continua ao alternar.")
		assert_eq(_entry_of(sword).equipped_slot, "weapon")
		view.toggle_mode()
		await _settle()
		assert_eq(_snapshot(view), before, "A grade volta como era.")
	for node_name: String in ["Inv2LedgerTitle", "Inv2Heads", "Inv2Worn", "Inv2Stamp"]:
		assert_false(_node(view, node_name).is_visible_in_tree(), "%s some na grade." % node_name)
	assert_eq((_node(view, "Inv2Scroll") as ScrollContainer).vertical_scroll_mode, ScrollContainer.SCROLL_MODE_AUTO)
	assert_eq(_node(view, "Inv2Card").size.y, Inventory2Card.HEIGHT_PX, "O cartão compacto volta à altura fixa.")


## O pior caso: a armadura leve comparada com a pesada vestida (três diferenças), a vestida quebrada (a linha mais cheia) e a mochila com todos os bens (acima do limite de peso).
func test_nothing_is_cut_overlapped_or_outside_even_in_the_worst_case() -> void:
	var heavy: int = _create(POOR, HEAVY)
	var light: int = _create(FINE, LIGHT)
	var sword: int = _create(100)
	var first: Inventory2View = await _open_ledger(SIZES[1])
	first.equip(heavy)
	first.equip(sword)
	await _settle()
	_break(heavy, HEAVY)
	_give(GOODS)
	first.get_parent().free()
	for size: Vector2i in SIZES:
		var view: Inventory2View = await _open_ledger(size)
		for category: int in [Inventory2Entries.Category.ALL, Inventory2Entries.Category.EQUIPMENT]:
			view.select_category(category)
			for item_id: int in [heavy, sword, light]:
				await _choose(view, item_id)
				_assert_clean(view, "%s categoria %d peça %d" % [size, category, item_id])
		assert_eq(_node(view, "Inv2CompareValues").get_child_count(), 3, "As três diferenças à mostra em %s." % size)
		var window: Control = _node(view, "Inv2Window")
		assert_eq(UiProbe.screen_rect(window), Inventory2Window.rect_for(Vector2(size)), "A janela tem o retângulo da conta em %s." % size)
		var needed: Vector2 = window.get_combined_minimum_size()
		assert_true(needed.x <= Inventory2Window.MIN_SIZE.x and needed.y <= Inventory2Window.MIN_SIZE.y, "Cabe no mínimo prometido em %s: %s." % [size, needed])
		var plate: Control = _node(view, "Inv2DetailPlate")
		assert_gte(minf(plate.size.x, plate.size.y), MIN_PLATE_PX, "A placa continua grande em %s: %s." % [size, plate.size])
		for node_name: String in ["Inv2Action", "Inv2Worn_weapon", "Inv2Worn_armor", "Inv2Footer", "Inv2Head_quantity"]:
			assert_true(UiProbe.is_fully_in_view(_node(view, node_name)), "%s inteiro em %s." % [node_name, size])
		for child: Node in _node(view, "Inv2List").get_children():
			if not child is Button:
				continue
			var title: Label = child.find_child("Inv2Name", true, false) as Label
			assert_eq(title.get_visible_line_count(), title.get_line_count(), "Nome inteiro em %s: %s." % [size, title.text])
			for column: String in COLUMNS:
				var head_x: float = UiProbe.screen_rect(_node(view, "Inv2Head_" + column)).position.x
				var cell_x: float = UiProbe.screen_rect(child.find_child("Inv2Row" + column.capitalize(), true, false) as Control).position.x
				assert_almost_eq(cell_x, head_x, 1.0, "A coluna %s continua sob o título em %s, na linha %s." % [column, size, child.name])
			var inside: Rect2 = UiProbe.screen_rect(child as Control).grow(UiProbe.SLACK_PX)
			for part: Node in child.find_children("*", "Control", true, false):
				assert_true(inside.encloses(UiProbe.screen_rect(part as Control)), "%s sai da linha %s em %s: %s em %s." % [part.name, child.name, size, UiProbe.screen_rect(part as Control), inside])
		var worn_row: Control = _node(view, "Inv2Entry_item_%d" % heavy)
		gut.p("MEDIDA %s: o conteúdo pede %s; placa %s; rolagem %s; nome %s; linha quebrada %s" % [size, needed, plate.size, _node(view, "Inv2Scroll").size, (worn_row.find_child("Inv2Name", true, false) as Label).size, worn_row.size])
		view.get_parent().free()


func _assert_clean(view: Node, label: String) -> void:
	var controls: Array[Control] = UiProbe.visible_controls(view)
	var problems: Array[String] = UiProbe.cut_texts(controls) + UiProbe.overlaps(controls) + UiProbe.outside_window(controls)
	assert_eq(problems.size(), 0, "%s: %s" % [label, "; ".join(problems)])


## Onde está cada parte que muda de lugar: o caminho, a posição entre os irmãos, se aparece, o retângulo e quantos nós há com o nome.
func _snapshot(view: Node) -> Array:
	var found: Array = []
	for node_name: String in ["Inv2Tools", "Inv2Search", "Inv2Order", "Inv2Subfilters", "Inv2Scroll", "Inv2Card", "Inv2DetailPlate", "Inv2DetailName", "Inv2DetailStateLine", "Inv2Fields", "Inv2Compare", "Inv2Action", "Inv2Footer", "Inv2Doll"]:
		var part: Control = _node(view, node_name)
		found.append([String(view.get_path_to(part)), part.get_index(), part.is_visible_in_tree(), UiProbe.screen_rect(part), view.find_children(node_name, "", true, false).size()])
	return found


func _open_in(size: Vector2i) -> Inventory2View:
	var port: SubViewport = SubViewport.new()
	port.size = size
	add_child_autofree(port)
	var view: Inventory2View = Inventory2View.new()
	port.add_child(view)
	var frozen: Array[Node] = []
	assert_true(view.setup(_bridge, _texts, _actor_id, frozen))
	view.open()
	await _settle()
	return view


func _open_ledger(size: Vector2i) -> Inventory2View:
	var view: Inventory2View = await _open_in(size)
	view.toggle_mode()
	await _settle()
	return view


func _create(quality: int, def_id: String = SWORD) -> int:
	var created: ItemCreateResult = _host.character.request_create_item(_actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


## Gasta a peça até quebrar (durabilidade zero).
func _break(item_id: int, def_id: String) -> void:
	for def: ItemDef in _character_setup.items.items:
		if def.id == def_id:
			assert_true(_host.character.request_wear_item(_actor_id, item_id, def.durability_max).result.ok, "A peça quebrada de apoio.")
			return
	assert_true(false, "A definição '%s' deveria constar nos dados." % def_id)


## Uma unidade de cada bem pedido, do primeiro mercado que o tiver.
func _give(goods: Array) -> void:
	for good: String in goods:
		var given: bool = false
		for settlement: String in SETTLEMENTS:
			var market_id: int = _host.economy.peek_market_of(settlement).market_id
			if not given:
				given = _host.economy.request_transfer_goods(market_id, _actor_id, good, 1).ok
		assert_true(given, "Algum mercado tem %s." % good)


func _entry_of(item_id: int) -> BridgePlayerEquipmentReplies.InventoryItemEntry:
	for entry: BridgePlayerEquipmentReplies.InventoryItemEntry in _bridge.peek_inventory_view(_actor_id).items:
		if entry.item_id == item_id:
			return entry
	return null


func _choose(view: Inventory2View, item_id: int) -> void:
	view.refresh()
	view.select(Inventory2Entries.ITEM_KEY % item_id)
	await _settle()


## O texto do primeiro rótulo `node_name` dentro de `parent`.
func _cell(parent: Node, node_name: String) -> String:
	return (parent.find_child(node_name, true, false) as Label).text


## Os nomes das linhas, na ordem da lista.
func _listed(view: Node) -> Array[String]:
	var found: Array[String] = []
	for child: Node in _node(view, "Inv2List").get_children():
		if child is Button:
			found.append(String(child.name))
	return found


func _groups(view: Node) -> Array[String]:
	var found: Array[String] = []
	for child: Node in _node(view, "Inv2List").get_children():
		if child is Label:
			found.append(String(child.name))
	return found


## As colunas cujo cabeçalho está marcado.
func _marked(view: Node) -> Array[String]:
	var found: Array[String] = []
	for column: String in COLUMNS:
		if (_node(view, "Inv2Head_" + column) as Button).button_pressed:
			found.append(column)
	return found


func _click(button: Button) -> void:
	assert_true(UiProbe.is_fully_in_view(button) and not button.disabled, "%s à vista e ativo." % button.name)
	UiProbe.click(button)
	await _settle()


func _word(suffix: String) -> String:
	return _texts.get_text("ui.inventory2." + suffix)


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame


func _node(view: Node, node_name: String) -> Control:
	return view.find_child(node_name, true, false) as Control
