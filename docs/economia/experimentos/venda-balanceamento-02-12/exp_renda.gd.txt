extends GutTest
## EXPERIMENTO E2 (02/12/2026): as fontes de renda do jogador e o custo de oportunidade do tempo (coleta vendida ao mercado, contratos, circulação do dinheiro).
## SÓ MEDE: nenhum arquivo de produção nem dado muda e nenhum dinheiro é criado (o capital do jogador é a bolsa inicial de 100 moedas: `topped_up` fica em 0).
## O jogo é o real do app (`SaleCycleGame`: o `GameAppNode`, a ponte, os 3 mercados). O deslocamento é GRÁTIS (`request_report_position`) e NÃO é contado.
## Cada linha `CSV,<tipo>,<cenario>,...` sai por `gut.p`; o `resumir_renda.py` lê o log e escreve os .csv. Rodar: um teste por vez com `-gunit_test_name=test_<cenario>`.

const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const TAGS: Dictionary[String, String] = {"test_settlement_a": "A", "test_settlement_b": "B", "test_settlement_c": "C"}
const DAY: int = 1440
const DAYS: int = 10
## 1 minuto de jogo = 1,25 s reais a 1x.
const SECONDS_PER_MINUTE: float = 1.25
const WATCHED: Array[String] = ["wood", "ore", "metal", "bread", "tool"]
## Dados lidos de `data/economy/resource_nodes.json`, `gather_tiers.json` e `goods.json` (só para planejar; o jogo decide).
const POI_OF: Dictionary[String, String] = {"wood": "poi_wood_a", "ore": "poi_ore_b"}
const YIELD_UNITS: Dictionary[String, int] = {"wood": 3, "ore": 2}
const UNIT_WEIGHT: Dictionary[String, int] = {"wood": 5, "ore": 6}
const SESSION_MINUTES: Dictionary[String, int] = {"wood": 10, "ore": 15}
const DIFFICULTY: Dictionary[String, int] = {"wood": 5, "ore": 10}
const TIER_BP: Dictionary[String, int] = {"apprentice": 10000, "professional": 15000, "master": 20000}
const CONTRACT_GOODS: Dictionary[String, int] = {"bread": 5, "flour": 10, "grain": 10}
const SKILL: String = "gathering"
const SELL: String = BridgePlayerEconomyReplies.SIDE_SELL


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
	assert_eq(game.topped_up, 0, "Nenhum capital de teste (`top_up`) foi usado.")
	assert_eq(game.problems, [] as Array[String], "Nenhum problema no jogo.")
	game.release()


func _poi_position(game: SaleCycleGame, poi_id: String) -> Vector3:
	for point: PointOfInterest in game.host.interaction.peek_points():
		if point.id == poi_id:
			return point.position
	return Vector3.ZERO


func _go_poi(game: SaleCycleGame, poi_id: String) -> void:
	game.move_to(_poi_position(game, poi_id) + Vector3(-SaleAppGame.BESIDE_M, 0.0, 0.0))


func _node(game: SaleCycleGame, poi_id: String) -> BridgePlayerGatheringReplies.GatherNodeEntry:
	for node: BridgePlayerGatheringReplies.GatherNodeEntry in game.bridge().peek_gather_nodes().nodes:
		if node.poi_id == poi_id:
			return node
	return null


func _market_rows(game: SaleCycleGame, settlement: String) -> Dictionary:
	var rows: Dictionary = {}
	for row: Dictionary in game.economy().peek_market(game.market_of(settlement)).rows:
		rows[str(row["good_id"])] = row
	return rows


## Compra a ferramenta em A com a bolsa do jogador (custo inicial contado). Devolve o que pagou.
func _buy_tool(game: SaleCycleGame) -> int:
	game.go_to("test_settlement_a")
	var before: int = game.funds()
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = game.buy("test_settlement_a", 1, SaleCycleGame.TOOL)
	if not bought.result.ok:
		game.problems.append("ferramenta: " + bought.result.code)
		return 0
	return before - game.funds()


## Nível de TESTE da habilidade `gathering` por usos da API pública (como o apoio faz com a `forging`); devolve os usos gastos.
func _level_gathering(game: SaleCycleGame, level: int) -> int:
	var uses: int = 0
	while game.bridge().peek_gather_skill(game.player).level < level and uses < SaleCycleGame.MAX_LEVEL_USES:
		var used: SkillUseResult = game.character().request_use_skill(game.player, SKILL, SaleCycleGame.LEVEL_DIFFICULTY)
		if not used.result.ok:
			game.problems.append(used.result.message)
			break
		uses += 1
	return uses


