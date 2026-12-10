extends GutTest
## As peças do livro que não são a janela: a imagem de cada item, a personagem com e sem a espada, a comparação com o equipado e a categoria "Tudo". Sem janela: o desenho em si não é conferido.

const ITEMS_PATH: String = "res://data/character/items.json"
const GOODS_PATH: String = "res://data/economy/goods.json"
const MIN_IDS: int = 10


func test_every_item_good_and_the_coin_have_an_image() -> void:
	var ids: Array[String] = [Inventory2Icon.COIN]
	for path: String in [ITEMS_PATH, GOODS_PATH]:
		for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
			ids.append(str(record["id"]))
	assert_gt(ids.size(), MIN_IDS, "há itens e bens para conferir")
	var icon: Inventory2Icon = add_child_autofree(Inventory2Icon.new()) as Inventory2Icon
	for id: String in ids:
		icon.icon_id = id
		assert_true(icon.has_image(), "sem imagem: " + id)


func test_the_screen_signs_stay_drawn_in_code() -> void:
	for id: String in [Inventory2Icon.GEM, Inventory2Icon.EQUIPPED, Inventory2Icon.CLOSE, Inventory2Icon.LOCK, Inventory2Icon.UNKNOWN]:
		assert_eq(Inventory2Icon.image_path(id), "", "sinal desenhado: " + id)


func test_the_hero_picture_follows_the_weapon_and_falls_back_to_the_silhouette() -> void:
	var preview: Inventory2Preview = add_child_autofree(Inventory2Preview.new()) as Inventory2Preview
	assert_true(preview.show_weapon(true))
	assert_eq(preview.picture_path(), Inventory2Preview.ARMED_PATH)
	assert_true(preview.show_weapon(false))
	assert_eq(preview.picture_path(), Inventory2Preview.UNARMED_PATH)
	assert_eq(preview.get_child_count(), 1, "uma imagem por vez")
	assert_false(preview.load_picture("res://assets/ui/personagem/nao_existe.png"))
	assert_false(preview.has_picture())


func test_the_comparison_keeps_only_what_differs_and_says_what_is_better() -> void:
	var found: Array[Inventory2Compare.Difference] = Inventory2Compare.differences(_row(70, 60, 12), _row(45, 80, 6))
	assert_eq(_read(found), [
		[Inventory2Compare.Field.QUALITY, 25, true, "compare.quality_up"],
		[Inventory2Compare.Field.DURABILITY, -20, false, "compare.durability_down"],
		[Inventory2Compare.Field.WEIGHT, 6, false, "compare.weight_up"],
	])
	var lighter: Array[Inventory2Compare.Difference] = Inventory2Compare.differences(_row(45, 80, 4), _row(45, 80, 6))
	assert_eq(_read(lighter), [[Inventory2Compare.Field.WEIGHT, -2, true, "compare.weight_down"]], "mais leve é melhor")
	assert_eq(Inventory2Compare.differences(_row(50, 50, 4), _row(50, 50, 4)).size(), 0, "iguais: nada")


func test_every_comparison_and_new_screen_text_exists() -> void:
	var texts: UiText = UiText.from_file(UiText.DEFAULT_PATH).texts
	var suffixes: Array[String] = ["compare.title", "compare.nothing", "compare.same", "category.all", "page.equipment", "page.backpack", "page.ledger", "slot_short.armor", "slot_closed", "slots_note", "stamp.equipped", "stamp.broken", "worn_now"]
	for pair: Array in Inventory2Compare.TEXT_SUFFIXES.values():
		suffixes.append_array(pair)
	for column: String in ["item", "quality", "durability", "weight", "quantity"]:
		suffixes.append("column." + column)
	for suffix: String in suffixes:
		assert_true(texts.has_key("ui.inventory2." + suffix), "falta o texto " + suffix)


func test_the_all_category_lists_pieces_and_goods_whatever_the_subfilter() -> void:
	var piece: Inventory2Entries.Entry = Inventory2Entries.Entry.new()
	piece.name = "Espada"
	piece.key = "item_1"
	piece.item = _row(50, 50, 4)
	var pile: Inventory2Entries.Entry = Inventory2Entries.Entry.new()
	pile.name = "Pão"
	pile.key = "good_bread"
	var entries: Array[Inventory2Entries.Entry] = [piece, pile]
	var found: Array[Inventory2Entries.Entry] = Inventory2Entries.filtered(entries, Inventory2Entries.Category.ALL, Inventory2Entries.Subfilter.ARMORS, "", Inventory2Entries.Order.NAME)
	assert_eq(found, [piece, pile])


func _row(quality: int, durability: int, weight: int) -> InventoryViewModel.ItemRow:
	var view: ItemView = ItemView.new(ItemInstance.new(1, "item_sword", quality, durability, weight), "common", "common", "", "item.item_sword.name", "weapon", 100)
	return InventoryViewModel.ItemRow.new(BridgePlayerEquipmentReplies.InventoryItemEntry.new(view))


func _read(found: Array[Inventory2Compare.Difference]) -> Array:
	return found.map(func(difference: Inventory2Compare.Difference) -> Array: return [difference.field, difference.delta, difference.is_better, difference.text_suffix()])
