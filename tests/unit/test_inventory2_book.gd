extends GutTest
## O "Livro do mercador" do Inventário 2.0: os botões Grade e Lista, o botão de ordem que roda, a imagem nos lugares do boneco, as casas vazias da grade e a comparação no cartão. Com a simulação real, dentro de um `SubViewport`; sem janela: cor e desenho vistos não são conferidos, só os dados aos nós.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1483
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
## A janela mal cabendo no mínimo, a base do jogo e uma tela grande.
const SIZES: Array[Vector2i] = [Vector2i(920, 590), Vector2i(1152, 648), Vector2i(1920, 1080)]
const FRAMES_TO_SETTLE: int = 3
const POOR: int = 20
const FINE: int = 90
## A menor imagem (px) numa casa de nome de uma linha, da janela base para cima.
const BIG_ART_PX: float = 50.0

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


func test_grid_and_list_are_two_buttons_and_the_one_in_use_stays_marked() -> void:
	var view: Inventory2View = await _open_in(SIZES[1])
	var as_grid: Button = _node(view, "Inv2ModeGrid") as Button
	var as_list: Button = _node(view, "Inv2Mode") as Button
	assert_eq([as_grid.text, as_list.text], [_word("mode.grid"), _word("mode.list")])
	assert_eq([as_grid.button_pressed, as_list.button_pressed, _node(view, "Inv2Grid").visible], [true, false, true], "Começa na grade.")
	await _click(as_grid)
	assert_eq([as_grid.button_pressed, _node(view, "Inv2Grid").visible], [true, true], "Reclicar a grade não troca nem desmarca.")
	await _click(as_list)
	assert_eq([as_grid.button_pressed, as_list.button_pressed, _node(view, "Inv2List").visible, _node(view, "Inv2Grid").visible], [false, true, true, false])
	await _click(as_list)
	assert_eq([as_list.button_pressed, _node(view, "Inv2List").visible], [true, true])
	await _click(as_grid)
	assert_eq([as_grid.button_pressed, _node(view, "Inv2Grid").visible, _node(view, "Inv2List").visible], [true, true, false])


func test_it_opens_on_everything_by_quality_and_the_order_button_goes_round() -> void:
	var fine: int = _create(FINE)
	var poor: int = _create(POOR)
	var view: Inventory2View = await _open_in(SIZES[1])
	assert_true((_node(view, "Inv2Category_4") as Button).button_pressed, "Começa em Tudo.")
	var keys: Array[String] = _entry_names(view)
	assert_lt(keys.find("Inv2Entry_item_%d" % fine), keys.find("Inv2Entry_item_%d" % poor), "A melhor primeiro.")
	var order: Button = _node(view, "Inv2Order") as Button
	assert_eq(order.text, _word("sort.quality"))
	for suffix: String in ["sort.name", "sort.weight", "sort.quantity", "sort.quality"]:
		await _click(order)
		assert_eq(order.text, _word(suffix), "A ordem roda: qualidade, nome, peso, quantidade.")
	view.set_order(Inventory2Entries.Order.WEIGHT)
	assert_eq(order.text, _word("sort.weight"), "O `set_order` também escreve o botão.")


func test_the_grid_is_completed_with_blank_cells_that_are_not_buttons() -> void:
	var view: Inventory2View = await _open_in(SIZES[1])
	var grid: GridContainer = _node(view, "Inv2Grid") as GridContainer
	var entries: int = _entry_names(view).size()
	assert_eq([grid.columns, grid.get_child_count()], [5, 15], "Cinco colunas, quinze casas.")
	for index: int in range(entries, 15):
		var blank: Control = grid.get_child(index) as Control
		assert_eq(String(blank.name), "Inv2Blank_%d" % index)
		assert_false(blank is Button, "A casa vazia não é botão.")
		assert_eq(blank.focus_mode, Control.FOCUS_NONE, "Nem recebe foco.")
	view.set_query("zzz")
	await _settle()
	assert_eq([_entry_names(view).size(), grid.get_child_count(), _node(view, "Inv2Empty").visible], [0, 15, true])


