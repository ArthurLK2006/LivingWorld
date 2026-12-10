extends GutTest
## O cartão do quadro de receitas da oficina (`Workshop2Card`): o que ele mostra em cada estado, o botão e o aviso de que foi apertado. Sem janela: o desenho em si não é conferido.

const RECIPE: String = "recipe_sword"
const ITEM: String = "item_sword"
const MATERIAL: String = "metal"
const TITLE: String = "Espada"
const MAKE: String = "Fabricar"
const REASON: String = "Faltam 2 de metal"
const LONG_TITLE: String = "Armadura pesada de ferro reforçado com tiras de couro curtido"
const LONG_REASON: String = "Precisa do patamar Profissional em Forja para fabricar esta armadura pesada"
## A largura que cada um dos três cartões tem na janela de 1040 px: menos as bordas e os vãos.
const BOARD_CARD_WIDTH_PX: float = 328.0
## O quadro inteiro: a janela de 1040 px por 568 px da oficina.
const BOARD_SIZE_PX: Vector2 = Vector2(1040.0, 568.0)


func test_a_card_that_can_make_shows_the_recipe_and_an_enabled_button() -> void:
	var card: Workshop2Card = _card(Workshop2CardData.State.READY)
	assert_eq((card.find_child("Wk2Image", true, false) as Inventory2Icon).icon_id, ITEM)
	assert_eq((card.find_child("Wk2Title", true, false) as Label).text, TITLE)
	assert_eq(_texts(card, "Wk2Key"), ["Qualidade", "Metal 3", "Tempo"])
	assert_eq(_texts(card, "Wk2Value*"), ["Comum (30)", "você tem 5", "20 min"])
	var icons: Array[Node] = card.find_children("Wk2RowIcon", "Inventory2Icon", true, false)
	assert_eq(icons.size(), 1, "só o material tem figura")
	assert_eq((icons[0] as Inventory2Icon).icon_id, MATERIAL)
	assert_eq([card.make_button().text, card.make_button().disabled], [MAKE, false])
	assert_false((card.find_child("Wk2Reason", true, false) as Label).visible, "sem motivo quando dá para fabricar")
	assert_eq((card.find_child("Wk2Rows", true, false) as GridContainer).columns, 2, "legenda e valor lado a lado")
	assert_eq((card.find_child("Wk2Title", true, false) as Label).horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER)
	for value: Node in card.find_children("Wk2Value*", "Label", true, false):
		assert_eq((value as Label).horizontal_alignment, HORIZONTAL_ALIGNMENT_RIGHT, "valores à direita")


func test_a_card_that_cannot_make_says_why_and_turns_the_button_off() -> void:
	for state: Workshop2CardData.State in [Workshop2CardData.State.LACKS, Workshop2CardData.State.LOCKED, Workshop2CardData.State.BLOCKED]:
		var card: Workshop2Card = _card(state)
		var reason: Label = card.find_child("Wk2Reason", true, false) as Label
		assert_true(reason.visible, "motivo à vista no estado %d" % state)
		assert_eq(reason.text, REASON)
		assert_true(card.make_button().disabled, "botão apagado no estado %d" % state)
		var is_warning: bool = state == Workshop2CardData.State.LACKS
		assert_eq(reason.theme_type_variation, Inventory2Theme.WARN if is_warning else Inventory2Theme.MUTED, "só a falta de material alerta")


func test_only_the_locked_recipe_has_a_dimmed_image() -> void:
	for state: Workshop2CardData.State in Workshop2CardData.State.values():
		var image: Inventory2Icon = _card(state).find_child("Wk2Image", true, false) as Inventory2Icon
		assert_eq(image.modulate.a < 1.0, state == Workshop2CardData.State.LOCKED, "imagem no estado %d" % state)


func test_pressing_make_tells_which_recipe_it_was() -> void:
	var card: Workshop2Card = _card(Workshop2CardData.State.READY)
	watch_signals(card)
	card.make_button().pressed.emit()
	assert_signal_emitted_with_parameters(card, "make_pressed", [RECIPE])


