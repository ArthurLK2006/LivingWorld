extends GutTest
## EXPERIMENTO E3 (02/12/2026): o abastecimento de metal (de onde vem, quando a produção para e o que repõe o estoque).
## SÓ MEDE: nenhum arquivo de produção nem dado muda aqui e nenhum dinheiro nasce fora do capital de teste do jogador (`top_up`, sempre somado em `topped_up` e impresso).
## O jogo é o real do app (`SaleCycleGame`: o `GameAppNode`, a ponte, os 3 mercados e os NPCs). O deslocamento do jogador é GRÁTIS (`request_report_position`).
## Cada linha `CSV,<tipo>,<cenario>,...` sai por `gut.p`; o `resumir_metal.py` lê o log e escreve os .csv. Rodar: um teste por vez com `-gunit_test_name=test_<cenario>`.

const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const TAGS: Dictionary[String, String] = {"test_settlement_a": "A", "test_settlement_b": "B", "test_settlement_c": "C"}
const DAY: int = 1440
const HOUR: int = 60
const GOODS: Array[String] = ["metal", "ore", "wood"]
const METAL: String = "metal"
## O local que funde (`production_sites.json`: `site_c_smelt_metal`) e o que forja ferramenta com 2 de metal por lote (`site_c_forge_tool`).
const SMELT_PLACE: String = "c_work_02"
const FORGE_PLACE: String = "c_work_03"
## Saída de metal por lote da receita `smelt_metal` (`recipe_outputs.json`): para converter metal produzido em execuções.
const SMELT_OUT: int = 3
const FORGE_TOOL_METAL: int = 2
const HOURLY_DAYS: int = 3
const BUY: String = BridgePlayerEconomyReplies.SIDE_BUY


func _csv(kind: String, scenario: String, fields: Array) -> void:
	var parts: PackedStringArray = PackedStringArray([kind, scenario])
	for value: Variant in fields:
		parts.append(str(value))
	gut.p("CSV," + ",".join(parts))


func _open(label: String) -> SaleCycleGame:
	var game: SaleCycleGame = SaleCycleGame.open(label)
	assert_eq(game.problems, [] as Array[String], "A montagem do jogo real não tem problema.")
	game.open_player()
	assert_eq(game.problems, [] as Array[String], "O jogador nasceu e abriu a conta.")
	return game


func _close(game: SaleCycleGame) -> void:
	assert_true(game.economy()._state.ledger.is_conserved(), "A conta do dinheiro fecha (criado - destruído = soma dos saldos).")
	assert_eq(game.problems, [] as Array[String], "Nenhum problema no jogo.")
	game.release()


func _listen(game: SaleCycleGame, event_name: String) -> Array[SimEvent]:
	var seen: Array[SimEvent] = []
	game.host.runner.world.context.events.subscribe(event_name, func(event: SimEvent) -> void: seen.append(event))
	return seen


