extends GutTest
## LW-148c C5-T5, itens (b) e (e): a aba "Vender equipamento" da `MarketView` (src/presentation/ui/market/market_view.gd e sale_page.gd; contrato em docs/modules/presentation.md, "Aba de venda de equipamento (LW-148c C5-T5)"), sem janela, com o JOGO REAL do aplicativo (`SaleAppGame`: dados de `data/`, ponte, economia e `character` de verdade) e os textos reais (`data/text/pt_br.json`). Confere: o cabeçalho
## ganha a terceira aba e troca a página só por `visible` (toda abertura volta ao "Mercado"); a lista mostra as peças do jogador, na ordem da ponte, com os números dos dados (espada Comum 100 e paga 50, Bem-feito 200 e 100, Excelente 250 e 125, armadura leve 70 e 35); a equipada aparece com o motivo, sem número e com o Vender desligado; o mercado sem fundos desliga as linhas e mostra o que ele pagaria (e, com saldo
## para uma peça só, desliga só a outra); a lista vazia diz isso por chave; cada atualização RELÊ a ponte (nunca número velho); a aba SÓ consulta (nenhum pedido, mundo idêntico); o relógio pausado desliga o Vender; sem jogo, sem conta ou sem ponte a aba diz "indisponível" sem quebrar. O fluxo da confirmação e as recusas estão em `test_sale_flow.gd`.

const WORLD_DIR: String = "res://data/world"
const EXCELLENT_QUALITY: int = 80
const VALUE_EXCELLENT: int = 250
const PAID_EXCELLENT: int = 125
const VALUE_ARMOR: int = 70
const PAID_ARMOR: int = 35
const SOME_FUNDS: int = 60
const KEY_FOR_MISSING_TEXT: String = "\\[[a-z_]+(\\.[a-z_]+)+\\]"
const TAB_MARKET: String = "MarketTabMarket"
const TAB_CONTRACTS: String = "MarketTabContracts"
const TAB_SALE: String = "MarketTabSale"
const LIST: String = "SaleList"
const SELL: String = "SaleSell"
const GOODS: String = "MarketGoods"
## Os filhos visíveis da coluna do painel em cada aba.
const MARKET_PAGE: Array[String] = ["MarketTabs", "MarketTitle", "MarketStatusRow", "MarketGoods", "MarketActionRow", "MarketResult", "MarketHints"]
const CONTRACTS_PAGE: Array[String] = ["MarketTabs", "ContractsPage"]
const SALE_PAGE: Array[String] = ["MarketTabs", "SalePage"]

var _terrain: TerrainData
var _places: Array[Place] = []
var _texts: UiText
var _game: SaleAppGame
var _bridge: SaleSpyBridge
var _view: MarketView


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


## O jogo real com o jogador junto do mercado `a_market_01` e a tela FECHADA, ligada à ponte-espiã sobre o mesmo mundo.
func before_each() -> void:
	_game = SaleAppGame.mount("lw148ct5tab")
	_game.open_player()
	assert_true(_game.go_market().ok)
	_bridge = SaleSpyBridge.new(_game.host, _terrain, _places, _game.host.npc)
	_view = _make_view(_bridge, _game.player)


func after_each() -> void:
	if _view.is_open():
		_view.close()
	assert_eq(_game.problems, [] as Array[String], "O jogo de apoio montou sem problemas.")
	_game.release()


func _make_view(bridge: SimBridge, actor_id: int) -> MarketView:
	var view: MarketView = MarketView.new()
	add_child_autofree(view)
	assert_true(view.setup(bridge, _texts, actor_id, [] as Array[Node]))
	return view


func _text(key: String, values: Dictionary = {}) -> String:
	return _texts.get_text(key, values)


func _node(node_name: String) -> Node:
	return _view.find_child(node_name, true, false)


func _tree(list_name: String) -> Tree:
	return _node(list_name) as Tree


func _press(button_name: String) -> void:
	(_node(button_name) as Button).pressed.emit()


func _label(node_name: String) -> String:
	return (_node(node_name) as Label).text


func _is_off(button_name: String) -> bool:
	return (_node(button_name) as Button).disabled