## Os lugares do boneco são cartões largos (estilo B): com peça, a imagem, o nome e a qualidade dela; vazio, a silhueta do lugar, o nome do lugar e "Vazio"; fechado, a silhueta apagada e "Em breve".
func test_the_places_are_cards_with_the_piece_name_a_silhouette_when_empty_and_soon_when_closed() -> void:
	var sword: int = _create(FINE)
	for size: Vector2i in SIZES:
		var view: Inventory2View = await _open_in(size)
		var plate: Button = _node(view, "Inv2Slot_weapon") as Button
		var art: Inventory2Icon = _node(view, "Inv2SlotIcon_weapon") as Inventory2Icon
		var title: Label = _node(view, "Inv2SlotName_weapon") as Label
		var state: Label = _node(view, "Inv2SlotState_weapon") as Label
		var quality: Control = _node(view, "Inv2SlotQuality_weapon")
		assert_eq([plate.disabled, plate.text, plate.tooltip_text], [false, "", _word("slot_empty")], "Vazio que opera.")
		assert_eq([title.text, state.text, state.visible], [_word("slot.weapon"), _word("slot_empty"), true], "O nome do lugar e, embaixo, o vazio.")
		assert_eq([art.visible, art.icon_id, art.modulate], [true, "slot_weapon", Color.WHITE], "A silhueta do lugar.")
		assert_false(quality.visible, "Sem peça, sem qualidade.")
		view.equip(sword)
		await _settle()
		var sword_name: String = _texts.get_text("item.item_sword.name")
		assert_eq(plate.tooltip_text, "%s: %s" % [_word("slot.weapon"), sword_name])
		assert_eq([title.text, state.visible], [sword_name, false], "Com peça: o nome dela no lugar do nome do lugar, e a linha do estado some.")
		assert_eq([art.visible, art.icon_id, art.modulate, art.has_image()], [true, SWORD, Color.WHITE, true], "A imagem da peça.")
		assert_true(quality.visible, "Com peça, a qualidade.")
		assert_eq((quality.get_node("Inv2SlotQualityNumber") as Label).text, str(FINE), "O número da qualidade.")
		assert_true(UiProbe.screen_rect(plate).encloses(UiProbe.screen_rect(art)), "A imagem dentro do cartão.")
		var closed: Button = _node(view, "Inv2Slot_head") as Button
		var closed_state: Label = _node(view, "Inv2SlotState_head") as Label
		assert_eq([closed.disabled, closed.text, closed.tooltip_text, closed_state.text, closed_state.visible], [true, "", _word("slot_unavailable"), _word("slot_closed"), true], "O lugar que ainda não opera.")
		var closed_art: Inventory2Icon = _node(view, "Inv2SlotIcon_head") as Inventory2Icon
		assert_eq(closed_art.icon_id, "slot_head", "A silhueta do lugar, sem cadeado nem outra figura.")
		assert_lt(closed_art.modulate.a, 1.0, "E apagada.")
		for slot: String in Inventory2Layout.LEFT_SLOTS + Inventory2Layout.RIGHT_SLOTS:
			var card: Control = _node(view, "Inv2Slot_" + slot)
			assert_gte(card.size.x, Inventory2Slots.CARD_MIN.x - UiProbe.SLACK_PX, "Cartão largo: %s em %s." % [slot, size])
			assert_gt(card.size.x, card.size.y, "Mais largo que alto: %s em %s." % [slot, size])
			for part: String in ["Inv2SlotName_", "Inv2SlotIcon_"]:
				assert_true(UiProbe.screen_rect(card).grow(UiProbe.SLACK_PX).encloses(UiProbe.screen_rect(_node(view, part + slot))), "%s dentro do cartão em %s: %s." % [part + slot, size, slot])
			_assert_place(view, slot, sword_name)
		gut.p("MEDIDA %s: cartão %s" % [size, plate.size])
		view.unequip("weapon")
		view.get_parent().free()


