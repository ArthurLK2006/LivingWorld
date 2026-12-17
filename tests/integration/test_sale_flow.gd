extends GutTest
## LW-148c C5-T5, itens (c) e (d): o FLUXO da venda na aba "Vender equipamento" (src/presentation/ui/market/sale_page.gd, sale_confirm.gd e market_view.gd; contrato em docs/modules/presentation.md, "Aba de venda de equipamento (LW-148c C5-T5)"), sem janela, com o JOGO REAL (`SaleAppGame`) e uma ponte-espiã (`SaleSpyBridge`) que conta cada pedido. Confere: o botão Vender NÃO chama a ponte, abre a confirmação com a frase da
## peça e do preço; Voltar, `ui_cancel` e `interact` fecham sem chamar nada (e a tela cede a vez: só fecha com o painel já fechado); só o "Vender" do painel chama `request_sell_item`, UMA vez, com os ids certos, e o dinheiro do jogador sobe o que a resposta disse, a peça some da lista e o saldo do mercado cai o mesmo valor (a conservação fecha); repetir o clique ou o sinal NUNCA manda duas vendas; se o mundo muda debaixo do
## painel aberto (a peça sumiu, o mercado perdeu os fundos, a peça foi equipada, o jogador se afastou, a venda falhou, a falha de integridade) a ponte recusa e a tela mostra o texto da CHAVE de cada recusa, nunca um sucesso; fechar a tela, trocar de aba ou pausar o relógio fecha o painel sem enviar. O painel sozinho (`SaleConfirm`) tem seus casos no fim.

const WORLD_DIR: String = "res://data/world"
const KEY_FOR_MISSING_TEXT: String = "\\[[a-z_]+(\\.[a-z_]+)+\\]"
const TAB_SALE: String = "MarketTabSale"
const TAB_MARKET: String = "MarketTabMarket"
const LIST: String = "SaleList"
const SELL: String = "SaleSell"
const VEIL: String = "SaleConfirm"
const YES: String = "SaleConfirmYes"
const BACK: String = "SaleConfirmBack"
const TEXT: String = "SaleConfirmText"
const RESULT: String = "SaleResult"

var _terrain: TerrainData
var _places: Array[Place] = []
var _texts: UiText
var _game: SaleAppGame
var _bridge: SaleSpyBridge
var _view: MarketView
var _sword: int = 0
var _armor: int = 0
var _before_yes: Array[int] = []
var _confirm_parent: Control


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	_places = settlements.places
	var texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts.result.ok, texts.result.message)
	_texts = texts.texts


## O jogo real com o jogador junto do mercado, duas peças a mais no equipamento (uma espada Bem-feito: 200, paga 100; uma armadura leve Comum: 70, paga 35) e a tela FECHADA, ligada à ponte-espiã.
func before_each() -> void:
	_game = SaleAppGame.mount("lw148ct5flow")
	_game.open_player()
	assert_true(_game.go_market().ok)
	_sword = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_WELL_MADE)
	_armor = _game.add_piece(SaleAppGame.ARMOR, SaleAppGame.QUALITY_COMMON)
	_bridge = SaleSpyBridge.new(_game.host, _terrain, _places, _game.host.npc)
	_view = MarketView.new()
	add_child_autofree(_view)
	assert_true(_view.setup(_bridge, _texts, _game.player, [] as Array[Node]))


func after_each() -> void:
	if _view.is_open():
		_view.close()
	assert_eq(_game.problems, [] as Array[String], "O jogo de apoio montou sem problemas.")
	_game.release()


func _text(key: String, values: Dictionary = {}) -> String:
	return _texts.get_text(key, values)


func _node(node_name: String) -> Node:
	return _view.find_child(node_name, true, false)


func _press(button_name: String) -> void:
	(_node(button_name) as Button).pressed.emit()


func _label(node_name: String) -> String:
	return (_node(node_name) as Label).text