func _action(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _open_sale() -> void:
	_view.open(_game.market_id())
	_press(TAB_SALE)


func _visible_children() -> Array[String]:
	var names: Array[String] = []
	for child: Node in _node("MarketColumn").get_children():
		if (child as Control).visible:
			names.append(String(child.name))
	return names


func _pressed_tabs() -> Array:
	return [(_node(TAB_MARKET) as Button).button_pressed, (_node(TAB_CONTRACTS) as Button).button_pressed, (_node(TAB_SALE) as Button).button_pressed]


## As linhas da lista, na ordem em que aparecem: o `item_id` (metadado) e as cinco células de texto.
func _rows() -> Array[Array]:
	var rows: Array[Array] = []
	var root: TreeItem = _tree(LIST).get_root()
	if root == null:
		return rows
	for item: TreeItem in root.get_children():
		var cells: Array[String] = []
		for column: int in SaleLayout.COLUMN_COUNT:
			cells.append(item.get_text(column))
		rows.append([item.get_metadata(SaleLayout.COLUMN_ITEM), cells])
	return rows


func _cells_of(item_id: int) -> Array[String]:
	for row: Array in _rows():
		if row[0] == item_id:
			var cells: Array[String] = []
			cells.assign(row[1])
			return cells
	return [] as Array[String]


## O que uma linha mostra: nome, nível (faixa e qualidade), valor, o que o mercado paga e a situação (vazios onde a ponte não fez a conta).
func _expected(def_id: String, tier: String, quality: int, value: int, paid: int, status_key: String = "") -> Array[String]:
	var cells: Array[String] = []
	cells.append(_text("item.%s.name" % def_id))
	cells.append(_text("ui.sale.quality", {"tier": _text("quality_tier.%s.name" % tier), "value": quality}))
	cells.append(str(value) if value > 0 else "")
	cells.append(str(paid) if value > 0 else "")
	cells.append(_text(status_key) if not status_key.is_empty() else "")
	return cells


func _choose(item_id: int) -> void:
	var tree: Tree = _tree(LIST)
	for item: TreeItem in tree.get_root().get_children():
		if int(item.get_metadata(SaleLayout.COLUMN_ITEM)) == item_id:
			item.select(SaleLayout.COLUMN_ITEM)
			tree.item_selected.emit()


## Todo texto que a página mostra agora: rótulos, botões e as células da lista (nenhum pode ser a chave nua `[chave]`).
func _shown_texts(root: Node) -> Array[String]:
	var shown: Array[String] = []
	if root is Label:
		shown.append((root as Label).text)
	elif root is Button:
		shown.append((root as Button).text)
	elif root is Tree and (root as Tree).get_root() != null:
		for item: TreeItem in (root as Tree).get_root().get_children():
			for column: int in SaleLayout.COLUMN_COUNT:
				shown.append(item.get_text(column))
	for child: Node in root.get_children():
		shown.append_array(_shown_texts(child))
	return shown


func test_the_third_tab_has_its_text_switches_pages_only_by_visibility_and_every_opening_starts_on_the_market() -> void:
	assert_eq([(_node(TAB_MARKET) as Button).text, (_node(TAB_CONTRACTS) as Button).text, (_node(TAB_SALE) as Button).text], [_text("ui.contracts.tab_market"), _text("ui.contracts.tab_contracts"), _text("ui.market.tab_sale")], "Os três botões do cabeçalho têm texto por chave.")
	_view.open(_game.market_id())
	assert_eq([_visible_children(), _pressed_tabs(), _tree(GOODS).has_focus()], [MARKET_PAGE, [true, false, false], true], "Ao abrir: a página do mercado inteira, a aba Mercado escolhida e a tabela com o foco.")
	_press(TAB_SALE)
	assert_eq([_visible_children(), _pressed_tabs(), _tree(LIST).has_focus()], [SALE_PAGE, [false, false, true], true], "Na aba de venda: só a página dela, a aba escolhida e o foco na lista.")
	_press(TAB_CONTRACTS)
	assert_eq([_visible_children(), _pressed_tabs()], [CONTRACTS_PAGE, [false, true, false]], "A de contratos segue como era.")
	_press(TAB_SALE)
	_press(TAB_MARKET)
	assert_eq([_visible_children(), _pressed_tabs(), _tree(GOODS).has_focus()], [MARKET_PAGE, [true, false, false], true], "De volta ao Mercado: o foco volta à tabela.")
	_press(TAB_SALE)
	_view._input(_action(MarketView.ACTION_CANCEL))
	assert_false(_view.is_open(), "ui_cancel fecha também com a aba de venda escolhida (sem confirmação aberta).")
	_view.open(_game.market_id())
	assert_eq([_visible_children(), _pressed_tabs()], [MARKET_PAGE, [true, false, false]], "Toda abertura começa na aba Mercado.")
	_press(TAB_SALE)
	_press("SaleClose")
	assert_false(_view.is_open(), "O Fechar da página fecha a tela, como o do mercado.")


func test_the_list_shows_every_piece_with_name_tier_value_and_what_the_market_pays_in_the_bridges_order() -> void:
	var common: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	var well_made: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_WELL_MADE)
	var excellent: int = _game.add_piece(SaleAppGame.SWORD, EXCELLENT_QUALITY)
	var armor: int = _game.add_piece(SaleAppGame.ARMOR, SaleAppGame.QUALITY_COMMON)
	_open_sale()
	assert_eq(_cells_of(common), _expected(SaleAppGame.SWORD, "common", SaleAppGame.QUALITY_COMMON, SaleAppGame.VALUE_COMMON, SaleAppGame.PAID_COMMON), "Espada Comum: valor 100, o mercado paga 50.")
	assert_eq(_cells_of(well_made), _expected(SaleAppGame.SWORD, "well_made", SaleAppGame.QUALITY_WELL_MADE, SaleAppGame.VALUE_WELL_MADE, SaleAppGame.PAID_WELL_MADE), "Bem-feito: 200 e 100.")
	assert_eq(_cells_of(excellent), _expected(SaleAppGame.SWORD, "excellent", EXCELLENT_QUALITY, VALUE_EXCELLENT, PAID_EXCELLENT), "Excelente: 250 e 125.")
	assert_eq(_cells_of(armor), _expected(SaleAppGame.ARMOR, "common", SaleAppGame.QUALITY_COMMON, VALUE_ARMOR, PAID_ARMOR), "Armadura leve Comum: 70 e 35.")
	var ids: Array[int] = []
	for row: Array in _rows():
		ids.append(int(row[0]))
	assert_eq(ids, _game.item_ids(), "Uma linha por peça do jogador, na ordem que a ponte entregou.")
	var titles: Array[String] = []
	for column: int in SaleLayout.COLUMN_COUNT:
		titles.append(_tree(LIST).get_column_title(column))
	assert_eq(titles, [_text("ui.sale.column_item"), _text("ui.sale.column_tier"), _text("ui.sale.column_value"), _text("ui.sale.column_paid"), _text("ui.sale.column_status")] as Array[String], "Os cabeçalhos: Peça, Nível, Valor, O mercado paga, Situação.")
	assert_eq([_label("SaleFunds"), _label("SaleMarketFunds")], [_text("ui.market.funds", {"funds": _game.funds()}), _text("ui.sale.market_funds", {"funds": _game.market_funds()})], "O dinheiro do jogador (como a aba de mercado mostra) e o do mercado.")
	assert_eq([_is_off(SELL), int(_tree(LIST).get_selected().get_metadata(SaleLayout.COLUMN_ITEM))], [false, ids[0]], "A primeira linha vem escolhida e, vendável, liga o Vender.")
	for shown: String in _shown_texts(_node("SalePage")):
		assert_null(RegEx.create_from_string(KEY_FOR_MISSING_TEXT).search(shown), "Nenhum texto é uma chave nua: `%s`." % shown)