func _full_yield(good: String, tier: String) -> int:
	return maxi(1, floori(float(YIELD_UNITS[good]) * float(TIER_BP[tier]) / 10000.0))


## O estado dos 3 mercados (saldo, estoque, alvo, preço, ask, bid) no começo do dia `day`.
func _sample_markets(game: SaleCycleGame, scenario: String, day: int) -> void:
	for settlement: String in SETTLEMENTS:
		var rows: Dictionary = _market_rows(game, settlement)
		var balance: int = game.balance_of(settlement)
		for good: String in WATCHED:
			if rows.has(good):
				var row: Dictionary = rows[good]
				_csv("mercado", scenario, [day, TAGS[settlement], good, balance, row["stock"], row["target_stock"], row["price"], row["ask"], row["bid"], int(row["in_shortage"])])


## O quadro de contratos de cada mercado e o total de contratos do mundo (qualquer estado) no dia `day`.
func _sample_boards(game: SaleCycleGame, scenario: String, day: int) -> void:
	var world_total: int = game.economy().peek_contracts().contracts.size()
	for settlement: String in SETTLEMENTS:
		var board: BridgePlayerContractsReplies.ContractBoardReply = game.bridge().peek_contract_board(game.player, game.market_of(settlement))
		_csv("quadro", scenario, [day, TAGS[settlement], int(board.result.ok), board.rows.size(), board.accepted_limit, world_total])
		for row: BridgePlayerContractsReplies.ContractBoardRow in board.rows:
			_csv("contrato", scenario, [day, TAGS[settlement], row.contract_id, row.kind, row.state, int(row.is_mine), row.reward, row.deadline, row.good_id, row.quantity, row.place_id, row.minutes])


## Os totais do dinheiro por motivo do dia que acabou (a diferença para os totais anteriores); devolve os totais de agora.
func _sample_ledger(game: SaleCycleGame, scenario: String, day: int, previous: Dictionary) -> Dictionary:
	var now: Dictionary = game.money_by_reason()
	for reason: String in now:
		var before: Array = previous.get(reason, [0, 0, 0])
		var current: Array = now[reason]
		_csv("ledger", scenario, [day, reason, int(current[0]) - int(before[0]), int(current[1]) - int(before[1]), int(current[2]) - int(before[2])])
	return now


## Os lançamentos do dia que acabou agrupados por (tipo do pagador, tipo do recebedor, motivo, mercado pagador, mercado recebedor); devolve o novo cursor do histórico.
func _sample_flows(game: SaleCycleGame, scenario: String, day: int, cursor: int) -> int:
	var history: Array[Dictionary] = game.economy()._state.ledger.peek_history()
	var book: OwnerBook = game.economy()._state.book
	var market_tag: Dictionary[int, String] = {}
	for settlement: String in SETTLEMENTS:
		market_tag[game.market_of(settlement)] = TAGS[settlement]
	var counts: Dictionary[String, int] = {}
	var sums: Dictionary[String, int] = {}
	for index: int in range(cursor, history.size()):
		var entry: Dictionary = history[index]
		var from_id: int = int(entry["from_id"])
		var to_id: int = int(entry["to_id"])
		var from_kind: String = book.kind_of(from_id) if book.has_owner(from_id) else "-"
		var to_kind: String = book.kind_of(to_id) if book.has_owner(to_id) else "-"
		var key: String = "%s,%s,%s,%s,%s" % [from_kind, to_kind, entry["reason"], market_tag.get(from_id, "-"), market_tag.get(to_id, "-")]
		counts[key] = int(counts.get(key, 0)) + 1
		sums[key] = int(sums.get(key, 0)) + int(entry["amount"])
	var keys: Array = counts.keys()
	keys.sort()
	for key: String in keys:
		_csv("fluxo", scenario, [day, key, counts[key], sums[key]])
	return history.size()


