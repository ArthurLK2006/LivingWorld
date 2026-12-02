extends GutTest
## E1 (EXPERIMENTO de medição, 02/12/2026; NÃO vai para o `main`): a rentabilidade da forja e da venda com recompra de 5000, 6000 e 7000 por patamar e o efeito no caixa dos mercados, no JOGO REAL do app (`SaleCycleGame`, 138 NPCs; só `--headless`). Cada processo do Godot joga UMA rodada de `E1_DAYS` dias num mundo NOVO (a mesma semente) e imprime linhas `CSV,<campo>,...` com `gut.p`; o `extrair.py` as separa em um `.csv` por rodada.
## Variáveis de ambiente: `E1_PROTOCOL` (`p1` = UM ciclo por dia; `p2` = TRÊS por dia, a cada 8 h de jogo), `E1_TIER` (0 Aprendiz, 1 Profissional, 2 Mestre), `E1_CONTROL` (1 = compra e fabrica igual, mas NÃO vende), `E1_DAYS` (padrão 10). A recompra é a do dado `data/economy/buyback_params.json` (lida aqui só para rotular a rodada e conferir o `paid`).
## O CONTROLE (E1_CONTROL=1) compra e fabrica igual, mas NÃO vende: descarta a espada sem pagamento (revisão de 02/12: sem isso a mochila enchia no 13º ciclo).
## O ciclo: confere a cotação de 3 de metal em A, B e C e compra no mais BARATO (empate: A); fabrica a espada na oficina de A; vende no MESMO mercado e, se ele recusar por falta de fundos, tenta o seguinte (em volta: A, B, C, A...). O capital de teste (`top_up`) só entra quando falta dinheiro para o metal e é somado e informado.

const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const SLOT_MINUTES: int = 480
const DAY_MINUTES: int = 1440
const NO_FUNDS: String = "ECON_MARKET_NO_FUNDS"
const BUYBACK_FILE: String = "res://data/economy/buyback_params.json"
const TIERS: Array[Dictionary] = [
	{"name": "aprendiz", "tier": "common", "level": 0},
	{"name": "profissional", "tier": "well_made", "level": 25},
	{"name": "mestre", "tier": "excellent", "level": 60},
]
const META_COLUMNS: Array[String] = ["label", "protocol", "tier", "bp", "control", "days", "slots", "level_target", "level_uses", "level_start", "kit_pieces"]
const CYCLE_COLUMNS: Array[String] = ["protocol", "tier", "bp", "day", "hour", "slot", "minute", "skipped", "buy_market", "unit_price", "cost", "quality", "quality_tier", "item_value", "sale_market", "paid", "net", "topup", "buy_refusals", "sale_refusals", "unsold"]
const DAY_COLUMNS: Array[String] = ["protocol", "tier", "bp", "day", "minute", "bal_a", "bal_b", "bal_c", "stock_a", "stock_b", "stock_c", "price_a", "price_b", "price_c", "player", "topped_up", "npc_alive", "npc_dead", "npc_funds", "sum_all", "created", "destroyed", "level", "swords", "hash"]
const END_COLUMNS: Array[String] = ["protocol", "tier", "bp", "made", "sold", "skipped", "unsold", "topped_up", "created_start", "created_end", "destroyed_start", "destroyed_end", "sum_end", "pieces_ok", "forged_ok", "broken_days", "level_end", "minute_end", "hash_end"]


func _env(name: String, fallback: String) -> String:
	var value: String = OS.get_environment(name)
	return fallback if value.is_empty() else value


## O `buyback_bp` do dado (a conferência de que a rodada mede a recompra que o rótulo diz).
func _buyback_bp() -> int:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUYBACK_FILE))
	var rows: Array = parsed
	var row: Dictionary = rows[0]
	return int(row.get("buyback_bp", 0))


func _emit(kind: String, fields: Array) -> void:
	var parts: PackedStringArray = PackedStringArray(["CSV", kind])
	for field: Variant in fields:
		parts.append(str(field))
	gut.p(",".join(parts))


