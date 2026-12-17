extends GutTest
## O detalhe da receita da oficina B (`Workshop2Detail`) e a faixa do andamento (`Workshop2Strip`): o que cada um escreve, quando o botão liga, o aviso na cor certa, o botão sempre à vista mesmo com muitos materiais (o texto rola) e os cliques de verdade. Dados montados à mão.

const MAKE_NAME: String = "WorkshopMake_forge_sword"
const PANEL: Vector2i = Vector2i(440, 300)
const MANY: int = 12


func test_a_new_detail_has_the_button_off_until_a_recipe_is_shown() -> void:
	var detail: Workshop2Detail = _detail()
	assert_true(detail.make_button().disabled, "sem receita escolhida não há o que fabricar")
	assert_eq(detail.make_button().text, "", "e o botão não carrega texto de ninguém")


func test_the_detail_writes_the_picture_what_it_makes_the_material_and_the_facts() -> void:
	var detail: Workshop2Detail = _detail()
	detail.show_recipe(_data(), MAKE_NAME)
	assert_eq((detail.find_child("Wk2PortraitIcon", true, false) as Inventory2Icon).icon_id, "item_sword", "a imagem oficial")
	assert_eq(_text(detail, "Wk2Produces"), "Produz: 1 × Espada")
	assert_eq(_text(detail, "Wk2Input_0Caption"), "Metal 3")
	assert_eq(_text(detail, "Wk2Input_0Value"), "você tem 6")
	assert_eq((detail.find_child("Wk2Input_0Icon", true, false) as Inventory2Icon).icon_id, "metal", "a figura do material")
	assert_eq([_text(detail, "Wk2Fact_0Caption"), _text(detail, "Wk2Fact_0Value"), _text(detail, "Wk2Fact_1Value")], ["Qualidade", "Comum (30)", "20 min"])
	assert_not_null(detail.find_child("Wk2Fact_0Leader", true, false), "o pontilhado entre a legenda e o valor")


func test_the_button_turns_on_only_for_a_ready_recipe_and_carries_the_recipes_name() -> void:
	var detail: Workshop2Detail = _detail()
	for value: int in Workshop2RecipeData.State.values():
		var state: Workshop2RecipeData.State = value as Workshop2RecipeData.State
		detail.show_recipe(_data(state), MAKE_NAME)
		assert_eq(detail.make_button().disabled, state != Workshop2RecipeData.State.READY, "estado %d" % value)
	assert_eq(detail.make_button().name, MAKE_NAME, "o botão leva o nome da receita, como o da tela de hoje")
	assert_eq(detail.make_button().text, "Fabricar")


func test_the_reason_is_a_warning_for_lacks_and_locked_and_quiet_otherwise() -> void:
	var detail: Workshop2Detail = _detail()
	var reason: Label = detail.find_child("Wk2Reason", true, false) as Label
	var seen: Array = []
	for value: int in Workshop2RecipeData.State.values():
		detail.show_recipe(_data(value as Workshop2RecipeData.State, "Por quê"), MAKE_NAME)
		seen.append(reason.theme_type_variation)
	assert_eq(seen, [Inventory2Theme.MUTED, Inventory2Theme.WARN, Inventory2Theme.WARN, Inventory2Theme.MUTED], "pronta, falta, travada, ocupada")
	detail.show_recipe(_data(Workshop2RecipeData.State.READY), MAKE_NAME)
	assert_false(reason.visible, "sem motivo, a linha some")


func test_a_missing_material_paints_its_value_and_a_full_one_does_not() -> void:
	var detail: Workshop2Detail = _detail()
	var data: Workshop2RecipeData = _data()
	data.inputs[0].is_lacking = true
	detail.show_recipe(data, MAKE_NAME)
	var value: Label = detail.find_child("Wk2Input_0Value", true, false) as Label
	assert_eq(value.get_theme_color(&"font_color"), Inventory2Theme.COLOR_WARN, "o que falta fica em aviso")
	data.inputs[0].is_lacking = false
	detail.show_recipe(data, MAKE_NAME)
	value = detail.find_child("Wk2Input_0Value", true, false) as Label
	assert_ne(value.get_theme_color(&"font_color"), Inventory2Theme.COLOR_WARN, "com o bastante, volta ao normal")


func test_writing_again_replaces_the_rows_without_leftovers_or_renamed_nodes() -> void:
	var detail: Workshop2Detail = _detail()
	var data: Workshop2RecipeData = _data()
	detail.show_recipe(data, MAKE_NAME)
	detail.show_recipe(data, MAKE_NAME)
	await get_tree().process_frame
	assert_eq((detail.find_child("Wk2Inputs", true, false) as Control).get_child_count(), 1, "uma linha de material, não duas")
	assert_eq((detail.find_child("Wk2Facts", true, false) as Control).get_child_count(), 2, "duas de dado")
	assert_not_null(detail.find_child("Wk2Input_0", true, false), "o nome é o combinado, sem o arroba do Godot")


