extends GutTest
## A oficina B montada (`Workshop2Layout`) com MUITAS receitas, como o piloto da Economia vai pedir (9 receitas, 12 com os machados; hoje são 3): a janela inteira na tela a 1152 x 648 e a 900 x 570, o botão Fabricar sempre à vista, a lista rolando por dentro da página e a faixa do andamento de pé sem empurrar nada para fora. Dados montados à mão; a ponte é do teste da cena.

const SIZES: Array[Vector2i] = [Vector2i(1152, 648), Vector2i(900, 570)]
const FEW: int = 3
const PILOT: int = 12
const MANY: int = 30
const INPUTS: int = 5
const SAMPLE: String = "Texto de prova"

var _texts: UiText
var _root: Control
var _layout: Workshop2Layout


func before_all() -> void:
	_texts = UiText.from_file(UiText.DEFAULT_PATH).texts


func test_the_window_keeps_the_rectangle_of_the_b_style_and_the_veil_covers_the_screen() -> void:
	for size: Vector2i in SIZES:
		await _board(size, FEW)
		assert_eq(UiProbe.screen_rect(_layout.panel), Inventory2Window.rect_for(Vector2(size)), "A janela a %s é a do estilo B." % size)
		assert_eq(UiProbe.screen_rect(_layout.chrome.back), Rect2(Vector2.ZERO, Vector2(size)), "O véu cobre a tela.")


func test_with_few_pilot_and_many_recipes_nothing_leaves_the_window_and_make_stays_in_view() -> void:
	for size: Vector2i in SIZES:
		for count: int in [FEW, PILOT, MANY]:
			await _board(size, count)
			var controls: Array[Control] = UiProbe.visible_controls(_root)
			var outside: Array[String] = UiProbe.outside_window(controls)
			assert_eq(outside.size(), 0, "%d receitas a %s: nada sai da tela: %s" % [count, size, "; ".join(outside)])
			var cut: Array[String] = UiProbe.cut_texts(controls)
			assert_eq(cut.size(), 0, "%d receitas a %s: nenhum texto cortado: %s" % [count, size, "; ".join(cut)])
			var over: Array[String] = UiProbe.overlaps(controls)
			assert_eq(over.size(), 0, "%d receitas a %s: nada se sobrepõe: %s" % [count, size, "; ".join(over)])
			assert_true(UiProbe.is_fully_in_view(_layout.detail.make_button()), "%d receitas a %s: o botão Fabricar está inteiro à vista." % [count, size])
			assert_true(UiProbe.is_fully_in_view(_layout.tiles.get_child(0) as Control), "%d receitas a %s: a primeira casa está à vista." % [count, size])


func test_the_list_scrolls_inside_its_page_and_every_tile_can_be_reached() -> void:
	for size: Vector2i in SIZES:
		await _board(size, MANY)
		var scroll: ScrollContainer = _layout.tiles.get_parent() as ScrollContainer
		assert_gt(scroll.get_v_scroll_bar().max_value, scroll.size.y, "%s: com %d receitas a lista passa da página: rola." % [size, MANY])
		assert_false(scroll.get_h_scroll_bar().visible, "%s: e nunca rola de lado: as casas quebram a linha." % size)
		var last: Control = _layout.tiles.get_child(MANY - 1) as Control
		assert_false(UiProbe.is_fully_in_view(last), "%s: a última casa começa fora da vista (a rolagem existe de verdade)." % size)
		scroll.ensure_control_visible(last)
		await _settle()
		assert_true(UiProbe.is_fully_in_view(last), "%s: rolando, a última casa chega." % size)
		assert_true(UiProbe.is_fully_in_view(_layout.detail.make_button()), "%s: o botão não saiu do lugar." % size)


func test_the_tiles_wrap_by_the_page_width_so_the_narrow_window_gets_fewer_per_row() -> void:
	var per_row: Array[int] = []
	for size: Vector2i in SIZES:
		await _board(size, PILOT)
		var first_y: float = (_layout.tiles.get_child(0) as Control).position.y
		var row: int = 0
		for tile: Node in _layout.tiles.get_children():
			if is_equal_approx((tile as Control).position.y, first_y):
				row += 1
		per_row.append(row)
	assert_gt(per_row[0], per_row[1], "A janela larga leva mais casas por linha: %s" % [per_row])
	assert_gte(per_row[1], 2, "E a estreita ainda leva pelo menos duas.")