func test_showing_another_recipe_replaces_the_rows_instead_of_adding() -> void:
	var card: Workshop2Card = _card(Workshop2CardData.State.READY)
	var other: Workshop2CardData = _data(Workshop2CardData.State.READY)
	other.rows = [Workshop2CardData.Row.new("Tempo", "45 min")] as Array[Workshop2CardData.Row]
	card.show_recipe(other)
	await wait_process_frames(1)
	assert_eq(_texts(card, "Wk2Key"), ["Tempo"])
	assert_eq(_texts(card, "Wk2Value*"), ["45 min"])
	assert_eq(card.find_child("Wk2Rows", true, false).get_child_count(), 2, "uma legenda e um valor")


func test_a_card_nobody_filled_yet_cannot_be_pressed() -> void:
	var card: Workshop2Card = add_child_autofree(Workshop2Card.new()) as Workshop2Card
	assert_true(card.make_button().disabled)


## Textos bem mais longos que os de hoje: o nome e o motivo quebram de linha em vez de alargar o cartão (um rótulo sem quebra pediria mais de 600 px aqui).
func test_a_card_with_very_long_texts_still_fits_its_third_of_the_board() -> void:
	var card: Workshop2Card = _card(Workshop2CardData.State.LOCKED)
	card.theme = Inventory2Theme.build()
	var data: Workshop2CardData = _data(Workshop2CardData.State.LOCKED)
	data.title = LONG_TITLE
	data.reason = LONG_REASON
	data.rows = [
		Workshop2CardData.Row.new("Qualidade", "Excelente (100)"),
		Workshop2CardData.Row.new("Metal 12", "você tem 12", MATERIAL),
		Workshop2CardData.Row.new("Tempo", "45 min"),
	] as Array[Workshop2CardData.Row]
	card.show_recipe(data)
	await wait_process_frames(2)
	assert_lte(card.get_combined_minimum_size().x, BOARD_CARD_WIDTH_PX, "o cartão pede %s" % card.get_combined_minimum_size())


## Com estados diferentes lado a lado, o "Fabricar" de todos fica no pé do cartão, na mesma altura (o cartão pronto não tem motivo e não pode subir o botão).
func test_the_make_buttons_line_up_at_the_foot_of_the_board_whatever_the_states() -> void:
	var board: HBoxContainer = add_child_autofree(HBoxContainer.new()) as HBoxContainer
	board.theme = Inventory2Theme.build()
	board.custom_minimum_size = BOARD_SIZE_PX
	board.size = BOARD_SIZE_PX
	var cards: Array[Workshop2Card] = []
	for state: Workshop2CardData.State in [Workshop2CardData.State.READY, Workshop2CardData.State.LACKS, Workshop2CardData.State.LOCKED]:
		var card: Workshop2Card = Workshop2Card.new()
		board.add_child(card)
		card.show_recipe(_data(state))
		cards.append(card)
	await wait_process_frames(2)
	var bottoms: Array[float] = []
	for card: Workshop2Card in cards:
		bottoms.append(card.make_button().get_global_rect().end.y)
	assert_eq(bottoms[0], bottoms[1], "pronto e falta de material: %s" % [bottoms])
	assert_eq(bottoms[1], bottoms[2], "falta de material e travada: %s" % [bottoms])
	assert_gt(bottoms[0], BOARD_SIZE_PX.y * 0.8, "o botão está no pé do quadro, não colado nas linhas")


func _card(state: Workshop2CardData.State) -> Workshop2Card:
	var card: Workshop2Card = add_child_autofree(Workshop2Card.new()) as Workshop2Card
	card.show_recipe(_data(state))
	return card


func _data(state: Workshop2CardData.State) -> Workshop2CardData:
	var data: Workshop2CardData = Workshop2CardData.new()
	data.recipe_id = RECIPE
	data.item_id = ITEM
	data.title = TITLE
	data.make_text = MAKE
	data.state = state
	data.reason = "" if state == Workshop2CardData.State.READY else REASON
	data.rows = [
		Workshop2CardData.Row.new("Qualidade", "Comum (30)"),
		Workshop2CardData.Row.new("Metal 3", "você tem 5", MATERIAL),
		Workshop2CardData.Row.new("Tempo", "20 min"),
	] as Array[Workshop2CardData.Row]
	return data


func _texts(card: Workshop2Card, node_name: String) -> Array[String]:
	var found: Array[String] = []
	for node: Node in card.find_children(node_name, "Label", true, false):
		found.append((node as Label).text)
	return found
