extends GutTest
## O cartão de detalhe do Inventário 2.0 (`Inventory2Card`): o que cada chamada liga e apaga, o papel do estado e da raridade, as linhas na ordem e o botão. Sem janela: a cor vista não é conferida, só a dada ao nó.

const LONGEST_QUALITY: String = "Excelente (100)"
const DURABILITY: String = "100 / 100"
const LONGEST_STATE: String = "Quebrado · na mochila"
const LONGEST_NAME: String = "Armadura pesada"
const FRAMES_TO_SETTLE: int = 3

var _card: Inventory2Card


func before_each() -> void:
	_card = Inventory2Card.new()
	_card.theme = Inventory2Theme.build()
	add_child_autofree(_card)


func test_with_nothing_chosen_only_the_phrase_shows_and_it_is_muted() -> void:
	_fill_everything()
	_card.show_nothing("Escolha um item.")
	assert_eq((_node("Inv2DetailName") as Label).text, "Escolha um item.")
	assert_eq((_node("Inv2DetailName") as Label).theme_type_variation, Inventory2Theme.KEY, "A frase vazia fica apagada, não em destaque.")
	var hidden: Array[String] = _optional_parts()
	hidden.append("Inv2DetailIcon")
	for node_name: String in hidden:
		assert_false(_node(node_name).visible, "%s some." % node_name)


func test_an_entry_shows_the_icon_and_the_name_in_heading_and_nothing_else_until_turned_on() -> void:
	_card.show_entry("item_sword", "Espada")
	assert_true(_node("Inv2DetailIcon").visible)
	assert_eq((_node("Inv2DetailIcon") as Inventory2Icon).icon_id, "item_sword")
	assert_eq((_node("Inv2DetailName") as Label).text, "Espada")
	assert_eq((_node("Inv2DetailName") as Label).theme_type_variation, Inventory2Theme.HEADING, "O nome de uma entrada vai em destaque.")
	for node_name: String in _optional_parts():
		assert_false(_node(node_name).visible, "%s só aparece quando a tela o liga." % node_name)


func test_a_new_entry_clears_what_the_previous_one_had_turned_on() -> void:
	_fill_everything()
	_card.show_entry("bread", "Pão")
	for node_name: String in _optional_parts():
		assert_false(_node(node_name).visible, "%s do item anterior não fica no bem seguinte." % node_name)
	assert_true(_card.action.disabled, "E o botão volta desativado.")
	_card.show_nothing("Escolha um item.")
	assert_eq((_node("Inv2DetailName") as Label).theme_type_variation, Inventory2Theme.KEY)
	_card.show_entry("item_sword", "Espada")
	assert_eq((_node("Inv2DetailName") as Label).theme_type_variation, Inventory2Theme.HEADING, "Escolher de novo devolve o destaque ao nome.")


func test_the_state_is_in_the_accent_text_and_in_the_warning_one_when_broken() -> void:
	_card.show_entry("item_sword", "Espada")
	_card.show_state("Na mochila", false)
	var state: Label = _node("Inv2DetailState") as Label
	assert_true(state.visible)
	assert_eq([state.text, state.theme_type_variation], ["Na mochila", Inventory2Theme.ACCENT_TEXT])
	_card.show_state(LONGEST_STATE, true)
	assert_eq([state.text, state.theme_type_variation], [LONGEST_STATE, Inventory2Theme.WARN], "Quebrada: o estado em vermelho.")
	_card.show_state("Equipado", false)
	assert_eq(state.theme_type_variation, Inventory2Theme.ACCENT_TEXT, "E volta ao destaque normal.")


func test_the_rarity_tints_the_gem_and_writes_the_pill() -> void:
	_card.show_entry("item_sword", "Espada")
	_card.show_rarity("Comum", "common")
	var gem: Inventory2Icon = _node("Inv2DetailGem") as Inventory2Icon
	assert_true(_node("Inv2DetailRarity").visible)
	assert_eq([gem.icon_id, gem.modulate, (_node("Inv2DetailPillText") as Label).text], [Inventory2Icon.GEM, Inventory2Theme.COLOR_RARITY_COMMON, "Comum"])
	_card.show_rarity("Raro", "rare")
	assert_eq([gem.modulate, (_node("Inv2DetailPillText") as Label).text], [Inventory2Theme.COLOR_RARITY_RARE, "Raro"], "A rara no azul, com o nome dela.")
	assert_eq((_node("Inv2DetailPill") as Control).theme_type_variation, Inventory2Theme.PILL, "O nome vai numa pílula.")