func _action(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


## "Espada (Bem-feito)": o nome da peça como a oficina e a mochila o montam.
func _name_of(def_id: String, tier: String) -> String:
	return _text("ui.craft.pack_item", {"item": _text("item.%s.name" % def_id), "tier": _text("quality_tier.%s.name" % tier)})


func _is_confirm_open() -> bool:
	return (_node(VEIL) as Control).visible


func _is_sell_off() -> bool:
	return (_node(SELL) as Button).disabled


func _listed(item_id: int) -> bool:
	var root: TreeItem = (_node(LIST) as Tree).get_root()
	if root == null:
		return false
	for item: TreeItem in root.get_children():
		if int(item.get_metadata(SaleLayout.COLUMN_ITEM)) == item_id:
			return true
	return false


func _choose(item_id: int) -> void:
	var tree: Tree = _node(LIST) as Tree
	for item: TreeItem in tree.get_root().get_children():
		if int(item.get_metadata(SaleLayout.COLUMN_ITEM)) == item_id:
			item.select(SaleLayout.COLUMN_ITEM)
			tree.item_selected.emit()


## Abre a tela na aba de venda, escolhe a peça e aperta Vender (que só abre a confirmação).
func _ask(item_id: int) -> void:
	_view.open(_game.market_id())
	_press(TAB_SALE)
	_choose(item_id)
	_press(SELL)


## Pergunta pela peça, deixa o mundo mudar debaixo do painel aberto (`change`), atualiza a tela (o painel SEGUE aberto: só o relógio o fecha), anota o dinheiro de cada lado e aperta o "Vender" do painel.
func _confirm_after(item_id: int, change: Callable) -> void:
	_ask(item_id)
	assert_true(_is_confirm_open(), "O painel está aberto.")
	change.call()
	_view.refresh()
	assert_true(_is_confirm_open(), "A lista mudou, mas o painel segue aberto: quem recusa é a ponte.")
	_before_yes = [_game.funds(), _game.market_funds()]
	_press(YES)


## A recusa de uma peça: a ponte foi chamada UMA vez com os ids certos, o texto é o da chave da recusa (nunca o do sucesso), o painel fechou e nenhuma moeda mudou de dono desde o "Vender" do painel.
func _assert_refused(item_id: int, key: String) -> void:
	assert_eq(_bridge.sales, [[_game.player, _game.market_id(), item_id]] as Array[Array], "Uma venda pedida, com o ator, o mercado e a peça.")
	assert_eq(_label(RESULT), _text(key), "O texto da recusa é o da chave `%s`." % key)
	assert_ne(_label(RESULT), _text("sale.sold", {"item": _name_of(SaleAppGame.SWORD, "well_made"), "paid": SaleAppGame.PAID_WELL_MADE}), "Nunca finge sucesso.")
	assert_false(_is_confirm_open(), "O painel fechou.")
	assert_eq([_game.funds(), _game.market_funds()], _before_yes, "Nenhuma moeda mudou de dono.")


func test_pressing_sell_opens_the_dialog_with_the_phrase_and_calls_nothing() -> void:
	var funds: int = _game.funds()
	var snapshot: Dictionary = _game.snapshot()
	_ask(_sword)
	assert_true(_is_confirm_open(), "O Vender abre o painel.")
	assert_eq(_label(TEXT), _text("ui.sale.confirm_text", {"item": _name_of(SaleAppGame.SWORD, "well_made"), "paid": SaleAppGame.PAID_WELL_MADE}), "A frase: peça (com o nível), o que o mercado paga e que não se desfaz.")
	assert_eq([(_node(YES) as Button).text, (_node(BACK) as Button).text], [_text("ui.sale.confirm_yes"), _text("ui.sale.confirm_back")], "Os dois botões: Vender e Voltar.")
	assert_true((_node(BACK) as Button).has_focus(), "O foco começa em Voltar (o Enter acidental não vende).")
	assert_eq([_bridge.sales, _bridge.requests, _game.funds(), _game.snapshot()], [[] as Array[Array], [] as Array[String], funds, snapshot], "Nenhuma venda saiu e nada mudou.")
	_press(SELL)
	assert_eq([_bridge.sales.size(), _is_confirm_open()], [0, true], "Apertar Vender de novo só reabre a pergunta.")
	var question: String = _label(TEXT)
	assert_null(RegEx.create_from_string(KEY_FOR_MISSING_TEXT).search(question), "A frase não é uma chave nua: `%s`." % question)


func test_back_and_the_cancel_keys_close_the_dialog_without_calling_the_bridge_and_the_screen_yields() -> void:
	_ask(_sword)
	_press(BACK)
	assert_eq([_is_confirm_open(), _view.is_open(), _bridge.sales.size()], [false, true, 0], "Voltar fecha o painel, a tela segue aberta e nada é enviado.")
	_press(SELL)
	_view._input(_action(MarketView.ACTION_CANCEL))
	assert_eq([_is_confirm_open(), _view.is_open(), _bridge.sales.size()], [false, true, 0], "`ui_cancel` só cancela o painel: a tela cede a vez e nada é enviado.")
	_press(SELL)
	_view._input(_action(InputActions.INTERACT))
	assert_eq([_is_confirm_open(), _view.is_open(), _bridge.sales.size()], [false, true, 0], "`interact` também só cancela o painel.")
	_view._input(_action(MarketView.ACTION_CANCEL))
	assert_false(_view.is_open(), "Com o painel já fechado, `ui_cancel` fecha a tela.")
	assert_eq(_bridge.requests, [] as Array[String], "Nenhum pedido em todo o caminho.")


func test_confirming_sells_exactly_once_with_the_right_ids_and_the_money_moves_by_what_the_reply_said() -> void:
	var funds: int = _game.funds()
	var market_funds: int = _game.market_funds()
	_game.settle()
	_ask(_sword)
	_press(YES)
	assert_eq(_bridge.sales, [[_game.player, _game.market_id(), _sword]] as Array[Array], "UMA venda, com o ator, o mercado e a peça pedidos.")
	assert_eq(_bridge.requests, ["sell"] as Array[String], "E nenhum outro pedido saiu.")
	assert_false(_is_confirm_open(), "O painel fechou.")
	assert_eq(_label(RESULT), _text("sale.sold", {"item": _name_of(SaleAppGame.SWORD, "well_made"), "paid": SaleAppGame.PAID_WELL_MADE}), "O texto da resposta: a peça (com o nível) e o que foi pago.")
	assert_eq([_game.funds() - funds, market_funds - _game.market_funds()], [SaleAppGame.PAID_WELL_MADE, SaleAppGame.PAID_WELL_MADE], "O jogador recebeu 100 e o saldo do mercado caiu os mesmos 100.")
	assert_false(_game.item_ids().has(_sword), "A peça saiu do jogador.")
	assert_false(_listed(_sword), "E sumiu da lista (relida).")
	assert_true(_listed(_armor), "As outras peças seguem.")
	assert_eq([_label("SaleFunds"), _label("SaleMarketFunds")], [_text("ui.market.funds", {"funds": _game.funds()}), _text("ui.sale.market_funds", {"funds": _game.market_funds()})], "Os dois saldos da tela são os de agora.")
	_game.settle()
	assert_eq(_game.broken(), [] as Array[String], "A conservação do dinheiro e dos bens fecha.")


func test_repeating_the_click_or_the_signal_never_sends_a_second_sale() -> void:
	_ask(_sword)
	var yes: Button = _node(YES) as Button
	yes.pressed.emit()
	yes.pressed.emit()
	yes.pressed.emit()
	assert_eq(_bridge.sales.size(), 1, "Três sinais do botão do painel: UMA venda.")
	_view.open(_game.market_id())
	_press(TAB_SALE)
	_choose(_armor)
	_press(SELL)
	_press(SELL)
	assert_eq([_bridge.sales.size(), _is_confirm_open()], [1, true], "Apertar Vender na lista duas vezes só pergunta (uma vez), sem vender.")
	_press(BACK)
	_press(BACK)
	assert_eq(_bridge.sales.size(), 1, "Nem Voltar repetido vende.")


func test_a_piece_that_disappeared_gets_the_no_item_text() -> void:
	_confirm_after(_armor, _game.sell.bind(_armor))
	_assert_refused(_armor, "sale.no_item")
	assert_false(_listed(_armor), "A peça saiu do jogador por outro caminho (a mesma ponte) e a lista relida já não a tem.")


func test_a_market_that_lost_its_funds_gets_the_market_no_funds_text() -> void:
	_confirm_after(_sword, _game.set_market_funds.bind(0))
	_assert_refused(_sword, "sale.market_no_funds")
	assert_true(_game.item_ids().has(_sword), "A peça ficou com o jogador.")
	assert_true(_is_sell_off(), "E a lista relida mostra o Vender desligado.")


func test_a_piece_equipped_meanwhile_gets_the_in_use_text() -> void:
	_confirm_after(_sword, _game.equip.bind(_sword))
	_assert_refused(_sword, "sale.in_use")
	assert_true(_game.item_ids().has(_sword), "A peça ficou com o jogador.")


func test_a_player_who_walked_away_gets_the_too_far_text() -> void:
	_confirm_after(_sword, _game.go_far_from_market)
	_assert_refused(_sword, "sale.too_far")
	assert_true(_game.item_ids().has(_sword), "A peça ficou com o jogador.")


func test_a_failed_sale_that_undid_itself_gets_the_fallback_text() -> void:
	var adapter: SaleAppGame.FlakyAdapter = _game.flaky_adapter()
	_confirm_after(_sword, func() -> void: adapter.fail_take = true)
	assert_push_error("foi DESFEITO")
	_assert_refused(_sword, "sale.failed")
	assert_true(_game.item_ids().has(_sword), "Nada ficou pela metade: a peça segue com o jogador.")


func test_the_integrity_fault_has_its_own_text_and_the_list_shows_it_on_every_row() -> void:
	var adapter: SaleAppGame.FlakyAdapter = _game.flaky_adapter()
	var ledger: SaleRig.RefusingLedger = _game.arm_ledger()
	ledger.modes = {2: SaleRig.MODE_FAIL}
	_ask(_sword)
	adapter.fail_take = true
	_press(YES)
	assert_push_error("FALHA DE INTEGRIDADE")
	assert_eq(_bridge.sales, [[_game.player, _game.market_id(), _sword]] as Array[Array], "Uma venda pedida.")
	assert_eq(_label(RESULT), _text("sale.integrity"), "O texto PRÓPRIO da falha de integridade (e não a chave de reserva).")
	assert_ne(_label(RESULT), _text("sale.failed"), "Não é o aviso comum.")
	assert_false(_is_confirm_open(), "O painel fechou.")
	assert_true(_is_sell_off(), "A venda fica bloqueada: o Vender desligado.")
	var root: TreeItem = (_node(LIST) as Tree).get_root()
	for item: TreeItem in root.get_children():
		assert_eq(item.get_text(SaleLayout.COLUMN_STATUS), _text("sale.integrity"), "Toda linha mostra o motivo da trava.")


func test_closing_the_screen_changing_tab_or_pausing_the_clock_closes_the_dialog_without_sending() -> void:
	_ask(_sword)
	_view.close()
	assert_eq([_is_confirm_open(), _bridge.sales.size()], [false, 0], "Fechar a tela fecha o painel, sem enviar.")
	_ask(_sword)
	_press(TAB_MARKET)
	assert_eq([_is_confirm_open(), _bridge.sales.size()], [false, 0], "Trocar de aba também.")
	_ask(_sword)
	assert_true(_bridge.request_pause(true).ok)
	_view.refresh()
	assert_eq([_is_confirm_open(), _bridge.sales.size(), _is_sell_off()], [false, 0, true], "Relógio pausado: o painel fecha sozinho, nada é enviado e o Vender desliga.")
	_press(SELL)
	assert_eq([_is_confirm_open(), _bridge.sales.size()], [false, 0], "E um Vender forçado com o relógio parado não pergunta nem envia.")
	assert_true(_bridge.request_pause(false).ok)


## Ajuste da revisão (a): a janela de até 1 s entre apertar P e o próximo `refresh`: o painel ainda está aberto e o botão ainda parece ligado, mas a `MarketView` confere o relógio NA HORA de enviar.
func test_pausing_right_before_the_confirmation_sends_nothing_even_before_the_next_refresh() -> void:
	_ask(_sword)
	assert_true(_bridge.request_pause(true).ok)
	assert_true(_is_confirm_open(), "Sem `refresh`, o painel ainda está aberto (a janela de até 1 s).")
	_press(YES)
	assert_eq([_bridge.sales, _bridge.requests, _game.item_ids().has(_sword), _is_confirm_open()], [[] as Array[Array], [] as Array[String], true, false], "O relógio parado na hora de confirmar: nenhuma venda sai e a peça segue com o jogador.")
	assert_true(_bridge.request_pause(false).ok)


## Ajuste da revisão (b): Voltar, Esc e `interact` devolvem o foco ao botão Vender, também quando ninguém o tinha ao abrir (o teclado nunca fica sem foco).
func test_closing_the_dialog_by_back_escape_or_interact_gives_the_focus_back_to_the_sell_button_even_if_nobody_had_it() -> void:
	_view.open(_game.market_id())
	_press(TAB_SALE)
	_choose(_sword)
	var sell: Button = _node(SELL) as Button
	for way: String in ["back", "escape", "interact"]:
		for nobody_had_it: bool in [false, true]:
			sell.grab_focus()
			if nobody_had_it:
				sell.get_viewport().gui_release_focus()
			_press(SELL)
			assert_true(_is_confirm_open(), "O painel abre (%s, sem foco antes: %s)." % [way, nobody_had_it])
			match way:
				"back":
					_press(BACK)
				"escape":
					_view._input(_action(MarketView.ACTION_CANCEL))
				"interact":
					_view._input(_action(InputActions.INTERACT))
			assert_eq([_is_confirm_open(), sell.has_focus(), _bridge.sales.size()], [false, true, 0], "Cancelar por '%s' (sem foco antes: %s) devolve o foco ao botão Vender e não envia nada." % [way, nobody_had_it])


## Ajuste da revisão (c): o texto do resultado do ciclo anterior não aparece ao abrir a tela de novo.
func test_opening_the_screen_again_clears_the_old_result_text() -> void:
	_ask(_sword)
	_press(YES)
	assert_eq(_label(RESULT), _text("sale.sold", {"item": _name_of(SaleAppGame.SWORD, "well_made"), "paid": SaleAppGame.PAID_WELL_MADE}), "A venda deixou o texto do resultado.")
	_view.close()
	_view.open(_game.market_id())
	_press(TAB_SALE)
	assert_eq(_label(RESULT), "", "Ao abrir de novo, a linha de resultado do ciclo anterior não aparece.")


## O painel sozinho (`SaleConfirm`), sem jogo: a frase por abertura, os sinais e o fechar sozinho.
func _make_confirm() -> SaleConfirm:
	_confirm_parent = Control.new()
	add_child_autofree(_confirm_parent)
	var confirm: SaleConfirm = SaleConfirm.new()
	confirm.build(_confirm_parent, _texts)
	watch_signals(confirm)
	return confirm


func test_the_dialog_alone_confirms_once_per_question_and_cancels_without_confirming() -> void:
	var confirm: SaleConfirm = _make_confirm()
	assert_false(confirm.is_open(), "Nasce fechado.")
	confirm.open(7, {"item": "Espada (Comum)", "paid": 30})
	assert_eq([confirm.is_open(), confirm.asked_item_id()], [true, 7])
	var parent: Control = _confirm_parent
	(parent.find_child(YES, true, false) as Button).pressed.emit()
	(parent.find_child(YES, true, false) as Button).pressed.emit()
	assert_signal_emit_count(confirm, "confirmed", 1)
	assert_signal_emitted_with_parameters(confirm, "confirmed", [7])
	assert_eq([confirm.is_open(), confirm.asked_item_id()], [false, IdGenerator.NO_ID], "Fechou ANTES de avisar: o segundo sinal não passa.")
	confirm.open(8, {"item": "Armadura leve (Comum)", "paid": 35})
	assert_eq((parent.find_child(TEXT, true, false) as Label).text, _text("ui.sale.confirm_text", {"item": "Armadura leve (Comum)", "paid": 35}), "A frase é refeita a cada abertura.")
	(parent.find_child(BACK, true, false) as Button).pressed.emit()
	assert_signal_emit_count(confirm, "cancelled", 1)
	assert_signal_emit_count(confirm, "confirmed", 1)
	assert_false(confirm.consume_cancel(_action(&"ui_cancel")), "Fechado, não consome tecla nenhuma.")
	confirm.open(9, {"item": "X", "paid": 1})
	assert_true(confirm.consume_cancel(_action(&"ui_cancel")), "Aberto, `ui_cancel` cancela e é consumido.")
	confirm.open(9, {"item": "X", "paid": 1})
	assert_true(confirm.consume_cancel(_action(InputActions.INTERACT)), "`interact` também.")
	assert_signal_emit_count(confirm, "cancelled", 3)
	confirm.open(10, {"item": "X", "paid": 1})
	confirm.keep_if(true)
	assert_true(confirm.is_open(), "`keep_if(true)` não muda nada.")
	confirm.keep_if(false)
	assert_false(confirm.is_open(), "`keep_if(false)` fecha sozinho.")
	confirm.open(11, {"item": "X", "paid": 1})
	parent.visible = false
	assert_false(confirm.is_open(), "Esconder o ancestral fecha o painel sozinho.")
	assert_signal_emit_count(confirm, "confirmed", 1)
	assert_signal_emit_count(confirm, "cancelled", 3)
