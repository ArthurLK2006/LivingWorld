extends GutTest
## EXPERIMENTO de progressão da forja (04/12/2026), derivado de `exp_alt.gd.txt` (E4b). SÓ no worktree descartável `exp-progressao`: NUNCA vai para o `main`.
## O jogo é o real do app (`SaleCycleGame`). O jogador compra `E4_PLAYER` de metal por dia (no mais barato dos 3 mercados), fabrica sempre a receita CONHECIDA de maior dificuldade para a qual há metal, vende o que fabrica (mercado A; o que sobrar, B e depois C) e para ao chegar a Mestre ou no dia `E4_DAYS`. Capital de teste contado em `topped_up`.

const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const TAGS: Dictionary[String, String] = {"test_settlement_a": "A", "test_settlement_b": "B", "test_settlement_c": "C"}
const HOUR: int = 60
const METAL: String = "metal"
const CRAFTED: Array[String] = ["item_sword", "item_armor_light", "item_armor_heavy"]

var _difficulty: Dictionary[String, int] = {}
var _by_recipe: Dictionary[String, int] = {}
var _marks: Dictionary[int, int] = {}
var _sale_fails: Dictionary[String, int] = {}
var _craft_fails: Dictionary[String, int] = {}
var _sold_at: Dictionary[String, int] = {}
var _crafts: int = 0
var _craft_minutes: int = 0
var _recipe_minutes: int = 0
var _bought_total: int = 0
var _paid_total: int = 0
var _income_total: int = 0
var _pending_recipe: String = ""
var _pending_start: int = 0
var _pending_duration: int = 0


## O jogo real com a SEMENTE escolhida (igual ao harness do E4b).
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


func _table_text(table: Dictionary) -> String:
	var keys: Array = table.keys()
	keys.sort()
	var parts: PackedStringArray = PackedStringArray()
	for key: Variant in keys:
		parts.append("%s=%d" % [str(key), int(table[key])])
	return ";".join(parts)


func _count(table: Dictionary[String, int], key: String) -> void:
	table[key] = int(table.get(key, 0)) + 1


func _made(recipe_id: String) -> int:
	return int(_by_recipe.get(recipe_id, 0))


func _load_difficulties() -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/character/forge_recipes.json"))
	for row: Dictionary in rows:
		_difficulty[str(row["id"])] = int(row["difficulty"])


## A receita CONHECIDA de maior dificuldade para a qual há metal (null = nenhuma).
func _best_recipe(game: SistGame) -> BridgePlayerCraftingReplies.RecipeEntry:
	var best: BridgePlayerCraftingReplies.RecipeEntry = null
	for entry: BridgePlayerCraftingReplies.RecipeEntry in game.bridge().peek_recipes(game.player).recipes:
		if not entry.known or game.held(METAL) < entry.quantity:
			continue
		if best == null or _difficulty[entry.recipe_id] > _difficulty[best.recipe_id]:
			best = entry
	return best


func _crafted_items(game: SistGame) -> Array[BridgePlayerItemsReplies.PlayerItemEntry]:
	var found: Array[BridgePlayerItemsReplies.PlayerItemEntry] = []
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in game.bridge().peek_player_items(game.player).items:
		if CRAFTED.has(entry.def_id) and entry.equipped_slot.is_empty():
			found.append(entry)
	return found


## Vende o que o jogador carrega: no mercado de A; o que A recusar, em B e depois em C. Devolve quantas peças vendeu.
func _sell_all(game: SistGame) -> int:
	var sold: int = 0
	for settlement: String in SETTLEMENTS:
		var pending: Array[BridgePlayerItemsReplies.PlayerItemEntry] = _crafted_items(game)
		if pending.is_empty():
			break
		game.go_to(settlement)
		var before: int = game.funds()
		for entry: BridgePlayerItemsReplies.PlayerItemEntry in pending:
			var reply: BridgePlayerSalesReplies.SellItemReply = game.bridge().request_sell_item(game.player, game.market_of(settlement), entry.item_id)
			if reply.result.ok:
				sold += 1
				_count(_sold_at, TAGS[settlement])
			else:
				_count(_sale_fails, TAGS[settlement] + ":" + reply.result.code)
		_income_total += game.funds() - before
	return sold


func _mark(game: SistGame, scenario: String, day: int) -> void:
	var level: int = int(game.skill()[0])
	for goal: int in [game.forging.professional_level, game.forging.master_level]:
		if level >= goal and not _marks.has(goal):
			_marks[goal] = day
			_csv("marco", scenario, [goal, day, _crafts, _made("forge_sword"), _made("forge_armor_light"), _made("forge_armor_heavy"), _craft_minutes, _recipe_minutes, game.forged_total(), _bought_total, _paid_total, _income_total, game.topped_up])


