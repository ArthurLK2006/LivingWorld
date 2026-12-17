extends GutTest
## A barra de pedido do mercado no estilo B (`Market2Order`, src/presentation/ui/market2/market2_order.gd): escreve o que o apresentador entrega, apaga o botão quando o pedido não sai, mostra o aviso (em vermelho) ou, sem aviso, a nota de preço (apagada), e avisa o que o jogador faz (o botão, o "Máx." e a quantidade). A quantidade
## escrita pela tela não dispara aviso (a tela já sabe) e fica entre 1 e 99.

var _order: Market2Order


func before_each() -> void:
	_order = Market2Order.new()
	add_child_autofree(_order)
	watch_signals(_order)


func _shown(can_act: bool, warning: String, note: String) -> Market2Presenter.Order:
	var made: Market2Presenter.Order = Market2Presenter.Order.new()
	made.good_id = "bread"
	made.image_id = "bread"
	made.title = "Pão"
	made.average = "média 12 por unidade"
	made.note = note
	made.total = "36"
	made.funds_change = "de 200 para 164"
	made.warning = warning
	made.action_text = "Comprar"
	made.can_act = can_act
	return made


func test_a_new_bar_is_empty_with_the_button_off_and_the_unknown_image() -> void:
	assert_true(_order.action_button().disabled, "Sem pedido, o botão está apagado.")
	assert_eq([_order.title_text(), _order.total_text(), _order.info_text(), _order.art_id()], ["", "", "", Inventory2Icon.UNKNOWN], "Nada escrito ainda.")
	assert_eq(_order.quantity(), MarketLayout.QUANTITY_DEFAULT, "A quantidade começa em 1.")


func test_show_order_writes_every_field_and_the_button_follows_can_act() -> void:
	_order.show_order(_shown(true, "", ""))
	assert_eq([_order.art_id(), _order.title_text(), _order.average_text(), _order.total_text(), _order.funds_text()], ["bread", "Pão", "média 12 por unidade", "36", "de 200 para 164"], "Tudo o que o apresentador entregou.")
	assert_eq(_order.action_button().text, "Comprar")
	assert_false(_order.action_button().disabled, "Pedido que sai: o botão está ligado.")
	_order.show_order(_shown(false, "", ""))
	assert_true(_order.action_button().disabled, "Pedido que não sai: o botão apaga.")


func test_the_info_line_shows_the_warning_in_red_or_else_the_price_note_muted() -> void:
	_order.show_order(_shown(false, "Dinheiro insuficiente.", "Comprar mais sobe o preço médio."))
	assert_eq([_order.info_text(), _order.info_variation()], ["Dinheiro insuficiente.", Inventory2Theme.WARN], "Com aviso, só o aviso, em vermelho: a frase vem escrita, a cor só reforça.")
	_order.show_order(_shown(true, "", "Comprar mais sobe o preço médio."))
	assert_eq([_order.info_text(), _order.info_variation()], ["Comprar mais sobe o preço médio.", Inventory2Theme.MUTED], "Sem aviso, a nota de preço, apagada.")
	_order.show_order(_shown(true, "", ""))
	assert_eq(_order.info_text(), "", "Sem aviso nem nota, a linha fica vazia.")


func test_the_button_the_max_and_the_quantity_tell_what_the_player_did() -> void:
	_order.action_button().pressed.emit()
	_order.max_button().pressed.emit()
	assert_signal_emit_count(_order, "action_pressed", 1)
	assert_signal_emit_count(_order, "max_pressed", 1)
	_order.quantity_box().value = 5
	assert_signal_emitted_with_parameters(_order, "quantity_changed", [5])
	assert_eq(_order.quantity(), 5)


func test_set_quantity_clamps_between_one_and_ninety_nine_and_stays_silent() -> void:
	_order.set_quantity(7)
	assert_eq(_order.quantity(), 7)
	_order.set_quantity(0)
	assert_eq(_order.quantity(), MarketLayout.QUANTITY_MIN, "Abaixo de 1 vira 1.")
	_order.set_quantity(500)
	assert_eq(_order.quantity(), MarketLayout.QUANTITY_MAX, "Acima de 99 vira 99.")
	assert_signal_not_emitted(_order, "quantity_changed")


func test_name_fields_writes_the_captions() -> void:
	_order.name_fields("Quantidade", "Máx.", "Total", "Seu dinheiro")
	assert_eq(_order.max_button().text, "Máx.")
	var captions: Array[String] = []
	for caption_name: String in ["Mk2OrderQuantityCaption", "Mk2OrderTotalCaption", "Mk2OrderFundsCaption"]:
		captions.append((_order.find_child(caption_name, true, false) as Label).text)
	assert_eq(captions, ["Quantidade", "Total", "Seu dinheiro"] as Array[String], "Os rótulos fixos dos três campos.")
