extends GutTest
## EXPERIMENTO E4b (02/12/2026), derivado do harness do E4a (`exp_sist.gd`): alternativas pequenas por flags (`LW_FLAGS`, ver `src/sim/economy/exp_flags.gd`). Mudanças: coluna `h_NO_MARGIN` no `sitio` (hora segurada pela flag A), `E4_FROM`/`E4_TO` (dias em que o jogador compra), flags no `inicio`, conservação de dinheiro e de bens no `fim`.
## (E4a:) diagnóstico sistêmico da sustentabilidade das cadeias produtivas (as 14 unidades de produção, sem o jogador e sob choques).
## SÓ MEDE: nenhum arquivo de `src/` muda; os dados só mudam numa CÓPIA (o `rodar_sist.sh` aplica o choque, roda e restaura); nenhum dinheiro nasce fora do capital de teste do jogador (`top_up`, sempre contado e impresso).
## O jogo é o real do app (`SaleCycleGame`: o `GameAppNode`, a ponte, os 3 mercados e os NPCs), SEM jogador, salvo `E4_PLAYER` > 0 (o jogador compra esse tanto de metal por dia e forja espadas, como no E3).
## Um `Recorder` (subclasse do `TradeEngine` que roda o `execute` do pai sem mudar nada) é posto no lugar do motor para registrar cada ordem por ator, mercado, bem e lado (e cada falha, com o código).
## Cada linha `CSV,<tipo>,<cenario>,...` sai por `gut.p`; o `resumir_sist.py` lê o log e escreve os .csv. Variáveis: E4_LABEL, E4_DAYS, E4_SEED, E4_PLAYER. Rodar: `-gunit_test_name=test_mundo`.
## Dia `k` = as 24 horas depois da hora 24(k-1); o dia 0 é o estado inicial. Estoques, preços e saldos são do FIM do dia; fluxos (horas, folha, ordens) são os acumulados do dia.

const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const TAGS: Dictionary[String, String] = {"test_settlement_a": "A", "test_settlement_b": "B", "test_settlement_c": "C"}
const DAY: int = 1440
const HOUR: int = 60
const METAL: String = "metal"
const GOODS: Array[String] = ["grain", "flour", "bread", "wood", "plank", "ore", "metal", "tool", "wool", "fabric"]


## O motor de ordens com registro: a mesma lógica do pai (mesmos dados e livros), mais a contagem por ator|mercado|bem|lado.
class Recorder:
	extends TradeEngine
	var labels: Dictionary = {}
	var tags: Dictionary = {}
	var rows: Dictionary = {}
	var fails: Dictionary = {}

	func _init(real: TradeEngine) -> void:
		super(real._book, real._ledger, real._goods, real._markets, real._rules, real._params)

	func execute(actor_id: int, market_id: int, good_id: String, quantity: int, side: String) -> TradeEngine.Outcome:
		var outcome: TradeEngine.Outcome = super.execute(actor_id, market_id, good_id, quantity, side)
		var kind: String = _book.kind_of(actor_id) if _book.has_owner(actor_id) else "?"
		var key: String = "%s|%s|%s|%s" % [str(labels.get(actor_id, kind)), str(tags.get(market_id, market_id)), good_id, side]
		if outcome.result.ok:
			var row: Array = rows.get(key, [0, 0, 0])
			row[0] = int(row[0]) + 1
			row[1] = int(row[1]) + outcome.quantity
			row[2] = int(row[2]) + outcome.total
			rows[key] = row
		else:
			var fail_key: String = key + "|" + outcome.result.code
			fails[fail_key] = int(fails.get(fail_key, 0)) + 1
		return outcome


## O que se acumula entre dois fechamentos de dia.
class Collector:
	extends RefCounted
	var hours_reason: Dictionary = {}
	var wages_hours: Dictionary = {}
	var wages_money: Dictionary = {}
	var deaths: int = 0
	var blocked_seen: Dictionary = {}
	var hour: int = 0