func _letter(settlement: String) -> String:
	return settlement.trim_prefix("test_settlement_").to_upper()


## A ordem em que a venda tenta os mercados: o da compra e, em volta, os outros.
func _sale_order(bought_at: String) -> Array[String]:
	var start: int = SETTLEMENTS.find(bought_at)
	var order: Array[String] = []
	for step: int in SETTLEMENTS.size():
		order.append(SETTLEMENTS[(start + step) % SETTLEMENTS.size()])
	return order


## O dinheiro somado de todos os NPCs que têm conta.
func _npc_funds(game: SaleCycleGame) -> int:
	var total: int = 0
	for npc_id: int in game.host.npc.peek_npc_ids():
		var money: EconomyReplies.BalanceQuery = game.economy().peek_balance(npc_id)
		if money.result.ok:
			total += money.balance
	return total


## O valor da peça que a ponte oferece (o valor não depende do mercado; olha o de A). 0 = a oferta não trouxe a peça.
func _offered_value(game: SaleCycleGame, item_id: int) -> int:
	assert_true(game.go_market().ok)
	var listed: BridgePlayerSalesReplies.SaleOffersReply = game.offers()
	if listed.result.ok:
		for entry: BridgePlayerSalesReplies.SaleOfferEntry in listed.offers:
			if entry.item_id == item_id:
				return entry.item_value
	return 0


## O estado do dia, no começo dele: saldo, estoque e preço da tabela do metal em A, B e C; o jogador; os NPCs; a soma de TODAS as contas.
func _day_row(game: SaleCycleGame, run: Dictionary, day: int) -> void:
	var balances: Array[int] = []
	var stocks: Array[int] = []
	var prices: Array[int] = []
	for settlement: String in SETTLEMENTS:
		var market: int = game.market_of(settlement)
		balances.append(game.balance_of(settlement))
		stocks.append(game.economy().peek_stock(market, SaleAppGame.METAL).value)
		prices.append(game.economy().peek_price(market, SaleAppGame.METAL).value)
	var money: EconomyReplies.ConservationQuery = game.economy().peek_conservation()
	var counts: Dictionary = game.host.npc.peek_counts()
	var fields: Array = [run["protocol"], run["tier_name"], run["bp"], day, game.minute()]
	fields.append_array(balances)
	fields.append_array(stocks)
	fields.append_array(prices)
	fields.append_array([game.funds(), game.topped_up, counts.get("alive", 0), counts.get("dead", 0), _npc_funds(game), money.sum, money.created, money.destroyed, int(game.skill()[0]), game.swords().size(), game.world_hash()])
	_emit("day", fields)


func _check(game: SaleCycleGame, run: Dictionary, day: int) -> void:
	var broken: Array[String] = game.broken()
	if broken.is_empty():
		return
	(run["broken_days"] as Array).append(day)
	gut.p("QUEBRA no dia %d: %s" % [day, broken])


## A linha de um ciclo que não foi até o fim: `kind` 1 = sem metal em nenhum mercado, 2 = a forja não deu UMA peça nova, 3 = a compra foi recusada.
func _failed_row(head: Array, kind: int, refusals: Array[String]) -> void:
	var fields: Array = head.duplicate()
	fields.append_array([kind, "", 0, 0, 0, "", 0, "", 0, 0, 0, "|".join(refusals), "", 0])
	_emit("cycle", fields)