func test_the_equipped_piece_shows_the_banks_reason_without_numbers_and_keeps_its_button_off() -> void:
	var sword: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_WELL_MADE)
	var spare: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	assert_true(_game.equip(sword).ok)
	_open_sale()
	assert_eq(_cells_of(sword), _expected(SaleAppGame.SWORD, "well_made", SaleAppGame.QUALITY_WELL_MADE, 0, 0, "sale.in_use"), "A equipada: o motivo da ponte (`sale.in_use`) e nenhum número (a conta não foi feita).")
	assert_eq(_cells_of(spare), _expected(SaleAppGame.SWORD, "common", SaleAppGame.QUALITY_COMMON, SaleAppGame.VALUE_COMMON, SaleAppGame.PAID_COMMON), "A outra segue vendável.")
	_choose(sword)
	assert_true(_is_off(SELL), "Escolhida a equipada, o Vender fica DESLIGADO.")
	_choose(spare)
	assert_false(_is_off(SELL), "Escolhida a vendável, liga.")


func test_a_market_without_funds_turns_every_row_off_but_shows_what_it_would_pay_and_partial_funds_turn_off_only_the_dearer() -> void:
	var common: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	var well_made: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_WELL_MADE)
	_game.set_market_funds(0)
	_open_sale()
	assert_eq(_cells_of(common), _expected(SaleAppGame.SWORD, "common", SaleAppGame.QUALITY_COMMON, SaleAppGame.VALUE_COMMON, SaleAppGame.PAID_COMMON, "sale.market_no_funds"), "Sem fundos: o motivo e o que ele pagaria.")
	assert_eq(_cells_of(well_made), _expected(SaleAppGame.SWORD, "well_made", SaleAppGame.QUALITY_WELL_MADE, SaleAppGame.VALUE_WELL_MADE, SaleAppGame.PAID_WELL_MADE, "sale.market_no_funds"))
	assert_eq([_is_off(SELL), _label("SaleMarketFunds")], [true, _text("ui.sale.market_funds", {"funds": 0})], "O Vender fica desligado e o saldo do mercado aparece (0).")
	_game.set_market_funds(SOME_FUNDS)
	_view.refresh()
	assert_eq([_cells_of(common)[4], _cells_of(well_made)[4]], ["", _text("sale.market_no_funds")], "Com 60 de saldo: a de 50 volta a ser vendável e a de 100 segue recusada, pela ponte.")
	_choose(common)
	assert_false(_is_off(SELL))
	_choose(well_made)
	assert_true(_is_off(SELL))
	assert_eq(_label("SaleMarketFunds"), _text("ui.sale.market_funds", {"funds": SOME_FUNDS}), "O saldo mostrado é o de agora.")


