extends GutTest
## O Livro do mercador (Inventário 2.0), a mochila do jogo (`LW_INVENTORY_CLASSIC=1` traz o painel anterior), na CENA PRINCIPAL REAL, sem janela, no padrão de test_inventory_real_scene.gd: jogo novo num host próprio, teclas do InputMap e mouse pelo viewport.
## [LIM] Sem janela não há pixel: desenho, cor e contraste não são conferidos.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const GOODS_PATH: String = "res://data/economy/goods.json"
const ITEMS_PATH: String = "res://data/character/items.json"
## A variável que traz de volta o painel anterior (`main_world_view.gd`); sem ela, o livro.
const CLASSIC_ENV: String = "LW_INVENTORY_CLASSIC"
const WIDTH_SETTING: String = "display/window/size/viewport_width"
const HEIGHT_SETTING: String = "display/window/size/viewport_height"
## A primeira mal comporta o tamanho mínimo da janela (`Inventory2Window.MIN_SIZE` mais a folga de cada lado); a segunda é a base do jogo.
const SIZES: Array[Vector2i] = [Vector2i(920, 590), Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1920, 1080)]
## As duas páginas do livro têm a mesma largura (conferido da base para cima).
const RATIO_FROM_WIDTH: int = 1152
const RATIO_TOLERANCE: float = 0.01
const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const QUALITY: int = 60
const CAPACITY: int = 60
const SWORD_WEIGHT: int = 4
const ACTION_CANCEL: StringName = &"ui_cancel"
## Quantos quadros depois de abrir o livro a janela já precisa estar no retângulo da conta (o primeiro quadro pode ainda estar esticado).
const WINDOW_SETTLE_FRAMES: int = 3

var _app: GameAppNode
var _original_host: SimulationHostNode
var _original_size: Vector2i
var _had_env: bool = false
var _old_env: String = ""
var _host: SimulationHostNode
var _main: Node
var _inventory: InventoryView
var _texts: UiText
var _actor_id: int = 0
var _goods_weight: int = 0
var _good_weights: Dictionary[String, int] = {}


## A área virtual que uma janela `size` dá com a escala do projeto (`canvas_items` e `expand`); sem escala é a própria janela.
func _virtual_for(size: Vector2i) -> Vector2:
	var root: Window = get_tree().root
	if root.content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED:
		return Vector2(size)
	var base: Vector2 = Vector2(root.content_scale_size)
	if size.x * base.y < size.y * base.x:
		return Vector2(base.x, floorf(base.x * size.y / size.x))
	return Vector2(floorf(base.y * size.x / size.y), base.y)


func before_each() -> void:
	_had_env = OS.has_environment(CLASSIC_ENV)
	_old_env = OS.get_environment(CLASSIC_ENV)
	_texts = UiText.from_file(UiText.DEFAULT_PATH).texts
	_app = get_node("/root/GameApp") as GameAppNode
	_original_host = _app._host
	_host = SimulationHostNode.new()
	_app.bind_host(_host)
	_app._bridge = null
	_app.start_default_game(_host)
	_original_size = get_tree().root.size
	get_tree().root.size = Vector2i(int(ProjectSettings.get_setting(WIDTH_SETTING)), int(ProjectSettings.get_setting(HEIGHT_SETTING)))
	assert_true(_app.peek_bridge().request_pause(false).ok)
	_goods_weight = 0


func after_each() -> void:
	remove_child(_main)
	_main.free()
	_main = null
	if _had_env:
		OS.set_environment(CLASSIC_ENV, _old_env)
	else:
		OS.unset_environment(CLASSIC_ENV)
	get_tree().root.size = _original_size
	_app.bind_host(_original_host)
	_app._bridge = null
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func test_without_the_variable_the_book_is_the_backpack_of_the_game() -> void:
	await _enter()
	assert_true(_inventory is Inventory2View, "Sem variável nenhuma, o Livro do mercador.")
	assert_null(_node(InventoryLayout.PANEL_NAME))
	assert_not_null(_node("Inv2Back"))


func test_the_classic_variable_brings_the_previous_panel_back() -> void:
	await _enter(true)
	assert_false(_inventory is Inventory2View, "Com a variável, o painel anterior.")
	assert_not_null(_node(InventoryLayout.PANEL_NAME))
	assert_null(_node("Inv2Back"))


