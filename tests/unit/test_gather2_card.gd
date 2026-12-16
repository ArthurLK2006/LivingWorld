extends GutTest
## O cartão da coleta (`Gather2Card`): o que ele mostra em cada momento, o botão "Parar" e o aviso de que foi apertado. Sem janela: o desenho em si não é conferido.

const GOOD: String = "wood"
const TITLE: String = "Madeira"
const LEAD: String = "faltam 3 min · rende 4"
const STOCK: String = "No bosque: 12 de 20"
const STOP: String = "Parar"
const RESULT: String = "+4 Madeira"
const CARRYING: String = "Você leva 6 · Peso: 30 de 60"
const SKILL: String = "Coleta: Aprendiz, nível 2, pontos: 30"
const STOPPED_PHRASE: String = "Coleta cancelada."
const PROGRESS: float = 0.4
## A fração que chega e a que a barra mostra: o que passa dos extremos fica no extremo.
const BAR_CASES: Array[Vector2] = [Vector2(1.7, 1.0), Vector2(-0.2, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 0.0)]
const LONG_TITLE: String = "Madeira de carvalho velho cortada no bosque do moinho abandonado"
const LONG_LEAD: String = "faltam 120 min · rende 400 unidades de madeira para a serraria da vila"
const LONG_NOTE: String = "No bosque do moinho abandonado: 1200 de 2000 troncos ainda de pé"


func test_a_collecting_card_shows_the_material_the_bar_the_stock_and_the_stop_button() -> void:
	var card: Gather2Card = _card(Gather2CardData.Moment.COLLECTING)
	var image: Inventory2Icon = card.find_child("Ga2Image", true, false) as Inventory2Icon
	assert_eq([image.icon_id, image.visible], [GOOD, true])
	assert_eq((card.find_child("Ga2Title", true, false) as Label).text, TITLE)
	assert_eq((card.find_child("Ga2Lead", true, false) as Label).text, LEAD)
	var bar: ProgressBar = card.find_child("Ga2Bar", true, false) as ProgressBar
	assert_true(bar.visible)
	assert_almost_eq(bar.value, PROGRESS, 0.001)
	assert_eq(_notes(card), [STOCK])
	assert_eq([card.stop_button().visible, card.stop_button().text, card.stop_button().disabled], [true, STOP, false])


## O botão e a barra só valem enquanto a coleta anda: mesmo com o texto do botão e a fração preenchidos, a entrega não os mostra.
func test_a_delivered_card_shows_the_result_and_no_bar_and_no_stop_button() -> void:
	var card: Gather2Card = _card(Gather2CardData.Moment.DELIVERED)
	assert_eq((card.find_child("Ga2Title", true, false) as Label).text, RESULT)
	assert_eq((card.find_child("Ga2Lead", true, false) as Label).text, CARRYING)
	assert_eq(_notes(card), [SKILL])
	assert_true((card.find_child("Ga2Image", true, false) as Inventory2Icon).visible, "a imagem do material acompanha o resultado")
	assert_false((card.find_child("Ga2Bar", true, false) as ProgressBar).visible)
	assert_false(card.stop_button().visible)


func test_a_stopped_card_shows_only_its_phrase() -> void:
	var data: Gather2CardData = _data(Gather2CardData.Moment.STOPPED)
	data.good_id = ""
	data.title = STOPPED_PHRASE
	data.lead = ""
	data.notes = [] as Array[String]
	var card: Gather2Card = add_child_autofree(Gather2Card.new()) as Gather2Card
	card.show_card(data)
	assert_eq((card.find_child("Ga2Title", true, false) as Label).text, STOPPED_PHRASE)
	for hidden: String in ["Ga2Image", "Ga2Lead", "Ga2Bar"]:
		assert_false((card.find_child(hidden, true, false) as Control).visible, "%s fica escondido" % hidden)
	assert_false(card.stop_button().visible)
	assert_eq(_notes(card), [])


func test_pressing_stop_tells_once() -> void:
	var card: Gather2Card = _card(Gather2CardData.Moment.COLLECTING)
	watch_signals(card)
	card.stop_button().pressed.emit()
	assert_signal_emit_count(card, "stop_pressed", 1)


