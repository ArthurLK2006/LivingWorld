extends GutTest
## A VENDA de equipamento na economia (LW-148c C5-T3; docs/modules/economy.md, 18.12): o `paid`, a ordem das conferências, as garantias S1 a S6, as falhas forçadas, a repetição, a falha de integridade (a mesma da fabricação) e o save. A porta e o `Ledger` são DUPLOS (`SaleRig`); o `character` e o adaptador reais entram na C5-T4.

## As 9 combinações (espada, leve e pesada x Comum, Bem-feito e Excelente) e o que o mercado paga a 5000 e a 6000, por conta à mão.
const VALUES: Array[int] = [60, 120, 150, 70, 140, 175, 140, 280, 350]
const PAID_AT_5000: Array[int] = [30, 60, 75, 35, 70, 87, 70, 140, 175]
const PAID_AT_6000: Array[int] = [36, 72, 90, 42, 84, 105, 84, 168, 210]

var _rigs: Array[SaleRig] = []


func after_each() -> void:
	for rig: SaleRig in _rigs:
		rig.release()
	_rigs.clear()


func test_the_paid_is_the_floored_share_of_the_value_with_a_minimum_of_one() -> void:
	var real: SaleRig = _build()
	var raised: SaleRig = _build(6000)
	for index: int in VALUES.size():
		real.port.add_item(index + 1, real.player, VALUES[index])
		raised.port.add_item(index + 1, raised.player, VALUES[index])
		var at_5000: SaleReplies.SaleQuote = real.quote(index + 1)
		assert_eq([at_5000.result.ok, at_5000.item_value, at_5000.paid], [true, VALUES[index], PAID_AT_5000[index]], "o arquivo de dados vale 5000; valor %d" % VALUES[index])
		assert_eq(raised.quote(index + 1).paid, PAID_AT_6000[index], "só o dado muda: 6000; valor %d" % VALUES[index])
	var tiny: SaleRig = _build(1)
	tiny.port.add_item(1, tiny.player, 1)
	assert_eq(tiny.quote(1).paid, 1, "1 × 1 / 10000 = 0: o mínimo é 1")
	assert_eq(real.sell(1).paid, PAID_AT_5000[0], "a venda paga o mesmo que a cotação")


func test_a_sale_pays_first_takes_the_piece_last_and_conserves_everything() -> void:
	var rig: SaleRig = _build()
	rig.arm_ledger()
	var before: Array[int] = rig.balances()
	var money: int = rig.total_money()
	var goods: Array[Dictionary] = rig.module.peek_goods_conservation().rows
	rig.dispatch_events()
	var sold: SaleReplies.SellResult = rig.sell()
	assert_eq([sold.result.ok, sold.item_value, sold.paid], [true, SaleRig.VALUE, SaleRig.PAID])
	assert_eq(rig.port.calls, ["can_take", "transfer item_sale", "take"] as Array[String], "confere, paga e SÓ DEPOIS tira")
	assert_eq(rig.ledger.transfers, [[rig.market, rig.player, SaleRig.PAID, Ledger.REASON_ITEM_SALE]] as Array[Array], "um pagamento, do mercado ao vendedor")
	assert_eq(rig.balances(), [before[0] - SaleRig.PAID, before[1] + SaleRig.PAID] as Array[int])
	assert_false(rig.port.items.has(SaleRig.ITEM), "a peça saiu")
	assert_eq(rig.port.sold, [[rig.player, rig.market, SaleRig.ITEM]] as Array[Array], "uma peça, uma vez, com o mercado")
	assert_eq(rig.dispatch_events(), 0, "a economia não publica evento na venda")
	assert_eq([rig.total_money(), rig.moved(Ledger.REASON_ITEM_SALE), rig.moved(Ledger.REASON_ITEM_SALE_UNDO)], [money, SaleRig.PAID, 0])
	assert_eq(rig.module.peek_goods_conservation().rows, goods, "nenhum bem se move")
	assert_eq(rig.module.peek_integrity_fault(), "")
	assert_true(rig.module.validate().is_empty(), "o módulo segue íntegro")


func test_without_a_port_nothing_is_sold() -> void:
	var rig: SaleRig = _build()
	rig.module.set_item_sale_port(null)
	_assert_refused(rig, EconomyCodes.NO_SALE_PORT)
	rig.module.set_item_sale_port(ItemSalePort.new())
	_assert_refused(rig, EconomyCodes.NO_SALE_PORT)


