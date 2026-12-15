extends GutTest
## LW-148c C5-T6 (docs/modules/economy.md, 18.12; docs/economia/liquidez-dos-mercados-01-12.md): o SOAK CURTO e DETERMINÍSTICO da VENDA, no JOGO REAL do app (`SaleCycleGame`, com os 138 NPCs; só `--headless`, sem janela), como teste de integração comum. O jogador repete por 3 DIAS simulados o ciclo COMPRAR o metal, FABRICAR a espada e VENDÊ-LA ao mercado A, um patamar por dia: Aprendiz (Comum), Profissional (Bem-feita) e Mestre (Excelente). Os níveis são dados de teste (`level_to`: 25 e 60, os marcos de `skills.json`).
## Três rodadas com a MESMA semente: duas iguais e uma de CONTROLE em que o jogador compra e fabrica tudo igual, mas NÃO vende. REPROVA: (1) a conservação do dinheiro e dos bens e o `validate` fecham todo ciclo e todo dia; (2) as duas rodadas dão o MESMO `state_hash` (por dia e no fim) e o mesmo estado serializado; (3) as peças são o kit mais as fabricadas menos as vendidas; (4) cada venda pagou EXATAMENTE `max(1, floor(item_value x 5000 / 10000))` com o `item_value` da faixa (`value_bp` 10000, 20000 e 25000), menos 10% por compra recente do mesmo tipo no mercado (E1; `market_renewal.json`: 2 esquecidas por dia); (5) moeda só nasce pelo capital de teste e pela renovação do caixa dos mercados (`external_trade`).
## REGISTRA (não reprova; sai com `gut.p`): a cotação do metal em A, B e C no dia 0; por ciclo o custo do metal, o `paid` e o líquido; o saldo e o estoque de metal dos mercados no começo de cada dia; quantas vezes apareceram `ECON_MARKET_NO_FUNDS`, `ECON_INSUFFICIENT_STOCK` e as demais recusas; o capital de teste que o jogador precisou; e os NPCs (vivos, mortos, dinheiro) COMPARADOS com o controle.

const DAYS: int = 3
const CYCLES_PER_DAY: int = 3
const SLOT_MINUTES: int = 480
const DAY_MINUTES: int = 1440
const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const QUOTED: Array[int] = [2, 4, 8]
## Quantas espadas compradas há pouco o mercado A lembra em cada uma das 9 vendas: 3 por dia, e 2 esquecidas na virada de cada dia (E1-2). Cada lembrança tira 10% do preço.
const RECENT_BY_SALE: Array[int] = [0, 1, 2, 1, 2, 3, 2, 3, 4]
## A renovação (`period_days` 2) fecha o dia 2 do mundo, na noite do 2º dia do soak; o teto é o `cash_cap` de `market_renewal.json`.
const RENEWAL_MINUTE: int = 2 * DAY_MINUTES
const CASH_CAP: int = 3000
## O patamar de cada dia: o nome, a faixa de qualidade que sai, o nível da `forging` (os marcos 25 e 60 de `skills.json`) e o `value_bp` da faixa (`quality_tiers.json`).
const TIERS: Array[Dictionary] = [
	{"name": "Aprendiz", "tier": "common", "level": 0, "value_bp": 10000, "quality": 30},
	{"name": "Profissional", "tier": "well_made", "level": 25, "value_bp": 20000, "quality": 55},
	{"name": "Mestre", "tier": "excellent", "level": 60, "value_bp": 25000, "quality": 85},
]
const DEFS: Array[Dictionary] = [
	{"def": "item_sword", "base": 100, "values": [100, 200, 250], "paid": [50, 100, 125]},
	{"def": "item_armor_light", "base": 70, "values": [70, 140, 175], "paid": [35, 70, 87]},
	{"def": "item_armor_heavy", "base": 140, "values": [140, 280, 350], "paid": [70, 140, 175]},
]