func test_an_empty_list_says_so_by_key_and_keeps_the_button_off() -> void:
	for view: ItemView in _game.pieces():
		if not view.equipped_slot.is_empty():
			assert_true(_game.character().request_unequip(_game.player, view.equipped_slot).ok)
		assert_true(_game.sell(view.item_id).result.ok, "O jogador nasce com um kit: cada peça é vendida pela ponte até a mochila ficar vazia.")
	assert_eq(_game.item_ids(), [] as Array[int], "Sem peça nenhuma.")
	_open_sale()
	var tree: Tree = _tree(LIST)
	var note: TreeItem = tree.get_root().get_first_child()
	assert_eq([tree.get_root().get_child_count(), note.get_text(SaleLayout.COLUMN_ITEM), note.is_selectable(SaleLayout.COLUMN_ITEM), _is_off(SELL)], [1, _text("ui.sale.empty"), false, true], "Uma linha de aviso que não se escolhe, e o Vender desligado.")


func test_every_refresh_reads_the_bridge_again_and_a_closed_or_hidden_page_reads_nothing() -> void:
	var first: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	_view.open(_game.market_id())
	_view.refresh()
	assert_eq(_bridge.offer_reads, 0, "Na aba Mercado (e fechada) nenhuma oferta é pedida.")
	_press(TAB_SALE)
	var reads: int = _bridge.offer_reads
	assert_eq(reads, 1, "Ao mostrar a aba: UMA leitura na hora (a lista nunca aparece velha).")
	var second: int = _game.add_piece(SaleAppGame.ARMOR, SaleAppGame.QUALITY_COMMON)
	_game.set_market_funds(SOME_FUNDS)
	assert_eq(_cells_of(second), [] as Array[String], "Antes de atualizar, a lista ainda não tem a peça nova.")
	_view.refresh()
	assert_eq(_bridge.offer_reads, reads + 1, "Cada atualização relê a ponte.")
	assert_false(_cells_of(first).is_empty(), "A primeira peça segue na lista.")
	assert_eq([_cells_of(second), _label("SaleMarketFunds")], [_expected(SaleAppGame.ARMOR, "common", SaleAppGame.QUALITY_COMMON, VALUE_ARMOR, PAID_ARMOR), _text("ui.sale.market_funds", {"funds": SOME_FUNDS})], "A peça nova e o saldo de agora.")
	_press(TAB_MARKET)
	var hidden_reads: int = _bridge.offer_reads
	_view.refresh()
	assert_eq(_bridge.offer_reads, hidden_reads, "Com a página escondida, nenhuma oferta é pedida.")


