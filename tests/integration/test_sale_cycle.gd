extends GutTest
## LW-148c C5-T6 (docs/modules/economy.md, 18.12; docs/modules/app.md, A7): o CICLO COMPLETO do jogador PELA PONTE, no JOGO REAL do app (`SaleCycleGame`: dados reais, a população de NPCs, só `--headless`, sem janela): COLETAR no bosque, COMPRAR o metal no mercado A, FABRICAR a espada na oficina, VENDÊ-LA ao mercado A e receber o dinheiro. É o que a tela chama; tudo o que se confere é lido pelas leituras da ponte (`peek_*`) e pelos livros.
## Prova: (a) o dinheiro final é o inicial MENOS o custo do metal MAIS o que a venda pagou (conta à mão, com os números lidos); o mercado perdeu exatamente o que o jogador ganhou; a soma de todas as contas e o `validate` fecham a cada passo; a peça SUMIU e as do kit seguem; o metal foi destruído com o motivo `forged`; `ItemSold` e `GoodsForged` saem UMA vez; repetir a venda é recusado sem mudar nada, byte a byte; a proficiência subiu 1 uso. (b) O 2º ciclo fecha na conta com o preço NOVO do metal. (c) Vender longe, a peça equipada e o mercado sem fundos são recusados sem mudar nada (3 vezes cada). (d) F5 antes da venda e F9: a peça E o dinheiro voltam e vender de novo paga o mesmo.

const MAX_MINUTES: int = 40
const SOLD_KEY: String = "sale.sold"
## A 2ª espada Comum seguida no mesmo mercado paga 10% a menos (E1: uma compra recente; 50 vira 45).
const PAID_SECOND_COMMON: int = 45
const REPEATS: int = 3
const SOME_FUNDS: int = 10
const QUALITY_TIER: String = "common"
const WOOD_GATHER_MINUTES: int = 5

var _game: SaleCycleGame