func test_a_field_shows_its_key_and_value_and_the_rows_keep_their_order() -> void:
	_card.show_entry("item_sword", "Espada")
	_card.set_field("quality", "Qualidade", "Comum (30)")
	_card.set_field("type", "Tipo", "Arma")
	assert_true(_node("Inv2Field_quality").visible and _node("Inv2Field_type").visible)
	assert_false(_node("Inv2Field_weight").visible, "A linha que ninguém ligou segue apagada.")
	assert_eq((_node("Inv2Field_quality").find_child("Inv2FieldKey", true, false) as Label).text, "Qualidade")
	assert_eq((_node("Inv2Field_quality").find_child("Inv2FieldValue", true, false) as Label).text, "Comum (30)")
	var order: Array[String] = []
	for child: Node in _node("Inv2CardColumn").get_children():
		if String(child.name).begins_with("Inv2Field_"):
			order.append(String(child.name).trim_prefix("Inv2Field_"))
	assert_eq(order, Inventory2Card.FIELDS, "As linhas ficam sempre na ordem do cartão, não na ordem em que foram ligadas.")


func test_the_action_is_the_primary_button_with_its_text_and_can_be_disabled() -> void:
	_card.show_entry("item_sword", "Espada")
	_card.show_action("Equipar", true)
	assert_true(_card.action.visible)
	assert_eq([_card.action.text, _card.action.disabled, _card.action.theme_type_variation], ["Equipar", false, Inventory2Theme.PRIMARY])
	_card.show_action("Desequipar", false)
	assert_eq([_card.action.text, _card.action.disabled], ["Desequipar", true], "Pausado ou quebrada: o botão fica, mas desativado.")


func test_the_longest_texts_fit_the_card_without_widening_it_or_cutting_anything() -> void:
	_fill_everything()
	await _settle()
	assert_lte(_card.get_combined_minimum_size().x, Inventory2Card.WIDTH_PX, "O conteúdo não alarga o cartão: precisa de %s." % _card.get_combined_minimum_size())
	assert_almost_eq(_card.size.x, Inventory2Card.WIDTH_PX, UiProbe.SLACK_PX, "O cartão tem a largura combinada.")
	var controls: Array[Control] = UiProbe.visible_controls(_card)
	assert_gt(controls.size(), 10, "Há o que conferir.")
	assert_eq(UiProbe.cut_texts(controls).size(), 0, "Texto cortado: %s" % "; ".join(UiProbe.cut_texts(controls)))
	assert_eq(UiProbe.overlaps(controls).size(), 0, "Sobreposição: %s" % "; ".join(UiProbe.overlaps(controls)))
	assert_eq(_outside_the_card(controls).size(), 0, "Fora do cartão: %s" % "; ".join(_outside_the_card(controls)))


## Uma peça com tudo ligado, nos textos mais longos que a tela escreve.
func _fill_everything() -> void:
	_card.show_entry("item_armor_heavy", LONGEST_NAME)
	_card.show_state(LONGEST_STATE, true)
	_card.show_rarity("Raro", "rare")
	_card.set_field("type", "Tipo", "Armadura")
	_card.set_field("quality", "Qualidade", LONGEST_QUALITY)
	_card.set_field("durability", "Durabilidade", DURABILITY)
	_card.set_field("quantity", "Quantidade", "99")
	_card.set_field("weight", "Peso", "40")
	_card.show_action("Desequipar", true)


## O que só aparece quando a tela liga: o estado, a raridade, as linhas e o botão.
func _optional_parts() -> Array[String]:
	var parts: Array[String] = ["Inv2DetailState", "Inv2DetailRarity", "Inv2Action"]
	for field: String in Inventory2Card.FIELDS:
		parts.append("Inv2Field_" + field)
	return parts


## Os controles que saem do retângulo do cartão (a janela deste teste é só o viewport mínimo: o que importa é caber no cartão).
func _outside_the_card(controls: Array[Control]) -> Array[String]:
	var problems: Array[String] = []
	var card_rect: Rect2 = UiProbe.screen_rect(_card).grow(UiProbe.SLACK_PX)
	for control: Control in controls:
		if not card_rect.encloses(UiProbe.screen_rect(control)):
			problems.append("%s fora do cartão: %s em %s" % [control.name, UiProbe.screen_rect(control), card_rect])
	return problems


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame


func _node(node_name: String) -> Control:
	return _card.find_child(node_name, true, false) as Control
