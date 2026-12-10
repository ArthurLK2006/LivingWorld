extends GutTest
## O cartão de detalhe do Inventário 2.0 (`Inventory2Card`): o que cada chamada liga e apaga, o papel do estado e da raridade, as linhas na ordem e o botão. Sem janela: a cor vista não é conferida, só a dada ao nó.

const LONGEST_QUALITY: String = "Excelente (100)"
const DURABILITY: String = "100 / 100"
const LONGEST_STATE: String = "Quebrado · na mochila"
const LONGEST_NAME: String = "Armadura pesada"
## Um nome de mais de 46 letras: tem de quebrar em linhas sem alargar o cartão.
const VERY_LONG_NAME: String = "Armadura pesada de placas reforçadas do capitão da guarda real"
const FRAMES_TO_SETTLE: int = 3
## A largura que o cartão tem de caber (px): a da página da direita na janela mínima, escrita aqui de propósito.
const CARD_WIDTH_PX: float = 400.0
## O cartão mais alto que o conteúdo: a folga que o botão do pé empurra para baixo.
const TALL_CARD_PX: float = 600.0
## No cartão cheio há bem mais controles visíveis que isto; se não houver, a conferência não conferiu nada.
const MIN_CONTROLS: int = 10
## As linhas, na ordem em que o cartão as mostra (escrita aqui, não lida de `Inventory2Card.FIELDS`).
const FIELD_ORDER: Array[String] = ["type", "weight", "quality", "durability", "quantity"]
## Os blocos da coluna ao lado da imagem, de cima para baixo: nome, estado, as linhas, a folga que empurra o pé e o pé.
const COLUMN_ORDER: Array[String] = ["Inv2DetailName", "Inv2DetailStateLine", "Inv2Fields", "Inv2CardSpacer", "Inv2CardFoot"]

var _card: Inventory2Card


func before_each() -> void:
	_card = Inventory2Card.new()
	_card.theme = Inventory2Theme.build()
	add_child_autofree(_card)


func test_with_nothing_chosen_only_the_phrase_shows_and_it_is_muted() -> void:
	_fill_everything(LONGEST_NAME)
	_card.show_nothing("Escolha um item.")
	assert_eq([(_node("Inv2DetailName") as Label).text, (_node("Inv2DetailName") as Label).theme_type_variation], ["Escolha um item.", Inventory2Theme.KEY], "A frase vazia fica apagada, não em destaque.")
	for node_name: String in _optional_parts() + ["Inv2DetailIcon"]:
		assert_false(_node(node_name).visible, "%s some." % node_name)


func test_an_entry_shows_the_icon_and_the_name_in_heading_and_nothing_else_the_previous_one_had_turned_on() -> void:
	_fill_everything(LONGEST_NAME)
	_card.show_entry("item_sword", "Espada")
	assert_true(_node("Inv2DetailIcon").visible)
	assert_eq((_node("Inv2DetailIcon") as Inventory2Icon).icon_id, "item_sword")
	assert_eq((_node("Inv2DetailName") as Label).text, "Espada")
	assert_eq((_node("Inv2DetailName") as Label).theme_type_variation, Inventory2Theme.HEADING, "O nome de uma entrada vai em destaque.")
	for node_name: String in _optional_parts():
		assert_false(_node(node_name).visible, "%s só aparece quando a tela o liga: o do item anterior não fica." % node_name)
	assert_true(_card.action.disabled, "E o botão volta desativado.")
	_card.show_nothing("Escolha um item.")
	assert_eq((_node("Inv2DetailName") as Label).theme_type_variation, Inventory2Theme.KEY)
	_card.show_entry("item_sword", "Espada")
	assert_eq((_node("Inv2DetailName") as Label).theme_type_variation, Inventory2Theme.HEADING, "Escolher de novo devolve o destaque ao nome.")