## As variáveis de script de um objeto como `k=v;k=v` (para registrar eventos e respostas sem conhecer a classe).
func _props(thing: Object) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for info: Dictionary in thing.get_property_list():
		if int(info["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			parts.append("%s=%s" % [info["name"], str(thing.get(str(info["name"])))])
	return ";".join(parts)


func _market_rows(game: SaleCycleGame, settlement: String) -> Dictionary:
	var rows: Dictionary = {}
	for row: Dictionary in game.economy().peek_market(game.market_of(settlement)).rows:
		rows[str(row["good_id"])] = row
	return rows


## O estoque, o preço e as cotações dos bens vigiados nos 3 mercados no começo do dia `day`.
func _sample_markets(game: SaleCycleGame, scenario: String, day: int) -> void:
	for settlement: String in SETTLEMENTS:
		var rows: Dictionary = _market_rows(game, settlement)
		var balance: int = game.balance_of(settlement)
		for good: String in GOODS:
			if rows.has(good):
				var row: Dictionary = rows[good]
				_csv("mercado", scenario, [day, TAGS[settlement], good, balance, row["stock"], row["target_stock"], row["price"], row["ask"], row["bid"], int(row["in_shortage"])])


## Quanto o inventário `rows` (linhas com `good_id` e `quantity`) guarda de `good`.
func _qty_in(rows: Array, good: String) -> int:
	for row: Variant in rows:
		var entry: Dictionary = row
		if str(entry.get("good_id", "")) == good:
			return int(entry.get("quantity", 0))
	return 0


## Os totais do mundo (todos os locais): metal produzido, minério e madeira consumidos, metal consumido (forja de ferramenta) e forjado (jogador), ferramenta produzida.
func _totals(game: SaleCycleGame) -> Dictionary:
	var goods: Dictionary = game.economy().serialize().get("goods", {})
	var created: Dictionary = goods.get("created", {})
	var destroyed: Dictionary = goods.get("destroyed", {})
	return {
		"metal_produced": int(created.get("metal", {}).get("produced", 0)),
		"ore_produced": int(created.get("ore", {}).get("produced", 0)),
		"wood_produced": int(created.get("wood", {}).get("produced", 0)),
		"tool_produced": int(created.get("tool", {}).get("produced", 0)),
		"ore_consumed": int(destroyed.get("ore", {}).get("consumed", 0)),
		"wood_consumed": int(destroyed.get("wood", {}).get("consumed", 0)),
		"metal_consumed": int(destroyed.get("metal", {}).get("consumed", 0)),
		"metal_forged": int(destroyed.get("metal", {}).get("forged", 0)),
	}


## O estado do fundidor: [saldo, em marcha, motivo, eficiência, progresso, trabalhadores, soma do saldo dos trabalhadores, minério, madeira, metal, ferramenta, tábua, tecido].
func _smelter(game: SaleCycleGame) -> Array:
	var site: EconomyReplies.SiteQuery = game.economy().peek_site_at(SMELT_PLACE)
	var inventory: EconomyReplies.InventoryQuery = game.economy().peek_inventory(site.workplace_id)
	var workers_money: int = 0
	for worker_id: int in site.worker_ids:
		workers_money += game.economy().peek_balance(worker_id).balance
	return [game.economy().peek_balance(site.workplace_id).balance, int(site.running), site.reason, site.efficiency_bp, site.batch_progress_bp, site.workers_assigned, workers_money, _qty_in(inventory.rows, "ore"), _qty_in(inventory.rows, "wood"), _qty_in(inventory.rows, METAL), _qty_in(inventory.rows, "tool"), _qty_in(inventory.rows, "plank"), _qty_in(inventory.rows, "fabric")]


## A produção do dia que acabou (a diferença dos totais) e o estado do fundidor; devolve os totais de agora.
func _sample_day(game: SaleCycleGame, scenario: String, day: int, previous: Dictionary) -> Dictionary:
	var now: Dictionary = _totals(game)
	var metal_made: int = int(now["metal_produced"]) - int(previous["metal_produced"])
	var forge_used: int = int(now["metal_consumed"]) - int(previous["metal_consumed"])
	_csv("producao", scenario, [day, metal_made, metal_made / SMELT_OUT, int(now["ore_consumed"]) - int(previous["ore_consumed"]), int(now["wood_consumed"]) - int(previous["wood_consumed"]), forge_used, forge_used / FORGE_TOOL_METAL, int(now["tool_produced"]) - int(previous["tool_produced"]), int(now["metal_forged"]) - int(previous["metal_forged"]), int(now["ore_produced"]) - int(previous["ore_produced"]), int(now["wood_produced"]) - int(previous["wood_produced"])])
	var row: Array = _smelter(game)
	row.insert(0, day)
	row.append(game.balance_of("test_settlement_c"))
	_csv("fundidor", scenario, row)
	return now


## Vigia TODOS os locais de produção a cada hora e anota só a MUDANÇA de (em marcha, motivo): `hour`, local, receita, em marcha, motivo, equipe, eficiência, saldo do local.
func _watch_sites(game: SaleCycleGame, scenario: String, hour: int, last: Dictionary) -> void:
	for settlement: String in SETTLEMENTS:
		for site: EconomyReplies.SiteQuery in game.economy().peek_sites_of(settlement).sites:
			var key: String = "%s/%d" % [site.place_id, int(site.running)] + site.reason
			if last.get(site.place_id, "") != key:
				last[site.place_id] = key
				_csv("transicao", scenario, [hour, site.place_id, site.recipe_id, int(site.running), site.reason, site.workers_assigned, site.efficiency_bp, game.economy().peek_balance(site.workplace_id).balance])


## A linha da hora (só nas primeiras horas): o fundidor e o metal, o minério e a madeira de C, mais o metal de A e B.
func _sample_hour(game: SaleCycleGame, scenario: String, hour: int, totals: Dictionary) -> void:
	var row: Array = _smelter(game)
	var parts: Array = [hour, totals["metal_produced"], totals["metal_consumed"], totals["metal_forged"]]
	for settlement: String in SETTLEMENTS:
		var rows: Dictionary = _market_rows(game, settlement)
		parts.append(rows[METAL]["stock"])
		parts.append(rows[METAL]["ask"])
	var c_rows: Dictionary = _market_rows(game, "test_settlement_c")
	parts.append(c_rows["ore"]["stock"])
	parts.append(c_rows["ore"]["ask"])
	parts.append(c_rows["wood"]["stock"])
	parts.append(c_rows["wood"]["ask"])
	_csv("hora", scenario, parts + row)


## As caravanas que chegaram desde a última leitura (evento `CaravanArrived`, com as variáveis do evento); devolve quantas já foram lidas.
func _log_arrivals(scenario: String, hour: int, arrivals: Array[SimEvent], already: int) -> int:
	for index: int in range(already, arrivals.size()):
		_csv("chegada", scenario, [hour, _props(arrivals[index])])
	return arrivals.size()


## As caravanas na estrada agora, só quando muda o conjunto (a estrutura da resposta é lida sem conhecer a classe).
func _log_caravans(game: SaleCycleGame, scenario: String, hour: int, last: Dictionary) -> void:
	var reply: Object = game.economy().peek_caravans()
	var rows: PackedStringArray = PackedStringArray()
	for info: Dictionary in reply.get_property_list():
		if int(info["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = reply.get(str(info["name"]))
			if value is Array:
				for item: Variant in value:
					if item is Object:
						rows.append(_props(item as Object))
	rows.sort()
	var signature: String = "|".join(rows)
	if signature != str(last.get("sig", "")):
		last["sig"] = signature
		_csv("caravana", scenario, [hour, rows.size(), signature])


## Mundo SEM o jogador agir (ele existe, parado): `days` dias, uma amostra por hora no vigia e o dia completo a cada 24 horas.
func _run_free(scenario: String, days: int) -> void:
	var game: SaleCycleGame = _open("exp_e3_" + scenario)
	var start: int = game.minute()
	var arrivals: Array[SimEvent] = _listen(game, "CaravanArrived")
	var arrived: int = 0
	var last_sites: Dictionary = {}
	var last_caravans: Dictionary = {}
	var totals: Dictionary = _totals(game)
	_csv("inicio", scenario, [start, game.funds(), game.balance_of("test_settlement_a"), game.balance_of("test_settlement_b"), game.balance_of("test_settlement_c")])
	for hour: int in days * 24 + 1:
		if hour > 0:
			game.advance_to(start + hour * HOUR)
		_watch_sites(game, scenario, hour, last_sites)
		_log_caravans(game, scenario, hour, last_caravans)
		arrived = _log_arrivals(scenario, hour, arrivals, arrived)
		if hour < HOURLY_DAYS * 24:
			_sample_hour(game, scenario, hour, _totals(game))
		if hour % 24 == 0:
			_sample_markets(game, scenario, hour / 24)
			if hour > 0:
				totals = _sample_day(game, scenario, hour / 24 - 1, totals)
	_csv("fim", scenario, [days, game.topped_up])
	_close(game)


func test_circulacao60() -> void:
	_run_free("circulacao60", 60)


## Teste rápido de fumaça (3 dias): confere que o harness lê o que precisa antes dos 60 dias.
func test_fumaca() -> void:
	_run_free("fumaca", 3)


## O jogador compra TODO o metal de `settlement` (de 1 em 1, com capital de teste contado quando falta) e o mundo segue `days` dias: o estoque volta? Quando e a quanto?
func _run_drain(settlement: String, days: int, label: String) -> void:
	var scenario: String = label
	var game: SaleCycleGame = _open("exp_e3_" + scenario)
	var arrivals: Array[SimEvent] = _listen(game, "CaravanArrived")
	var arrived: int = 0
	var last_sites: Dictionary = {}
	var last_caravans: Dictionary = {}
	var totals: Dictionary = _totals(game)
	var start: int = game.minute()
	# Rótulo -1 = antes de comprar; o dia 0 começa logo DEPOIS da compra (como no cenário livre: rótulo d = estado no começo do dia d).
	_sample_markets(game, scenario, -1)
	game.go_to(settlement)
	var funds_before: int = game.funds()
	var bought: int = 0
	var weight_at_stop: int = 0
	var stop_code: String = "ESTOQUE_ZERO"
	while true:
		var stock: int = int(_market_rows(game, settlement)[METAL]["stock"])
		if stock <= 0:
			break
		var quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.quote(settlement, 1, METAL)
		if not quote.result.ok:
			stop_code = "COTACAO_" + quote.result.code
			break
		if game.funds() < quote.total:
			game.top_up(quote.total - game.funds())
		var ask: int = int(_market_rows(game, settlement)[METAL]["ask"])
		var price: int = int(_market_rows(game, settlement)[METAL]["price"])
		var trade: BridgePlayerEconomyReplies.PlayerTradeReply = game.buy(settlement, 1, METAL)
		var economy: BridgePlayerEconomyReplies.PlayerEconomyReply = game.bridge().peek_player_economy(game.player)
		_csv("compra", scenario, [bought + 1, game.minute(), stock, price, ask, quote.total, trade.total, int(trade.result.ok), trade.result.code, game.funds(), economy.weight, economy.capacity])
		if not trade.result.ok:
			stop_code = "COMPRA_" + trade.result.code
			weight_at_stop = economy.weight
			break
		bought += 1
	var after: int = int(_market_rows(game, settlement)[METAL]["stock"])
	_csv("esvaziou", scenario, [bought, after, stop_code, game.topped_up, funds_before, game.funds(), game.held(METAL), game.minute() - start, weight_at_stop])
	var base: int = game.minute()
	for hour: int in days * 24 + 1:
		if hour > 0:
			game.advance_to(base + hour * HOUR)
		_watch_sites(game, scenario, hour, last_sites)
		_log_caravans(game, scenario, hour, last_caravans)
		arrived = _log_arrivals(scenario, hour, arrivals, arrived)
		if hour <= HOURLY_DAYS * 24:
			_sample_hour(game, scenario, hour, _totals(game))
		if hour % 24 == 0:
			_sample_markets(game, scenario, hour / 24)
			if hour > 0:
				totals = _sample_day(game, scenario, hour / 24 - 1, totals)
	_csv("fim", scenario, [days, game.topped_up, game.held(METAL)])
	_close(game)


func test_esvaziar_a() -> void:
	_run_drain("test_settlement_a", 30, "esvaziar_A")


func test_esvaziar_b() -> void:
	_run_drain("test_settlement_b", 30, "esvaziar_B")


func test_esvaziar_c() -> void:
	_run_drain("test_settlement_c", 30, "esvaziar_C")


## Forja espadas com TODO o metal que o jogador carrega (3 por espada, na oficina de A); devolve quantas fez e registra cada falha.
func _forge_all(game: SaleCycleGame, scenario: String) -> int:
	var swords: int = 0
	var guard: int = 0
	game.go_workshop()
	while game.held(METAL) >= SaleCycleGame.CRAFT_METAL and guard < 60:
		guard += 1
		var done: BridgePlayerCraftingReplies.FinishCraftReply = game.forge()
		if done.result.ok:
			swords += 1
			continue
		# A espada pesa: com espadas na mochila a forja falha (CHARACTER_TOO_HEAVY); vende as espadas ao mercado de A (o jogo real faz isso) e tenta de novo.
		_csv("forja_falha", scenario, [game.minute(), done.result.code, game.held(METAL)])
		if _sell_swords(game, scenario) == 0:
			break
		game.go_workshop()
	_sell_swords(game, scenario)
	return swords


## Vende ao mercado de A (pela ponte, o `buyback`) todas as espadas que o jogador carrega; devolve quantas vendeu e registra o que ganhou.
func _sell_swords(game: SaleCycleGame, scenario: String) -> int:
	var entries: Array[BridgePlayerItemsReplies.PlayerItemEntry] = game.swords()
	if entries.is_empty():
		return 0
	game.go_market()
	var sold: int = 0
	var before: int = game.funds()
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in entries:
		var reply: BridgePlayerSalesReplies.SellItemReply = game.sell(entry.item_id)
		if reply.result.ok:
			sold += 1
		else:
			_csv("venda_falha", scenario, [game.minute(), reply.result.code])
	_csv("venda_espadas", scenario, [game.minute(), sold, game.funds() - before, game.balance_of("test_settlement_a")])
	return sold


## O jogador compra TODO o metal de `settlement` (de 1 em 1; capital de teste contado quando falta dinheiro). A mochila só leva 60 de peso (12 de metal): quando enche ele vai à oficina de A, forja espadas com o metal e volta a comprar, até o estoque zerar.
func _drain_full(game: SaleCycleGame, scenario: String, settlement: String, hour: int) -> void:
	_sample_markets(game, scenario, -1)
	var began: int = game.minute()
	var funds_before: int = game.funds()
	var bought: int = 0
	var trips: int = 0
	var swords: int = 0
	var stop_code: String = "ESTOQUE_ZERO"
	game.go_to(settlement)
	while true:
		var rows: Dictionary = _market_rows(game, settlement)
		var stock: int = int(rows[METAL]["stock"])
		if stock <= 0:
			break
		var quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.quote(settlement, 1, METAL)
		if not quote.result.ok:
			stop_code = "COTACAO_" + quote.result.code
			break
		if game.funds() < quote.total:
			game.top_up(quote.total - game.funds())
		var trade: BridgePlayerEconomyReplies.PlayerTradeReply = game.buy(settlement, 1, METAL)
		var economy: BridgePlayerEconomyReplies.PlayerEconomyReply = game.bridge().peek_player_economy(game.player)
		_csv("compra", scenario, [bought + 1, game.minute(), stock, rows[METAL]["price"], rows[METAL]["ask"], quote.total, trade.total, int(trade.result.ok), trade.result.code, game.funds(), economy.weight, economy.capacity])
		if trade.result.ok:
			bought += 1
			continue
		if game.held(METAL) < SaleCycleGame.CRAFT_METAL or trips >= 15:
			stop_code = "COMPRA_" + trade.result.code
			break
		trips += 1
		swords += _forge_all(game, scenario)
		_csv("viagem", scenario, [trips, game.minute(), bought, swords, game.held(METAL), game.topped_up])
		game.go_to(settlement)
	var after: int = int(_market_rows(game, settlement)[METAL]["stock"])
	_csv("esvaziou", scenario, [hour, bought, after, stop_code, game.topped_up, funds_before, game.funds(), game.held(METAL), game.minute() - began, trips, swords])


## Um mundo contínuo de `days` dias, vigiado a cada hora; se `drain_settlement` não é vazio, o jogador esvazia o metal dele na hora `drain_hour` (com forja de espadas quando a mochila enche).
func _run_world(scenario: String, days: int, drain_settlement: String, drain_hour: int) -> void:
	var game: SaleCycleGame = _open("exp_e3_" + scenario)
	var start: int = game.minute()
	var arrivals: Array[SimEvent] = _listen(game, "CaravanArrived")
	var arrived: int = 0
	var last_sites: Dictionary = {}
	var last_caravans: Dictionary = {}
	var totals: Dictionary = _totals(game)
	_csv("inicio", scenario, [start, game.funds(), game.balance_of("test_settlement_a"), game.balance_of("test_settlement_b"), game.balance_of("test_settlement_c")])
	var hourly_until: int = HOURLY_DAYS * 24 + (maxi(drain_hour, 0) if not drain_settlement.is_empty() else 0)
	for hour: int in days * 24 + 1:
		if hour > 0:
			game.advance_to(maxi(game.minute(), start + hour * HOUR))
		_watch_sites(game, scenario, hour, last_sites)
		_log_caravans(game, scenario, hour, last_caravans)
		arrived = _log_arrivals(scenario, hour, arrivals, arrived)
		if hour == drain_hour and not drain_settlement.is_empty():
			_drain_full(game, scenario, drain_settlement, hour)
		if hour <= hourly_until:
			_sample_hour(game, scenario, hour, _totals(game))
		if hour % 24 == 0:
			_sample_markets(game, scenario, hour / 24)
			if hour > 0:
				totals = _sample_day(game, scenario, hour / 24 - 1, totals)
	_csv("fim", scenario, [days, game.topped_up, game.held(METAL)])
	_close(game)


## O rótulo do cenário: a variável de ambiente `E3_LABEL` (para rodar o MESMO teste com dados candidatos e guardar cada um à parte) ou o padrão.
func _label(default_label: String) -> String:
	var label: String = OS.get_environment("E3_LABEL")
	return label if not label.is_empty() else default_label


## Compra 1 unidade de metal no mercado de MENOR `ask` com estoque (capital de teste contado quando falta). Devolve [ok, mercado, ask, pago, código].
func _buy_cheapest(game: SaleCycleGame) -> Array:
	var best: String = ""
	var best_ask: int = 1000000
	for settlement: String in SETTLEMENTS:
		var row: Dictionary = _market_rows(game, settlement)[METAL]
		if int(row["stock"]) > 0 and int(row["ask"]) < best_ask:
			best = settlement
			best_ask = int(row["ask"])
	if best.is_empty():
		return [false, "-", 0, 0, "SEM_ESTOQUE"]
	game.go_to(best)
	var quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.quote(best, 1, METAL)
	if not quote.result.ok:
		return [false, TAGS[best], best_ask, 0, "COTACAO_" + quote.result.code]
	if game.funds() < quote.total:
		game.top_up(quote.total - game.funds())
	var before: int = game.funds()
	var trade: BridgePlayerEconomyReplies.PlayerTradeReply = game.buy(best, 1, METAL)
	return [trade.result.ok, TAGS[best], best_ask, before - game.funds(), trade.result.code]


## O jogador compra `per_day` de metal por dia (de 1 em 1, sempre no mais barato dos 3 mercados) e forja espadas com ele na oficina de A (3 de metal cada); `days` dias. Por dia: comprados, o que pagou, o maior `ask`, espadas feitas.
func _run_extract(scenario: String, days: int, per_day: int) -> void:
	var game: SaleCycleGame = _open("exp_e3_" + scenario)
	var start: int = game.minute()
	var last_sites: Dictionary = {}
	var totals: Dictionary = _totals(game)
	var swords_total: int = 0
	_csv("inicio", scenario, [start, game.funds(), game.balance_of("test_settlement_a"), game.balance_of("test_settlement_b"), game.balance_of("test_settlement_c")])
	for day: int in days:
		game.advance_to(maxi(game.minute(), start + day * DAY))
		_watch_sites(game, scenario, day * 24, last_sites)
		_sample_markets(game, scenario, day)
		var bought: int = 0
		var paid: int = 0
		var worst_ask: int = 0
		var stop_code: String = ""
		var guard: int = 0
		while bought < per_day and guard < 40:
			guard += 1
			var result: Array = _buy_cheapest(game)
			if not bool(result[0]):
				if game.held(METAL) >= SaleCycleGame.CRAFT_METAL and str(result[4]) != "SEM_ESTOQUE" and guard < 20:
					swords_total += _forge_all(game, scenario)
					continue
				stop_code = str(result[4])
				break
			bought += 1
			paid += int(result[3])
			worst_ask = maxi(worst_ask, int(result[2]))
			_csv("compra", scenario, [day, bought, result[1], result[2], result[3]])
		var made: int = _forge_all(game, scenario)
		swords_total += made
		_csv("jogador", scenario, [day, bought, paid, (float(paid) / float(bought)) if bought > 0 else 0.0, worst_ask, made, swords_total, stop_code, game.held(METAL), game.topped_up])
		totals = _sample_day(game, scenario, day, totals)
	_csv("fim", scenario, [days, game.topped_up, swords_total])
	_close(game)


func test_extrair3() -> void:
	_run_extract(_label("extrair3"), 30, 3)


func test_extrair6() -> void:
	_run_extract(_label("extrair6"), 30, 6)


## O mundo livre de 60 dias com rótulo trocável (`E3_LABEL`), para medir dados candidatos numa cópia.
func test_livre60() -> void:
	_run_world(_label("livre60"), 60, "", -1)


## C esvaziado no dia 4 (hora 72), com o fundidor já parado: o estoque de C volta?
func test_esvaziar_c72() -> void:
	_run_world("esvaziar_C72", 33, "test_settlement_c", 72)


## C esvaziado já na hora 0 (o fundidor ainda funciona e o estoque inicial é 30).
func test_esvaziar_c0() -> void:
	_run_world("esvaziar_C0", 30, "test_settlement_c", 0)