## O que cada um dos oito lugares diz: a arma, com a espada (o nome da peça); o tronco, vazio; os demais, ainda fechados. Cada um com o nome do lugar e a silhueta dele.
func _assert_place(view: Inventory2View, slot: String, sword_name: String) -> void:
	var card: Button = _node(view, "Inv2Slot_" + slot) as Button
	var title: Label = _node(view, "Inv2SlotName_" + slot) as Label
	var state: Label = _node(view, "Inv2SlotState_" + slot) as Label
	var art: Inventory2Icon = _node(view, "Inv2SlotIcon_" + slot) as Inventory2Icon
	var place: String = _word("slot_short.armor" if slot == "armor" else "slot." + slot)
	if slot == "weapon":
		assert_eq([card.disabled, title.text, state.visible, card.tooltip_text], [false, sword_name, false, "%s: %s" % [place, sword_name]], "%s com peça." % slot)
		return
	var is_closed: bool = slot != "armor"
	var said: String = _word("slot_closed" if is_closed else "slot_empty")
	var hint: String = _word("slot_unavailable" if is_closed else "slot_empty")
	assert_eq([card.disabled, card.text, title.text, state.text, state.visible, card.tooltip_text], [is_closed, "", place, said, true, hint], "%s: o nome do lugar e o que ele diz." % slot)
	assert_eq([art.visible, art.icon_id, art.modulate.a < 1.0], [true, "slot_" + slot, is_closed], "%s: a silhueta do lugar, apagada só no fechado." % slot)


func test_the_card_compares_only_a_piece_that_is_not_worn() -> void:
	var fine: int = _create(FINE)
	var poor: int = _create(POOR)
	var twin: int = _create(POOR)
	var view: Inventory2View = await _open_in(SIZES[0])
	await _choose(view, fine)
	assert_eq((_node(view, "Inv2CompareTitle") as Label).text, _word("compare.title"))
	assert_eq(_compared(view), [[_word("compare.nothing"), Inventory2Theme.COLOR_MUTED]], "Nada equipado no lugar.")
	view.equip(poor)
	await _choose(view, fine)
	assert_true(_node(view, "Inv2Compare").visible)
	assert_eq(_compared(view), [[_word("compare.quality_up", {"delta": FINE - POOR}), Inventory2Theme.COLOR_TIER_WELL_MADE]], "Melhor em verde.")
	await _choose(view, twin)
	assert_eq(_compared(view), [[_word("compare.same"), Inventory2Theme.COLOR_MUTED]])
	await _choose(view, poor)
	assert_false(_node(view, "Inv2Compare").visible, "A própria peça equipada não se compara.")
	view.equip(fine)
	await _choose(view, poor)
	assert_eq(_compared(view), [[_word("compare.quality_down", {"delta": FINE - POOR}), Inventory2Theme.COLOR_WARN]], "Pior em vermelho, sem o sinal repetido.")
	var controls: Array[Control] = UiProbe.visible_controls(view)
	var problems: Array[String] = UiProbe.cut_texts(controls) + UiProbe.overlaps(controls) + UiProbe.outside_window(controls)
	assert_eq(problems.size(), 0, "Com a comparação, na janela mínima: %s" % "; ".join(problems))


## Se o cartão mudasse de altura, a grade se mexeria sob o ponteiro entre os dois cliques de um duplo clique.
func test_the_card_keeps_its_height_whatever_is_chosen() -> void:
	var fine: int = _create(FINE)
	var poor: int = _create(POOR)
	var market_id: int = _host.economy.peek_market_of("test_settlement_a").market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, "bread", 1).ok, "Um bem de apoio.")
	for size: Vector2i in SIZES:
		var view: Inventory2View = await _open_in(size)
		var card: Control = _node(view, "Inv2Card")
		var scroll: Control = _node(view, "Inv2Scroll")
		var heights: Dictionary[String, float] = {}
		await _choose(view, fine)
		heights["nada equipado"] = card.get_combined_minimum_size().y
		view.equip(poor)
		await _choose(view, fine)
		heights["comparada"] = card.get_combined_minimum_size().y
		await _choose(view, poor)
		heights["equipada"] = card.get_combined_minimum_size().y
		for entry: String in _entry_names(view):
			if entry.begins_with("Inv2Entry_good_"):
				view.select(entry.trim_prefix("Inv2Entry_"))
				await _settle()
				heights[entry] = card.get_combined_minimum_size().y
		assert_true(heights.has("Inv2Entry_good_bread"), "O bem também foi medido.")
		view.set_query("zzz")
		await _settle()
		heights["nada"] = card.get_combined_minimum_size().y
		gut.p("MEDIDA cartão em %s: %s; grade %s; página direita %s" % [size, heights, scroll.size, _node(view, "Inv2RightPage").size])
		for state: String in heights:
			assert_eq(heights[state], Inventory2Card.HEIGHT_PX, "%s em %s: a altura é a fixa." % [state, size])
		view.unequip("weapon")
		view.get_parent().free()