func test_equip_and_unequip_by_click_change_the_simulation() -> void:
	await _enter()
	assert_true(_inventory is Inventory2View)
	assert_eq(UiProbe.visible_controls(_inventory).size(), 0, "Nasce fechado.")
	var sword: int = _first(SWORD)
	await _open()
	await _click("Inv2Entry_item_%d" % sword)
	await _click("Inv2Action")
	assert_eq(_slot_of(sword), "weapon", "Equipar pelo V2 muda o character.")
	assert_not_null(_node("Inv2Entry_item_%d" % sword).find_child("Inv2Equipped", true, false), "Marca de equipado.")
	assert_eq((_node("Inv2Slot_weapon") as Button).tooltip_text, _texts.get_text("item.item_sword.name"), "O lugar ocupado diz o nome da peça na dica.")
	var worn_art: Inventory2Icon = _node("Inv2SlotIcon_weapon") as Inventory2Icon
	assert_eq([worn_art.visible, worn_art.icon_id, worn_art.modulate], [true, SWORD, Color.WHITE], "E mostra a imagem dela.")
	await _click("Inv2Slot_weapon")
	assert_eq((_node("Inv2Action") as Button).text, _texts.get_text("ui.inventory2.unequip"))
	await _click("Inv2Action")
	assert_eq(_slot_of(sword), "", "Desequipar pelo V2 muda o character.")
	await _click("Inv2Close")
	assert_false(_inventory.is_open())


func test_unavailable_slots_and_tabs_have_no_enabled_action() -> void:
	await _enter()
	await _open()
	var slots: Array[String] = Inventory2Layout.LEFT_SLOTS + Inventory2Layout.RIGHT_SLOTS
	assert_eq(slots.size(), 8)
	for slot: String in slots:
		var button: Button = _node("Inv2Slot_" + slot) as Button
		var operable: bool = slot == "weapon" or slot == "armor"
		assert_eq(button.disabled, not operable, "Slot %s." % slot)
		assert_eq(button.tooltip_text, _texts.get_text("ui.inventory2.slot_empty" if operable else "ui.inventory2.slot_unavailable"), "Dica de %s." % slot)
	assert_null(_node("Inv2TabAppearance"), "O livro não tem a aba Aparência.")
	for node_name: String in ["Inv2Category_3", "Inv2Subfilter_3", "Inv2Subfilter_4"]:
		assert_true((_node(node_name) as Button).disabled, node_name)


func test_categories_search_order_mode_and_footer_follow_the_simulation() -> void:
	await _enter()
	var heavy: int = _create(HEAVY)
	_give_every_good()
	await _open()
	assert_true((_node("Inv2Category_4") as Button).button_pressed, "Começa em Tudo.")
	assert_eq(_listed().size(), 3 + _good_weights.size(), "Tudo: as três peças e os bens.")
	await _click("Inv2Category_0")
	assert_eq(_listed().size(), 3, "As três peças.")
	await _click("Inv2Subfilter_1")
	assert_eq(_listed(), ["item_%d" % _first(SWORD)] as Array[String])
	await _click("Inv2Subfilter_2")
	assert_eq(_listed().size(), 2, "Só armaduras.")
	await _click("Inv2Subfilter_2")
	await _click("Inv2Category_0")
	await _click("Inv2Category_0")
	assert_true((_node("Inv2Category_0") as Button).button_pressed, "Reclicar a aba ativa a mantém marcada.")
	assert_true((_node("Inv2Subfilter_0") as Button).button_pressed)
	await _click("Inv2Category_1")
	assert_eq(_listed(), ["good_grain", "good_bread"] as Array[String], "Consumíveis: a categoria food, por nome (Grão, Pão).")
	assert_false((_node("Inv2Action") as Button).visible, "Bem não tem Equipar.")
	await _click("Inv2Category_2")
	assert_eq(_listed().size(), 8)
	var search: LineEdit = _node("Inv2Search") as LineEdit
	search.text_changed.emit("MINERIO")
	await _settle()
	assert_eq(_listed(), ["good_ore"] as Array[String], "Sem diferenciar maiúscula nem acento.")
	search.text_changed.emit("zzz")
	await _settle()
	assert_eq(_listed().size(), 0)
	assert_true(_node("Inv2Empty").visible)
	search.text_changed.emit("")
	await _click("Inv2Category_0")
	await _click("Inv2Subfilter_0")
	(_inventory as Inventory2View).set_order(Inventory2Entries.Order.WEIGHT)
	await _settle()
	assert_eq(_listed()[0], "item_%d" % heavy, "A mais pesada primeiro.")
	await _click("Inv2Mode")
	assert_true(_node("Inv2List").visible and not _node("Inv2Grid").visible)
	assert_eq(_node("Inv2List").get_child_count(), 3)
	var view: BridgePlayerEquipmentReplies.InventoryViewReply = _app.peek_bridge().peek_inventory_view(_actor_id)
	var funds: int = _app.peek_bridge().peek_player_economy(_actor_id).funds
	assert_eq((_node("Inv2Weight") as Label).text, _texts.get_text("ui.inventory2.weight", {"weight": view.total_weight, "capacity": view.capacity}))
	assert_eq((_node("Inv2Capacity") as Label).text, _texts.get_text("ui.inventory2.capacity", {"capacity": view.capacity}))
	assert_eq((_node("Inv2Coins") as Label).text, _texts.get_text("ui.inventory2.coins", {"coins": funds}))