## UM ciclo: cotar em A, B e C, comprar no mais barato, fabricar e (fora do controle) vender.
func _cycle(game: SaleCycleGame, run: Dictionary, day: int, slot: int) -> void:
	var head: Array = [run["protocol"], run["tier_name"], run["bp"], day, slot * 8, slot, game.minute()]
	var buy_refusals: Array[String] = []
	var best: String = ""
	var best_total: int = 0
	for settlement: String in SETTLEMENTS:
		assert_true(game.go_to(settlement).ok)
		var quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.quote(settlement)
		if not quote.result.ok:
			buy_refusals.append("%s:%s" % [_letter(settlement), quote.result.code])
			continue
		if best.is_empty() or quote.total < best_total:
			best = settlement
			best_total = quote.total
	if best.is_empty():
		run["skipped"] = int(run["skipped"]) + 1
		_failed_row(head, 1, buy_refusals)
		return
	assert_true(game.go_to(best).ok)
	var unit_price: int = game.economy().peek_price(game.market_of(best), SaleAppGame.METAL).value
	var topup: int = maxi(0, best_total - game.funds())
	if topup > 0:
		assert_true(game.top_up(topup).ok, "O capital de teste entra pelo Ledger.")
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = game.buy(best)
	assert_true(bought.result.ok, bought.result.message)
	if not bought.result.ok:
		buy_refusals.append("compra:%s" % bought.result.code)
		_failed_row(head, 3, buy_refusals)
		return
	assert_eq(bought.total, best_total, "Pagou o que a cotação disse.")
	var cost: int = bought.total
	assert_true(game.go_workshop().ok)
	var known: Array[int] = game.item_ids()
	var done: BridgePlayerCraftingReplies.FinishCraftReply = game.forge()
	assert_true(done.result.ok, done.result.message)
	var made: Array[BridgePlayerItemsReplies.PlayerItemEntry] = game.new_swords(known)
	assert_eq(made.size(), 1, "UMA espada nova por ciclo.")
	if made.size() != 1:
		_failed_row(head, 2, buy_refusals)
		return
	var piece: BridgePlayerItemsReplies.PlayerItemEntry = made[0]
	run["made"] = int(run["made"]) + 1
	var item_value: int = 0
	var sold_at: String = ""
	var paid: int = 0
	var sale_refusals: Array[String] = []
	if not run["control"]:
		item_value = _offered_value(game, piece.item_id)
		for settlement: String in _sale_order(best):
			assert_true(game.go_to(settlement).ok)
			var funds_before: int = game.funds()
			var market_before: int = game.balance_of(settlement)
			var sold: BridgePlayerSalesReplies.SellItemReply = game.bridge().request_sell_item(game.player, game.market_of(settlement), piece.item_id)
			if sold.result.ok:
				sold_at = settlement
				paid = sold.paid
				item_value = sold.item_value
				assert_eq(paid, maxi(1, floori(float(item_value) * float(run["bp"]) / 10000.0)), "Pagou max(1, floor(valor x recompra / 10000)) com a recompra do dado.")
				assert_eq([game.funds() - funds_before, market_before - game.balance_of(settlement)], [paid, paid], "O jogador ganhou o que o mercado perdeu.")
				run["sold"] = int(run["sold"]) + 1
				break
			sale_refusals.append("%s:%s" % [_letter(settlement), sold.result.code])
			if sold.result.code != NO_FUNDS:
				break
	if run["control"]:
		## O CONTROLE não vende nem recebe: a espada sai da mochila SEM pagamento (a porta `take` do `character`, sem a economia), porque a mochila de 60 de peso só comporta uns 12 itens e o controle de 30 ciclos pararia de comprar metal.
		var thrown: Result = game.character().request_transfer_item(game.player, game.market_of(best), piece.item_id, "sale")
		assert_true(thrown.ok, "O controle descarta a espada sem pagar: %s" % thrown.message)
		run["discarded"] = int(run["discarded"]) + 1
	var unsold: int = 0 if (run["control"] or not sold_at.is_empty()) else 1
	run["unsold"] = int(run["unsold"]) + unsold
	var fields: Array = head.duplicate()
	fields.append_array([0, _letter(best), unit_price, cost, piece.quality, piece.quality_tier, item_value, _letter(sold_at), paid, paid - cost, topup, "|".join(buy_refusals), "|".join(sale_refusals), unsold])
	_emit("cycle", fields)