## O jogo real com a SEMENTE escolhida (`GameAppNode.start_default_game` com outra semente; a padrão é a 1).
class SistGame:
	extends SaleCycleGame
	var world_seed: int = 1

	static func open_seed(label: String, seed_value: int) -> SistGame:
		var game: SistGame = SistGame.new()
		game.world_seed = seed_value
		game._build(label)
		game._load_extras()
		return game

	func _open_app() -> void:
		host = SimulationHostNode.new()
		app = GameAppNode.new()
		app.bind_host(host)
		app.dev_save_directory = directory.get_current_dir()
		if world_seed == GameAppNode.DEFAULT_WORLD_SEED:
			app.start_default_game(host)
		else:
			app._places = app._load_places()
			host.start_new_game(world_seed, app._terrain_or_load(), app._load_points(), app._load_npc_setup(), GameAppNode.NEW_GAME_START_MINUTE, app._load_economy_setup(), app._load_world_setup(), app._load_character_setup())


func _csv(kind: String, scenario: String, fields: Array) -> void:
	var parts: PackedStringArray = PackedStringArray([kind, scenario])
	for value: Variant in fields:
		parts.append(str(value))
	gut.p("CSV," + ",".join(parts))


func _env(variable: String, fallback: String) -> String:
	var value: String = OS.get_environment(variable)
	return value if not value.is_empty() else fallback