func _count(report: Dictionary, code: String) -> void:
	var refusals: Dictionary = report["refusals"]
	refusals[code] = int(refusals.get(code, 0)) + 1


## O saldo e o estoque de metal dos três mercados (A, B, C), para saber POR QUE uma compra ou venda foi recusada.
func _market_rows(game: SaleCycleGame) -> Array:
	var balances: Array[int] = []
	var stocks: Array[int] = []
	for settlement: String in SETTLEMENTS:
		balances.append(game.balance_of(settlement))
		stocks.append(game.economy().peek_stock(game.market_of(settlement), SaleAppGame.METAL).value)
	return [balances, stocks, game.funds()]


## A cotação de `QUANTITY` unidades de metal em cada mercado, no dia 0, ANTES de qualquer compra: `[A, B, C]` para 2, 4 e 8 (-1 = recusada).
func _quotes(game: SaleCycleGame) -> Dictionary:
	var found: Dictionary = {}
	for quantity: int in QUOTED:
		var totals: Array[int] = []
		for settlement: String in SETTLEMENTS:
			assert_true(game.go_to(settlement).ok)
			var quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.quote(settlement, quantity)
			totals.append(quote.total if quote.result.ok else -1)
		found[quantity] = totals
	return found


## Compra o metal no primeiro mercado (A, B, C) que tem o estoque: devolve `[mercado, custo]` ou `["", 0]`. O capital de teste cobre só o que falta.
func _buy_metal(game: SaleCycleGame, report: Dictionary, day: int) -> Array:
	for settlement: String in SETTLEMENTS:
		assert_true(game.go_to(settlement).ok)
		var quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.quote(settlement)
		if not quote.result.ok:
			_count(report, quote.result.code)
			continue
		var short: int = quote.total - game.funds()
		if short > 0:
			assert_true(game.top_up(short).ok, "O capital de teste entra pelo Ledger.")
			(report["top_ups"] as Array[int])[day] += short
		var bought: BridgePlayerEconomyReplies.PlayerTradeReply = game.buy(settlement)
		assert_true(bought.result.ok, bought.result.message)
		assert_eq(bought.total, quote.total, "Pagou o que a cotação disse.")
		return [settlement, bought.total]
	return ["", 0]


## UM ciclo do patamar do dia: comprar o metal, fabricar a espada e (fora do controle) vendê-la ao mercado A, conferindo cada pagamento.
func _cycle(game: SaleCycleGame, report: Dictionary, day: int, control: bool) -> void:
	var tier: Dictionary = TIERS[day]
	var row: Dictionary = {"day": day, "tier": tier["tier"], "market": "", "cost": 0, "paid": 0, "net": 0, "quality": 0}
	(report["rows"] as Array).append(row)
	var buy: Array = _buy_metal(game, report, day)
	if buy[0] == "":
		report["skipped"] = int(report["skipped"]) + 1
		return
	row["market"] = buy[0]
	row["cost"] = buy[1]
	assert_true(game.go_workshop().ok)
	var known: Array[int] = game.item_ids()
	var done: BridgePlayerCraftingReplies.FinishCraftReply = game.forge()
	assert_true(done.result.ok, done.result.message)
	var made: Array[BridgePlayerItemsReplies.PlayerItemEntry] = game.new_swords(known)
	assert_eq(made.size(), 1, "UMA espada nova por ciclo.")
	assert_eq(made[0].quality_tier, tier["tier"], "A peça sai da faixa do patamar %s." % tier["name"])
	row["quality"] = made[0].quality
	report["made"] = int(report["made"]) + 1
	if control:
		return
	assert_true(game.go_market().ok)
	var funds_before: int = game.funds()
	var market_before: int = game.market_funds()
	var sold: BridgePlayerSalesReplies.SellItemReply = game.sell(made[0].item_id)
	if not sold.result.ok:
		_count(report, sold.result.code)
		return
	var value: int = SaleCycleGame.value_of(SaleAppGame.VALUE_COMMON, int(tier["value_bp"]))
	var expected: int = maxi(1, IntMath.floor_div(SaleCycleGame.paid_for(value) * (10000 - 1000 * RECENT_BY_SALE[int(report["sold"])]), 10000))
	assert_eq([sold.item_value, sold.paid], [value, expected], "Pagou EXATAMENTE max(1, floor(valor x 5000 / 10000)) com o valor da faixa, menos 10% por compra recente do mesmo tipo (E1).")
	assert_eq([game.funds() - funds_before, market_before - game.market_funds()], [sold.paid, sold.paid], "O jogador ganhou o que o mercado perdeu.")
	row["paid"] = sold.paid
	row["net"] = sold.paid - int(row["cost"])
	report["sold"] = int(report["sold"]) + 1


