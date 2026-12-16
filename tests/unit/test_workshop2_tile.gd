extends GutTest
## A casa da receita da oficina B (`Workshop2Tile`): a imagem oficial e o nome, o esmaecimento de quem falta material ou está travada, a marca do canto (cadeado, pronta) e a casa apertada da receita escolhida. Dados montados à mão: a leitura da ponte é do teste do apresentador.

const IMAGE: String = "item_sword"
const NAME: String = "Espada"


func test_a_ready_recipe_shows_its_picture_and_name_at_full_strength_without_a_mark() -> void:
	var tile: Workshop2Tile = _tile(Workshop2RecipeData.State.READY)
	assert_eq(tile.art_id(), IMAGE, "a imagem oficial do que é feito")
	assert_eq(_caption(tile).text, NAME)
	assert_eq(_art(tile).modulate.a, 1.0, "nada esmaecido")
	assert_eq(tile.badge_id(), "", "nenhuma marca")


func test_a_recipe_that_lacks_material_is_dimmed_but_stays_pickable() -> void:
	var tile: Workshop2Tile = _tile(Workshop2RecipeData.State.LACKS)
	assert_almost_eq(_art(tile).modulate.a, Workshop2Tile.LACKS_ALPHA, 0.001, "esmaecida")
	assert_false(tile.disabled, "é por ela que o jogador lê o que falta")
	assert_eq(tile.badge_id(), "", "sem marca")


func test_a_locked_recipe_is_dimmer_has_the_padlock_and_stays_pickable() -> void:
	var tile: Workshop2Tile = _tile(Workshop2RecipeData.State.LOCKED)
	assert_almost_eq(_art(tile).modulate.a, Workshop2Tile.LOCKED_ALPHA, 0.001)
	assert_lt(Workshop2Tile.LOCKED_ALPHA, Workshop2Tile.LACKS_ALPHA, "a travada some mais que a que só falta material")
	assert_eq(tile.badge_id(), Inventory2Icon.LOCK, "o cadeado")
	assert_false(tile.disabled, "dá para escolher e ler o patamar que a destrava")


func test_the_recipe_being_finished_carries_the_ready_mark_and_it_goes_away_with_the_data() -> void:
	var tile: Workshop2Tile = _tile(Workshop2RecipeData.State.BLOCKED, true)
	assert_eq(tile.badge_id(), Inventory2Icon.EQUIPPED, "pronta para concluir")
	var again: Workshop2RecipeData = _data(Workshop2RecipeData.State.READY)
	tile.show_recipe(again)
	assert_eq([tile.badge_id(), _art(tile).modulate.a], ["", 1.0], "a casa é reescrita por inteiro")


func test_a_busy_forge_does_not_dim_or_mark_the_recipes_it_is_not_making() -> void:
	var tile: Workshop2Tile = _tile(Workshop2RecipeData.State.BLOCKED)
	assert_eq([tile.badge_id(), _art(tile).modulate.a], ["", 1.0], "a espera da forja não é falta nem trava")


func test_the_chosen_tile_is_the_pressed_one_and_the_press_is_silent() -> void:
	var tile: Workshop2Tile = _tile(Workshop2RecipeData.State.READY)
	watch_signals(tile)
	tile.set_pressed_no_signal(true)
	assert_true(tile.button_pressed, "apertada = escolhida")
	assert_signal_not_emitted(tile, "pressed", "escolher por código não é um clique")
	assert_eq(tile.theme_type_variation, Inventory2Theme.TILE, "a mesma casa do inventário")


func test_the_tile_keeps_its_size_and_two_lines_for_the_name() -> void:
	var tile: Workshop2Tile = _tile(Workshop2RecipeData.State.READY)
	assert_eq(tile.custom_minimum_size, Workshop2Tile.SIZE_PX)
	assert_eq(_caption(tile).max_lines_visible, Workshop2Tile.NAME_LINES, "o nome comprido não empurra a casa")
	assert_true(_caption(tile).clip_text, "sem isso o rótulo com quebra mede a altura na largura zero")


func _tile(state: Workshop2RecipeData.State, is_done: bool = false) -> Workshop2Tile:
	var tile: Workshop2Tile = add_child_autofree(Workshop2Tile.new()) as Workshop2Tile
	tile.theme = Inventory2ThemeB.build()
	var data: Workshop2RecipeData = _data(state)
	data.is_done = is_done
	tile.show_recipe(data)
	return tile


func _data(state: Workshop2RecipeData.State) -> Workshop2RecipeData:
	var data: Workshop2RecipeData = Workshop2RecipeData.new()
	data.recipe_id = "forge_sword"
	data.image_id = IMAGE
	data.title = NAME
	data.state = state
	return data


func _art(tile: Workshop2Tile) -> Inventory2Icon:
	return tile.find_child("Wk2TileArt", true, false) as Inventory2Icon


func _caption(tile: Workshop2Tile) -> Label:
	return tile.find_child("Wk2TileName", true, false) as Label
