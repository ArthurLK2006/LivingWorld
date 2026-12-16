extends GutTest
## A tela de mercado B montada (`Market2Layout`, src/presentation/ui/market2/market2_layout.gd) com os textos de verdade e os números mais largos: hoje o mercado vende 10 bens; o teste P63 da Economia já pensa em 21; 40 é o exagero. A janela cabe inteira na tela a 1152 x 648 e a 900 x 570, nada sai dela, nenhum texto se corta nem se sobrepõe,
## a barra de pedido e o pé ficam à vista, as duas listas rolam por dentro da página (e as colunas continuam sob os títulos, com ou sem a barra de rolagem) e a ordem do Tab segue a do MERCADO_2: abas, lista da esquerda, lista da direita, quantidade, "Máx.", o botão do pedido e o fechar.

const SIZES: Array[Vector2i] = [Vector2i(1152, 648), Vector2i(900, 570)]
const TODAY: int = 10
const P63: int = 21
const MANY: int = 40
const CARRIED: int = 6
const GOODS: Array[String] = ["grain", "flour", "bread", "wood", "plank", "ore", "metal", "tool", "wool", "fabric"]
const WIDE: int = 999999

var _texts: UiText
var _root: Control
var _layout: Market2Layout


func before_all() -> void:
	_texts = UiText.from_file(UiText.DEFAULT_PATH).texts


func _t(key: String, values: Dictionary = {}) -> String:
	return _texts.get_text(key, values)


func test_the_window_keeps_the_rectangle_of_the_b_style_and_the_veil_covers_the_screen() -> void:
	for size: Vector2i in SIZES:
		await _board(size, TODAY, CARRIED)
		assert_eq(UiProbe.screen_rect(_layout.panel), Inventory2Window.rect_for(Vector2(size)), "A janela a %s é a do estilo B." % size)
		assert_eq(UiProbe.screen_rect(_layout.chrome.back), Rect2(Vector2.ZERO, Vector2(size)), "O véu cobre a tela.")


func test_with_today_p63_and_many_goods_nothing_leaves_the_window_is_cut_or_overlaps() -> void:
	for size: Vector2i in SIZES:
		for goods: int in [TODAY, P63, MANY]:
			for carried: int in [0, CARRIED, goods]:
				await _board(size, goods, carried)
				var where: String = "%d bens, %d levados, a %s" % [goods, carried, size]
				var controls: Array[Control] = UiProbe.visible_controls(_root)
				var outside: Array[String] = UiProbe.outside_window(controls)
				assert_eq(outside.size(), 0, "%s: nada sai da tela: %s" % [where, "; ".join(outside)])
				var cut: Array[String] = UiProbe.cut_texts(controls)
				assert_eq(cut.size(), 0, "%s: nenhum texto cortado: %s" % [where, "; ".join(cut)])
				var over: Array[String] = UiProbe.overlaps(controls)
				assert_eq(over.size(), 0, "%s: nada se sobrepõe: %s" % [where, "; ".join(over)])


func test_the_order_bar_and_the_foot_stay_in_view_whatever_the_size_of_the_lists() -> void:
	for size: Vector2i in SIZES:
		for goods: int in [TODAY, MANY]:
			await _board(size, goods, CARRIED)
			var where: String = "%d bens a %s" % [goods, size]
			for control: Control in [_layout.order.action_button(), _layout.order.quantity_box(), _layout.order.max_button(), _layout.close_button, _layout.result]:
				assert_true(UiProbe.is_fully_in_view(control), "%s: %s está inteiro à vista." % [where, control.name])
			assert_true(UiProbe.screen_rect(_layout.order).position.y >= UiProbe.screen_rect(_layout.sells_scroll).end.y - 0.5, "%s: a barra de pedido fica abaixo das listas." % where)


func test_the_lists_scroll_inside_their_pages_and_every_row_can_be_reached() -> void:
	for size: Vector2i in SIZES:
		await _board(size, MANY, MANY)
		var pairs: Array[Array] = [[_layout.sells_scroll, _layout.sells_list], [_layout.carry_scroll, _layout.carry_list]]
		for pair: Array in pairs:
			var scroll: ScrollContainer = pair[0]
			var rows: Container = pair[1]
			assert_gt(scroll.get_v_scroll_bar().max_value, scroll.size.y, "%s: com %d bens a lista passa da página: rola." % [size, MANY])
			assert_false(scroll.get_h_scroll_bar().visible, "%s: e nunca rola de lado." % size)
			var last: Control = rows.get_child(MANY - 1) as Control
			assert_false(UiProbe.is_fully_in_view(last), "%s: a última linha começa fora da vista." % size)
			scroll.ensure_control_visible(last)
			await _settle()
			assert_true(UiProbe.is_fully_in_view(last), "%s: rolando, a última linha chega." % size)
		assert_true(UiProbe.is_fully_in_view(_layout.order.action_button()), "%s: o botão do pedido não saiu do lugar." % size)