## UMA rodada de `DAYS` dias, um patamar por dia. `control` compra e fabrica igual mas NÃO vende. Devolve o que as asserções comparam e solta o jogo.
func _play(control: bool) -> Dictionary:
	var game: SaleCycleGame = SaleCycleGame.open("lw148ct6_soak")
	game.open_player()
	assert_eq(game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")
	var report: Dictionary = {"rows": [], "refusals": {}, "top_ups": [0, 0, 0] as Array[int], "day_hashes": [] as Array[String], "open_days": [] as Array[int], "market_days": [], "level_uses": [], "made": 0, "sold": 0, "skipped": 0}
	var kit_pieces: int = game.item_ids().size()
	var money_start: EconomyReplies.ConservationQuery = game.economy().peek_conservation()
	report["created_start"] = money_start.created
	report["destroyed_start"] = money_start.destroyed
	report["quotes"] = _quotes(game)
	var base: int = game.minute()
	for day: int in DAYS:
		var day_start: int = base + day * DAY_MINUTES
		game.advance_to(day_start)
		(report["level_uses"] as Array).append(game.level_to(int(TIERS[day]["level"])))
		(report["market_days"] as Array).append(_market_rows(game))
		for slot: int in CYCLES_PER_DAY:
			game.advance_to(day_start + slot * SLOT_MINUTES)
			_cycle(game, report, day, control)
			if not game.broken().is_empty():
				(report["open_days"] as Array[int]).append(day)
		if day == 1:
			game.advance_to(RENEWAL_MINUTE - 1)
			report["missing_before_turn"] = _missing_to_cap(game)
			var renewed: int = _renewed(game)
			game.advance_to(RENEWAL_MINUTE)
			report["renewed_at_turn"] = _renewed(game) - renewed
		game.advance_to(day_start + DAY_MINUTES)
		(report["day_hashes"] as Array[String]).append(game.world_hash())
		if not game.broken().is_empty():
			(report["open_days"] as Array[int]).append(day)
			gut.p("dia %d: %s" % [day, game.broken()])
	(report["market_days"] as Array).append(_market_rows(game))
	report["final_hash"] = game.world_hash()
	report["minute"] = game.minute()
	report["pieces_ok"] = game.item_ids().size() == kit_pieces + int(report["made"]) - int(report["sold"])
	report["forged_ok"] = game.forged_total() == SaleAppGame.CRAFT_METAL * int(report["made"])
	report["serialized"] = game.serialized()
	report["npc_counts"] = game.host.npc.peek_counts()
	report["npc_funds"] = _npc_funds(game)
	report["topped_up"] = game.topped_up
	var money_end: EconomyReplies.ConservationQuery = game.economy().peek_conservation()
	report["created_end"] = money_end.created
	report["destroyed_end"] = money_end.destroyed
	game.release()
	return report


## As moedas que a renovação do caixa dos mercados criou até agora (motivo `external_trade` do `Ledger`).
func _renewed(game: SaleCycleGame) -> int:
	return int(game.money_by_reason().get("external_trade", [0, 0, 0])[1])


## Quanto falta aos três mercados para o teto de caixa: o que a renovação vai repor.
func _missing_to_cap(game: SaleCycleGame) -> int:
	var total: int = 0
	for settlement: String in SETTLEMENTS:
		total += maxi(0, CASH_CAP - game.balance_of(settlement))
	return total


## O dinheiro somado de todos os NPCs que têm conta.
func _npc_funds(game: SaleCycleGame) -> int:
	var total: int = 0
	for npc_id: int in game.host.npc.peek_npc_ids():
		var money: EconomyReplies.BalanceQuery = game.economy().peek_balance(npc_id)
		if money.result.ok:
			total += money.balance
	return total


## O que fica para o relatório: as linhas por ciclo, as cotações, os mercados dia a dia, as recusas, o capital de teste e os NPCs contra o controle.
func _print(first: Dictionary, control: Dictionary) -> void:
	gut.p("cotações do metal (A, B, C; -1 = recusada) por quantidade: %s" % [first["quotes"]])
	for row: Dictionary in first["rows"]:
		gut.p("dia %d %s: mercado %s, metal %d, pagou %d, líquido %d, qualidade %d" % [row["day"], row["tier"], str(row["market"]).trim_prefix("test_settlement_"), row["cost"], row["paid"], row["net"], row["quality"]])
	gut.p("usos de nível por dia %s; capital de teste por dia %s (total %d)" % [first["level_uses"], first["top_ups"], first["topped_up"]])
	var days: Array = first["market_days"]
	for index: int in days.size():
		gut.p("início do dia %d: saldos A/B/C %s, estoque de metal A/B/C %s, jogador %d" % [index, days[index][0], days[index][1], days[index][2]])
	gut.p("fabricadas %d, vendidas %d, sem metal %d; recusas %s" % [first["made"], first["sold"], first["skipped"], first["refusals"]])
	gut.p("NPCs com venda %s, dinheiro %d | controle %s, dinheiro %d" % [first["npc_counts"], first["npc_funds"], control["npc_counts"], control["npc_funds"]])
	gut.p("controle (não vende): saldos A/B/C no fim %s" % [(control["market_days"] as Array).back()[0]])


func test_three_days_of_selling_in_the_three_tiers_are_deterministic_conserved_and_pay_exactly_the_rule() -> void:
	var first: Dictionary = _play(false)
	var second: Dictionary = _play(false)
	var control: Dictionary = _play(true)
	var runs: Dictionary = {"primeira": first, "segunda": second, "controle": control}
	for label: String in runs:
		var run: Dictionary = runs[label]
		assert_eq(run["open_days"], [] as Array[int], "Rodada %s: o dinheiro, os bens e o `validate` fecham todo ciclo e todo dia." % label)
		assert_true(run["pieces_ok"], "Rodada %s: as peças são o kit mais as fabricadas menos as vendidas." % label)
		assert_true(run["forged_ok"], "Rodada %s: o metal destruído é 2 por espada fabricada." % label)
		assert_eq(run["minute"], first["minute"], "Rodada %s: o mesmo relógio." % label)
		assert_gt(int(run["missing_before_turn"]), 0, "Rodada %s: algum mercado tinha caixa abaixo do teto antes da renovação (senão nada aqui seria exercitado)." % label)
		assert_eq(run["renewed_at_turn"], run["missing_before_turn"], "Rodada %s: na virada a moeda nova é exatamente o que faltava nos saldos lidos um minuto antes." % label)
		assert_eq(int(run["created_end"]) - int(run["topped_up"]) - int(run["missing_before_turn"]), int(run["created_start"]), "Rodada %s: nenhuma moeda foi CRIADA durante os dias, fora o capital de teste e a renovação dos mercados (conferência INDEPENDENTE do `Ledger`, que só confere a soma contra o que ele mesmo registrou como criado; a renovação vale pelos saldos lidos antes dela)." % label)
		assert_eq(run["destroyed_end"], run["destroyed_start"], "Rodada %s: nenhuma moeda foi destruída." % label)
	assert_gt(int(first["made"]), 0, "O jogador fabricou: o soak exercitou a forja.")
	assert_gt(int(first["sold"]), 0, "E vendeu: o soak exercitou a venda.")
	assert_eq([first["made"], first["sold"], first["skipped"]], [DAYS * CYCLES_PER_DAY, DAYS * CYCLES_PER_DAY, 0], "Todas as fabricações e vendas aconteceram: a sequência de preços por venda depende disso.")
	assert_eq(control["sold"], 0, "O controle NÃO vendeu.")
	assert_eq(control["made"], first["made"], "Mas fabricou o mesmo.")
	assert_eq([first["created_end"] - first["topped_up"] - first["missing_before_turn"], first["destroyed_end"]], [control["created_end"] - control["topped_up"] - control["missing_before_turn"], control["destroyed_end"]], "Vender não cria nem destrói moeda: o criado (sem o capital de teste e a renovação) e o destruído são os mesmos do controle que não vende.")
	var paid_before_renewal: int = 0
	for row: Dictionary in first["rows"]:
		if int(row["day"]) < 2:
			paid_before_renewal += int(row["paid"])
	assert_eq(int(first["missing_before_turn"]) - int(control["missing_before_turn"]), paid_before_renewal, "A renovação repõe tudo o que falta até o teto; a diferença para o controle, que não vende, é exatamente o que o mercado pagou ao jogador antes dela.")
	assert_eq(first["day_hashes"], second["day_hashes"], "A mesma semente dá o MESMO `state_hash`, dia a dia.")
	assert_eq(first["final_hash"], second["final_hash"], "E no fim dos %d dias." % DAYS)
	assert_true(first["serialized"] == second["serialized"], "E o mesmo estado serializado (economia, personagem e NPCs).")
	assert_eq([first["rows"], first["refusals"], first["top_ups"]], [second["rows"], second["refusals"], second["top_ups"]], "As duas rodadas fizeram os mesmos ciclos, com as mesmas recusas.")
	var daily: Array[String] = first["day_hashes"]
	assert_ne(daily[0], daily[DAYS - 1], "O hash acompanha o mundo: dias diferentes, hashes diferentes.")
	_print(first, control)


func test_the_nine_combinations_of_piece_and_tier_pay_what_the_table_says() -> void:
	for definition: Dictionary in DEFS:
		var game: SaleCycleGame = SaleCycleGame.open("lw148ct6_nine")
		game.open_player()
		assert_eq(game.problems, [] as Array[String], "O jogo real montou.")
		assert_true(game.go_market().ok)
		var ids: Array[int] = []
		for index: int in TIERS.size():
			ids.append(game.add_piece(str(definition["def"]), int(TIERS[index]["quality"])))
		assert_eq(game.problems, [] as Array[String], "As três peças de teste cabem na mochila.")
		var listed: BridgePlayerSalesReplies.SaleOffersReply = game.offers()
		assert_true(listed.result.ok, "A ponte lista as ofertas: %s" % listed.result.message)
		for index: int in TIERS.size():
			var found: int = 0
			for entry: BridgePlayerSalesReplies.SaleOfferEntry in listed.offers:
				if entry.item_id != ids[index]:
					continue
				found += 1
				var by_hand: int = SaleCycleGame.value_of(int(definition["base"]), int(TIERS[index]["value_bp"]))
				assert_eq([entry.quality_tier, entry.item_value, entry.paid], [TIERS[index]["tier"], (definition["values"] as Array)[index], (definition["paid"] as Array)[index]], "%s, %s: a tabela da 18.12." % [definition["def"], TIERS[index]["name"]])
				assert_eq([entry.item_value, entry.paid], [by_hand, SaleCycleGame.paid_for(by_hand)], "E a conta à mão da regra.")
			assert_eq(found, 1, "%s, %s: a oferta traz a peça UMA vez (sem achá-la, nenhuma afirmação de valor rodaria)." % [definition["def"], TIERS[index]["name"]])
		game.release()