## Mundo SEM o jogador agir (ele existe, parado): o saldo, o estoque, o preço e a conta por motivo de A, B e C em 10 dias, e o quadro de contratos.
func test_circulacao() -> void:
	var game: SaleCycleGame = _open("exp_e2_circulacao")
	game.economy()._state.ledger._record_history = true
	var start: int = game.minute()
	var previous: Dictionary = game.money_by_reason()
	var cursor: int = 0
	var tried: BridgePlayerContractsReplies.ContractActionReply = game.bridge().request_contract_accept(game.player, 999)
	_csv("inicio", "circulacao", [start, game.funds(), game.balance_of("test_settlement_a"), game.balance_of("test_settlement_b"), game.balance_of("test_settlement_c"), tried.result.code])
	for day: int in DAYS + 1:
		if day > 0:
			game.advance_to(start + day * DAY)
			previous = _sample_ledger(game, "circulacao", day - 1, previous)
			cursor = _sample_flows(game, "circulacao", day - 1, cursor)
		_sample_markets(game, "circulacao", day)
		_sample_boards(game, "circulacao", day)
		if day == 0 or day == 5:
			_sample_costs(game, "circulacao", day)
	_close(game)


## O custo (cotação de COMPRA) de obter no mercado as quantidades dos modelos dormentes de contrato (`contract_templates.initial.json`: 5 de pão, 10 de farinha, 10 de grão): só uma conta de apoio, o jogo real não tem contratos.
func _sample_costs(game: SaleCycleGame, scenario: String, day: int) -> void:
	for settlement: String in SETTLEMENTS:
		game.go_to(settlement)
		for good: String in CONTRACT_GOODS:
			var quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.bridge().peek_trade_quote(game.player, game.market_of(settlement), good, CONTRACT_GOODS[good], BridgePlayerEconomyReplies.SIDE_BUY)
			_csv("custo", scenario, [day, TAGS[settlement], good, CONTRACT_GOODS[good], int(quote.result.ok), quote.result.code, quote.total])


## A SONDA de cotação: o jogador pega uma carga pequena (9 de madeira e 2 de minério, só para poder cotar) e NÃO vende nunca; cotação da venda de 1..N unidades em A, B e C por dia.
func test_cotacao() -> void:
	var game: SaleCycleGame = _open("exp_e2_cotacao")
	var start: int = game.minute()
	var tool_cost: int = _buy_tool(game)
	for good: String in ["wood", "ore"]:
		var yield_full: int = _full_yield(good, "apprentice")
		_go_poi(game, POI_OF[good])
		while _fits(game, good, yield_full):
			var started: BridgePlayerGatheringReplies.StartReply = game.bridge().request_start_gather(game.player, POI_OF[good])
			if not started.result.ok:
				break
			game.advance_to(started.ends_minute)
			game.bridge().request_finish_gather(game.player)
	_csv("inicio", "cotacao", [start, game.minute(), tool_cost, game.held("wood"), game.held("ore"), game.funds()])
	for day: int in DAYS + 1:
		game.advance_to(maxi(game.minute(), start + day * DAY))
		_sample_markets(game, "cotacao", day)
		for good: String in ["wood", "ore"]:
			_ladder(game, "cotacao", day, good, game.held(good))
	# No fim do dia 10, tenta VENDER de verdade 1 unidade em cada mercado (a cotação não confere o saldo do mercado; o comércio confere): o código real da recusa.
	for good: String in ["ore", "wood"]:
		for settlement: String in SETTLEMENTS:
			game.go_to(settlement)
			var trade: BridgePlayerEconomyReplies.PlayerTradeReply = game.bridge().request_trade(game.player, game.market_of(settlement), good, 1, SELL)
			_csv("final", "cotacao", [TAGS[settlement], good, int(trade.result.ok), trade.result.code, trade.total, game.balance_of(settlement)])
	_close(game)


func _fits(game: SaleCycleGame, good: String, units: int) -> bool:
	var economy: BridgePlayerEconomyReplies.PlayerEconomyReply = game.bridge().peek_player_economy(game.player)
	return economy.weight + units * int(UNIT_WEIGHT[good]) <= economy.capacity


## A cotação da venda de 1..max_n unidades de `good` em cada mercado (o jogador tem de ter as unidades): total acumulado, ok e código.
func _ladder(game: SaleCycleGame, scenario: String, day: int, good: String, max_n: int) -> void:
	for settlement: String in SETTLEMENTS:
		game.go_to(settlement)
		for quantity: int in range(1, max_n + 1):
			var quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.bridge().peek_trade_quote(game.player, game.market_of(settlement), good, quantity, SELL)
			_csv("cot", scenario, [day, TAGS[settlement], good, quantity, int(quote.result.ok), quote.result.code, quote.total])