func test_the_column_heads_stay_over_the_columns_of_the_rows_with_or_without_the_scrollbar() -> void:
	for goods: int in [3, MANY]:
		await _board(SIZES[0], goods, goods)
		for page: Array in [[_layout.sells_heads, _layout.sells_list], [_layout.carry_heads, _layout.carry_list]]:
			var heads: Array[Label] = page[0]
			var row: Control = (page[1] as Container).get_child(0) as Control
			for index: int in [1, 2]:
				var cell: Control = row.find_child("Mk2RowFirst" if index == 1 else "Mk2RowSecond", true, false) as Control
				assert_almost_eq(UiProbe.screen_rect(heads[index]).end.x, UiProbe.screen_rect(cell).end.x, 1.5, "%d bens: o título %d fica sobre a coluna dele." % [goods, index])


func test_the_tab_order_goes_tabs_left_list_right_list_quantity_max_action_close_and_clears() -> void:
	await _board(SIZES[0], TODAY, CARRIED)
	var sells: Control = _layout.sells_list.get_child(0) as Control
	var carry: Control = _layout.carry_list.get_child(0) as Control
	var edit: LineEdit = _layout.order.quantity_box().get_line_edit()
	_layout.wire_tab_order(sells, carry)
	assert_eq(_layout.sale_tab.get_node(_layout.sale_tab.focus_next), sells, "A última aba leva à lista da esquerda.")
	for row: Node in _layout.sells_list.get_children():
		assert_eq((row as Control).get_node((row as Control).focus_next), carry, "De qualquer linha da esquerda, Tab vai à lista da direita.")
		assert_eq((row as Control).get_node((row as Control).focus_previous), _layout.sale_tab, "E Shift+Tab volta às abas.")
	for row: Node in _layout.carry_list.get_children():
		assert_eq((row as Control).get_node((row as Control).focus_next), edit, "Da direita, Tab vai à quantidade.")
		assert_eq((row as Control).get_node((row as Control).focus_previous), sells, "E Shift+Tab volta à esquerda.")
	assert_eq(edit.get_node(edit.focus_previous), carry, "A quantidade volta à lista da direita.")
	var action: Button = _layout.order.action_button()
	assert_eq(action.get_node(action.focus_next), _layout.close_button, "Depois do botão do pedido, o fechar.")
	assert_eq(_layout.close_button.get_node(_layout.close_button.focus_next), _layout.market_tab, "E do fechar, de volta às abas.")
	assert_eq(_layout.market_tab.get_node(_layout.market_tab.focus_previous), _layout.close_button, "Shift+Tab da primeira aba vai ao fechar.")
	var max_button: Button = _layout.order.max_button()
	assert_eq(edit.get_node(edit.focus_next), max_button, "Depois da quantidade, o Máx.")
	assert_eq(max_button.get_node(max_button.focus_previous), edit, "E Shift+Tab do Máx. volta à quantidade.")
	assert_eq(max_button.get_node(max_button.focus_next), action, "Depois do Máx., o botão do pedido.")
	assert_eq(action.get_node(action.focus_previous), max_button, "E Shift+Tab do botão volta ao Máx.")
	action.disabled = false
	assert_eq([sells.find_next_valid_focus(), carry.find_next_valid_focus(), edit.find_next_valid_focus(), max_button.find_next_valid_focus(), action.find_next_valid_focus(), _layout.close_button.find_next_valid_focus()], [carry, edit, max_button, action, _layout.close_button, _layout.market_tab], "O Godot de fato anda a cadeia: esquerda, direita, quantidade, Máx., botão, fechar, abas.")
	assert_eq([carry.find_prev_valid_focus(), edit.find_prev_valid_focus(), max_button.find_prev_valid_focus(), action.find_prev_valid_focus()], [sells, carry, edit, max_button], "E de volta.")
	_layout.wire_tab_order(sells, null)
	assert_eq((sells as Control).get_node(sells.focus_next), edit, "Sem nada para vender, a esquerda leva direto à quantidade.")
	assert_eq(edit.get_node(edit.focus_previous), sells, "E a quantidade volta à esquerda.")
	_layout.clear_tab_order()
	for control: Control in [_layout.sale_tab, _layout.close_button, _layout.market_tab, max_button, action, edit, sells, carry]:
		assert_eq([control.focus_next, control.focus_previous], [NodePath(), NodePath()], "%s volta à ordem natural." % control.name)