## O cartão fica por cima do mundo: nada nele pega o mouse nem o foco do teclado, a não ser o botão (que só responde ao botão esquerdo e nunca pega o foco).
func test_nothing_takes_the_mouse_or_the_keyboard_focus_except_the_stop_button_and_only_with_the_left_button() -> void:
	var card: Gather2Card = _card(Gather2CardData.Moment.COLLECTING)
	var controls: Array[Node] = card.find_children("*", "Control", true, false)
	controls.append(card)
	assert_gt(controls.size(), 6, "o cartão tem os nós esperados")
	for node: Node in controls:
		var control: Control = node as Control
		assert_eq(control.focus_mode, Control.FOCUS_NONE, "%s não pega o foco" % control.name)
		if control != card.stop_button():
			assert_eq(control.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s deixa o mouse passar" % control.name)
	assert_eq(card.stop_button().mouse_filter, Control.MOUSE_FILTER_STOP, "o botão pega o clique")
	assert_eq(card.stop_button().button_mask, MOUSE_BUTTON_MASK_LEFT, "o direito é da câmera")


func test_showing_another_card_replaces_the_notes_instead_of_adding() -> void:
	var card: Gather2Card = _card(Gather2CardData.Moment.COLLECTING)
	var other: Gather2CardData = _data(Gather2CardData.Moment.COLLECTING)
	other.notes = ["Na jazida: 3 de 8"] as Array[String]
	card.show_card(other)
	await wait_process_frames(1)
	assert_eq(_notes(card), ["Na jazida: 3 de 8"])
	assert_eq(card.find_child("Ga2Notes", true, false).get_child_count(), 1)


func test_a_card_nobody_filled_yet_has_no_bar_and_no_button() -> void:
	var card: Gather2Card = add_child_autofree(Gather2Card.new()) as Gather2Card
	assert_false((card.find_child("Ga2Bar", true, false) as ProgressBar).visible)
	assert_false(card.stop_button().visible)


func test_the_bar_never_leaves_its_track() -> void:
	var card: Gather2Card = _card(Gather2CardData.Moment.COLLECTING)
	var bar: ProgressBar = card.find_child("Ga2Bar", true, false) as ProgressBar
	for case: Vector2 in BAR_CASES:
		var data: Gather2CardData = _data(Gather2CardData.Moment.COLLECTING)
		data.progress = case.x
		card.show_card(data)
		assert_almost_eq(bar.value, case.y, 0.001, "fração %s" % case.x)


## O cartão tem 236 px (a proposta aprovada) e textos bem mais longos que os de hoje quebram de linha em vez de alargá-lo (sem quebra, o nome e as linhas pediriam bem mais de 400 px).
func test_the_card_is_236_px_wide_and_long_texts_wrap_inside_it() -> void:
	var card: Gather2Card = _card(Gather2CardData.Moment.COLLECTING)
	card.theme = Inventory2Theme.build()
	await wait_process_frames(2)
	assert_eq(card.get_combined_minimum_size().x, 236.0, "a largura da proposta")
	var data: Gather2CardData = _data(Gather2CardData.Moment.COLLECTING)
	data.title = LONG_TITLE
	data.lead = LONG_LEAD
	data.notes = [LONG_NOTE, LONG_NOTE] as Array[String]
	card.show_card(data)
	await wait_process_frames(2)
	assert_eq(card.get_combined_minimum_size().x, 236.0, "o cartão pede %s" % card.get_combined_minimum_size())


func _card(moment: Gather2CardData.Moment) -> Gather2Card:
	var card: Gather2Card = add_child_autofree(Gather2Card.new()) as Gather2Card
	card.show_card(_data(moment))
	return card


## O botão e a fração vêm preenchidos em todos os momentos: quem decide o que aparece é o momento.
func _data(moment: Gather2CardData.Moment) -> Gather2CardData:
	var data: Gather2CardData = Gather2CardData.new()
	data.moment = moment
	data.good_id = GOOD
	data.progress = PROGRESS
	data.stop_text = STOP
	match moment:
		Gather2CardData.Moment.COLLECTING:
			data.title = TITLE
			data.lead = LEAD
			data.notes = [STOCK] as Array[String]
		Gather2CardData.Moment.DELIVERED:
			data.title = RESULT
			data.lead = CARRYING
			data.notes = [SKILL] as Array[String]
		_:
			data.title = STOPPED_PHRASE
	return data


func _notes(card: Gather2Card) -> Array[String]:
	var found: Array[String] = []
	for node: Node in card.find_children("Ga2Note*", "Label", true, false):
		found.append((node as Label).text)
	return found
