extends SceneTree
## EXPERIMENTO comida (05/12/2026), SÓ no worktree descartável `exp-comida`: NUNCA vai para o `main`. Mede a circulação do dinheiro no jogo real (headless) com as variantes de `LW_FLAGS`. Uso:
## `godot --headless --path <worktree> -s res://tests/manual/medir_comida.gd -- --days 60 --seed 1 --player 0 --shock 0 --out /caminho/absoluto.csv [--shock-day 20]`
## CSV longo: `day,metric,key,value`. Fluxos e produção são do dia; saldos, estoques e contagens são do FIM do dia (com o jogador, depois do que ele fez naquele dia). O tempo gasto vai só para a saída padrão (o CSV é comparável byte a byte).

const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const DAY_MINUTES: int = 1440
const METAL: String = "metal"
const METAL_PER_DAY: int = 6
const CRAFTED: Array[String] = ["item_sword", "item_armor_light", "item_armor_heavy"]
const SHOCK_ZERO: Array[String] = ["bread", "grain"]
const SHOCK_HALF: Array[String] = ["wood", "ore"]
const MEAL_KEYS: Array[String] = ["meal_paid_inventory", "meal_paid_now", "meal_free_could_pay", "meal_free_no_money", "meal_free_no_stock", "meal_free_other", "meal_buy_failed"]
const BUY_KEYS: Array[String] = ["buy_orders", "buy_units", "buy_coins"]

var _game: SeededGame
var _lines: PackedStringArray = PackedStringArray()
var _site_labels: Dictionary[int, String] = {}
var _difficulty: Dictionary[String, int] = {}
var _player_day_stats: Dictionary[String, int] = {}
var _previous: Array[int] = [0, 0, 0]
## Horas do dia em que cada local ou posto estava rodando (amostra no fim de cada hora) e as horas paradas por motivo.
var _running_hours: Dictionary[int, int] = {}
var _stopped_hours: Dictionary[String, int] = {}


## O jogo real do app (`SaleCycleGame`) com a semente escolhida (a mesma montagem do `exp_alt`).
class SeededGame:
	extends SaleCycleGame
	var world_seed: int = 1

	static func open_seed(label: String, seed_value: int) -> SeededGame:
		var game: SeededGame = SeededGame.new()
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


func _initialize() -> void:
	var options: Dictionary[String, String] = {"days": "60", "seed": "1", "player": "0", "shock": "0", "shock-day": "20", "out": ""}
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for index: int in range(0, arguments.size() - 1, 2):
		var option: String = arguments[index].trim_prefix("--")
		if not options.has(option):
			_fail("opção desconhecida: %s" % arguments[index])
			return
		options[option] = arguments[index + 1]
	if arguments.size() % 2 != 0 or options["out"].is_empty():
		_fail("uso: --days N --seed N --player 0|1 --shock 0|1 --out ARQUIVO [--shock-day N]")
		return
	var days: int = int(options["days"])
	var with_player: bool = options["player"] == "1"
	ExpFlags.counting = true
	_game = SeededGame.open_seed("exp_comida", int(options["seed"]))
	if _game.problems.is_empty() and with_player:
		_load_difficulties()
		_game.open_player()
	if not _game.problems.is_empty():
		_fail("montagem: %s" % [_game.problems])
		return
	_game.economy()._state.ledger._record_history = true
	_discover_sites()
	_lines.append("day,metric,key,value")
	_emit(0, "meta", "flags", OS.get_environment("LW_FLAGS").replace(",", "+"))
	for key: String in ["seed", "days", "player", "shock", "shock-day"]:
		_emit(0, "meta", key, options[key])
	var ledger: Ledger = _game.economy()._state.ledger
	_previous = [ledger.sum_of_balances(), ledger.total_created(), ledger.total_destroyed()]
	_record_day(0)
	var start: int = _game.minute()
	var began: int = Time.get_ticks_msec()
	for day: int in range(1, days + 1):
		if options["shock"] == "1" and day == int(options["shock-day"]):
			_apply_shock(day)
		for hour: int in range(1, 25):
			_game.advance_to(start + (day - 1) * DAY_MINUTES + hour * 60)
			_sample_workplaces()
		if with_player:
			_player_day(day)
		_record_day(day)
	var elapsed: int = Time.get_ticks_msec() - began
	var state_hash: String = _game.world_hash()
	_emit(days, "end", "state_hash", state_hash)
	var world_problems: Array = _game.host.runner.world.validate()
	_emit(days, "end", "world_problems", world_problems.size())
	for problem: Variant in world_problems:
		_emit(days, "end", "world_problem", str(problem).replace(",", ";").replace("\n", " "))
	_emit(days, "end", "harness_problems", _game.problems.size())
	var file: FileAccess = FileAccess.open(options["out"], FileAccess.WRITE)
	if file == null:
		_fail("não consegui gravar %s (%s)" % [options["out"], error_string(FileAccess.get_open_error())])
		return
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("FIM dias=%d ms=%d ms_por_dia=%d hash=%s" % [days, elapsed, floori(float(elapsed) / maxi(1, days)), state_hash])
	_game.release()
	quit(0)