func test_paused_sends_nothing_typing_keeps_it_open_and_escape_closes() -> void:
	await _enter()
	var sword: int = _first(SWORD)
	assert_true(_app.peek_bridge().request_pause(true).ok)
	await _open()
	(_inventory as Inventory2View).select("item_%d" % sword)
	await _settle()
	assert_true((_node("Inv2Action") as Button).disabled)
	(_inventory as Inventory2View).act()
	assert_eq(_slot_of(sword), "", "Pausado, nada é enviado.")
	var search: LineEdit = _node("Inv2Search") as LineEdit
	UiProbe.click(search)
	await _settle()
	var typed: InputEventKey = InputMap.action_get_events(InputActions.INVENTORY_TOGGLE)[0].duplicate() as InputEventKey
	typed.pressed = true
	typed.unicode = "i".unicode_at(0)
	get_viewport().push_input(typed)
	await _settle()
	assert_true(_inventory.is_open(), "Digitar a tecla na busca não fecha.")
	assert_eq(search.text, "i")
	_press(ACTION_CANCEL)
	await _settle()
	assert_false(_inventory.is_open())
	_inventory.set_blocked(true)
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_inventory.is_open(), "Bloqueado, não abre.")


func test_layout_fits_every_resolution_in_the_worst_case() -> void:
	await _enter()
	_give_every_good()
	_create(HEAVY)
	while _carried_weight() + SWORD_WEIGHT <= CAPACITY:
		_create(SWORD)
	await _open()
	var view: Inventory2View = _inventory as Inventory2View
	for item_id: int in [_first(SWORD), _first(LIGHT)]:
		view.equip(item_id)
	for size: Vector2i in SIZES:
		get_tree().root.size = size
		for category: int in [Inventory2Entries.Category.EQUIPMENT, Inventory2Entries.Category.CONSUMABLES, Inventory2Entries.Category.RESOURCES, Inventory2Entries.Category.ALL]:
			view.select_category(category)
			for pass_number: int in 2:
				await _settle()
				_assert_clean_layout("%s categoria %d modo %d" % [size, category, pass_number])
				_assert_names_inside_tiles("%s categoria %d modo %d" % [size, category, pass_number])
				view.toggle_mode()
		view.select_category(Inventory2Entries.Category.EQUIPMENT)
		view.select("item_%d" % _first(SWORD))
		await _settle()
		var virtual: Vector2 = _virtual_for(size)
		assert_eq(get_viewport().get_visible_rect().size, virtual)
		assert_eq(UiProbe.screen_rect(_node("Inv2Window")), Inventory2Window.rect_for(virtual), "A janela tem o retângulo da conta em %s: o conteúdo cabe nele." % size)
		assert_eq(UiProbe.screen_rect(_node("Inv2Back")), Rect2(Vector2.ZERO, virtual), "O véu cobre a tela inteira em %s." % size)
		for node_name: String in ["Inv2Close", "Inv2CloseTop", "Inv2Action", "Inv2Coins", "Inv2Coin", "Inv2WeightBar", "Inv2Slot_boots", "Inv2Slot_armor", "Inv2Hints"]:
			assert_true(UiProbe.is_fully_in_view(_node(node_name)), "%s inteiro em %s: %s." % [node_name, size, UiProbe.screen_rect(_node(node_name))])
		var needed: Vector2 = _node("Inv2Window").get_combined_minimum_size()
		assert_true(needed.x <= Inventory2Window.MIN_SIZE.x and needed.y <= Inventory2Window.MIN_SIZE.y, "O conteúdo cabe no mínimo prometido em %s: precisa de %s, o mínimo é %s." % [size, needed, Inventory2Window.MIN_SIZE])
		var left: float = UiProbe.screen_rect(_node("Inv2LeftPage")).size.x
		var right: float = UiProbe.screen_rect(_node("Inv2RightPage")).size.x
		if size.x >= RATIO_FROM_WIDTH:
			assert_almost_eq(left / (left + right), 0.5, RATIO_TOLERANCE, "As duas páginas dividem a largura por igual em %s: %s e %s." % [size, left, right])
		gut.p("MEDIDA %s: grade %s, prévia %s, o conteúdo pede %s (equipamento %s, mochila %s)" % [size, UiProbe.screen_rect(_node("Inv2Scroll")), UiProbe.screen_rect(_node("Inv2Preview")), needed, _node("Inv2LeftPage").get_combined_minimum_size(), _node("Inv2RightPage").get_combined_minimum_size()])


