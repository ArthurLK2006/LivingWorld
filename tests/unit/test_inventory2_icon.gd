extends GutTest
## A figura de um item (`Inventory2Icon`): cada item, cada bem e a moeda têm imagem; os sinais da tela são desenhados em código. Sem janela: o desenho em si não é conferido.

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
