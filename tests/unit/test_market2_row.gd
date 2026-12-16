extends GutTest
## Uma linha das listas do mercado no estilo B (`Market2Row`, src/presentation/ui/market2/market2_row.gd): botão de alternar no desenho das linhas do livro-razão, com a imagem do bem, o nome e dois valores que o apresentador entrega prontos; o segundo valor muda de tom (normal, apagado, aviso) e a linha de dentro deixa o mouse passar,
## para a linha inteira ser o botão.

func _cells(tone: Market2Presenter.Tone) -> Market2Presenter.Cells:
	var cells: Market2Presenter.Cells = Market2Presenter.Cells.new()
	cells.good_id = "bread"
	cells.image_id = "bread"
	cells.title = "Pão"
	cells.first = "10"
	cells.second = "30"
	cells.second_tone = tone
	return cells


func _row() -> Market2Row:
	var row: Market2Row = Market2Row.new()
	add_child_autofree(row)
	return row


func test_a_row_is_a_toggle_button_in_the_ledger_row_style_with_its_fixed_height() -> void:
	var row: Market2Row = _row()
	assert_true(row.toggle_mode, "A linha escolhida fica apertada.")
	assert_eq(row.theme_type_variation, Inventory2Theme.ROW, "O desenho das linhas do livro-razão.")
	assert_eq(row.custom_minimum_size.y, Market2Row.HEIGHT_PX, "A altura fixa: a lista não cresce com o texto.")


func test_show_cells_writes_the_image_the_name_and_the_two_values() -> void:
	var row: Market2Row = _row()
	row.show_cells(_cells(Market2Presenter.Tone.NORMAL))
	assert_eq([row.good_id, row.art_id(), row.title_text(), row.first_text(), row.second_text()], ["bread", "bread", "Pão", "10", "30"], "A imagem é a do bem, nunca um símbolo.")


func test_the_tone_of_the_second_value_picks_the_text_style() -> void:
	var row: Market2Row = _row()
	var expected: Dictionary[Market2Presenter.Tone, StringName] = {
		Market2Presenter.Tone.NORMAL: Inventory2Theme.SMALL,
		Market2Presenter.Tone.MUTED: Inventory2Theme.MUTED,
		Market2Presenter.Tone.WARN: Inventory2Theme.WARN_SMALL,
	}
	for tone: Market2Presenter.Tone in expected:
		row.show_cells(_cells(tone))
		assert_eq(row.second_variation(), expected[tone], "O tom %s." % tone)


func test_the_inner_line_lets_the_mouse_through_so_the_whole_row_is_the_button() -> void:
	var row: Market2Row = _row()
	var line: Control = row.find_child("Mk2RowLine", true, false) as Control
	assert_not_null(line)
	assert_eq(line.mouse_filter, Control.MOUSE_FILTER_IGNORE, "O clique em qualquer ponto da linha chega ao botão.")


func test_a_row_has_no_image_of_its_own_until_it_is_written() -> void:
	var row: Market2Row = _row()
	assert_eq(row.art_id(), Inventory2Icon.UNKNOWN, "Sem dado, o marcador de imagem desconhecida.")