## Quem muda o tamanho da janela do jogo ANTES de abrir o livro (maximizar, tela cheia) o encontra no retângulo da conta, na primeira abertura e nas seguintes: com o livro fechado os textos com quebra de linha ainda não têm largura e pedem uma linha por letra, e o ajuste feito nessa hora guardava a janela esticada (mais de 2000 px de altura) até a tela mudar de novo. A demonstração consolidada achou o defeito.
func test_resizing_the_game_window_while_the_book_is_closed_leaves_it_in_the_computed_rectangle() -> void:
	await _enter()
	_give_every_good()
	for def_id: String in [SWORD, LIGHT, HEAVY]:
		_create(def_id)
	for def_id: String in [SWORD, HEAVY]:
		assert_true(_host.character.request_equip(_actor_id, _first(def_id)).ok, "O jogador veste %s." % def_id)
	get_tree().root.size = Vector2i(1440, 900)
	await _frames(WINDOW_SETTLE_FRAMES)
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_inventory.is_open(), "A tecla abre o painel.")
	await _frames(WINDOW_SETTLE_FRAMES)
	_assert_window_in_place("Primeira abertura, depois de mudar o tamanho com o livro fechado")
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_inventory.is_open(), "A tecla fecha o painel.")
	get_tree().root.size = Vector2i(1920, 1080)
	await _frames(WINDOW_SETTLE_FRAMES)
	_press(InputActions.INVENTORY_TOGGLE)
	await _frames(WINDOW_SETTLE_FRAMES)
	_assert_window_in_place("Segunda abertura, depois de outra mudança com o livro fechado")


func test_the_window_floats_over_the_world_and_the_x_closes_it() -> void:
	await _enter()
	await _open()
	var veil: ColorRect = _node("Inv2Back") as ColorRect
	assert_eq(veil.mouse_filter, Control.MOUSE_FILTER_STOP, "O véu segura o mouse: o clique não chega ao mundo.")
	assert_lt(veil.color.a, 1.0, "O véu deixa o mundo aparecer por baixo.")
	var window: Rect2 = UiProbe.screen_rect(_node("Inv2Window"))
	assert_true(window.position.x > 0.0 and window.position.y > 0.0 and window.end.x < veil.size.x and window.end.y < veil.size.y, "Sobra mundo ao redor da janela: %s." % window)
	assert_eq((_node("Inv2CloseTop") as Button).focus_mode, Control.FOCUS_NONE, "O ✕ não entra na ordem do Tab.")
	await _click("Inv2CloseTop")
	assert_false(_inventory.is_open(), "O ✕ fecha o painel.")