func _fail(message: String) -> void:
	printerr("medir_comida: " + message)
	if _game != null:
		_game.release()
	quit(1)


func _emit(day: int, metric: String, key: String, value: Variant) -> void:
	_lines.append("%d,%s,%s,%s" % [day, metric, key, str(value)])


func _tag(settlement: String) -> String:
	return settlement.right(1).to_upper()


func _discover_sites() -> void:
	for settlement: String in SETTLEMENTS:
		for site: EconomyReplies.SiteQuery in _game.economy().peek_sites_of(settlement).sites:
			_site_labels[site.workplace_id] = "%s:%s:%s" % [_tag(settlement), site.place_id, site.recipe_id]


## Destrói bens (nunca dinheiro) dos três mercados: toda a comida e a metade (para baixo) da madeira e do minério. Motivo `spoiled`.
func _apply_shock(day: int) -> void:
	var goods: GoodsStore = _game.economy()._state.goods
	for settlement: String in SETTLEMENTS:
		var market_id: int = _game.market_of(settlement)
		for good_id: String in SHOCK_ZERO + SHOCK_HALF:
			var held: int = goods.quantity_of(market_id, good_id)
			var lost: int = held if SHOCK_ZERO.has(good_id) else floori(held / 2.0)
			if lost > 0 and goods.destroy(market_id, good_id, lost, GoodsStore.REASON_SPOILED).ok:
				_emit(day, "shock", "%s:%s" % [_tag(settlement), good_id], lost)


func _record_day(day: int) -> void:
	_record_meters(day)
	_record_flows(day)
	_record_money(day)
	_record_world(day)
	if not _player_day_stats.is_empty():
		var keys: Array = _player_day_stats.keys()
		keys.sort()
		for key: String in keys:
			_emit(day, "player", key, _player_day_stats[key])
		_player_day_stats.clear()


func _record_meters(day: int) -> void:
	for key: String in MEAL_KEYS:
		_emit(day, "meals", key.trim_prefix("meal_"), int(ExpFlags.meters.get(key, 0)))
	for key: String in BUY_KEYS:
		_emit(day, "npc_food_buy", key.trim_prefix("buy_"), int(ExpFlags.meters.get(key, 0)))
	# O que foi comido nas refeições pagas (o pão alivia 60, o grão 30; a grátis do FoodStub alivia os 60 da ação).
	for good_id: String in ["bread", "grain"]:
		_emit(day, "meal_good", good_id, int(ExpFlags.meters.get("meal_good|" + good_id, 0)))
	var site_ids: Array[int] = []
	site_ids.assign(_site_labels.keys())
	site_ids.sort()
	var meter_keys: Array = ExpFlags.meters.keys()
	meter_keys.sort()
	for site_id: int in site_ids:
		_emit(day, "batches", _site_labels[site_id], int(ExpFlags.meters.get("batch|%d" % site_id, 0)))
		for key: String in meter_keys:
			if key.begins_with("out|%d|" % site_id):
				_emit(day, "produced", "%s:%s" % [_site_labels[site_id], key.get_slice("|", 2)], ExpFlags.meters[key])
	ExpFlags.meters.clear()