## UMA rodada de `days` dias: protocolo `protocol`, patamar `tier_index`, com ou sem venda.
func _play(protocol: String, tier_index: int, control: bool, days: int) -> Dictionary:
	var tier: Dictionary = TIERS[tier_index]
	var game: SaleCycleGame = SaleCycleGame.open("e1_round")
	game.open_player()
	assert_eq(game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")
	var slots: int = 3 if protocol == "p2" else 1
	var run: Dictionary = {"protocol": ("controle-" if control else "") + protocol, "tier_name": tier["name"], "bp": _buyback_bp(), "control": control, "made": 0, "sold": 0, "skipped": 0, "unsold": 0, "discarded": 0, "broken_days": []}
	var kit_pieces: int = game.item_ids().size()
	var money_start: EconomyReplies.ConservationQuery = game.economy().peek_conservation()
	var base: int = game.minute()
	var level_start: int = int(game.skill()[0])
	var uses: int = game.level_to(int(tier["level"]))
	_emit("cols_meta", META_COLUMNS)
	_emit("cols_cycle", CYCLE_COLUMNS)
	_emit("cols_day", DAY_COLUMNS)
	_emit("cols_end", END_COLUMNS)
	_emit("meta", ["%s_%s_%s" % [run["protocol"], tier["name"], run["bp"]], run["protocol"], tier["name"], run["bp"], 1 if control else 0, days, slots, tier["level"], uses, level_start, kit_pieces])
	for day: int in days:
		var day_start: int = base + day * DAY_MINUTES
		game.advance_to(day_start)
		_day_row(game, run, day)
		for slot: int in slots:
			game.advance_to(day_start + slot * SLOT_MINUTES)
			_cycle(game, run, day, slot)
			_check(game, run, day)
	game.advance_to(base + days * DAY_MINUTES)
	_day_row(game, run, days)
	_check(game, run, days)
	var money_end: EconomyReplies.ConservationQuery = game.economy().peek_conservation()
	run["created_start"] = money_start.created
	run["created_end"] = money_end.created
	run["destroyed_start"] = money_start.destroyed
	run["destroyed_end"] = money_end.destroyed
	run["topped_up"] = game.topped_up
	run["pieces_ok"] = game.item_ids().size() == kit_pieces + int(run["made"]) - int(run["sold"]) - int(run["discarded"])
	run["forged_ok"] = game.forged_total() == SaleAppGame.CRAFT_METAL * int(run["made"])
	_emit("end", [run["protocol"], tier["name"], run["bp"], run["made"], run["sold"], run["skipped"], run["unsold"], game.topped_up, money_start.created, money_end.created, money_start.destroyed, money_end.destroyed, money_end.sum, 1 if run["pieces_ok"] else 0, 1 if run["forged_ok"] else 0, "|".join((run["broken_days"] as Array).map(func(day: Variant) -> String: return str(day))), int(game.skill()[0]), game.minute(), game.world_hash()])
	_emit("note", ["discarded", run["discarded"]])
	assert_eq(game.problems, [] as Array[String], "Nenhum problema do apoio durante a rodada.")
	game.release()
	return run


func test_e1_round() -> void:
	var tier_index: int = clampi(int(_env("E1_TIER", "0")), 0, TIERS.size() - 1)
	var run: Dictionary = _play(_env("E1_PROTOCOL", "p1"), tier_index, _env("E1_CONTROL", "0") == "1", int(_env("E1_DAYS", "10")))
	assert_eq(run["broken_days"], [], "O dinheiro, os bens e o `validate` fecham todo ciclo e todo dia.")
	assert_true(run["pieces_ok"], "As peças são o kit mais as fabricadas menos as vendidas.")
	assert_true(run["forged_ok"], "O metal destruído é 3 por espada fabricada.")
	assert_eq(int(run["created_end"]) - int(run["topped_up"]), int(run["created_start"]), "Nenhuma moeda foi CRIADA durante os dias, fora o capital de teste.")