func test_pieces_show_rarity_quality_and_equipped_while_goods_show_only_quantity() -> void:
	await _enter()
	var sword: int = _first(SWORD)
	_give_every_good()
	await _open()
	var tile: Control = _node("Inv2Entry_item_%d" % sword)
	var gem: Inventory2Icon = tile.find_child("Inv2Gem", true, false) as Inventory2Icon
	assert_not_null(gem, "A peça tem o losango da raridade.")
	assert_eq([gem.icon_id, gem.modulate], [Inventory2Icon.GEM, Inventory2Theme.rarity_color("common")], "Tingido pela cor da raridade (a espada é comum).")
	var quality: Label = tile.find_child("Inv2Quality", true, false) as Label
	assert_not_null(quality, "A peça tem o número da qualidade.")
	assert_eq(quality.text, str(int(_quality_of(sword))), "O número é a qualidade da peça.")
	assert_eq(quality.get_theme_color(&"font_color"), Inventory2Theme.tier_color(_entry_of(sword).quality_tier), "Na cor da faixa.")
	assert_true(UiProbe.screen_rect(tile as Control).encloses(UiProbe.screen_rect(quality)), "O número fica dentro do quadro.")
	assert_null(tile.find_child("Inv2Equipped", true, false), "Na mochila: sem o selo de equipado.")
	(_inventory as Inventory2View).equip(sword)
	await _settle()
	var badge: Inventory2Icon = _node("Inv2Entry_item_%d" % sword).find_child("Inv2Equipped", true, false) as Inventory2Icon
	assert_not_null(badge, "Equipada: o selo aparece.")
	assert_eq(badge.icon_id, Inventory2Icon.EQUIPPED)
	_assert_tile_parts_apart(_node("Inv2Entry_item_%d" % sword))
	(_inventory as Inventory2View).toggle_mode()
	await _settle()
	var row: Control = _node("Inv2Entry_item_%d" % sword)
	assert_not_null(row.find_child("Inv2Gem", true, false), "Na lista, o losango também.")
	assert_null(row.find_child("Inv2Quality", true, false), "Na lista, sem o número da qualidade.")
	assert_not_null(row.find_child("Inv2Equipped", true, false), "E o selo de equipado.")
	(_inventory as Inventory2View).toggle_mode()
	await _click("Inv2Category_1")
	var pile: Control = _node("Inv2Entry_good_bread")
	assert_not_null(pile.find_child("Inv2Quantity", true, false), "O bem mostra a quantidade.")
	for node_name: String in ["Inv2Gem", "Inv2Quality", "Inv2Equipped"]:
		assert_null(pile.find_child(node_name, true, false), "O bem não tem %s: não há raridade, qualidade nem equipar." % node_name)


func test_footer_has_the_weight_bar_and_the_gold_coin_and_no_note_within_the_limit() -> void:
	await _enter()
	await _open()
	var weight: Label = _node("Inv2Weight") as Label
	assert_false(_node("Inv2OverNote").visible, "Dentro do limite: sem o aviso (acima dele é o `test_inventory2_view`, que força a capacidade).")
	assert_ne(weight.theme_type_variation, Inventory2Theme.WARN, "E o peso no texto comum.")
	_assert_footer_matches_the_simulation(_node("Inv2WeightBar") as Inventory2Bar)
	var coin: Inventory2Icon = _node("Inv2Coin") as Inventory2Icon
	var coins: Label = _node("Inv2Coins") as Label
	assert_eq(coin.icon_id, Inventory2Icon.COIN, "A moeda desenhada ao lado do texto das moedas.")
	assert_eq(coins.theme_type_variation, Inventory2Theme.GOLD, "As moedas em dourado.")
	assert_lte(UiProbe.screen_rect(coin).end.x, UiProbe.screen_rect(coins).position.x + UiProbe.SLACK_PX, "A moeda vem antes do texto.")
	assert_true(UiProbe.screen_rect(_node("Inv2Footer")).encloses(UiProbe.screen_rect(coins)), "As moedas ficam dentro do rodapé.")