## Os lançamentos do dia no livro-razão, somados por `tipo de dono de origem > de destino : motivo` (`mint` = criado, `burn` = destruído).
func _record_flows(day: int) -> void:
	var ledger: Ledger = _game.economy()._state.ledger
	var book: OwnerBook = _game.economy()._state.book
	var coins: Dictionary[String, int] = {}
	var counts: Dictionary[String, int] = {}
	for entry: Dictionary in ledger._history:
		var kind: String = str(entry["kind"])
		var from_kind: String = "(mint)" if kind == "mint" else book.kind_of(int(entry["from_id"]))
		var to_kind: String = "(burn)" if kind == "burn" else book.kind_of(int(entry["to_id"]))
		var key: String = "%s>%s:%s" % [from_kind, to_kind, entry["reason"]]
		coins[key] = int(coins.get(key, 0)) + int(entry["amount"])
		counts[key] = int(counts.get(key, 0)) + 1
	ledger._history.clear()
	var keys: Array = coins.keys()
	keys.sort()
	for key: String in keys:
		_emit(day, "flow_coins", key, coins[key])
		_emit(day, "flow_count", key, counts[key])


## Moedas por tipo de dono e a conferência: o total só pode mudar pelo que o livro-razão criou menos o que destruiu (`unexplained` = 0).
func _record_money(day: int) -> void:
	var ledger: Ledger = _game.economy()._state.ledger
	var book: OwnerBook = _game.economy()._state.book
	var by_kind: Dictionary[String, int] = {"npc": 0, "merchant": 0, "player": 0, "market": 0, "site": 0, "contract": 0, "flow": 0, "resource_node": 0}
	for owner_id: int in ledger._balances:
		var kind: String = book.kind_of(owner_id)
		by_kind[kind] = int(by_kind.get(kind, 0)) + ledger._balances[owner_id]
	var kinds: Array = by_kind.keys()
	kinds.sort()
	for kind: String in kinds:
		_emit(day, "coins", kind, by_kind[kind])
	for settlement: String in SETTLEMENTS:
		_emit(day, "market_coins", _tag(settlement), _game.balance_of(settlement))
	var total: int = ledger.sum_of_balances()
	var created: int = ledger.total_created()
	var destroyed: int = ledger.total_destroyed()
	_emit(day, "conservation", "total", total)
	_emit(day, "conservation", "created", created)
	_emit(day, "conservation", "destroyed", destroyed)
	_emit(day, "conservation", "unexplained", (total - _previous[0]) - ((created - _previous[1]) - (destroyed - _previous[2])))
	_emit(day, "conservation", "money_ok", int(ledger.is_conserved()))
	_emit(day, "conservation", "goods_ok", int(_game.economy()._state.goods.is_conserved()))
	for row: Dictionary in ledger.totals_rows():
		if int(row["created"]) + int(row["destroyed"]) > 0:
			_emit(day, "created_by_reason", str(row["reason"]), row["created"])
			_emit(day, "destroyed_by_reason", str(row["reason"]), row["destroyed"])
	_previous = [total, created, destroyed]


func _sample_workplaces() -> void:
	for settlement: String in SETTLEMENTS:
		for site: EconomyReplies.SiteQuery in _game.economy().peek_sites_of(settlement).sites:
			_sample("site", site.workplace_id, site.running, site.reason)
		for post: EconomyReplies.PostQuery in _game.economy().peek_posts_of(settlement).posts:
			_sample("post", post.workplace_id, post.running, post.reason)