func test_the_old_pages_have_their_own_hidden_box_below_the_order_bar() -> void:
	await _board(SIZES[0], TODAY, CARRIED)
	assert_false(_layout.legacy.visible, "A caixa das páginas antigas só aparece nas outras abas.")
	assert_eq(_layout.column.get_parent().get_parent(), _layout.legacy, "A coluna das páginas de contratos e de venda fica dentro dela.")
	assert_eq(_layout.market_page, [_layout.chrome.body, _layout.order] as Array[Control], "A página do mercado é o corpo e a barra de pedido.")


## Uma tela montada no tamanho dado, com `goods` linhas na lista da esquerda e `carried` na da direita, os textos de verdade e os números mais largos.
func _board(size: Vector2i, goods: int, carried: int) -> void:
	var port: SubViewport = SubViewport.new()
	port.size = size
	add_child_autofree(port)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	port.add_child(_root)
	_layout = Market2Layout.new()
	_layout.build(_root)
	_write_texts()
	for index: int in goods:
		var good: String = GOODS[index % GOODS.size()]
		var sells: Market2Presenter.Cells = _cells(good, str(WIDE), _t("ui.market.shortage", {"stock": 9999}), Market2Presenter.Tone.WARN)
		_layout.add_row(Market2Model.SIDE_BUY, "%s_%d" % [good, index]).show_cells(sells)
	for index: int in carried:
		var good: String = GOODS[index % GOODS.size()]
		var carry: Market2Presenter.Cells = _cells(good, "9999", _t("ui.market.not_buying"), Market2Presenter.Tone.MUTED)
		_layout.add_row(Market2Model.SIDE_SELL, "%s_%d" % [good, index]).show_cells(carry)
	_layout.nothing.visible = carried == 0
	await _settle()


func _write_texts() -> void:
	_layout.title.text = _t("ui.market.title_of", {"settlement": _t("settlement.test_settlement_a.name")})
	_layout.funds.text = str(WIDE)
	_layout.market_tab.text = _t("ui.contracts.tab_market")
	_layout.contracts_tab.text = _t("ui.contracts.tab_contracts")
	_layout.sale_tab.text = _t("ui.market.tab_sale")
	_layout.sells_title.text = _t("ui.market.page_sells")
	_layout.carry_title.text = _t("ui.market.page_carry")
	var sells: Array[String] = ["ui.market.column_name", "ui.market.column_pay", "ui.market.column_stock"]
	var carry: Array[String] = ["ui.market.column_name", "ui.market.column_owned", "ui.market.column_receive"]
	for index: int in 3:
		_layout.sells_heads[index].text = _t(sells[index])
		_layout.carry_heads[index].text = _t(carry[index])
	_layout.cash.text = _t("ui.market.merchant_cash", {"cash": WIDE})
	_layout.weight.text = _t("ui.market.weight", {"weight": 9999, "capacity": 9999})
	_layout.nothing.text = _t("ui.market.nothing_to_sell")
	_layout.result.text = "%s %s" % [_t("economy.trade.bought"), _t("ui.market.total", {"total": WIDE})]
	_layout.order.name_fields(_t("ui.market.quantity_prefix"), _t("ui.market.max"), _t("ui.market.order_total"), _t("ui.market.order_funds"))
	var order: Market2Presenter.Order = Market2Presenter.Order.new()
	order.good_id = GOODS[0]
	order.image_id = GOODS[0]
	order.title = _longest_good_name()
	order.average = _t("ui.market.average", {"average": 9999})
	order.total = str(WIDE)
	order.funds_change = _t("ui.market.funds_change", {"before": WIDE, "after": WIDE})
	order.warning = _longest_warning()
	order.action_text = _t("ui.market.sell")
	order.can_act = false
	_layout.order.show_order(order)


func _cells(good: String, first: String, second: String, tone: Market2Presenter.Tone) -> Market2Presenter.Cells:
	var cells: Market2Presenter.Cells = Market2Presenter.Cells.new()
	cells.good_id = good
	cells.image_id = good
	cells.title = _longest_good_name()
	cells.first = first
	cells.second = second
	cells.second_tone = tone
	return cells


func _longest_good_name() -> String:
	var longest: String = ""
	for good: String in GOODS:
		var shown: String = _t("good.%s.name" % good)
		longest = shown if shown.length() > longest.length() else longest
	return longest


func _longest_warning() -> String:
	var longest: String = _t(BridgePlayerEconomyReplies.PlayerTradeReply.FALLBACK_KEY)
	for key: String in BridgePlayerEconomyReplies.PlayerTradeReply.FAILURE_KEYS.values():
		var shown: String = _t(key)
		longest = shown if shown.length() > longest.length() else longest
	return longest


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