func test_a_module_without_price_params_refuses_with_an_unknown_market_instead_of_crashing() -> void:
	var module: EconomyModule = EconomyModule.new()
	module.set_item_sale_port(SaleRig.PortDouble.new())
	var quote: SaleReplies.SaleQuote = module.peek_sale_quote(1, 2, 3)
	assert_not_null(quote, "A cotação nunca devolve nulo.")
	assert_eq(quote.result.code, EconomyCodes.UNKNOWN_MARKET, "Sem `price_params` não há mercado: recusa limpa, sem erro de execução.")
	var sold: SaleReplies.SellResult = module.request_sell_item(1, 2, 3)
	assert_not_null(sold, "A venda nunca devolve nulo.")
	assert_eq(sold.result.code, EconomyCodes.UNKNOWN_MARKET, "A venda recusa do mesmo jeito.")


func test_the_checks_run_in_order_and_each_refusal_changes_nothing() -> void:
	var rig: SaleRig = _build()
	# O mercado fica sem fundos o tempo todo: só a ÚLTIMA conferência o acusa.
	rig.set_market_balance(0)
	rig.arm_ledger()
	rig.module.set_item_sale_port(null)
	_assert_refused(rig, EconomyCodes.NO_SALE_PORT, SaleRig.UNKNOWN, SaleRig.UNKNOWN)
	rig.module.set_item_sale_port(rig.port)
	rig.port.modes["can_take"] = SaleRig.MODE_FAIL
	_assert_refused(rig, EconomyCodes.UNKNOWN_MARKET, SaleRig.UNKNOWN, SaleRig.UNKNOWN)
	_assert_refused(rig, EconomyCodes.UNKNOWN_MARKET, rig.player, rig.player)
	_assert_refused(rig, EconomyCodes.UNKNOWN_OWNER, rig.market, SaleRig.UNKNOWN)
	_assert_refused(rig, EconomyCodes.UNKNOWN_OWNER, rig.market, rig.market)
	assert_true(rig.port.calls.is_empty(), "o can_take só é chamado depois de as partes passarem")
	_assert_refused(rig, SaleRig.REFUSED)
	rig.port.modes.clear()
	rig.port.add_item(2, rig.player, 0)
	_assert_refused(rig, EconomyCodes.BAD_VALUE, rig.market, rig.player, 2)
	rig.port.add_item(3, rig.player, -4)
	_assert_refused(rig, EconomyCodes.BAD_VALUE, rig.market, rig.player, 3)
	rig.drop_buyback()
	_assert_refused(rig, EconomyCodes.DATA_INVALID)
	rig.set_buyback(5000)
	_assert_refused(rig, EconomyCodes.MARKET_NO_FUNDS)


func test_a_closed_seller_or_market_is_refused_before_the_port() -> void:
	for close_market: bool in [false, true]:
		var rig: SaleRig = _build()
		rig.arm_ledger()
		rig.port.modes["can_take"] = SaleRig.MODE_FAIL
		assert_true(rig.state().book.close_owner(rig.market if close_market else rig.player).ok)
		_assert_refused(rig, EconomyCodes.OWNER_CLOSED)
		assert_true(rig.port.calls.is_empty(), "fechado: a porta nem é consultada")


func test_an_npc_may_sell_as_the_direction_rule_says() -> void:
	var rig: SaleRig = _build()
	var npc: int = rig.craft.res.runner.world.context.ids.next_id()
	assert_true(rig.module.request_open_owner(npc, EconomyModule.KIND_NPC).ok)
	rig.port.add_item(2, npc, SaleRig.VALUE)
	var before: int = rig.balance(npc)
	var sold: SaleReplies.SellResult = rig.module.request_sell_item(rig.market, npc, 2)
	assert_eq([sold.result.ok, sold.paid, rig.balance(npc)], [true, SaleRig.PAID, before + SaleRig.PAID])


func test_a_market_with_exactly_the_paid_sells_and_one_coin_less_refuses() -> void:
	var rig: SaleRig = _build()
	rig.set_market_balance(SaleRig.PAID - 1)
	_assert_refused(rig, EconomyCodes.MARKET_NO_FUNDS)
	var offer: SaleReplies.SaleQuote = rig.quote()
	assert_eq([offer.item_value, offer.paid], [SaleRig.VALUE, SaleRig.PAID], "a cotação ainda diz quanto o mercado pagaria")
	rig.set_market_balance(SaleRig.PAID)
	assert_true(rig.sell().result.ok)
	assert_eq(rig.balance(rig.market), 0)