func test_the_card_shows_state_rarity_fields_and_button_of_a_piece_and_only_the_basics_of_a_good() -> void:
	await _enter()
	var sword: int = _first(SWORD)
	_give_every_good()
	await _open()
	var view: Inventory2View = _inventory as Inventory2View
	view.select("item_%d" % sword)
	await _settle()
	var piece: BridgePlayerEquipmentReplies.InventoryItemEntry = _entry_of(sword)
	assert_eq((_node("Inv2DetailName") as Label).text, _texts.get_text("item.item_sword.name"))
	var state: Label = _node("Inv2DetailState") as Label
	assert_eq([state.visible, state.text, state.theme_type_variation], [true, _texts.get_text("ui.inventory2.state.backpack"), Inventory2Theme.ACCENT_TEXT], "Na mochila, em destaque.")
	assert_false(_node("Inv2DetailRarity").visible, "A raridade comum não aparece no cartão.")
	assert_eq(_field("type"), _texts.get_text("ui.inventory2.type.weapon"))
	assert_eq(_field("quality"), _texts.get_text("ui.inventory2.value.quality", {"tier": _texts.get_text("quality_tier.%s.name" % piece.quality_tier), "quality": piece.quality}))
	assert_eq(_field("durability"), _texts.get_text("ui.inventory2.value.durability", {"durability": piece.durability, "durability_max": piece.durability_max}))
	assert_eq(_field("weight"), str(piece.weight))
	assert_false(_node("Inv2Field_quantity").visible, "A peça não tem quantidade.")
	var action: Button = _node("Inv2Action") as Button
	assert_eq([action.visible, action.disabled, action.text], [true, false, _texts.get_text("ui.inventory2.equip")])
	view.equip(sword)
	await _settle()
	assert_eq(state.text, _texts.get_text("ui.inventory2.state.equipped"), "Equipada: o estado muda.")
	assert_eq(action.text, _texts.get_text("ui.inventory2.unequip"))
	await _click("Inv2Category_2")
	view.select("good_ore")
	await _settle()
	assert_eq((_node("Inv2DetailName") as Label).text, _texts.get_text("good.ore.name"))
	for node_name: String in ["Inv2DetailState", "Inv2DetailRarity", "Inv2Field_quality", "Inv2Field_durability", "Inv2Action"]:
		assert_false(_node(node_name).visible, "O bem não tem %s." % node_name)
	assert_eq(_field("type"), _texts.get_text("ui.inventory2.type.raw_material"))
	assert_eq([_field("quantity"), _field("weight")], ["1", str(_good_weights["ore"])], "O bem mostra a quantidade (uma unidade dada) e o peso dos dados: números diferentes, para a troca de um pelo outro aparecer.")


func test_the_bookmarks_have_only_text_and_only_the_mission_one_is_disabled() -> void:
	await _enter()
	await _open()
	var expected: Dictionary[int, String] = {4: "category.all", 0: "category.equipment", 1: "category.consumables", 2: "category.resources", 3: "category.mission"}
	var previous_end: float = 0.0
	for category: int in expected:
		var bookmark: Button = _node("Inv2Category_%d" % category) as Button
		assert_eq([bookmark.text, bookmark.theme_type_variation], [_texts.get_text("ui.inventory2." + expected[category]), Inventory2Theme.BOOKMARK], "Marcador %d." % category)
		assert_eq(bookmark.get_child_count(), 0, "Só texto, sem ícone (marcador %d)." % category)
		assert_eq(bookmark.disabled, category == Inventory2Entries.Category.MISSION, "Só Missão desligado (marcador %d)." % category)
		assert_gte(UiProbe.screen_rect(bookmark).position.x, previous_end, "Na ordem Tudo, Equipamentos, Consumíveis, Recursos, Missão (marcador %d)." % category)
		previous_end = UiProbe.screen_rect(bookmark).end.x


func test_every_item_and_good_has_an_icon_and_every_polygon_is_drawable() -> void:
	await _enter()
	for path: String in [ITEMS_PATH, GOODS_PATH]:
		for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
			assert_true(Inventory2Icon.SHAPES.has(str(record["id"])), "Ícone de %s." % record["id"])
	for icon_id: String in Inventory2Icon.SHAPES:
		for shape: Array in Inventory2Icon.SHAPES[icon_id]:
			var numbers: Array = shape[1]
			if numbers.size() != Inventory2Icon.CIRCLE_VALUES:
				assert_gt(Geometry2D.triangulate_polygon(Inventory2Icon.points_of(numbers)).size(), 0, "Polígono de %s." % icon_id)
	var preview: Inventory2Preview = add_child_autofree(Inventory2Preview.new()) as Inventory2Preview
	assert_false(preview.load_picture("res://art_samples/inventory2/nao_existe.png"), "Sem arquivo, silhueta.")
	assert_false(preview.has_picture())