## Fabrica enquanto houver receita conhecida com metal e o jogador não for Mestre; vende depois de cada peça.
func _craft_all(game: SistGame, scenario: String, day: int) -> void:
	var guard: int = 0
	while guard < 60 and int(game.skill()[0]) < game.forging.master_level:
		guard += 1
		if not game.bridge().peek_craft(game.player).active:
			var recipe: BridgePlayerCraftingReplies.RecipeEntry = _best_recipe(game)
			if recipe == null:
				break
			game.go_workshop()
			var started: BridgePlayerCraftingReplies.StartCraftReply = game.bridge().request_start_craft(game.player, recipe.recipe_id)
			if not started.result.ok:
				_count(_craft_fails, "start:" + started.result.code)
				if _sell_all(game) == 0:
					break
				continue
			_pending_recipe = recipe.recipe_id
			_pending_duration = recipe.duration_minutes
			_pending_start = game.minute()
			game.advance_to(started.ends_minute)
			_craft_minutes += game.minute() - _pending_start
		game.go_workshop()
		var done: BridgePlayerCraftingReplies.FinishCraftReply = game.bridge().request_finish_craft(game.player)
		if not done.result.ok:
			_count(_craft_fails, "finish:" + done.result.code)
			if _sell_all(game) == 0:
				break
			continue
		_crafts += 1
		_count(_by_recipe, _pending_recipe)
		_recipe_minutes += _pending_duration
		_mark(game, scenario, day)
		_sell_all(game)


func _player_day(game: SistGame, scenario: String, day: int, per_day: int) -> void:
	var bought: int = 0
	var paid: int = 0
	var stop_code: String = ""
	var guard: int = 0
	while bought < per_day and guard < 40 and int(game.skill()[0]) < game.forging.master_level:
		guard += 1
		var result: Array = _buy_cheapest(game)
		if not bool(result[0]):
			stop_code = str(result[4])
			if stop_code != "SEM_ESTOQUE" and guard < 20:
				var made_before: int = _crafts
				_craft_all(game, scenario, day)
				if _crafts > made_before or _sell_all(game) > 0:
					continue
			break
		stop_code = ""
		bought += 1
		paid += int(result[3])
		_bought_total += 1
		_paid_total += int(result[3])
	_craft_all(game, scenario, day)
	var skill: Array = game.skill()
	_csv("dia", scenario, [day, skill[0], skill[1], _crafts, _made("forge_sword"), _made("forge_armor_light"), _made("forge_armor_heavy"), bought, _bought_total, paid, game.held(METAL), _craft_minutes, _crafted_items(game).size(), game.funds(), game.topped_up, game.balance_of(SETTLEMENTS[0]), game.balance_of(SETTLEMENTS[1]), game.balance_of(SETTLEMENTS[2]), stop_code])


func _run_world(scenario: String, days: int, world_seed: int, per_day: int) -> void:
	_load_difficulties()
	var game: SistGame = SistGame.open_seed("exp_prog_" + scenario, world_seed)
	assert_eq(game.problems, [] as Array[String], "A montagem do jogo real não tem problema.")
	game.open_player()
	assert_eq(game.problems, [] as Array[String], "O jogador nasceu e abriu a conta.")
	var recipes: PackedStringArray = PackedStringArray()
	for entry: BridgePlayerCraftingReplies.RecipeEntry in game.bridge().peek_recipes(game.player).recipes:
		recipes.append("%s:metal%d:%dmin:dif%d:conhecida%d" % [entry.recipe_id, entry.quantity, entry.duration_minutes, _difficulty.get(entry.recipe_id, -1), int(entry.known)])
	_csv("inicio", scenario, [world_seed, per_day, days, OS.get_environment("LW_FLAGS").replace(",", "+"), "A%d B%d F%d G%d" % [int(ExpFlags.has("A")), int(ExpFlags.has("B")), int(ExpFlags.has("F")), int(ExpFlags.has("G"))], game.forging.professional_level, game.forging.master_level, "|".join(recipes), game.funds()])
	var start: int = game.minute()
	var last_day: int = 0
	for hour: int in range(1, days * 24 + 1):
		game.advance_to(start + hour * HOUR)
		if hour % 24 == 0:
			last_day = hour / 24
			_player_day(game, scenario, last_day, per_day)
			if _marks.has(game.forging.master_level):
				break
	var money_ok: bool = game.economy()._state.ledger.is_conserved()
	var goods_ok: bool = game.economy()._state.goods.is_conserved()
	_csv("fim", scenario, [last_day, _crafts, _bought_total, game.forged_total(), _craft_minutes, _recipe_minutes, _paid_total, _income_total, game.topped_up, int(money_ok), int(goods_ok), "craft_fails=" + _table_text(_craft_fails), "sale_fails=" + _table_text(_sale_fails), "sold_at=" + _table_text(_sold_at), game.minute() - start])
	assert_true(money_ok, "A conta do dinheiro fecha.")
	assert_true(goods_ok, "A conta dos bens fecha.")
	assert_eq(game.problems, [] as Array[String], "Nenhum problema no jogo.")
	game.release()


func test_mundo() -> void:
	_run_world(_env("E4_LABEL", "prog"), int(_env("E4_DAYS", "120")), int(_env("E4_SEED", "1")), int(_env("E4_PLAYER", "6")))


## Compra 1 unidade de metal no mercado de MENOR `ask` com estoque (copiado do harness do E4b; capital de teste contado quando falta). Devolve [ok, mercado, ask, pago, código].
func _buy_cheapest(game: SaleCycleGame) -> Array:
	var best: String = ""
	var best_ask: int = 1000000
	for settlement: String in SETTLEMENTS:
		var rows: Dictionary = {}
		for item: Dictionary in game.economy().peek_market(game.market_of(settlement)).rows:
			rows[str(item["good_id"])] = item
		var row: Dictionary = rows[METAL]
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