func test_the_state_is_in_the_accent_text_and_in_the_warning_one_when_broken() -> void:
	_card.show_entry("item_sword", "Espada")
	_card.show_state("Na mochila", false)
	var state: Label = _node("Inv2DetailState") as Label
	assert_eq([state.visible, state.text, state.theme_type_variation], [true, "Na mochila", Inventory2Theme.ACCENT_TEXT])
	_card.show_state(LONGEST_STATE, true)
	assert_eq([state.text, state.theme_type_variation], [LONGEST_STATE, Inventory2Theme.WARN], "Quebrada: o estado em vermelho.")
	_card.show_state("Equipado", false)
	assert_eq(state.theme_type_variation, Inventory2Theme.ACCENT_TEXT, "E volta ao destaque normal.")


func test_the_rarity_tints_the_gem_and_writes_the_pill() -> void:
	_card.show_entry("item_sword", "Espada")
	_card.show_rarity("Comum", "common")
	var gem: Inventory2Icon = _node("Inv2DetailGem") as Inventory2Icon
	assert_eq([_node("Inv2DetailRarity").visible, gem.icon_id, gem.modulate, (_node("Inv2DetailPillText") as Label).text], [true, Inventory2Icon.GEM, Inventory2Theme.COLOR_RARITY_COMMON, "Comum"])
	_card.show_rarity("Raro", "rare")
	assert_eq([gem.modulate, (_node("Inv2DetailPillText") as Label).text], [Inventory2Theme.COLOR_RARITY_RARE, "Raro"], "A rara no azul, com o nome dela.")
	assert_eq((_node("Inv2DetailPill") as Control).theme_type_variation, Inventory2Theme.PILL, "O nome vai numa pílula.")


func test_a_field_shows_its_key_and_value_and_the_blocks_and_rows_keep_their_order() -> void:
	_card.show_entry("item_sword", "Espada")
	_card.set_field("quality", "Qualidade", "Comum (30)")
	_card.set_field("type", "Tipo", "Arma")
	assert_eq([_node("Inv2Field_quality").visible, _node("Inv2Field_type").visible, _node("Inv2Field_weight").visible], [true, true, false], "As ligadas aparecem; a que ninguém ligou segue apagada.")
	assert_eq([(_part("quality", "Inv2FieldKey") as Label).text, (_part("quality", "Inv2FieldValue") as Label).text], ["Qualidade", "Comum (30)"])
	var order: Array[String] = []
	for child: Node in _node("Inv2CardColumn").get_children():
		order.append(String(child.name))
	assert_eq(order, COLUMN_ORDER, "Os blocos ficam sempre na ordem do cartão, não na ordem em que foram ligados.")
	var rows: Array[String] = []
	for child: Node in _node("Inv2Fields").get_children():
		rows.append(String(child.name).trim_prefix("Inv2Field_"))
	assert_eq(rows, FIELD_ORDER, "E as linhas também.")


func test_the_action_is_the_primary_button_with_its_text_and_can_be_disabled() -> void:
	_card.show_entry("item_sword", "Espada")
	_card.show_action("Equipar", true)
	assert_eq([_card.action.visible, _card.action.text, _card.action.disabled, _card.action.theme_type_variation], [true, "Equipar", false, Inventory2Theme.PRIMARY])
	_card.show_action("Desequipar", false)
	assert_eq([_card.action.text, _card.action.disabled], ["Desequipar", true], "Pausado ou quebrada: o botão fica, mas desativado.")


func test_the_longest_texts_fit_the_card_without_widening_it_or_cutting_anything() -> void:
	for entry_name: String in [LONGEST_NAME, VERY_LONG_NAME]:
		_fill_everything(entry_name)
		_card.size = Vector2(CARD_WIDTH_PX, 0.0)
		await _settle()
		assert_lte(_card.get_combined_minimum_size().x, CARD_WIDTH_PX, "O conteúdo não alarga o cartão (%s): precisa de %s." % [entry_name, _card.get_combined_minimum_size()])
		assert_almost_eq(_card.size.x, CARD_WIDTH_PX, UiProbe.SLACK_PX, "O cartão tem a largura combinada (%s)." % entry_name)
		var controls: Array[Control] = UiProbe.visible_controls(_card)
		assert_gt(controls.size(), MIN_CONTROLS, "Há o que conferir.")
		var problems: Array[String] = UiProbe.cut_texts(controls) + UiProbe.overlaps(controls) + _outside_the_card(controls)
		assert_eq(problems.size(), 0, "Texto cortado, sobreposição ou fora do cartão (%s): %s" % [entry_name, "; ".join(problems)])