func test_keyboard_reaches_every_area_and_accept_chooses_and_equips_an_entry() -> void:
	await _enter()
	var light: int = _first(LIGHT)
	await _open()
	var focused: Control = get_viewport().gui_get_focus_owner()
	assert_true(focused != null and String(focused.name).begins_with("Inv2Entry_"), "Abre com o foco numa entrada.")
	var reached: Dictionary[String, bool] = {}
	for step: int in 60:
		_press(&"ui_focus_next")
		await get_tree().process_frame
		focused = get_viewport().gui_get_focus_owner()
		if focused != null:
			reached[String(focused.name)] = true
	var tile_name: String = "Inv2Entry_item_%d" % light
	for node_name: String in [tile_name, "Inv2Action", "Inv2Close", "Inv2Search", "Inv2Order", "Inv2Mode", "Inv2Slot_weapon", "Inv2Category_1"]:
		assert_true(reached.has(node_name), "O Tab alcança %s." % node_name)
	(_node(tile_name) as Button).grab_focus()
	var accept: InputEventKey = InputMap.action_get_events(&"ui_text_submit")[0].duplicate() as InputEventKey
	for pressed: bool in [true, false]:
		accept.pressed = pressed
		get_viewport().push_input(accept.duplicate() as InputEvent)
	await _settle()
	assert_eq((_node("Inv2DetailName") as Label).text, _texts.get_text("item.item_armor_light.name"))
	assert_eq(_slot_of(light), "armor", "O Enter também equipa a peça (a simulação mudou).")
	focused = get_viewport().gui_get_focus_owner()
	assert_eq(String(focused.name) if focused != null else "", tile_name, "O redesenho devolve o foco à mesma entrada.")


func _enter(classic: bool = false) -> void:
	if classic:
		OS.set_environment(CLASSIC_ENV, "1")
	else:
		OS.unset_environment(CLASSIC_ENV)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	var player: PlayerBody = _main.get_node("PlayerBody") as PlayerBody
	player.set_physics_process(false)
	_actor_id = player.get_actor_id()
	_inventory = _main.get_node("InventoryView") as InventoryView
	await _settle()


func _settle() -> void:
	for frame: int in 3:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


## A janela do livro tem o retângulo que a conta dá para a tela de agora e o que fecha o livro está inteiro à vista.
func _assert_window_in_place(label: String) -> void:
	var virtual: Vector2 = get_viewport().get_visible_rect().size
	assert_eq(UiProbe.screen_rect(_node("Inv2Window")), Inventory2Window.rect_for(virtual), "%s: a janela tem o retângulo da conta em %s." % [label, virtual])
	for node_name: String in ["Inv2Close", "Inv2CloseTop", "Inv2Hints"]:
		assert_true(UiProbe.is_fully_in_view(_node(node_name)), "%s: %s inteiro à vista: %s." % [label, node_name, UiProbe.screen_rect(_node(node_name))])


func _press(action: StringName) -> void:
	var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = true
	get_viewport().push_input(event)


func _open() -> void:
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_inventory.is_open(), "A tecla abre o painel.")
	await _settle()


func _click(node_name: String) -> void:
	var button: Button = _node(node_name) as Button
	assert_true(button != null and UiProbe.is_fully_in_view(button) and not button.disabled, "%s à vista e ativo." % node_name)
	if button == null:
		return
	UiProbe.click(button)
	await _settle()


func _node(node_name: String) -> Control:
	return _inventory.find_child(node_name, true, false) as Control


## As chaves das entradas à mostra, na ordem da grade (ou da lista).
func _listed() -> Array[String]:
	var keys: Array[String] = []
	var container: Control = _node("Inv2Grid") if _node("Inv2Grid").visible else _node("Inv2List")
	for child: Node in container.get_children():
		# As casas vazias que completam a grade não são botões nem entradas.
		if child is Button:
			keys.append(String(child.name).trim_prefix("Inv2Entry_"))
	return keys


## O peso, a capacidade e a barra do rodapé são os da simulação.
func _assert_footer_matches_the_simulation(bar: Inventory2Bar) -> void:
	var view: BridgePlayerEquipmentReplies.InventoryViewReply = _app.peek_bridge().peek_inventory_view(_actor_id)
	assert_eq((_node("Inv2Weight") as Label).text, _texts.get_text("ui.inventory2.weight", {"weight": view.total_weight, "capacity": view.capacity}))
	assert_eq(bar.current_fractions(), Inventory2Bar.fractions(float(view.total_weight), float(view.capacity)), "A barra mostra o peso contra a capacidade.")


