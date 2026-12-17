extends Inventory2SceneBase
## O Livro do mercador na CENA PRINCIPAL REAL: o que ele MOSTRA (janela, peças, rodapé, ficha, marcadores, imagens) e o caminho do teclado. Montagem em `support/inventory2_scene_base.gd`.


func test_the_window_floats_over_the_world_and_the_x_closes_it() -> void:
	await _enter()
	await _open()
	var veil: ColorRect = _node("Inv2Back") as ColorRect
	assert_eq(veil.mouse_filter, Control.MOUSE_FILTER_STOP, "O véu segura o mouse: o clique não chega ao mundo.")
	assert_lt(veil.color.a, 1.0, "O véu deixa o mundo aparecer por baixo.")
	var window: Rect2 = UiProbe.screen_rect(_node("Inv2Window"))
	assert_true(window.position.x > 0.0 and window.position.y > 0.0 and window.end.x < veil.size.x and window.end.y < veil.size.y, "Sobra mundo ao redor da janela: %s." % window)
	assert_ne((_node("Inv2Close") as Button).focus_mode, Control.FOCUS_NONE, "O ✕ é o único botão de fechar (o estilo B não tem o de baixo): entra na ordem do Tab.")
	await _click("Inv2Close")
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
			var figure_id: String = str(record["id"])
			assert_true(Inventory2Icon.SHAPES.has(figure_id) or not Inventory2Icon.image_path(figure_id).is_empty(), "Figura de %s: a imagem ou, sem ela, a forma desenhada." % figure_id)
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