## Vende TUDO o que o jogador carrega de `good`, unidade por unidade, sempre no mercado que paga mais naquele momento; devolve [unidades, moedas]. Anota a recusa (uma por dia, mercado e código).
func _sell_all(game: SaleCycleGame, scenario: String, day: int, good: String, ctx: Dictionary) -> Array:
	var units: int = 0
	var money: int = 0
	while game.held(good) > 0:
		if not ctx["cot_done"]:
			ctx["cot_done"] = true
			_ladder(game, scenario, day, good, 1)
		var best: String = ""
		var best_total: int = 0
		for settlement: String in SETTLEMENTS:
			game.go_to(settlement)
			var quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.bridge().peek_trade_quote(game.player, game.market_of(settlement), good, 1, SELL)
			var code: String = quote.result.code if not quote.result.ok else ("ZERO_PRICE" if quote.total <= 0 else "")
			if code.is_empty() and quote.total > best_total:
				best = settlement
				best_total = quote.total
			elif not code.is_empty():
				var seen_key: String = "%s/%s" % [TAGS[settlement], code]
				if not ctx["seen"].has(seen_key):
					ctx["seen"][seen_key] = true
					_csv("recusa", scenario, [day, game.minute(), TAGS[settlement], good, code, game.held(good)])
		if best.is_empty():
			break
		game.go_to(best)
		var trade: BridgePlayerEconomyReplies.PlayerTradeReply = game.bridge().request_trade(game.player, game.market_of(best), good, 1, SELL)
		if not trade.result.ok:
			_csv("recusa", scenario, [day, game.minute(), TAGS[best], good, "TRADE_" + trade.result.code, game.held(good)])
			break
		units += 1
		money += trade.total
		var row: Dictionary = _market_rows(game, best).get(good, {})
		_csv("venda", scenario, [day, game.minute(), TAGS[best], good, trade.total, game.balance_of(best), row.get("stock", -1), row.get("target_stock", -1)])
	return [units, money]


## Um dia do laço: coleta o que cabe na mochila, vende no melhor mercado, repete; se não há o que coletar nem vender, espera 60 min (o ponto volta). Devolve [sessões, coletado, vendido, moedas, minutos ativos].
func _run_day(game: SaleCycleGame, scenario: String, good: String, start: int, day: int) -> Array:
	var poi: String = POI_OF[good]
	var day_start: int = start + day * DAY
	var day_end: int = day_start + DAY
	var ctx: Dictionary = {"seen": {}, "cot_done": false}
	var totals: Array = [0, 0, 0, 0, 0]
	var last_code: String = ""
	_csv("ponto", scenario, [day, game.minute(), _node(game, poi).stock, "inicio_do_dia"])
	while game.minute() < day_end:
		var did: int = 0
		while game.minute() < day_end:
			var skill: BridgePlayerGatheringReplies.GatherSkillReply = game.bridge().peek_gather_skill(game.player)
			var yield_full: int = _full_yield(good, skill.tier)
			var node: BridgePlayerGatheringReplies.GatherNodeEntry = _node(game, poi)
			var code: String = ""
			if node.stock < yield_full:
				code = "NODE_BELOW_YIELD"
			elif not _fits(game, good, yield_full):
				code = "BACKPACK_FULL"
			if code.is_empty():
				_go_poi(game, poi)
				var began: int = game.minute()
				var started: BridgePlayerGatheringReplies.StartReply = game.bridge().request_start_gather(game.player, poi)
				if not started.result.ok:
					code = "START_" + started.result.code
				else:
					game.advance_to(started.ends_minute)
					var done: BridgePlayerGatheringReplies.FinishReply = game.bridge().request_finish_gather(game.player)
					if not done.result.ok:
						game.bridge().request_cancel_gather(game.player)
						code = "FINISH_" + done.result.code
					else:
						var minutes: int = started.ends_minute - began
						totals[0] += 1
						totals[1] += done.quantity
						totals[4] += minutes
						did += 1
						var economy: BridgePlayerEconomyReplies.PlayerEconomyReply = game.bridge().peek_player_economy(game.player)
						_csv("sessao", scenario, [day, began, began - day_start, good, poi, skill.level, skill.points, skill.tier, minutes, snappedf(float(minutes) * SECONDS_PER_MINUTE, 0.01), done.quantity, node.stock, _node(game, poi).stock, game.held(good), economy.weight, game.held(SaleCycleGame.TOOL)])
						last_code = ""
			if not code.is_empty():
				if code != last_code:
					_csv("falha", scenario, [day, game.minute(), game.minute() - day_start, code, node.stock, game.held(good)])
					last_code = code
				break
		var sold: Array = _sell_all(game, scenario, day, good, ctx)
		totals[2] += int(sold[0])
		totals[3] += int(sold[1])
		if did == 0 and int(sold[0]) == 0:
			game.wait(mini(60, day_end - game.minute()))
			_csv("ponto", scenario, [day, game.minute(), _node(game, poi).stock, "espera"])
	return totals