## O pior caso do pé do cartão: três diferenças de uma vez (a leve contra a pesada vestida muda qualidade, durabilidade e peso).
func test_three_differences_at_once_stay_inside_the_fixed_card() -> void:
	var heavy: int = _create(POOR, "item_armor_heavy")
	var light: int = _create(FINE, "item_armor_light")
	for size: Vector2i in SIZES:
		var view: Inventory2View = await _open_in(size)
		view.equip(heavy)
		await _choose(view, light)
		assert_eq(_compared(view).size(), 3, "As três diferenças à mostra em %s." % size)
		var card: Control = _node(view, "Inv2Card")
		assert_eq([card.get_combined_minimum_size().y, card.size.y], [Inventory2Card.HEIGHT_PX, Inventory2Card.HEIGHT_PX], "O cartão não cresce em %s." % size)
		var controls: Array[Control] = UiProbe.visible_controls(view)
		var problems: Array[String] = UiProbe.cut_texts(controls) + UiProbe.overlaps(controls) + UiProbe.outside_window(controls)
		assert_eq(problems.size(), 0, "Nada cortado, sobreposto ou fora em %s: %s" % [size, "; ".join(problems)])
		gut.p("MEDIDA três diferenças em %s: %s; comparação %s" % [size, _compared(view), _node(view, "Inv2Compare").size])
		view.unequip("armor")
		view.get_parent().free()


## O nome de uma linha deixa a imagem maior, como na maquete; nenhum nome fica cortado nem sai da casa.
func test_a_one_line_name_leaves_a_bigger_picture_and_no_name_is_cut() -> void:
	var pieces: Array[int] = [_create(FINE), _create(FINE, "item_armor_heavy")]
	for size: Vector2i in SIZES:
		var view: Inventory2View = await _open_in(size)
		for item_id: int in pieces:
			var tile: Control = _node(view, "Inv2Entry_item_%d" % item_id)
			var caption: Label = tile.find_child("Inv2Name", true, false) as Label
			var art: Control = tile.find_child("Inv2Icon", true, false) as Control
			assert_eq(caption.get_visible_line_count(), caption.get_line_count(), "O nome inteiro à mostra em %s: %s." % [size, caption.text])
			assert_true(UiProbe.screen_rect(tile).grow(UiProbe.SLACK_PX).encloses(UiProbe.screen_rect(caption)), "Nome dentro da casa em %s: %s em %s." % [size, UiProbe.screen_rect(caption), UiProbe.screen_rect(tile)])
			assert_gte(UiProbe.screen_rect(caption).position.y, UiProbe.screen_rect(art).end.y - UiProbe.SLACK_PX, "O nome abaixo da imagem em %s." % size)
			if size.x >= SIZES[1].x and caption.get_line_count() == 1:
				assert_gte(minf(art.size.x, art.size.y), BIG_ART_PX, "Imagem grande em %s: %s em %s." % [size, caption.text, art.size])
			gut.p("MEDIDA %s: %s: casa %s, imagem %s, nome %s em %d linha(s)" % [size, caption.text, tile.size, art.size, caption.size, caption.get_line_count()])
		view.get_parent().free()