func _sample(kind: String, workplace_id: int, running: bool, reason: String) -> void:
	_running_hours[workplace_id] = int(_running_hours.get(workplace_id, 0)) + int(running)
	if not running:
		var key: String = "%s:%s" % [kind, reason]
		_stopped_hours[key] = int(_stopped_hours.get(key, 0)) + 1


## População, estoques e os locais. Com saldo para uma hora de folha = saldo do FIM do dia (o local, da conta dele; o posto, do caixa do mercado); "idle" = nenhuma hora rodando no dia; "stopped_hours" = horas-local paradas por motivo (inclui a noite).
func _record_world(day: int) -> void:
	var economy: EconomyModule = _game.economy()
	var people: Dictionary = _game.host.npc.peek_counts()
	_emit(day, "pop", "alive", people[NpcModule.COUNT_ALIVE])
	_emit(day, "pop", "dead", people[NpcModule.COUNT_DEAD])
	var tally: Dictionary[String, int] = {"sites_total": 0, "sites_idle_day": 0, "site_hours_running": 0, "sites_can_pay_hour": 0, "posts_total": 0, "posts_idle_day": 0, "post_hours_running": 0, "posts_can_pay_hour": 0}
	for settlement: String in SETTLEMENTS:
		for row: Dictionary in economy.peek_market(_game.market_of(settlement)).rows:
			_emit(day, "market_stock", "%s:%s" % [_tag(settlement), row["good_id"]], row["stock"])
		_emit(day, "food_stub_stock", _tag(settlement), _game.host.npc.peek_food_stock(settlement).stock)
		for site: EconomyReplies.SiteQuery in economy.peek_sites_of(settlement).sites:
			tally["sites_total"] += 1
			var site_hours: int = int(_running_hours.get(site.workplace_id, 0))
			tally["site_hours_running"] += site_hours
			tally["sites_idle_day"] += int(day > 0 and site_hours == 0)
			tally["sites_can_pay_hour"] += int(site.workers_assigned > 0 and economy.peek_balance(site.workplace_id).balance >= site.wage_per_hour * site.workers_assigned)
		for post: EconomyReplies.PostQuery in economy.peek_posts_of(settlement).posts:
			tally["posts_total"] += 1
			var post_hours: int = int(_running_hours.get(post.workplace_id, 0))
			tally["post_hours_running"] += post_hours
			tally["posts_idle_day"] += int(day > 0 and post_hours == 0)
			tally["posts_can_pay_hour"] += int(post.workers_assigned > 0 and _game.balance_of(settlement) >= post.wage_per_hour * post.workers_assigned)
	for key: String in tally:
		_emit(day, "workplaces", key, tally[key])
	var keys: Array = _stopped_hours.keys()
	keys.sort()
	for key: String in keys:
		_emit(day, "stopped_hours", key, _stopped_hours[key])
	_stopped_hours.clear()
	_running_hours.clear()


# --- Jogador forjador (o do `exp_alt`, simplificado): compra até METAL_PER_DAY de metal no mercado mais barato, fabrica a receita conhecida mais difícil e vende (A, depois B e C). Não para ao chegar a Mestre. ---

func _load_difficulties() -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/character/forge_recipes.json"))
	for row: Dictionary in rows:
		_difficulty[str(row["id"])] = int(row["difficulty"])


func _count_player(key: String, amount: int = 1) -> void:
	_player_day_stats[key] = int(_player_day_stats.get(key, 0)) + amount