func _props(thing: Object) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for info: Dictionary in thing.get_property_list():
		if int(info["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			parts.append("%s=%s" % [info["name"], str(thing.get(str(info["name"])))])
	return ";".join(parts)


func _inv_text(rows: Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for row: Variant in rows:
		var entry: Dictionary = row
		if int(entry.get("quantity", 0)) > 0:
			parts.append("%s:%d" % [str(entry.get("good_id", "")), int(entry.get("quantity", 0))])
	return ";".join(parts)


func _reasons_text(table: Dictionary) -> String:
	var keys: Array = table.keys()
	keys.sort()
	var parts: PackedStringArray = PackedStringArray()
	for key: Variant in keys:
		parts.append("%s=%d" % [str(key), int(table[key])])
	return ";".join(parts)


func _install(game: SistGame) -> Recorder:
	var state: EconomyState = game.economy()._state
	var recorder: Recorder = Recorder.new(state.engine)
	for settlement: String in SETTLEMENTS:
		recorder.tags[game.market_of(settlement)] = TAGS[settlement]
		for site: EconomyReplies.SiteQuery in game.economy().peek_sites_of(settlement).sites:
			recorder.labels[site.workplace_id] = site.place_id
	state.engine = recorder
	state.production._engine = recorder
	return recorder


## Um dia fechado: tudo que é do FIM do dia (locais, mercados, caixa, NPCs, bens e dinheiro acumulados) e os fluxos acumulados (horas por motivo, folha, ordens e falhas por ator).
func _flush_day(game: SistGame, scenario: String, day: int, col: Collector, recorder: Recorder) -> void:
	var economy: EconomyModule = game.economy()
	var sites_money: int = 0
	var site_ids: Dictionary = {}
	for settlement: String in SETTLEMENTS:
		for site: EconomyReplies.SiteQuery in economy.peek_sites_of(settlement).sites:
			var workplace: int = site.workplace_id
			site_ids[workplace] = site.place_id
			var hours: Dictionary = col.hours_reason[site.place_id]
			var balance: int = economy.peek_balance(workplace).balance
			sites_money += balance
			var workers_money: int = 0
			for worker_id: int in site.worker_ids:
				workers_money += economy.peek_balance(worker_id).balance
			_csv("sitio", scenario, [day, site.place_id, site.recipe_id, TAGS[settlement], site.workers_assigned, site.workers_wanted, balance, workers_money, site.efficiency_bp, int(hours.get("RUN", 0)), int(hours.get("NO_WORKER", 0)), int(hours.get("NO_INPUT", 0)), int(hours.get("NO_FUNDS", 0)), int(hours.get("OUTPUT_FULL", 0)), int(col.wages_hours.get(workplace, 0)), int(col.wages_money.get(workplace, 0)), _inv_text(economy.peek_inventory(workplace).rows), int(hours.get("NO_MARGIN", 0))])
			col.hours_reason[site.place_id] = {}
	for workplace: Variant in col.wages_money:
		if not site_ids.has(workplace):
			var post: EconomyReplies.PostQuery = economy.peek_post(int(workplace))
			_csv("posto", scenario, [day, workplace, post.settlement_id if post.result.ok else "?", int(col.wages_hours.get(workplace, 0)), int(col.wages_money.get(workplace, 0))])
	col.wages_hours.clear()
	col.wages_money.clear()
	var markets_money: PackedStringArray = PackedStringArray()
	var markets_sum: int = 0
	for settlement: String in SETTLEMENTS:
		var market_id: int = game.market_of(settlement)
		var market_balance: int = economy.peek_balance(market_id).balance
		markets_sum += market_balance
		markets_money.append(str(market_balance))
		var rows: Dictionary = _market_rows(game, settlement)
		for good: String in GOODS:
			if rows.has(good):
				var row: Dictionary = rows[good]
				_csv("mercado", scenario, [day, TAGS[settlement], good, market_balance, row["stock"], row["target_stock"], economy._state.markets.buy_cap_of(market_id, good), row["price"], row["ask"], row["bid"], int(row["in_shortage"])])
	var balances: Array[int] = []
	var npc_money: int = 0
	for npc_id: int in game.host.npc.peek_npc_ids():
		var query: EconomyReplies.BalanceQuery = economy.peek_balance(npc_id)
		if query.result.ok:
			balances.append(query.balance)
			npc_money += query.balance
	balances.sort()
	var zero: int = 0
	var low: int = 0
	for value: int in balances:
		zero += 1 if value == 0 else 0
		low += 1 if value < 10 else 0
	var counts: Dictionary = game.host.npc.peek_counts()
	var stub: PackedStringArray = PackedStringArray()
	for settlement: String in SETTLEMENTS:
		var stock: FoodStub.StockQuery = game.host.npc.peek_food_stock(settlement)
		stub.append("%s=%d/%d" % [TAGS[settlement], stock.stock, stock.max_stock])
	_csv("npc", scenario, [day, counts[NpcModule.COUNT_ALIVE], counts[NpcModule.COUNT_DEAD], npc_money, balances[0] if not balances.is_empty() else 0, balances[balances.size() / 2] if not balances.is_empty() else 0, balances[balances.size() - 1] if not balances.is_empty() else 0, zero, low, "|".join(stub), col.deaths])
	var conservation: EconomyReplies.ConservationQuery = economy.peek_conservation()
	_csv("caixa", scenario, [day, "|".join(markets_money), markets_sum, sites_money, npc_money, conservation.sum - markets_sum - sites_money - npc_money, conservation.sum, conservation.created, conservation.destroyed, int(conservation.ok)])
	var goods_state: Dictionary = economy.serialize().get("goods", {})
	var created: Dictionary = goods_state.get("created", {})
	var destroyed: Dictionary = goods_state.get("destroyed", {})
	for good: String in GOODS:
		_csv("bens", scenario, [day, good, _reasons_text(created.get(good, {})), _reasons_text(destroyed.get(good, {}))])
	var by_reason: Dictionary = game.money_by_reason()
	for reason: Variant in by_reason:
		var triple: Array = by_reason[reason]
		_csv("dinheiro", scenario, [day, str(reason), triple[0], triple[1], triple[2]])
	for key: Variant in recorder.rows:
		var parts: PackedStringArray = str(key).split("|")
		var order: Array = recorder.rows[key]
		_csv("comercio", scenario, [day, parts[0], parts[1], parts[2], parts[3], order[0], order[1], order[2]])
	for key: Variant in recorder.fails:
		var fail_parts: PackedStringArray = str(key).split("|")
		_csv("falha", scenario, [day, fail_parts[0], fail_parts[1], fail_parts[2], fail_parts[3], fail_parts[4], recorder.fails[key]])
	recorder.rows.clear()
	recorder.fails.clear()


## Uma amostra por hora: o motivo de cada local (RUN quando em marcha).
func _sample_hour(game: SistGame, col: Collector, places: Array[String]) -> void:
	for place: String in places:
		var site: EconomyReplies.SiteQuery = game.economy().peek_site_at(place)
		var key: String = "RUN" if site.running else site.reason
		var blocked: int = int(ExpFlags.a_blocked.get(site.workplace_id, 0))
		if blocked > int(col.blocked_seen.get(site.workplace_id, 0)) and not site.running:
			key = "NO_MARGIN"
		col.blocked_seen[site.workplace_id] = blocked
		var hours: Dictionary = col.hours_reason[place]
		hours[key] = int(hours.get(key, 0)) + 1


## O jogador compra `per_day` de metal por dia (de 1 em 1, no mais barato dos 3 mercados) e forja espadas na oficina de A: o capital de teste é contado (`topped_up`).
func _player_day(game: SistGame, scenario: String, day: int, per_day: int, swords_total: int) -> int:
	var bought: int = 0
	var paid: int = 0
	var worst_ask: int = 0
	var stop_code: String = ""
	var guard: int = 0
	var made_total: int = 0
	while bought < per_day and guard < 40:
		guard += 1
		var result: Array = _buy_cheapest(game)
		if not bool(result[0]):
			if game.held(METAL) >= SaleCycleGame.CRAFT_METAL and str(result[4]) != "SEM_ESTOQUE" and guard < 20:
				made_total += _forge_all(game, scenario)
				continue
			stop_code = str(result[4])
			break
		bought += 1
		paid += int(result[3])
		worst_ask = maxi(worst_ask, int(result[2]))
	made_total += _forge_all(game, scenario)
	_csv("jogador", scenario, [day, bought, paid, (float(paid) / float(bought)) if bought > 0 else 0.0, worst_ask, made_total, swords_total + made_total, stop_code, game.held(METAL), game.topped_up])
	return made_total


func _run_world(scenario: String, days: int, world_seed: int, per_day: int, from_day: int, to_day: int) -> void:
	var game: SistGame = SistGame.open_seed("exp_e4b_" + scenario, world_seed)
	assert_eq(game.problems, [] as Array[String], "A montagem do jogo real não tem problema.")
	if per_day > 0:
		game.open_player()
		assert_eq(game.problems, [] as Array[String], "O jogador nasceu e abriu a conta.")
	var recorder: Recorder = _install(game)
	var col: Collector = Collector.new()
	var places: Array[String] = []
	for settlement: String in SETTLEMENTS:
		for site: EconomyReplies.SiteQuery in game.economy().peek_sites_of(settlement).sites:
			places.append(site.place_id)
			col.hours_reason[site.place_id] = {}
	var events: EventBus = game.host.runner.world.context.events
	events.subscribe("WagesPaid", func(event: SimEvent) -> void:
		var paid: WagesPaid = event as WagesPaid
		col.wages_hours[paid.workplace_id] = int(col.wages_hours.get(paid.workplace_id, 0)) + 1
		col.wages_money[paid.workplace_id] = int(col.wages_money.get(paid.workplace_id, 0)) + paid.amount_each * paid.paid_worker_ids.size())
	events.subscribe("CaravanArrived", func(event: SimEvent) -> void: _csv("chegada", scenario, [col.hour, _props(event)]))
	events.subscribe("NpcDied", func(event: SimEvent) -> void:
		col.deaths += 1
		_csv("morte", scenario, [col.hour, _props(event)]))
	var start: int = game.minute()
	_csv("inicio", scenario, [start, world_seed, per_day, days, OS.get_environment("LW_FLAGS"), from_day, to_day])
	_flush_day(game, scenario, 0, col, recorder)
	var swords_total: int = 0
	for hour: int in range(1, days * 24 + 1):
		col.hour = hour
		game.advance_to(start + hour * HOUR)
		_sample_hour(game, col, places)
		if hour % 24 == 0:
			_flush_day(game, scenario, hour / 24, col, recorder)
			if per_day > 0 and hour / 24 >= from_day and hour / 24 <= to_day:
				swords_total += _player_day(game, scenario, hour / 24, per_day, swords_total)
	var money_ok: bool = game.economy()._state.ledger.is_conserved()
	var goods_ok: bool = game.economy()._state.goods.is_conserved()
	_csv("fim", scenario, [days, game.topped_up if per_day > 0 else 0, swords_total, int(money_ok), int(goods_ok)])
	assert_true(money_ok, "A conta do dinheiro fecha (criado - destruído = soma dos saldos).")
	assert_true(goods_ok, "A conta dos bens fecha.")
	assert_eq(game.problems, [] as Array[String], "Nenhum problema no jogo.")
	game.release()


func test_mundo() -> void:
	_run_world(_env("E4_LABEL", "base_s1"), int(_env("E4_DAYS", "60")), int(_env("E4_SEED", "1")), int(_env("E4_PLAYER", "0")), int(_env("E4_FROM", "1")), int(_env("E4_TO", "100000")))


## ----- copiado de `exp_metal.gd` (E3): leitura do mercado, forja e venda de espadas, compra do metal mais barato -----

func _market_rows(game: SaleCycleGame, settlement: String) -> Dictionary:
	var rows: Dictionary = {}
	for row: Dictionary in game.economy().peek_market(game.market_of(settlement)).rows:
		rows[str(row["good_id"])] = row
	return rows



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