func _run_gather(good: String, level: int) -> void:
	var scenario: String = "coleta_%s_n%d" % [good, level]
	var game: SaleCycleGame = _open("exp_e2_" + scenario)
	var poi: String = POI_OF[good]
	var start: int = game.minute()
	var funds_before: int = game.funds()
	var uses: int = _level_gathering(game, level)
	var skill: BridgePlayerGatheringReplies.GatherSkillReply = game.bridge().peek_gather_skill(game.player)
	var tool_cost: int = _buy_tool(game)
	var poi_at: Vector3 = _poi_position(game, poi)
	var distances: Array = []
	for settlement: String in SETTLEMENTS:
		distances.append(snappedf(poi_at.distance_to(game.market_positions[settlement]), 0.1))
	_csv("inicio", scenario, [good, poi, level, skill.level, skill.tier, uses, tool_cost, funds_before, game.funds(), _full_yield(good, skill.tier), start, distances[0], distances[1], distances[2]])
	var cumulative_money: int = 0
	var cumulative_minutes: int = 0
	_sample_markets(game, scenario, 0)
	for day: int in DAYS:
		var totals: Array = _run_day(game, scenario, good, start, day)
		cumulative_money += int(totals[3])
		cumulative_minutes += int(totals[4])
		var seconds: float = float(totals[4]) * SECONDS_PER_MINUTE
		var per_minute: float = (float(totals[3]) * 60.0 / seconds) if seconds > 0.0 else 0.0
		var end_skill: BridgePlayerGatheringReplies.GatherSkillReply = game.bridge().peek_gather_skill(game.player)
		_csv("dia", scenario, [day, good, end_skill.tier, totals[0], totals[1], totals[2], totals[3], totals[4], snappedf(seconds, 0.01), snappedf(per_minute, 0.1), game.held(good), _node(game, poi).stock, game.balance_of("test_settlement_a"), game.balance_of("test_settlement_b"), game.balance_of("test_settlement_c"), game.funds(), end_skill.level, end_skill.points])
		_sample_markets(game, scenario, day + 1)
	var all_seconds: float = float(cumulative_minutes) * SECONDS_PER_MINUTE
	_csv("fim", scenario, [good, level, tool_cost, cumulative_money, cumulative_minutes, snappedf(all_seconds, 0.01), snappedf(float(cumulative_money) * 60.0 / all_seconds, 0.1) if all_seconds > 0.0 else 0.0, game.funds(), game.held(good), game.topped_up])
	_close(game)


func test_coleta_wood_n0() -> void:
	_run_gather("wood", 0)


func test_coleta_wood_n25() -> void:
	_run_gather("wood", 25)


func test_coleta_wood_n60() -> void:
	_run_gather("wood", 60)


func test_coleta_ore_n0() -> void:
	_run_gather("ore", 0)


func test_coleta_ore_n25() -> void:
	_run_gather("ore", 25)


func test_coleta_ore_n60() -> void:
	_run_gather("ore", 60)


## Quantas sessões de coleta (cada uma é um uso da habilidade na dificuldade do ponto) levam o aprendiz aos níveis-alvo: a conta de `SkillRule` com o dado real (sem mundo).
func test_progressao() -> void:
	var setup: CharacterSetup = CharacterSetup.from_dir()
	assert_true(setup.result.ok, "O catálogo de habilidades carrega.")
	var def: SkillDef = null
	for candidate: SkillDef in setup.skills.skills:
		if candidate.id == SKILL:
			def = candidate
	assert_not_null(def, "A habilidade gathering existe.")
	for good: String in ["wood", "ore"]:
		var level: int = 0
		var points: int = 0
		var uses: int = 0
		for target: int in [5, 10, 25, 40, 60, 100]:
			while level < target and uses < 200000:
				var outcome: SkillRule.Outcome = SkillRule.apply_use(def, level, points, DIFFICULTY[good])
				level = outcome.level
				points = outcome.points
				uses += 1
			_csv("progressao", "progressao", [good, DIFFICULTY[good], target, uses, uses * SESSION_MINUTES[good], snappedf(float(uses * SESSION_MINUTES[good]) * SECONDS_PER_MINUTE / 60.0, 0.1)])
