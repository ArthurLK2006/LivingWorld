extends Inventory2SceneBase
## O Livro do mercador na CENA PRINCIPAL REAL: o que ele FAZ (padrão e painel anterior, equipar, filtros, pausa, tamanhos da janela). Montagem em `support/inventory2_scene_base.gd`.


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
	assert_eq(_listed().size(), _good_weights.size() - 2, "Recursos: os bens dados menos os dois consumíveis (Grão e Pão).")
	var search: LineEdit = _node("Inv2Search") as LineEdit
	search.text_changed.emit("MINERIO")
	await _settle()
	assert_eq(_listed(), ["good_ore", "good_iron_ore"] as Array[String], "Sem diferenciar maiúscula nem acento: Minério e Minério de ferro, por nome.")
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