## As linhas e o pé do cartão no lugar: a chave (apagada) encosta na esquerda da linha e o valor (à direita) na borda direita, o nome e o estado começam ao lado da imagem e o botão fica no pé mesmo com o cartão mais alto que o conteúdo.
func test_key_and_value_hug_the_row_edges_the_texts_start_beside_the_picture_and_the_button_sits_at_the_foot() -> void:
	_fill_everything(LONGEST_NAME)
	_card.size = Vector2(CARD_WIDTH_PX, TALL_CARD_PX)
	await _settle()
	for field: String in FIELD_ORDER:
		var row: Rect2 = UiProbe.screen_rect(_node("Inv2Field_" + field))
		assert_almost_eq(UiProbe.screen_rect(_part(field, "Inv2FieldKey")).position.x, row.position.x, UiProbe.SLACK_PX, "%s: a chave encosta na esquerda da linha." % field)
		assert_almost_eq(UiProbe.screen_rect(_part(field, "Inv2FieldValue")).end.x, row.end.x, UiProbe.SLACK_PX, "%s: o valor encosta na direita da linha." % field)
		assert_eq([(_part(field, "Inv2FieldKey") as Label).theme_type_variation, (_part(field, "Inv2FieldValue") as Label).horizontal_alignment], [Inventory2Theme.KEY, HORIZONTAL_ALIGNMENT_RIGHT], "%s: a chave apagada e o valor alinhado à direita." % field)
	assert_eq([(_node("Inv2DetailName") as Label).horizontal_alignment, (_node("Inv2DetailState") as Label).horizontal_alignment, (_node("Inv2DetailPillText") as Label).theme_type_variation], [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_LEFT, Inventory2Theme.SMALL], "O nome e o estado alinhados à esquerda; o nome da raridade, em letra pequena.")
	assert_lte(UiProbe.screen_rect(_node("Inv2DetailIcon")).end.x, UiProbe.screen_rect(_node("Inv2DetailName")).position.x, "A imagem à esquerda do nome.")
	assert_gte(UiProbe.screen_rect(_card.action).position.x, UiProbe.screen_rect(_node("Inv2Compare")).end.x, "O botão à direita da comparação.")
	assert_almost_eq(UiProbe.screen_rect(_card.action).end.y, UiProbe.screen_rect(_card).end.y - Inventory2Theme.MARGIN_PX, UiProbe.SLACK_PX, "O botão fica no pé do cartão.")


## Uma peça com tudo ligado, nos textos mais longos que a tela escreve ("Material processado" é o maior Tipo).
func _fill_everything(entry_name: String) -> void:
	_card.show_entry("item_armor_heavy", entry_name)
	_card.show_state(LONGEST_STATE, true)
	_card.show_rarity("Raro", "rare")
	_card.set_field("type", "Tipo", "Material processado")
	_card.set_field("quality", "Qualidade", LONGEST_QUALITY)
	_card.set_field("durability", "Durab.", DURABILITY)
	_card.set_field("quantity", "Quantidade", "99")
	_card.set_field("weight", "Peso", "40")
	_card.show_comparison("Em relação ao equipado")
	for value: String in ["Qual. +100", "Durab. −100", "Peso +40"]:
		_card.add_comparison(value, Inventory2Theme.COLOR_WARN)
	_card.show_action("Desequipar", true)


## O que só aparece quando a tela liga: o estado, a raridade, as linhas, a comparação e o botão.
func _optional_parts() -> Array[String]:
	var parts: Array[String] = ["Inv2DetailState", "Inv2DetailRarity", "Inv2Compare", "Inv2Action"]
	for field: String in FIELD_ORDER:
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


## Uma parte (a chave ou o valor) de uma linha.
func _part(field: String, part: String) -> Control:
	return _node("Inv2Field_" + field).find_child(part, true, false) as Control


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame


func _node(node_name: String) -> Control:
	return _card.find_child(node_name, true, false) as Control