func test_a_piece_refused_by_the_port_stays_and_nothing_is_paid() -> void:
	var rig: SaleRig = _build()
	rig.port.add_item(2, rig.market, SaleRig.VALUE)
	rig.port.add_item(3, rig.player, SaleRig.VALUE)
	rig.port.equipped.append(3)
	_assert_refused(rig, SaleRig.ITEM_UNKNOWN, rig.market, rig.player, 99)
	_assert_refused(rig, SaleRig.ITEM_NOT_HERE, rig.market, rig.player, 2)
	_assert_refused(rig, SaleRig.ITEM_IN_USE, rig.market, rig.player, 3)
	assert_eq(rig.port.items.size(), 3, "nenhuma peça saiu")


func test_a_payment_that_fails_changes_nothing_and_never_takes_the_piece() -> void:
	for mode: String in [SaleRig.MODE_FAIL, SaleRig.MODE_NULL]:
		var rig: SaleRig = _build()
		rig.arm_ledger().modes[1] = mode
		var before: Array[String] = rig.snapshot()
		var sold: SaleReplies.SellResult = rig.sell()
		assert_eq([sold.result.ok, sold.result.code, sold.paid], [false, SaleRig.LEDGER_REFUSED if mode == SaleRig.MODE_FAIL else EconomyCodes.SELL_FAILED, 0], mode)
		assert_eq(rig.snapshot(), before, "nada mudou (%s)" % mode)
		assert_eq(rig.port.calls, ["can_take", "transfer item_sale"] as Array[String], "o take não é chamado (%s)" % mode)
		assert_eq(rig.module.peek_integrity_fault(), "")
	assert_push_error_count(2)


func test_a_failing_take_is_undone_exactly_once_and_changes_no_balance() -> void:
	var rig: SaleRig = _build()
	rig.arm_ledger()
	rig.port.modes["take"] = SaleRig.MODE_FAIL
	var before: Array[int] = rig.balances()
	var money: int = rig.total_money()
	var goods: Array[Dictionary] = rig.module.peek_goods_conservation().rows
	rig.dispatch_events()
	var sold: SaleReplies.SellResult = rig.sell()
	assert_eq([sold.result.ok, sold.result.code, sold.item_value, sold.paid], [false, EconomyCodes.SELL_FAILED, 0, 0])
	assert_string_contains(sold.result.message, "DESFEITO")
	assert_eq(rig.port.calls, ["can_take", "transfer item_sale", "take", "transfer item_sale_undo"] as Array[String])
	assert_eq(rig.ledger.transfers, [[rig.market, rig.player, SaleRig.PAID, Ledger.REASON_ITEM_SALE], [rig.player, rig.market, SaleRig.PAID, Ledger.REASON_ITEM_SALE_UNDO]] as Array[Array], "UM estorno, do mesmo valor, no sentido contrário")
	assert_eq(rig.balances(), before, "saldos iguais aos de antes")
	assert_eq([rig.port.items.has(SaleRig.ITEM), rig.port.sold.size(), rig.dispatch_events()], [true, 0, 0], "a peça fica e não há evento")
	assert_eq([rig.total_money(), rig.moved(Ledger.REASON_ITEM_SALE), rig.moved(Ledger.REASON_ITEM_SALE_UNDO)], [money, SaleRig.PAID, SaleRig.PAID], "R1: só os totais por motivo avançam")
	assert_eq(rig.module.peek_goods_conservation().rows, goods)
	assert_eq(rig.module.peek_integrity_fault(), "")
	assert_true(rig.module.validate().is_empty())
	assert_push_error("DESFEITO")


func test_repeating_a_failing_sale_never_accumulates_and_a_sold_piece_is_not_paid_twice() -> void:
	var rig: SaleRig = _build()
	var before: Array[int] = rig.balances()
	rig.port.modes["take"] = SaleRig.MODE_FAIL
	for attempt: int in 4:
		assert_eq(rig.sell().result.code, EconomyCodes.SELL_FAILED)
		assert_eq([rig.balances(), rig.port.items.has(SaleRig.ITEM)], [before, true], "tentativa %d: saldos e peça iguais" % attempt)
	assert_eq([rig.moved(Ledger.REASON_ITEM_SALE), rig.moved(Ledger.REASON_ITEM_SALE_UNDO)], [4 * SaleRig.PAID, 4 * SaleRig.PAID])
	rig.port.modes.clear()
	assert_true(rig.sell().result.ok)
	var after: Array[int] = rig.balances()
	assert_eq(rig.sell().result.code, SaleRig.ITEM_UNKNOWN, "a peça não existe mais")
	assert_eq([rig.balances(), rig.port.sold.size()], [after, 1], "não paga de novo")
	assert_push_error_count(4)