func before_each() -> void:
	_game = SaleCycleGame.open("lw148ct6_cycle")
	_game.open_player()
	assert_eq(_game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")


func after_each() -> void:
	_game.release()


## `[soma de todas as contas, criado, destruído]` do dinheiro (a soma é a de TODOS: jogador, mercados, NPCs).
func _money() -> Array:
	var query: EconomyReplies.ConservationQuery = _game.economy().peek_conservation()
	return [query.sum, query.created, query.destroyed]


## Os motivos do `Ledger` cujos totais mudaram de `before` para `after`.
func _changed(before: Dictionary, after: Dictionary) -> Array[String]:
	var changed: Array[String] = []
	for reason: String in after:
		if before.get(reason, [0, 0, 0]) != after[reason]:
			changed.append(reason)
	changed.sort()
	return changed


## Os pares `bem.motivo` cujo total de bens destruídos mudou de `before` para `after`.
func _destroyed_changes(before: Dictionary, after: Dictionary) -> Array[String]:
	var changed: Array[String] = []
	for good_id: String in after:
		var rows: Dictionary = after[good_id]
		for reason: String in rows:
			if int((before.get(good_id, {}) as Dictionary).get(reason, 0)) != int(rows[reason]):
				changed.append("%s.%s" % [good_id, reason])
	changed.sort()
	return changed


## Anda `minutes` minutos UM a UM e confere a cada passo que o dinheiro, os bens e o `world.validate()` fecham.
func _run_closed(minutes: int) -> void:
	assert_true(minutes >= 0 and minutes <= MAX_MINUTES, "A espera é curta (%d minutos)." % minutes)
	for _step: int in minutes:
		_game.wait(1)
		assert_eq(_game.broken(), [] as Array[String], "Fecha no minuto %d." % _game.minute())


## O estado inteiro de agora (o hash do mundo, o que o F9 devolve e o salvamento de cada módulo): para provar que uma recusa não mexe em nada, byte a byte.
func _frozen() -> Array:
	return [_game.world_hash(), _game.snapshot(), _game.serialized()]


## FERRAMENTA: a coleta de madeira exige um machado de pedra (`axe_stone`, S6b) na mochila; o jogador a COMPRA no mercado A pela ponte (a cotação lida antes, o que o mercado recebeu). Devolve o que pagou.
func _buy_tool() -> int:
	assert_true(_game.go_market().ok, "O jogador está junto do mercado A.")
	var quote: BridgePlayerEconomyReplies.TradeQuoteReply = _game.quote(SaleAppGame.SETTLEMENT, 1, SaleCycleGame.TOOL)
	assert_true(quote.result.ok, quote.result.message)
	var funds_before: int = _game.funds()
	var market_before: int = _game.market_funds()
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = _game.buy(SaleAppGame.SETTLEMENT, 1, SaleCycleGame.TOOL)
	assert_true(bought.result.ok, bought.result.message)
	assert_eq([bought.quantity, bought.total], [1, quote.total], "Comprou a ferramenta pelo preço da cotação.")
	assert_eq([funds_before - _game.funds(), _game.market_funds() - market_before], [quote.total, quote.total], "O jogador pagou o que o mercado recebeu.")
	assert_eq(_game.held(SaleCycleGame.TOOL), 1, "A ferramenta está na mochila.")
	assert_eq(_game.broken(), [] as Array[String], "Depois da compra os livros fecham.")
	return bought.total


## COLETA: o jogador junto do bosque parte, o relógio anda a duração e conclui; o bem entra na mochila e o ponto gasta o que deu.
func _gather() -> void:
	assert_true(_game.go_wood().ok, "O jogador está junto do bosque.")
	var wood_before: int = _game.held(SaleCycleGame.WOOD)
	var stock_before: int = _game.wood_node().stock
	var started: BridgePlayerGatheringReplies.StartReply = _game.bridge().request_start_gather(_game.player, SaleCycleGame.WOOD_POI)
	assert_true(started.result.ok, started.result.message)
	assert_eq(started.ends_minute - _game.minute(), WOOD_GATHER_MINUTES, "A coleta dura o que o dado do ponto manda.")
	_run_closed(WOOD_GATHER_MINUTES)
	var done: BridgePlayerGatheringReplies.FinishReply = _game.bridge().request_finish_gather(_game.player)
	assert_true(done.result.ok, done.result.message)
	assert_eq(done.good_id, SaleCycleGame.WOOD, "Coletou madeira.")
	assert_gt(done.quantity, 0, "E veio alguma coisa.")
	assert_eq(_game.held(SaleCycleGame.WOOD) - wood_before, done.quantity, "O bem coletado ENTROU na mochila.")
	assert_eq(stock_before - _game.wood_node().stock, done.quantity, "O ponto GASTOU o que deu.")
	assert_eq(_game.broken(), [] as Array[String], "Depois da coleta os livros fecham.")


## COMPRA: o jogador junto do mercado A compra o metal de uma espada pela ponte e confere a conta: a cotação lida ANTES, o que o jogador pagou, o que o mercado recebeu (o mesmo valor). Devolve o que pagou.
func _buy_metal() -> int:
	assert_true(_game.go_market().ok, "O jogador está junto do mercado A.")
	var quote: BridgePlayerEconomyReplies.TradeQuoteReply = _game.quote(SaleAppGame.SETTLEMENT)
	assert_true(quote.result.ok, quote.result.message)
	assert_gt(quote.total, 0, "O metal custa dinheiro.")
	var funds_before: int = _game.funds()
	var market_before: int = _game.market_funds()
	var metal_before: int = _game.held()
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = _game.buy(SaleAppGame.SETTLEMENT)
	assert_true(bought.result.ok, bought.result.message)
	assert_eq([bought.quantity, bought.total], [SaleAppGame.CRAFT_METAL, quote.total], "Comprou o que a cotação disse, pelo preço dela.")
	assert_eq([funds_before - _game.funds(), _game.market_funds() - market_before], [quote.total, quote.total], "O jogador pagou o que o mercado recebeu, até o último centavo.")
	assert_eq(_game.held() - metal_before, SaleAppGame.CRAFT_METAL, "O metal está na mochila.")
	assert_eq(_game.broken(), [] as Array[String], "Depois da compra os livros fecham.")
	return bought.total


## FABRICAÇÃO: junto da oficina parte a sessão, o relógio anda e conclui. Devolve a espada NOVA (nenhuma além das de `kit_ids`) depois de conferir que o metal desceu 2 e que fabricar não move dinheiro.
func _forge(kit_ids: Array[int]) -> BridgePlayerItemsReplies.PlayerItemEntry:
	assert_true(_game.go_workshop().ok, "O jogador está junto da oficina.")
	var metal_before: int = _game.held()
	var funds_before: int = _game.funds()
	assert_eq(_game.new_swords(kit_ids).size(), 0, "Antes de fabricar não há espada nova.")
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start_forge()
	assert_true(started.result.ok, started.result.message)
	_run_closed(started.ends_minute - _game.minute())
	var destroyed_before: Dictionary = _game.goods_destroyed()
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish_forge()
	assert_true(done.result.ok, done.result.message)
	assert_eq(_destroyed_changes(destroyed_before, _game.goods_destroyed()), ["metal.forged"] as Array[String], "Ao concluir, o único livro de destruição que mexeu foi o do metal com o motivo `forged`.")
	var made: Array[BridgePlayerItemsReplies.PlayerItemEntry] = _game.new_swords(kit_ids)
	assert_eq(made.size(), 1, "UMA espada nova.")
	assert_eq([made[0].def_id, made[0].quality, made[0].quality_tier], [SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON, QUALITY_TIER], "De qualidade 30 (Comum): o Aprendiz.")
	assert_eq(metal_before - _game.held(), SaleAppGame.CRAFT_METAL, "O metal desceu 2.")
	assert_eq(_game.funds(), funds_before, "Fabricar não move dinheiro.")
	return made[0]


## Junto do mercado A: a lista de venda mostra a peça nova como vendável pelo valor e pelo preço da conta à mão; a equipada (se há) é recusada com a chave do `character`.
func _check_offers(piece_id: int) -> void:
	assert_true(_game.go_market().ok)
	var listed: BridgePlayerSalesReplies.SaleOffersReply = _game.offers()
	assert_true(listed.result.ok, listed.result.message)
	var found: bool = false
	var equipped_seen: int = 0
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in listed.offers:
		if entry.item_id == piece_id:
			found = true
			assert_eq([entry.sellable, entry.def_id, entry.item_value, entry.paid], [true, SaleAppGame.SWORD, SaleAppGame.VALUE_COMMON, SaleAppGame.PAID_COMMON], "A peça nova aparece vendável: vale 100, paga 50.")
		elif entry.equipped_slot != "":
			equipped_seen += 1
			assert_eq([entry.sellable, entry.refusal_code], [false, CharacterModule.CODE_ITEM_IN_USE], "A peça equipada é recusada.")
	assert_true(found, "A peça fabricada está na lista de venda.")
	assert_eq(equipped_seen, 1, "A espada do kit, vestida, aparece na lista e recusada.")


## VENDA com a conta à mão: devolve o que a venda pagou, depois de conferir o dinheiro, o mercado, a soma de todas as contas, os motivos do `Ledger` e a peça sumida.
func _sell_and_check(piece_id: int, kit_ids: Array[int], expected_paid: int = SaleAppGame.PAID_COMMON) -> int:
	var funds_before: int = _game.funds()
	var market_before: int = _game.market_funds()
	var money_before: Array = _money()
	var reasons_before: Dictionary = _game.money_by_reason()
	var sold: BridgePlayerSalesReplies.SellItemReply = _game.sell(piece_id)
	assert_true(sold.result.ok, sold.result.message)
	assert_eq([sold.item_id, sold.item_value, sold.paid, sold.text_key], [piece_id, SaleAppGame.VALUE_COMMON, expected_paid, SOLD_KEY], "Vendeu a peça nova: vale 100 e paga o que a conta à mão diz (100 x 5000 / 10000 = 50, menos a queda por venda recente).")
	assert_eq([_game.funds() - funds_before, market_before - _game.market_funds()], [sold.paid, sold.paid], "O jogador ganhou o que o mercado perdeu, até o último centavo.")
	assert_eq(_money(), money_before, "A SOMA de todas as contas, o criado e o destruído ficaram como estavam.")
	assert_eq(_changed(reasons_before, _game.money_by_reason()), ["item_sale"] as Array[String], "Só o motivo `item_sale` do Ledger mexeu.")
	assert_eq(_game.money_by_reason()["item_sale"][0] - int(reasons_before.get("item_sale", [0])[0]), sold.paid, "E mexeu o que a venda pagou.")
	assert_false(_game.item_ids().has(piece_id), "A peça SUMIU do `character`.")
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in _game.bridge().peek_player_items(_game.player).items:
		assert_ne(entry.item_id, piece_id, "E nenhuma linha da ponte tem aquele id.")
	for kept: int in kit_ids:
		assert_true(_game.item_ids().has(kept), "A peça %d do kit segue." % kept)
	assert_eq(_game.broken(), [] as Array[String], "Depois da venda os livros fecham.")
	return sold.paid


func test_the_first_cycle_gathers_buys_forges_sells_and_the_account_closes_by_hand() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	var kit_sword: int = _game.swords()[0].item_id
	assert_true(_game.equip(kit_sword).ok, "O jogador veste a espada do kit.")
	var funds_start: int = _game.funds()
	var money_start: Array = _money()
	var sold_events: Array[SimEvent] = _game.listen_sold()
	var forged_events: Array[SimEvent] = _game.listen_forged()
	var tool_cost: int = _buy_tool()
	_gather()
	var metal_cost: int = _buy_metal()
	var sword: BridgePlayerItemsReplies.PlayerItemEntry = _forge(kit_ids)
	assert_eq(_game.forged_total(), SaleAppGame.CRAFT_METAL, "O livro de bens registra os 2 de metal como destruídos com o motivo `forged`.")
	assert_eq(_game.skill(), _game.expected_skill(1), "UM uso de `forging`: nível e pontos são os da regra da habilidade.")
	_check_offers(sword.item_id)
	var paid: int = _sell_and_check(sword.item_id, kit_ids)
	assert_eq(_game.funds(), funds_start - tool_cost - metal_cost + paid, "A CONTA À MÃO: o dinheiro final é o inicial menos a ferramenta e o metal mais o que a venda pagou.")
	_game.wait(1)
	assert_eq([sold_events.size(), forged_events.size()], [1, 1], "`ItemSold` e `GoodsForged` saíram UMA vez cada.")
	var event: ItemSold = sold_events[0] as ItemSold
	assert_eq([event.item_id, event.def_id, event.seller_id, event.market_id], [sword.item_id, SaleAppGame.SWORD, _game.player, _game.market_id()], "O `ItemSold` traz a peça, o vendedor e o mercado.")
	assert_eq(event.origin_owner_id, IdGenerator.NO_ID, "Com a marca de origem da peça fabricada: a instância forjada nasce SEM marca (0; character.md E4).")
	var forged: GoodsForged = forged_events[0] as GoodsForged
	assert_eq([forged.owner_id, forged.good_id, forged.quantity, forged.item_def_id], [_game.player, SaleAppGame.METAL, SaleAppGame.CRAFT_METAL, SaleAppGame.SWORD], "O `GoodsForged` traz o metal destruído e a espada.")
	assert_eq([_money()[1], _money()[2]], [money_start[1], money_start[2]], "Nenhuma moeda nasceu nem sumiu no ciclo inteiro.")
	assert_eq(_game.broken(), [] as Array[String])
	var frozen: Array = _frozen()
	for _repeat: int in REPEATS:
		var again: BridgePlayerSalesReplies.SellItemReply = _game.sell(sword.item_id)
		assert_eq([again.result.ok, again.result.code, again.paid, again.item_value], [false, CharacterModule.CODE_ITEM_UNKNOWN, 0, 0], "Repetir a venda da peça que já saiu é recusado, sem pagar nada.")
		assert_true(_frozen() == frozen, "E o estado fica IGUAL, byte a byte.")
	_game.wait(1)
	assert_eq([sold_events.size(), _game.funds()], [1, funds_start - tool_cost - metal_cost + paid], "Nenhum `ItemSold` a mais e o saldo não mexeu.")
	gut.p("ciclo 1: ferramenta %d, metal %d, pagou %d, líquido do ciclo (sem a ferramenta) %d, dinheiro %d -> %d" % [tool_cost, metal_cost, paid, paid - metal_cost, funds_start, _game.funds()])


func test_a_second_cycle_closes_the_account_with_the_new_metal_price() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	var funds_start: int = _game.funds()
	assert_true(_game.go_market().ok)
	var first_quote: BridgePlayerEconomyReplies.TradeQuoteReply = _game.quote(SaleAppGame.SETTLEMENT)
	var first_cost: int = _buy_metal()
	assert_eq(first_cost, first_quote.total, "O 1º metal custou o que a cotação do começo dizia.")
	var first_sword: BridgePlayerItemsReplies.PlayerItemEntry = _forge(kit_ids)
	assert_true(_game.go_market().ok)
	var first_paid: int = _sell_and_check(first_sword.item_id, kit_ids)
	assert_eq(_game.funds(), funds_start - first_cost + first_paid)
	assert_gt(first_paid, first_cost, "A espada comum vende por mais que o metal gasto nela (o ofício deixa de dar prejuízo no começo).")
	var second_quote: BridgePlayerEconomyReplies.TradeQuoteReply = _game.quote(SaleAppGame.SETTLEMENT)
	assert_gt(second_quote.total, first_cost, "O preço do metal SUBIU: o 2º ciclo é mais caro.")
	var short: int = second_quote.total - _game.funds()
	if short > 0:
		gut.p("capital de teste: faltavam %d moedas para o 2º metal em A (o jogador novo tem 100)." % short)
		assert_true(_game.top_up(short).ok, "O capital de teste entra pelo Ledger.")
	var funds_before_second: int = _game.funds()
	var second_cost: int = _buy_metal()
	assert_eq(second_cost, second_quote.total, "O 2º metal custou o preço NOVO, o da cotação lida antes.")
	var second_sword: BridgePlayerItemsReplies.PlayerItemEntry = _forge(kit_ids)
	assert_true(_game.go_market().ok)
	var second_paid: int = _sell_and_check(second_sword.item_id, kit_ids, PAID_SECOND_COMMON)
	assert_eq(_game.funds(), funds_before_second - second_cost + second_paid, "A conta à mão do 2º ciclo fecha com o preço novo do metal.")
	assert_eq(_game.skill(), _game.expected_skill(2), "DOIS usos de `forging`.")
	assert_eq(_game.forged_total(), 2 * SaleAppGame.CRAFT_METAL, "O metal destruído é 2 por ciclo.")
	_game.wait(1)
	assert_eq(_game.broken(), [] as Array[String])
	gut.p("ciclo 2: metal %d (o 1º foi %d), pagou %d, líquido %d" % [second_cost, first_cost, second_paid, second_paid - second_cost])


func test_the_refusals_through_the_bridge_change_nothing() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	assert_true(_game.give_metal().ok, "O estoque de um mercado dá o metal do ciclo.")
	assert_true(_game.go_workshop().ok)
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.forge()
	assert_true(done.result.ok, done.result.message)
	var made: Array[BridgePlayerItemsReplies.PlayerItemEntry] = _game.new_swords(kit_ids)
	assert_eq(made.size(), 1, "UMA espada fabricada.")
	var piece: int = made[0].item_id
	assert_true(_game.go_far_from_market().ok, "O jogador vai a 80 m do mercado.")
	_game.settle()
	var far: Array = _frozen()
	for _repeat: int in REPEATS:
		var refused: BridgePlayerSalesReplies.SellItemReply = _game.sell(piece)
		assert_eq([refused.result.code, refused.text_key, refused.paid], [MarketReach.CODE_PLACE_TOO_FAR, "sale.too_far", 0], "Longe do mercado: a ponte recusa.")
		assert_true(_frozen() == far, "E nada muda.")
	assert_true(_game.go_market().ok)
	assert_true(_game.equip(piece).ok, "O jogador veste a peça fabricada.")
	_game.settle()
	var worn: Array = _frozen()
	for _repeat: int in REPEATS:
		var equipped: BridgePlayerSalesReplies.SellItemReply = _game.sell(piece)
		assert_eq([equipped.result.code, equipped.text_key, equipped.paid], [CharacterModule.CODE_ITEM_IN_USE, "sale.in_use", 0], "A peça EQUIPADA é recusada.")
		assert_true(_frozen() == worn, "E nada muda.")
	assert_true(_game.character().request_unequip(_game.player, "weapon").ok, "A peça volta à mochila.")
	var market_funds: int = _game.market_funds()
	_game.set_market_funds(SOME_FUNDS)
	_game.settle()
	var poor: Array = _frozen()
	for _repeat: int in REPEATS:
		var broke: BridgePlayerSalesReplies.SellItemReply = _game.sell(piece)
		assert_eq([broke.result.code, broke.text_key, broke.paid], [EconomyCodes.MARKET_NO_FUNDS, "sale.market_no_funds", 0], "O mercado sem fundos recusa, com a chave dele (`ECON_MARKET_NO_FUNDS`).")
		assert_true(_frozen() == poor, "E nada muda.")
	_game.set_market_funds(market_funds)
	var sold: BridgePlayerSalesReplies.SellItemReply = _game.sell(piece)
	assert_true(sold.result.ok, "Com os fundos de volta a venda passa: %s" % sold.result.message)
	assert_eq(_game.broken(), [] as Array[String])


func test_f5_before_the_sale_and_f9_bring_the_piece_and_the_money_back() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	assert_true(_game.give_metal().ok)
	assert_true(_game.go_workshop().ok)
	var made_ok: BridgePlayerCraftingReplies.FinishCraftReply = _game.forge()
	assert_true(made_ok.result.ok, made_ok.result.message)
	var piece: int = _game.new_swords(kit_ids)[0].item_id
	assert_true(_game.go_market().ok)
	_game.settle()
	var before: Dictionary = _game.snapshot()
	var forged_before: int = _game.forged_total()
	assert_true(_game.f5().ok, "O F5 ANTES da venda.")
	var first: BridgePlayerSalesReplies.SellItemReply = _game.sell(piece)
	assert_true(first.result.ok, first.result.message)
	assert_eq(first.paid, SaleAppGame.PAID_COMMON)
	_game.settle()
	assert_true(_game.f9().ok, "O F9 do save de antes.")
	assert_eq(_game.snapshot(), before, "A peça E o dinheiro voltaram: o mesmo jogador, o mesmo mercado, o mesmo relógio.")
	assert_true(_game.item_ids().has(piece), "A peça fabricada está de volta.")
	assert_eq(_game.forged_total(), forged_before, "E o metal destruído é o de antes.")
	assert_eq(_game.broken(), [] as Array[String], "O mundo carregado fecha.")
	var heard: Array[SimEvent] = _game.listen_sold()
	var again: BridgePlayerSalesReplies.SellItemReply = _game.sell(piece)
	assert_true(again.result.ok, "Depois do carregar a venda funciona de novo: %s" % again.result.message)
	assert_eq([again.item_value, again.paid, _game.funds() - int(before["funds"])], [first.item_value, first.paid, first.paid], "Com o MESMO `paid`, pago UMA vez.")
	_game.wait(1)
	assert_eq(heard.size(), 1, "O `ItemSold` do mundo carregado saiu UMA vez.")
	assert_eq(_game.broken(), [] as Array[String])