func _player_day(_day: int) -> void:
	for key: String in ["metal_bought", "metal_paid", "crafts", "items_sold", "sale_income", "topped_up"]:
		_count_player(key, 0)
	var topped_before: int = _game.topped_up
	var bought: int = 0
	var guard: int = 0
	while bought < METAL_PER_DAY and guard < 40:
		guard += 1
		var outcome: String = _buy_cheapest_metal()
		if outcome.is_empty():
			bought += 1
			continue
		if outcome == "NO_STOCK" or guard >= 20:
			_count_player("stopped_" + outcome)
			break
		var made_before: int = int(_player_day_stats["crafts"])
		_craft_all()
		if int(_player_day_stats["crafts"]) == made_before and _sell_all() == 0:
			_count_player("stopped_" + outcome)
			break
	_craft_all()
	_count_player("topped_up", _game.topped_up - topped_before)
	_count_player("funds_end", _game.funds())


## Compra 1 de metal no mercado de menor `ask` com estoque; capital de teste (contado em `topped_up`) quando falta. Devolve '' ou o código da falha.
func _buy_cheapest_metal() -> String:
	var best: String = ""
	var best_ask: int = 1000000
	for settlement: String in SETTLEMENTS:
		for row: Dictionary in _game.economy().peek_market(_game.market_of(settlement)).rows:
			if str(row["good_id"]) == METAL and int(row["stock"]) > 0 and int(row["ask"]) < best_ask:
				best = settlement
				best_ask = int(row["ask"])
	if best.is_empty():
		return "NO_STOCK"
	_game.go_to(best)
	var quote: BridgePlayerEconomyReplies.TradeQuoteReply = _game.quote(best, 1, METAL)
	if not quote.result.ok:
		return quote.result.code
	if _game.funds() < quote.total:
		_game.top_up(quote.total - _game.funds())
	var before: int = _game.funds()
	var trade: BridgePlayerEconomyReplies.PlayerTradeReply = _game.buy(best, 1, METAL)
	if not trade.result.ok:
		return trade.result.code
	_count_player("metal_bought")
	_count_player("metal_paid", before - _game.funds())
	return ""


func _best_recipe() -> BridgePlayerCraftingReplies.RecipeEntry:
	var best: BridgePlayerCraftingReplies.RecipeEntry = null
	for entry: BridgePlayerCraftingReplies.RecipeEntry in _game.bridge().peek_recipes(_game.player).recipes:
		if not entry.known or _game.held(METAL) < entry.quantity:
			continue
		if best == null or _difficulty[entry.recipe_id] > _difficulty[best.recipe_id]:
			best = entry
	return best


func _sell_all() -> int:
	var sold: int = 0
	for settlement: String in SETTLEMENTS:
		var pending: Array[BridgePlayerItemsReplies.PlayerItemEntry] = []
		for entry: BridgePlayerItemsReplies.PlayerItemEntry in _game.bridge().peek_player_items(_game.player).items:
			if CRAFTED.has(entry.def_id) and entry.equipped_slot.is_empty():
				pending.append(entry)
		if pending.is_empty():
			break
		_game.go_to(settlement)
		var before: int = _game.funds()
		for entry: BridgePlayerItemsReplies.PlayerItemEntry in pending:
			if _game.bridge().request_sell_item(_game.player, _game.market_of(settlement), entry.item_id).result.ok:
				sold += 1
		_count_player("sale_income", _game.funds() - before)
	_count_player("items_sold", sold)
	return sold


func _craft_all() -> void:
	var guard: int = 0
	while guard < 60:
		guard += 1
		if not _game.bridge().peek_craft(_game.player).active:
			var recipe: BridgePlayerCraftingReplies.RecipeEntry = _best_recipe()
			if recipe == null:
				break
			_game.go_workshop()
			var started: BridgePlayerCraftingReplies.StartCraftReply = _game.bridge().request_start_craft(_game.player, recipe.recipe_id)
			if not started.result.ok:
				if _sell_all() == 0:
					break
				continue
			_game.advance_to(started.ends_minute)
		_game.go_workshop()
		var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.bridge().request_finish_craft(_game.player)
		if not done.result.ok:
			if _sell_all() == 0:
				break
			continue
		_count_player("crafts")
		_sell_all()