func test_a_take_and_an_undo_that_both_fail_are_an_integrity_fault_that_blocks_sale_and_craft() -> void:
	for mode: String in [SaleRig.MODE_FAIL, SaleRig.MODE_NULL]:
		var rig: SaleRig = _build()
		rig.arm_ledger().modes[2] = mode
		rig.port.modes["take"] = SaleRig.MODE_FAIL
		var before: Array[int] = rig.balances()
		var money: int = rig.total_money()
		var sold: SaleReplies.SellResult = rig.sell()
		assert_eq([sold.result.ok, sold.result.code, sold.paid], [false, EconomyCodes.INTEGRITY_FAULT, 0], mode)
		var fault: String = rig.module.peek_integrity_fault()
		assert_eq(fault, sold.result.message)
		assert_false(JSON.stringify(rig.module.serialize()).contains("integrity"), "a falha de integridade NÃO é salva (%s)" % mode)
		for part: String in ["mercado %d" % rig.market, "vendedor %d" % rig.player, "item_id %d" % SaleRig.ITEM, "pago %d" % SaleRig.PAID]:
			assert_string_contains(fault, part)
		assert_eq(rig.balances(), [before[0] - SaleRig.PAID, before[1] + SaleRig.PAID] as Array[int], "o pagamento fica, só na memória")
		assert_eq([rig.port.items.has(SaleRig.ITEM), rig.total_money()], [true, money], "a peça fica e nenhum dinheiro nasce")
		_assert_everything_blocked(rig)
	assert_push_error_count(2)


func test_a_take_that_does_not_answer_is_an_integrity_fault_without_any_undo() -> void:
	var rig: SaleRig = _build()
	rig.port.modes["take"] = SaleRig.MODE_NULL
	rig.arm_ledger()
	var before: Array[int] = rig.balances()
	var sold: SaleReplies.SellResult = rig.sell()
	assert_eq([sold.result.ok, sold.result.code, sold.paid], [false, EconomyCodes.INTEGRITY_FAULT, 0])
	assert_eq(rig.ledger.transfers.size(), 1, "só o pagamento: nenhum estorno é pedido")
	assert_eq(rig.balances(), [before[0] - SaleRig.PAID, before[1] + SaleRig.PAID] as Array[int])
	assert_string_contains(rig.module.peek_integrity_fault(), "NÃO houve estorno")
	assert_false(JSON.stringify(rig.module.serialize()).contains("integrity"), "a falha de integridade NÃO é salva")
	_assert_everything_blocked(rig)
	assert_push_error("FALHA DE INTEGRIDADE")


func test_a_can_take_that_does_not_answer_is_a_clean_failure() -> void:
	var rig: SaleRig = _build()
	rig.port.modes["can_take"] = SaleRig.MODE_NULL
	rig.arm_ledger()
	_assert_refused(rig, EconomyCodes.SELL_FAILED)
	assert_eq(rig.module.peek_integrity_fault(), "", "não é falha de integridade")
	rig.port.modes.clear()
	assert_true(rig.sell().result.ok, "a venda seguinte é aceita")
	assert_push_error_count(2)


func test_a_fault_born_in_the_craft_blocks_the_sale_too() -> void:
	var rig: SaleRig = _build()
	rig.craft.start_and_wait()
	rig.craft.store.refuse = true
	rig.craft.port.modes["undo_deliver"] = CraftRig.MODE_FAIL
	assert_eq(rig.craft.finish().result.code, EconomyCodes.INTEGRITY_FAULT)
	var before: Array[String] = rig.snapshot()
	assert_eq([rig.sell().result.code, rig.quote().result.code], [EconomyCodes.INTEGRITY_FAULT, EconomyCodes.INTEGRITY_FAULT])
	assert_eq(rig.snapshot(), before)
	assert_true(rig.port.calls.is_empty(), "a guarda de entrada nem chega à porta")
	assert_push_error("FALHA DE INTEGRIDADE")