## O pior caso da faixa, com as frases de verdade e o item de nome mais comprido: andando (nota de cancelar, tempo que falta, Cancelar) e pronta (Concluir).
func test_the_strip_stands_between_the_pages_and_the_foot_without_pushing_anything_out() -> void:
	var item: String = _texts.get_text("item.item_armor_heavy.name")
	for size: Vector2i in SIZES:
		for is_done: bool in [false, true]:
			await _board(size, PILOT)
			_layout.strip.visible = true
			_layout.strip.name_buttons(_texts.get_text("ui.craft.cancel"), _texts.get_text("ui.craft.finish"))
			_layout.remaining.visible = not is_done
			_layout.remaining.text = _texts.get_text("ui.craft.remaining", {"minutes": 99})
			if is_done:
				_layout.progress.text = _texts.get_text("ui.craft.ready", {"item": item})
				_layout.strip.show_actions(true, true, "")
			else:
				_layout.progress.text = _texts.get_text("ui.craft.progress", {"item": item, "percent": 100})
				_layout.strip.show_actions(false, true, _texts.get_text("ui.craft.cancel_note"))
			await _settle()
			var where: String = "%s, %s" % [size, "pronta" if is_done else "andando"]
			var controls: Array[Control] = UiProbe.visible_controls(_root)
			for found: Array in [UiProbe.outside_window(controls), UiProbe.cut_texts(controls), UiProbe.overlaps(controls)]:
				assert_eq(found.size(), 0, "%s: com a faixa cheia, ainda cabe: %s" % [where, "; ".join(found)])
			assert_true(UiProbe.screen_rect(_layout.strip).position.y >= UiProbe.screen_rect(_layout.detail).end.y - 0.5, "%s: a faixa fica abaixo das páginas." % where)
			assert_true(UiProbe.is_fully_in_view(_layout.detail.make_button()), "%s: e o botão Fabricar continua à vista." % where)


## A oficina montada num `SubViewport` do tamanho pedido, com `count` receitas: a primeira escolhida, com o detalhe cheio (uma receita com vários materiais).
func _board(size: Vector2i, count: int) -> void:
	var port: SubViewport = SubViewport.new()
	port.size = size
	add_child_autofree(port)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	port.add_child(_root)
	_layout = Workshop2Layout.new()
	_layout.build(_root)
	_layout.panel.visible = true
	_layout.show_veil(true)
	_layout.chrome.brand.name_label.text = SAMPLE
	_layout.title.text = SAMPLE
	_layout.skill.text = SAMPLE
	_layout.recipes_title.text = SAMPLE
	_layout.detail_title.text = SAMPLE
	_layout.close_button.text = ""
	_layout.pack.text = SAMPLE
	_layout.result.text = SAMPLE
	for index: int in count:
		var data: Workshop2RecipeData = _data(index)
		_layout.add_tile(data.recipe_id).show_recipe(data)
	var shown: Workshop2RecipeData = _data(0)
	for index: int in INPUTS:
		shown.inputs.append(Workshop2RecipeData.Row.new("Material %d" % index, "você tem %d" % index, "metal"))
	_layout.detail.show_recipe(shown, "WorkshopMake_" + shown.recipe_id)
	await _settle()


func _data(index: int) -> Workshop2RecipeData:
	var data: Workshop2RecipeData = Workshop2RecipeData.new()
	data.recipe_id = "recipe_%d" % index
	data.image_id = "item_sword"
	data.title = "Espada %d" % index
	data.produces = "Produz: 1 × Espada"
	data.make_text = "Fabricar"
	data.inputs.append(Workshop2RecipeData.Row.new("Metal 3", "você tem 6", "metal"))
	data.facts.append(Workshop2RecipeData.Row.new("Qualidade", "Comum (30)"))
	data.facts.append(Workshop2RecipeData.Row.new("Tempo", "20 min"))
	data.reason = "Falta 1 de Metal" if index % 3 == 1 else ""
	data.state = Workshop2RecipeData.State.LACKS if index % 3 == 1 else (Workshop2RecipeData.State.LOCKED if index % 3 == 2 else Workshop2RecipeData.State.READY)
	return data


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
