extends GutTest
## A figura de um item (`Inventory2Icon`): cada item, cada bem e a moeda têm imagem; os sinais da tela são desenhados em código. Sem janela: o desenho em si não é conferido.

const ITEMS_PATH: String = "res://data/character/items.json"
const GOODS_PATH: String = "res://data/economy/goods.json"
const MIN_IDS: int = 10
## O passo de um canal de cor em 8 bits: a cor do desenho vem de um texto hexadecimal e a do tema, de decimais.
const COLOR_BYTE_STEP: float = 1.0 / 255.0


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


func test_the_coin_icon_has_its_own_drawing_in_the_gold_of_the_theme() -> void:
	var shapes: Array = Inventory2Icon.SHAPES.get(Inventory2Icon.COIN, [])
	assert_false(shapes.is_empty(), "A moeda tem desenho próprio: sem ele cairia no círculo cinza do ícone desconhecido.")
	if shapes.is_empty():
		return
	var rim: Color = Color(str(shapes[0][0]))
	for channel: int in 3:
		assert_almost_eq(rim[channel], Inventory2Theme.COLOR_GOLD[channel], COLOR_BYTE_STEP, "A borda da moeda no mesmo dourado das moedas do texto (canal %d)." % channel)


func test_every_drawn_shape_is_well_formed_and_stays_inside_the_box() -> void:
	for id: String in Inventory2Icon.SHAPES:
		for part: Array in Inventory2Icon.SHAPES[id]:
			assert_true(Color.html_is_valid(str(part[0])), "%s: cor %s" % [id, part[0]])
			var numbers: Array = part[1]
			var is_circle: bool = numbers.size() == Inventory2Icon.CIRCLE_VALUES
			assert_true(is_circle or (numbers.size() >= 6 and numbers.size() % 2 == 0), "%s: círculo (x, y, raio) ou polígono de três pontos ou mais" % id)
			for value: Variant in numbers:
				assert_true(float(value) >= 0.0 and float(value) <= Inventory2Icon.BOX, "%s: %s fora da caixa de %d" % [id, value, Inventory2Icon.BOX])


func test_points_of_pairs_the_numbers_and_drops_a_loose_last_one() -> void:
	assert_eq(Inventory2Icon.points_of([1, 2, 3, 4]), PackedVector2Array([Vector2(1.0, 2.0), Vector2(3.0, 4.0)]))
	assert_eq(Inventory2Icon.points_of([1, 2, 3]), PackedVector2Array([Vector2(1.0, 2.0)]), "o número que sobra não vira ponto")
	assert_eq(Inventory2Icon.points_of([]).size(), 0)