func test_with_many_materials_the_text_scrolls_and_the_button_stays_in_view() -> void:
	var detail: Workshop2Detail = _detail()
	var data: Workshop2RecipeData = _data()
	for index: int in MANY:
		data.inputs.append(Workshop2RecipeData.Row.new("Material %d" % index, "você tem %d" % index, "metal"))
	detail.show_recipe(data, MAKE_NAME)
	await _settle()
	var scroll: ScrollContainer = detail.find_child("Wk2DetailScroll", true, false) as ScrollContainer
	assert_gt(scroll.get_v_scroll_bar().max_value, scroll.size.y, "o conteúdo passa da altura: a rolagem existe")
	assert_true(UiProbe.is_fully_in_view(detail.make_button()), "e o botão Fabricar continua inteiro à vista")
	var outside: Array[String] = UiProbe.outside_window(UiProbe.visible_controls(detail))
	assert_eq(outside.size(), 0, "nada sai da página: %s" % "; ".join(outside))


func test_clear_empties_the_detail_and_turns_the_button_off() -> void:
	var detail: Workshop2Detail = _detail()
	detail.show_recipe(_data(), MAKE_NAME)
	detail.clear()
	assert_eq([_text(detail, "Wk2Produces"), detail.make_button().disabled], ["", true], "nada de número velho")
	assert_eq((detail.find_child("Wk2Inputs", true, false) as Control).get_child_count(), 0)


func test_a_real_click_on_make_is_heard_once() -> void:
	var detail: Workshop2Detail = _detail()
	detail.show_recipe(_data(), MAKE_NAME)
	await _settle()
	watch_signals(detail)
	UiProbe.click(detail.make_button())
	await _settle()
	assert_signal_emit_count(detail, "make_pressed", 1)


func test_the_strip_is_hidden_until_told_and_finish_shows_only_when_ready() -> void:
	var strip: Workshop2Strip = add_child_autofree(Workshop2Strip.new()) as Workshop2Strip
	strip.theme = Inventory2ThemeB.build()
	assert_false(strip.visible, "só existe com uma fabricação em curso")
	strip.name_buttons("Cancelar", "Concluir")
	strip.show_actions(false, true, "Cancelar não gasta o material.")
	assert_eq([strip.finish_button.visible, strip.cancel_button.disabled, strip.note.visible, strip.note.text], [false, false, true, "Cancelar não gasta o material."])
	strip.show_actions(true, true, "")
	assert_eq([strip.finish_button.visible, strip.note.visible], [true, false], "pronta: Concluir aparece e o aviso some")
	strip.show_actions(true, false, "")
	assert_eq([strip.finish_button.disabled, strip.cancel_button.disabled], [true, true], "jogo pausado apaga os dois")
	assert_eq([strip.cancel_button.text, strip.finish_button.text], ["Cancelar", "Concluir"])


func test_the_strip_buttons_say_what_was_pressed() -> void:
	var strip: Workshop2Strip = add_child_autofree(Workshop2Strip.new()) as Workshop2Strip
	strip.theme = Inventory2ThemeB.build()
	strip.visible = true
	strip.show_actions(true, true, "")
	watch_signals(strip)
	strip.cancel_button.pressed.emit()
	strip.finish_button.pressed.emit()
	assert_signal_emit_count(strip, "cancel_pressed", 1)
	assert_signal_emit_count(strip, "finish_pressed", 1)


func _detail() -> Workshop2Detail:
	var port: SubViewport = SubViewport.new()
	port.size = PANEL
	add_child_autofree(port)
	var root: Control = Control.new()
	root.theme = Inventory2ThemeB.build()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	port.add_child(root)
	var detail: Workshop2Detail = Workshop2Detail.new()
	root.add_child(detail)
	detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return detail


func _data(state: Workshop2RecipeData.State = Workshop2RecipeData.State.READY, reason: String = "") -> Workshop2RecipeData:
	var data: Workshop2RecipeData = Workshop2RecipeData.new()
	data.recipe_id = "forge_sword"
	data.image_id = "item_sword"
	data.title = "Espada"
	data.produces = "Produz: 1 × Espada"
	data.make_text = "Fabricar"
	data.inputs.append(Workshop2RecipeData.Row.new("Metal 3", "você tem 6", "metal"))
	data.facts.append(Workshop2RecipeData.Row.new("Qualidade", "Comum (30)"))
	data.facts.append(Workshop2RecipeData.Row.new("Tempo", "20 min"))
	data.state = state
	data.reason = reason
	return data


func _text(detail: Node, node_name: String) -> String:
	return (detail.find_child(node_name, true, false) as Label).text


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