func test_the_tab_only_reads_it_sends_no_request_and_changes_nothing_in_the_world() -> void:
	_game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_WELL_MADE)
	_game.settle()
	var before: Dictionary = _game.snapshot()
	var hash_before: String = _game.host.runner.world.state_hash()
	_open_sale()
	_press(TAB_CONTRACTS)
	_press(TAB_SALE)
	_view.refresh()
	_press("SaleSell")
	assert_true(_node("SaleConfirm").visible, "O Vender só abre a confirmação.")
	_press("SaleConfirmBack")
	_view.close()
	assert_eq(_bridge.requests, [] as Array[String], "Nenhum pedido saiu: a aba só consulta.")
	assert_eq([_game.snapshot(), _game.host.runner.world.state_hash(), _game.broken()], [before, hash_before, [] as Array[String]], "Mundo idêntico (mesmo estado e hash) e a conservação fecha.")


func test_a_paused_clock_turns_the_sell_button_off_and_resuming_turns_it_on() -> void:
	_game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	_open_sale()
	assert_false(_is_off(SELL))
	assert_true(_bridge.request_pause(true).ok)
	_view.refresh()
	assert_true(_is_off(SELL), "Relógio pausado: o Vender fica desligado (como Comprar e Vender do mercado).")
	assert_true(_bridge.request_pause(false).ok)
	_view.refresh()
	assert_false(_is_off(SELL))


func test_without_a_game_without_an_account_or_without_a_bridge_the_tab_says_unavailable_and_does_not_break() -> void:
	var idle_host: SimulationHostNode = SimulationHostNode.new()
	var idle_view: MarketView = _make_view(SimBridge.new(idle_host, null), 1)
	idle_view.open(2)
	_view = idle_view
	_press(TAB_SALE)
	assert_eq([_label("SaleResult"), _label("SaleFunds"), _label("SaleMarketFunds"), _rows().size(), _is_off(SELL)], [_text("ui.sale.unavailable"), "", "", 0, true], "Sem jogo: indisponível, sem lista, sem números e sem Vender.")
	idle_view.close()
	idle_host.free()
	var stranger: MarketView = _make_view(_bridge, _game.market_id())
	stranger.open(_game.market_id())
	_view = stranger
	_press(TAB_SALE)
	assert_eq([_label("SaleResult"), _rows().size(), _is_off(SELL)], [_text("ui.sale.unavailable"), 0, true], "Ator sem conta (um id que não é de personagem): indisponível.")
	stranger.close()
	var bare: MarketView = MarketView.new()
	add_child_autofree(bare)
	bare.open(_game.market_id())
	bare.refresh()
	assert_false(bare.is_open(), "Sem `setup` (sem ponte) a tela nem abre e nada quebra.")


func test_the_third_tab_is_reached_by_tab_and_shift_tab_like_the_other_two_and_the_sale_page_cycle_closes() -> void:
	_view.open(_game.market_id())
	var goods: Control = _tree(GOODS)
	var sale_tab: Control = _node(TAB_SALE) as Control
	assert_eq([goods.find_prev_valid_focus(), sale_tab.find_prev_valid_focus(), (_node(TAB_CONTRACTS) as Control).find_prev_valid_focus()], [sale_tab, _node(TAB_CONTRACTS), _node(TAB_MARKET)], "Shift+Tab a partir da tabela passa pela terceira aba, depois pela de contratos e pela do mercado.")
	_press(TAB_SALE)
	var current: Control = _node(TAB_MARKET) as Control
	for next: String in [TAB_CONTRACTS, TAB_SALE, LIST, SELL, "SaleClose", TAB_MARKET]:
		current = current.find_next_valid_focus()
		assert_eq(current, _node(next), "Com a página de venda escolhida, Tab segue a ordem de criação (cabeçalho, lista, Vender, Fechar) e o ciclo fecha: `%s`." % next)


func test_a_failing_read_empties_the_list_and_the_numbers_and_the_recovery_brings_back_only_the_new_ones() -> void:
	var sword: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_WELL_MADE)
	_open_sale()
	assert_false(_cells_of(sword).is_empty())
	_bridge.fail_reads = true
	_view.refresh()
	assert_eq([_label("SaleResult"), _label("SaleFunds"), _label("SaleMarketFunds"), _rows().size(), _is_off(SELL)], [_text("ui.sale.unavailable"), "", "", 0, true], "Leitura que falha: indisponível, sem lista e sem NENHUM número da leitura anterior.")
	_game.set_market_funds(SOME_FUNDS)
	_bridge.fail_reads = false
	_view.refresh()
	assert_eq([_label("SaleResult"), _label("SaleMarketFunds"), _cells_of(sword)[3]], ["", _text("ui.sale.market_funds", {"funds": SOME_FUNDS}), str(SaleAppGame.PAID_WELL_MADE)], "Leitura de volta: o aviso sai e os números são os de agora.")