## Dentro do quadro de uma peça equipada, o ícone, o nome, o losango, o selo e o número da qualidade não se tocam (o `UiProbe` não vê filhos de um botão) e o selo fica na metade direita.
func _assert_tile_parts_apart(tile: Control) -> void:
	var parts: Dictionary[String, Rect2] = {}
	for part: String in ["Inv2Icon", "Inv2Name", "Inv2Gem", "Inv2Equipped", "Inv2Quality"]:
		parts[part] = UiProbe.screen_rect(tile.find_child(part, true, false) as Control)
	assert_gte(parts["Inv2Equipped"].position.x, UiProbe.screen_rect(tile).get_center().x, "O selo de equipado fica na metade direita do quadro.")
	assert_gt(parts["Inv2Quality"].size.y, 0.0, "O número da qualidade tem altura.")
	var names: Array = parts.keys()
	for i: int in names.size():
		for j: int in range(i + 1, names.size()):
			assert_false(parts[names[i]].intersects(parts[names[j]]), "%s e %s se sobrepõem no quadro: %s e %s." % [names[i], names[j], parts[names[i]], parts[names[j]]])


func _assert_clean_layout(label: String) -> void:
	var controls: Array[Control] = UiProbe.visible_controls(_inventory)
	assert_gt(controls.size(), 40, "%s: há o que conferir." % label)
	var outside: Array[String] = UiProbe.outside_window(controls)
	assert_eq(outside.size(), 0, "%s, fora da janela: %s" % [label, "; ".join(outside)])
	var cut: Array[String] = UiProbe.cut_texts(controls)
	assert_eq(cut.size(), 0, "%s, texto cortado: %s" % [label, "; ".join(cut)])
	var over: Array[String] = UiProbe.overlaps(controls)
	assert_eq(over.size(), 0, "%s, sobreposição: %s" % [label, "; ".join(over)])


## O nome de cada quadro da grade fica DENTRO do quadro e aparece inteiro (defeito visto na captura de 05/12/2026).
func _assert_names_inside_tiles(label: String) -> void:
	for tile: Node in _inventory.find_children("Inv2Entry_*", "Button", true, false):
		var name_label: Label = tile.get_node_or_null("Inv2Name") as Label
		if name_label == null or not name_label.is_visible_in_tree():
			continue
		var inside: Rect2 = UiProbe.screen_rect(tile as Control).grow(0.5)
		assert_true(inside.encloses(UiProbe.screen_rect(name_label)), "%s: o nome \"%s\" sai do quadro: %s em %s." % [label, name_label.text, UiProbe.screen_rect(name_label), inside])
		assert_eq(name_label.get_visible_line_count(), name_label.get_line_count(), "%s: o nome \"%s\" aparece cortado." % [label, name_label.text])


func _create(def_id: String) -> int:
	var created: ItemCreateResult = _host.character.request_create_item(_actor_id, def_id, QUALITY)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _first(def_id: String) -> int:
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		if view.def_id == def_id:
			return view.item_id
	assert_true(false, "O jogador tem %s." % def_id)
	return 0


## O texto do valor de uma linha do cartão.
func _field(field: String) -> String:
	return (_node("Inv2Field_" + field).find_child("Inv2FieldValue", true, false) as Label).text


func _entry_of(item_id: int) -> BridgePlayerEquipmentReplies.InventoryItemEntry:
	for entry: BridgePlayerEquipmentReplies.InventoryItemEntry in _app.peek_bridge().peek_inventory_view(_actor_id).items:
		if entry.item_id == item_id:
			return entry
	return null


func _quality_of(item_id: int) -> float:
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		if view.item_id == item_id:
			return float(view.quality)
	return -1.0


func _slot_of(item_id: int) -> String:
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		if view.item_id == item_id:
			return view.equipped_slot
	return "?"


func _give_every_good() -> void:
	for good: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(GOODS_PATH)):
		var given: bool = false
		for settlement: String in SETTLEMENTS:
			var market_id: int = _host.economy.peek_market_of(settlement).market_id
			if not given and _host.economy.request_transfer_goods(market_id, _actor_id, str(good["id"]), 1).ok:
				given = true
				_goods_weight += int(good["weight"])
				_good_weights[str(good["id"])] = int(good["weight"])
		assert_true(given, "Algum mercado tem %s." % good["id"])


func _carried_weight() -> int:
	var total: int = _goods_weight
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		total += view.weight
	return total