func test_a_clean_load_clears_the_fault_and_keeps_the_port() -> void:
	var rig: SaleRig = _build()
	var clean: Dictionary = rig.module.serialize()
	rig.port.modes["take"] = SaleRig.MODE_NULL
	assert_eq(rig.sell().result.code, EconomyCodes.INTEGRITY_FAULT)
	assert_true(rig.module.on_load(clean).ok)
	assert_eq(rig.module.peek_integrity_fault(), "")
	assert_true(rig.module.validate().is_empty())
	rig.port.modes.clear()
	assert_true(rig.sell().result.ok, "a porta continua ligada depois da carga")
	assert_push_error("FALHA DE INTEGRIDADE")


func test_a_save_before_and_after_a_sale_never_shows_a_half_state() -> void:
	var rig: SaleRig = _build()
	var before: Array[int] = rig.balances()
	var block_before: Dictionary = rig.module.serialize()
	rig.port.modes["take"] = SaleRig.MODE_FAIL
	assert_false(rig.sell().result.ok)
	var block_undone: Dictionary = rig.module.serialize()
	rig.port.modes.clear()
	assert_true(rig.sell().result.ok)
	var after: Array[int] = rig.balances()
	var block_after: Dictionary = rig.module.serialize()
	var paid: int = SaleRig.PAID
	for case: Array in [[block_before, before, 0, 0], [block_undone, before, paid, paid], [block_after, after, 2 * paid, paid]]:
		var block: Dictionary = case[0]
		var loaded: SaleRig = SaleRig.build_from(block, rig.player)
		_rigs.append(loaded)
		assert_eq(loaded.balances(), case[1])
		assert_eq([loaded.moved(Ledger.REASON_ITEM_SALE), loaded.moved(Ledger.REASON_ITEM_SALE_UNDO)], [case[2], case[3]])
		assert_eq(JSON.stringify(loaded.module.serialize()), JSON.stringify(block), "salvar de novo dá o mesmo bloco")
		assert_true(loaded.sell().result.ok, "o jogo carregado vende pela porta que a montagem ligou")
	assert_push_error("DESFEITO")


func _build(buyback_bp: int = 0) -> SaleRig:
	var rig: SaleRig = SaleRig.build(buyback_bp)
	_rigs.append(rig)
	return rig


## A recusa: a cotação e a venda dão o MESMO código, nada muda no bloco nem no hash, nenhuma transferência é pedida e a peça não é tirada.
func _assert_refused(rig: SaleRig, code: String, market: int = -1, seller: int = -1, item_id: int = SaleRig.ITEM) -> void:
	var market_id: int = rig.market if market < 0 else market
	var seller_id: int = rig.player if seller < 0 else seller
	var before: Array[String] = rig.snapshot()
	var transfers: int = 0 if rig.ledger == null else rig.ledger.transfers.size()
	var offer: SaleReplies.SaleQuote = rig.module.peek_sale_quote(market_id, seller_id, item_id)
	var sold: SaleReplies.SellResult = rig.module.request_sell_item(market_id, seller_id, item_id)
	assert_eq([offer.result.ok, offer.result.code, sold.result.ok, sold.result.code], [false, code, false, code], "a recusa %s" % code)
	assert_eq([sold.item_value, sold.paid], [0, 0])
	assert_eq(rig.snapshot(), before, "%s: nada muda" % code)
	assert_eq(0 if rig.ledger == null else rig.ledger.transfers.size(), transfers, "%s: nenhum pagamento" % code)
	assert_false(rig.port.calls.has("take"), "%s: a peça não é tirada" % code)


## Com a falha de integridade: venda, cotação e fabricação recusam sem mudar nada nem chamar nada, e o `validate()` a acusa (é por ele que a trava de salvar enxerga).
func _assert_everything_blocked(rig: SaleRig) -> void:
	var before: Array[String] = rig.snapshot()
	var calls: Array[String] = rig.port.calls.duplicate()
	var codes: Array[String] = [rig.sell().result.code, rig.quote().result.code, rig.craft.start().result.code, rig.craft.finish().result.code]
	assert_eq(codes, [EconomyCodes.INTEGRITY_FAULT, EconomyCodes.INTEGRITY_FAULT, EconomyCodes.INTEGRITY_FAULT, EconomyCodes.INTEGRITY_FAULT] as Array[String])
	assert_eq(rig.snapshot(), before, "bloqueado: nada muda")
	assert_eq([rig.port.calls, rig.craft.port.calls.size()], [calls, 0], "bloqueado: nenhuma porta nem o Ledger são chamados")
	var problems: Array[String] = rig.module.validate()
	assert_true(not problems.is_empty() and problems[0].begins_with("[integrity] "), "o validate() acusa primeiro: %s" % str(problems))