## A rolagem de um arranjo não vale no outro: trocar de Grade para Lista (e voltar) mostra a escolhida.
func test_the_chosen_entry_stays_in_view_when_the_arrangement_changes() -> void:
	var pieces: Array[int] = []
	for index: int in 12:
		pieces.append(_create(FINE - index))
	var view: Inventory2View = await _open_in(SIZES[0])
	var scroll: ScrollContainer = _node(view, "Inv2Scroll") as ScrollContainer
	view.select(Inventory2Entries.ITEM_KEY % pieces[-1])
	await _settle()
	view.toggle_mode()
	await _settle()
	_assert_in_view(view, scroll, pieces[-1], "A última, na lista")
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	view.select(Inventory2Entries.ITEM_KEY % pieces[0])
	await _settle()
	view.toggle_mode()
	await _settle()
	_assert_in_view(view, scroll, pieces[0], "A primeira, de volta à grade")


func _assert_in_view(view: Node, scroll: Control, item_id: int, what: String) -> void:
	var entry: Control = _node(view, "Inv2Entry_item_%d" % item_id)
	assert_true(UiProbe.screen_rect(scroll).grow(UiProbe.SLACK_PX).encloses(UiProbe.screen_rect(entry)), "%s: %s dentro de %s." % [what, UiProbe.screen_rect(entry), UiProbe.screen_rect(scroll)])


## As casas vazias só enfeitam: com poucas entradas a grade não rola para mostrar casa vazia.
func test_blank_cells_never_make_the_grid_scroll() -> void:
	var sword: int = _create(FINE)
	for size: Vector2i in SIZES:
		var view: Inventory2View = await _open_in(size)
		var scroll: ScrollContainer = _node(view, "Inv2Scroll") as ScrollContainer
		for category: int in [Inventory2Entries.Category.ALL, Inventory2Entries.Category.EQUIPMENT]:
			view.select_category(category)
			await _settle()
			assert_false(scroll.get_v_scroll_bar().visible, "Sem rolagem em %s, categoria %d (grade %s)." % [size, category, scroll.size])
			var shown: int = 0
			for cell: Node in _node(view, "Inv2Grid").get_children():
				shown += 1 if (cell as Control).visible else 0
			assert_eq(shown % 5, 0, "Linhas inteiras em %s: %d casas." % [size, shown])
			assert_gte(shown, 10, "Pelo menos duas linhas em %s: %d casas." % [size, shown])
		view.set_query("zzz")
		await _settle()
		assert_false(scroll.get_v_scroll_bar().visible, "Nem sem nada para mostrar em %s." % size)
		view.set_query("")
		view.get_parent().free()
	assert_gt(sword, 0)


func test_the_quality_on_the_card_has_the_color_of_its_tier() -> void:
	var fine: int = _create(FINE)
	var view: Inventory2View = await _open_in(SIZES[1])
	await _choose(view, fine)
	var value: Label = _node(view, "Inv2Field_quality").find_child("Inv2FieldValue", true, false) as Label
	var tier: String = ""
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		if item.item_id == fine:
			tier = item.quality_tier
	assert_eq(value.get_theme_color(&"font_color"), Inventory2Theme.tier_color(tier))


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


func _create(quality: int, def_id: String = SWORD) -> int:
	var created: ItemCreateResult = _host.character.request_create_item(_actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _choose(view: Inventory2View, item_id: int) -> void:
	view.refresh()
	view.select(Inventory2Entries.ITEM_KEY % item_id)
	await _settle()


## Os resultados da comparação à mostra: [texto, cor].
func _compared(view: Node) -> Array:
	var found: Array = []
	for child: Node in _node(view, "Inv2CompareValues").get_children():
		found.append([(child as Label).text, (child as Label).get_theme_color(&"font_color")])
	return found


## Os nomes das casas com entrada, na ordem da grade.
func _entry_names(view: Node) -> Array[String]:
	var found: Array[String] = []
	for child: Node in _node(view, "Inv2Grid").get_children():
		if child is Button:
			found.append(String(child.name))
	return found


func _click(button: Button) -> void:
	assert_true(UiProbe.is_fully_in_view(button) and not button.disabled, "%s à vista e ativo." % button.name)
	UiProbe.click(button)
	await _settle()


func _word(suffix: String, values: Dictionary = {}) -> String:
	return _texts.get_text("ui.inventory2." + suffix, values)


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame


func _node(view: Node, node_name: String) -> Control:
	return view.find_child(node_name, true, false) as Control
