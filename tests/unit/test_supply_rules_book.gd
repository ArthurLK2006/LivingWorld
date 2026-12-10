extends GutTest
## LW-094b (PROPOSTA; docs/economia/contrato-lw-094b-regras-de-oferta.md): as regras de oferta no livro de produção, com a economia REAL (data/economy) e um local de `bake_bread` no povoado A (3 por equipe, 2 de salário por hora).
## Regra E: sem comprador e com um lote parado o local não compra, não paga e não produz, e volta quando o comprador reaparece. Regra P: sem a folha inteira o local paga as equipes inteiras que cabem, só elas rodam, e o `WagesPaid` leva a lista dos pagos; nenhuma equipe sem pagamento, nenhum pagamento sem equipe; dinheiro e bens conservados em toda hora.

const SEED: int = 59
const MINUTES_PER_HOUR: int = 60
const SETTLEMENT_A: String = "test_settlement_a"
const PLACE_BREAD: String = "a_work_01"
const SITE_BREAD: int = 4
const WAGE: int = 2
const TEAM: int = 3
const FIRST_WORKER: int = 100
const SITE_KEYS: Array[String] = ["batch_progress_bp", "efficiency_bp", "place_id", "reason", "recipe_id", "settlement_id", "stopped", "upkeep_days", "worker_ids", "workers_wanted"]


func _definitions(site_money: int, wanted: int, max_batches: int, recipe_id: String = "bake_bread") -> EconomyDefinitions:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	var definitions: EconomyDefinitions = setup.definitions
	var sites: Array[SiteDef] = [SiteDef.new("site_bread", SETTLEMENT_A, PLACE_BREAD, recipe_id, wanted)]
	definitions.production_sites = sites
	definitions.recipes[recipe_id].max_batches_per_hour = max_batches
	for kind: OwnerKindDef in definitions.kinds:
		if kind.id == ProductionBook.KIND_SITE:
			kind.initial_balance = site_money
	return definitions


func _world(module: EconomyModule, workers: int) -> World:
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(SEED), IdGenerator.new()))
	assert_true(world.register_module("economy", module).ok)
	world.setup()
	world.post_setup()
	world.on_new_game(SEED)
	for offset: int in workers:
		assert_true(module.request_open_owner(FIRST_WORKER + offset, "npc", PLACE_BREAD).ok)
	return world


func _run_hour(world: World) -> void:
	for _minute: int in MINUTES_PER_HOUR:
		world.context.clock.advance_step()
		world.tick(1)
	world.context.events.dispatch()


func _give_flour(module: EconomyModule, quantity: int) -> void:
	if quantity > 0:
		var market_id: int = module.peek_market_of(SETTLEMENT_A).market_id
		assert_true(module.request_transfer_goods(market_id, SITE_BREAD, "flour", quantity).ok)


func _held(module: EconomyModule, good_id: String) -> int:
	for row: Dictionary in module.peek_inventory(SITE_BREAD).rows:
		if row["good_id"] == good_id:
			return int(row["quantity"])
	return 0


func _balances(module: EconomyModule, workers: int) -> Array[int]:
	var money: Array[int] = []
	for offset: int in workers:
		money.append(module.peek_balance(FIRST_WORKER + offset).balance)
	return money


func test_without_the_whole_payroll_the_site_pays_one_team_runs_and_names_the_paid() -> void:
	var module: EconomyModule = EconomyModule.new(false, _definitions(8, 6, 2))
	var world: World = _world(module, 6)
	_give_flour(module, 12)
	var paid: Array[WagesPaid] = []
	world.context.events.subscribe("WagesPaid", func(event: SimEvent) -> void: paid.append(event))
	var before: Array[int] = _balances(module, 6)
	_run_hour(world)
	var site: EconomyReplies.SiteQuery = module.peek_site(SITE_BREAD)
	assert_eq([site.running, site.reason], [true, ""], "8 de saldo não cobrem 12 (6 × 2), mas cobrem uma equipe de 3: o local roda, não é NO_FUNDS.")
	assert_eq(paid.size(), 1, "Um evento por local e hora.")
	assert_eq(paid[0].paid_worker_ids.size(), TEAM, "Só a equipe paga vai na lista.")
	var after: Array[int] = _balances(module, 6)
	var gained: int = 0
	for offset: int in 6:
		var delta: int = after[offset] - before[offset]
		assert_eq(delta, WAGE if paid[0].paid_worker_ids.has(FIRST_WORKER + offset) else 0, "Trabalhador %d: recebe o salário exato só se está na equipe paga." % (FIRST_WORKER + offset))
		gained += delta
	assert_eq(gained, WAGE * TEAM, "O total pago é o salário vezes a equipe.")
	assert_true(module.peek_balance(SITE_BREAD).balance >= 0)
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()


func test_the_paid_team_rotates_with_the_absolute_hour() -> void:
	var definitions: EconomyDefinitions = _definitions(17, 9, 1)
	definitions.is_development_build = true
	var module: EconomyModule = EconomyModule.new(false, definitions)
	var world: World = _world(module, 9)
	assert_true(module.request_set_stock(module.peek_market_of(SETTLEMENT_A).market_id, "bread", 120).ok, "O mercado no teto de compra do pão (60 × 2): sem espaço para pão: o local não vende e não ganha dinheiro.")
	_give_flour(module, 18)
	var paid: Array[WagesPaid] = []
	world.context.events.subscribe("WagesPaid", func(event: SimEvent) -> void: paid.append(event))
	var hours: Array[int] = []
	for _hour: int in 3:
		_run_hour(world)
		var made: int = _held(module, "bread")
		if made > 0:
			assert_true(module.request_transfer_goods(SITE_BREAD, module.peek_market_of(SETTLEMENT_A).market_id, "bread", made).ok, "O pão feito sai do local sem dinheiro (só o isolamento da regra P da regra E).")
		hours.append(IntMath.floor_div(world.context.clock.total_minutes(), MINUTES_PER_HOUR))
	assert_eq(paid.size(), 2, "17 pagam uma equipe (6) duas vezes e na terceira hora sobram 5: NO_FUNDS.")
	assert_eq(module.peek_site(SITE_BREAD).reason, ProductionBook.NO_FUNDS)
	var workers: Array[int] = []
	for offset: int in 9:
		workers.append(FIRST_WORKER + offset)
	for index: int in paid.size():
		assert_eq(paid[index].paid_worker_ids, SupplyRules.rotated_team(workers, hours[index], TEAM), "Hora %d: a equipe paga é a da rotação pela hora absoluta." % hours[index])
	assert_ne(paid[0].paid_worker_ids, paid[1].paid_worker_ids, "Horas diferentes, equipes diferentes.")
	assert_eq(module.peek_balance(SITE_BREAD).balance, 17 - 2 * WAGE * TEAM)
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()


func test_random_scenarios_keep_money_goods_and_pay_exactly_the_teams_that_ran() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 94
	var partial_hours: int = 0
	var full_hours: int = 0
	var stopped_hours: int = 0
	for scenario: int in 10:
		var workers: int = rng.randi_range(3, 9)
		var max_batches: int = rng.randi_range(1, 3)
		var module: EconomyModule = EconomyModule.new(false, _definitions(rng.randi_range(4, 30), workers, max_batches))
		var world: World = _world(module, workers)
		_give_flour(module, rng.randi_range(0, 18))
		var paid: Array[WagesPaid] = []
		world.context.events.subscribe("WagesPaid", func(event: SimEvent) -> void: paid.append(event))
		var teams: int = mini(max_batches, IntMath.floor_div(workers, TEAM))
		for hour: int in 24:
			paid.clear()
			module.request_transfer_goods(module.peek_market_of(SETTLEMENT_A).market_id, SITE_BREAD, "flour", rng.randi_range(1, 9))
			var before: Array[int] = _balances(module, workers)
			_run_hour(world)
			var after: Array[int] = _balances(module, workers)
			var label: String = "Cenário %d (%d trabalhadores, %d lotes), hora %d" % [scenario, workers, max_batches, hour]
			var running: bool = module.peek_site(SITE_BREAD).running
			assert_eq(paid.size(), 1 if running else 0, "%s: há folha exatamente quando o local roda." % label)
			var listed: Array[int] = []
			if not paid.is_empty():
				listed = paid[0].paid_worker_ids
			if paid.is_empty():
				stopped_hours += 1
			elif listed.size() < workers:
				partial_hours += 1
			else:
				full_hours += 1
			assert_true(listed.size() == workers or (listed.size() % TEAM == 0 and listed.size() <= teams * TEAM), "%s: pagos = todos (folha cheia) ou equipes inteiras." % label)
			for offset: int in workers:
				assert_eq(after[offset] - before[offset], WAGE if listed.has(FIRST_WORKER + offset) else 0, "%s: trabalhador %d." % [label, FIRST_WORKER + offset])
				assert_true(after[offset] >= 0)
			assert_true(module.peek_balance(SITE_BREAD).balance >= 0, "%s: saldo do local nunca negativo." % label)
			assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok, "%s: dinheiro e bens conservados." % label)
		world.teardown()
	gut.p("Horas: folha cheia %d, parcial %d, paradas %d." % [full_hours, partial_hours, stopped_hours])
	assert_true(partial_hours > 0 and full_hours > 0 and stopped_hours > 0, "Os cenários passam pelos três casos (cheia, parcial e parada).")


## "Só produz se compensa" (PROPOSTA): o mesmo local de pão, com o salário alto o bastante para a venda não pagar a hora.
func _bread_with_wage(wage: int, only_if_profitable: bool) -> Array:
	var definitions: EconomyDefinitions = _definitions(1000, TEAM, 1)
	definitions.recipes["bake_bread"].wage_per_hour = wage
	definitions.recipes["bake_bread"].only_if_profitable = only_if_profitable
	var module: EconomyModule = EconomyModule.new(false, definitions)
	var world: World = _world(module, TEAM)
	var paid: Array[WagesPaid] = []
	world.context.events.subscribe("WagesPaid", func(event: SimEvent) -> void: paid.append(event))
	return [world, module, paid, definitions.recipes["bake_bread"]]


func test_only_if_profitable_stops_without_spending_when_the_sale_does_not_pay_the_hour_and_resumes() -> void:
	var rig: Array = _bread_with_wage(100, true)
	var world: World = rig[0]
	var module: EconomyModule = rig[1]
	var paid: Array[WagesPaid] = rig[2]
	_run_hour(world)
	var site: EconomyReplies.SiteQuery = module.peek_site(SITE_BREAD)
	assert_eq([site.running, site.reason], [false, ProductionBook.OUTPUT_FULL], "A venda não paga a folha: para.")
	assert_eq(paid.size(), 0, "Sem folha.")
	assert_eq(module.peek_balance(SITE_BREAD).balance, 1000, "Guarda o capital: nem folha nem compra de insumo.")
	assert_eq([_held(module, "flour"), _held(module, "bread")], [0, 0], "Nada comprado, nada produzido.")
	# Nos preços iniciais de A o lote de pão deixa 6 de margem: com salário 1 a folha (3) e a manutenção cabem; com 2 (folha 6) já não.
	(rig[3] as RecipeDef).wage_per_hour = WAGE
	_run_hour(world)
	assert_eq([module.peek_site(SITE_BREAD).running, paid.size()], [false, 0], "A folha de 6 mais a manutenção passam a margem de 6 por pouco: continua parado.")
	(rig[3] as RecipeDef).wage_per_hour = 1
	_run_hour(world)
	site = module.peek_site(SITE_BREAD)
	assert_eq([site.running, site.reason, paid.size()], [true, "", 1], "Voltou a compensar: produz na mesma hora, sem estado guardado.")
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()


func test_without_the_field_the_same_expensive_site_keeps_working() -> void:
	var rig: Array = _bread_with_wage(100, false)
	var world: World = rig[0]
	var module: EconomyModule = rig[1]
	var paid: Array[WagesPaid] = rig[2]
	_run_hour(world)
	assert_eq([module.peek_site(SITE_BREAD).running, paid.size()], [true, 1], "Sem o campo vale o comportamento de antes: compra, paga e produz.")
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()


func test_the_field_is_optional_in_the_recipe_data_and_must_be_a_boolean() -> void:
	var tables: Dictionary[String, Array] = DataLoader.load_all(GoodsLoader.DEFAULT_DIR, ProductionLoader.build_schemas()).tables
	var recipes: Array = (tables[ProductionLoader.RECIPES_TABLE] as Array).duplicate(true)
	for record: Dictionary in recipes:
		record.erase("only_if_profitable")
	tables[ProductionLoader.RECIPES_TABLE] = recipes
	var without: ProductionLoader.LoadResult = ProductionLoader.from_tables(tables, GoodsLoader.DEFAULT_DIR)
	assert_true(without.result.ok, without.result.message)
	assert_false(without.recipes["smelt_metal"].only_if_profitable, "Sem o campo: falso.")
	for record: Dictionary in recipes:
		if record["id"] == "smelt_metal":
			record["only_if_profitable"] = true
	var with_field: ProductionLoader.LoadResult = ProductionLoader.from_tables(tables, GoodsLoader.DEFAULT_DIR)
	assert_true(with_field.result.ok, with_field.result.message)
	assert_true(with_field.recipes["smelt_metal"].only_if_profitable)
	assert_false(with_field.recipes["bake_bread"].only_if_profitable, "Só a receita que tem o campo.")
	for record: Dictionary in recipes:
		if record["id"] == "smelt_metal":
			record["only_if_profitable"] = "sim"
	var wrong: ProductionLoader.LoadResult = ProductionLoader.from_tables(tables, GoodsLoader.DEFAULT_DIR)
	assert_false(wrong.result.ok, "Texto no lugar de verdadeiro ou falso é recusado.")


## Margem de um lote de pão nos preços iniciais de A: 6. Salário 1, "só produz se compensa" ligado.
func _profit_rig(wanted: int, workers: int, max_batches: int, only_if_profitable: bool = true) -> Array:
	var definitions: EconomyDefinitions = _definitions(1000, wanted, max_batches)
	definitions.is_development_build = true
	definitions.recipes["bake_bread"].wage_per_hour = 1
	definitions.recipes["bake_bread"].only_if_profitable = only_if_profitable
	var module: EconomyModule = EconomyModule.new(false, definitions)
	return [_world(module, workers), module]


func test_only_if_profitable_counts_the_wage_of_every_assigned_worker_and_a_batch_per_team() -> void:
	for max_batches: int in [1, 2]:
		var rig: Array = _profit_rig(6, 6, max_batches)
		var world: World = rig[0]
		var module: EconomyModule = rig[1]
		_run_hour(world)
		assert_eq(module.peek_site(SITE_BREAD).running, max_batches == 2, "Com 6 atribuídos a folha é 6 mais a manutenção: uma equipe (margem 6) não paga, duas (12) pagam. Lotes por hora: %d." % max_batches)
		assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
		world.teardown()


func test_only_if_profitable_counts_the_efficiency_of_the_site() -> void:
	for efficiency_bp: int in [10000, 5000]:
		var rig: Array = _profit_rig(TEAM, TEAM, 1)
		var world: World = rig[0]
		var module: EconomyModule = rig[1]
		var saved: Dictionary = module.serialize()
		(saved["production"]["sites"] as Dictionary).values()[0]["efficiency_bp"] = efficiency_bp
		var loaded: Result = module.on_load(saved)
		assert_true(loaded.ok, loaded.message)
		_run_hour(world)
		assert_eq(module.peek_site(SITE_BREAD).running, efficiency_bp == 10000, "A meia eficiência o lote rende 3 de margem e não paga a folha de 3 mais a manutenção. Eficiência: %d." % efficiency_bp)
		world.teardown()


func test_only_if_profitable_does_not_even_make_a_first_batch_that_the_market_would_not_buy() -> void:
	for only_if_profitable: bool in [true, false]:
		var rig: Array = _profit_rig(TEAM, TEAM, 1, only_if_profitable)
		var world: World = rig[0]
		var module: EconomyModule = rig[1]
		assert_true(module.request_set_stock(module.peek_market_of(SETTLEMENT_A).market_id, "bread", 120).ok, "O mercado no teto de compra do pão.")
		_run_hour(world)
		assert_eq(module.peek_site(SITE_BREAD).running, not only_if_profitable, "Nenhum lote parado ainda: sem o campo a LW-094b deixa fazer o primeiro; com o campo não. Campo: %s." % only_if_profitable)
		assert_eq(module.peek_balance(SITE_BREAD).balance == 1000, only_if_profitable, "Com o campo não gasta nada.")
		assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
		world.teardown()


func test_the_save_keys_of_the_production_book_do_not_change() -> void:
	var module: EconomyModule = EconomyModule.new(false, _definitions(8, 6, 2))
	var world: World = _world(module, 6)
	_give_flour(module, 6)
	for _hour: int in 3:
		_run_hour(world)
	var production: Dictionary = module.serialize()["production"]
	assert_eq(production.keys(), ["sites"], "O bloco `production` só tem os locais.")
	var site: Dictionary = (production["sites"] as Dictionary).values()[0]
	var keys: Array[String] = []
	keys.assign(site.keys())
	keys.sort()
	assert_eq(keys, SITE_KEYS, "Nenhuma chave nova no local: a rotação vem só da hora do relógio.")
	world.teardown()


func test_without_a_buyer_and_with_a_batch_held_the_site_keeps_its_money_and_resumes_with_the_buyer() -> void:
	var definitions: EconomyDefinitions = _definitions(100, 3, 1)
	definitions.is_development_build = true
	var module: EconomyModule = EconomyModule.new(false, definitions)
	var world: World = _world(module, 3)
	var market_id: int = module.peek_market_of(SETTLEMENT_A).market_id
	assert_true(module.request_transfer_goods(market_id, SITE_BREAD, "bread", 6).ok, "Um lote de pão parado no local.")
	assert_true(module.request_set_stock(market_id, "bread", 120).ok, "O mercado no teto de compra do pão: ninguém compra.")
	var paid: Array[WagesPaid] = []
	world.context.events.subscribe("WagesPaid", func(event: SimEvent) -> void: paid.append(event))
	var money: int = module.peek_balance(SITE_BREAD).balance
	_run_hour(world)
	var site: EconomyReplies.SiteQuery = module.peek_site(SITE_BREAD)
	assert_eq([site.running, site.reason], [false, ProductionBook.OUTPUT_FULL], "Sem comprador: para.")
	assert_eq(paid.size(), 0, "Sem folha.")
	assert_eq(module.peek_balance(SITE_BREAD).balance, money, "Guarda o capital: nem folha nem compra de farinha.")
	assert_eq([_held(module, "flour"), _held(module, "bread")], [0, 6], "Nada comprado, nada produzido.")
	assert_true(module.request_set_stock(market_id, "bread", 100).ok, "O comprador volta: espaço para 20 pães.")
	_run_hour(world)
	site = module.peek_site(SITE_BREAD)
	assert_eq([site.running, site.reason], [true, ""], "Com comprador volta a produzir na mesma hora.")
	assert_eq(paid.size(), 1, "E paga a folha da hora em que produziu.")
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()


## Revisão R3 (23/11/2026): os cenários A a E dela, como testes que matam os mutantes M2, M12, M14 e M16 e cobrem os defeitos D1 e D2.
func _rig(site_money: int, workers: int, max_batches: int, market_money: int, recipe_id: String = "bake_bread") -> Array:
	var definitions: EconomyDefinitions = _definitions(site_money, workers, max_batches, recipe_id)
	definitions.is_development_build = true
	for kind: OwnerKindDef in definitions.kinds:
		if kind.id == MarketBook.KIND_MARKET:
			kind.initial_balance = market_money
	var module: EconomyModule = EconomyModule.new(false, definitions)
	var world: World = _world(module, workers)
	var paid: Array[WagesPaid] = []
	world.context.events.subscribe("WagesPaid", func(event: SimEvent) -> void: paid.append(event))
	return [world, module, module.peek_market_of(SETTLEMENT_A).market_id, paid]


func _bread_made(module: EconomyModule, market_id: int, market_bread_before: int) -> int:
	var in_market: int = 0
	for row: Dictionary in module.peek_inventory(market_id).rows:
		if row["good_id"] == "bread":
			in_market = int(row["quantity"])
	return in_market - market_bread_before + _held(module, "bread")


func test_d1_the_partial_payroll_pays_only_the_teams_the_inputs_let_run() -> void:
	var parts: Array = _rig(13, 9, 3, 3000)
	var world: World = parts[0]
	var module: EconomyModule = parts[1]
	var paid: Array[WagesPaid] = parts[3]
	_give_flour(module, 6)
	assert_true(module.request_set_stock(parts[2], "flour", 0).ok, "O mercado sem farinha: o local só tem a de UM lote.")
	assert_true(module.request_set_stock(parts[2], "bread", 0).ok)
	var before: Array[int] = _balances(module, 9)
	_run_hour(world)
	assert_eq(paid.size(), 1)
	assert_eq(paid[0].paid_worker_ids.size(), TEAM, "13 pagariam 2 equipes, mas a farinha só deixa 1 rodar: paga só 1 (antes pagava 2 e o trabalho da 2ª se perdia).")
	var gained: int = 0
	for offset: int in 9:
		gained += _balances(module, 9)[offset] - before[offset]
	assert_eq(gained, WAGE * TEAM)
	assert_eq(_bread_made(module, parts[2], 0), 6, "Um lote.")
	assert_eq(module.peek_site(SITE_BREAD).batch_progress_bp, 0, "Nenhum trabalho pago ficou preso no teto do progresso.")
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()


func test_m2_m14_the_largest_number_of_paid_teams_runs_and_no_unpaid_team_works() -> void:
	var parts: Array = _rig(13, 9, 3, 3000)
	var world: World = parts[0]
	var module: EconomyModule = parts[1]
	var paid: Array[WagesPaid] = parts[3]
	assert_true(module.request_set_stock(parts[2], "bread", 0).ok)
	_give_flour(module, 18)
	_run_hour(world)
	assert_eq(paid.size(), 1)
	assert_eq(paid[0].paid_worker_ids.size(), 2 * TEAM, "13 cobrem 2 equipes (12) de 3 possíveis: paga o MAIOR número que cabe.")
	assert_eq(_bread_made(module, parts[2], 0), 2 * 6, "Só as 2 equipes pagas trabalham: 2 lotes, não 3.")
	assert_true(module.peek_balance(SITE_BREAD).balance >= 0)
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()


func test_m12_a_site_without_a_crew_and_without_a_buyer_is_still_no_worker() -> void:
	var parts: Array = _rig(100, 2, 1, 3000)
	var world: World = parts[0]
	var module: EconomyModule = parts[1]
	assert_true(module.request_transfer_goods(parts[2], SITE_BREAD, "bread", 6).ok)
	assert_true(module.request_set_stock(parts[2], "bread", 120).ok)
	_run_hour(world)
	assert_eq(module.peek_site(SITE_BREAD).reason, ProductionBook.NO_WORKER, "Sem equipe o motivo é a equipe, mesmo sem comprador.")
	world.teardown()


func test_m16_the_full_payroll_still_pays_every_assigned_worker() -> void:
	var parts: Array = _rig(100, 4, 1, 3000)
	var world: World = parts[0]
	var module: EconomyModule = parts[1]
	var paid: Array[WagesPaid] = parts[3]
	_give_flour(module, 6)
	_run_hour(world)
	assert_eq(paid.size(), 1)
	assert_eq(paid[0].paid_worker_ids.size(), 4, "A folha cheia (regra antiga, DEC-151) paga os 4 atribuídos, não só a equipe de 3 (pergunta aberta de classe 3).")
	world.teardown()


func test_d2_a_market_without_money_is_not_a_buyer() -> void:
	var parts: Array = _rig(100, 3, 1, 0)
	var world: World = parts[0]
	var module: EconomyModule = parts[1]
	var paid: Array[WagesPaid] = parts[3]
	assert_true(module.request_set_stock(parts[2], "bread", 0).ok, "Espaço no teto de compra, mas o mercado tem saldo 0.")
	assert_true(module.request_transfer_goods(parts[2], SITE_BREAD, "flour", 30).ok)
	for _hour: int in 6:
		_run_hour(world)
	assert_eq(paid.size(), 1, "Só o primeiro lote (ainda sem lote parado); depois o mercado não pagaria a venda: sem comprador.")
	assert_eq([module.peek_site(SITE_BREAD).running, module.peek_site(SITE_BREAD).reason], [false, ProductionBook.OUTPUT_FULL])
	assert_eq(module.peek_balance(SITE_BREAD).balance, 100 - WAGE * TEAM, "Guarda o capital (antes pagava 5 horas e juntava 30 pães).")
	assert_eq(_held(module, "bread"), 6)
	world.teardown()


## Segunda revisão R3 (23/11/2026): cenários F, G e H, que matam os mutantes N2 e N3 (limite de D1 pelo espaço), N7 (fronteira do caixa do mercado) e N8 (conta fechada na janela do rodízio).
func test_n2_n3_without_inputs_the_room_limits_the_paid_teams() -> void:
	var parts: Array = _rig(17, 12, 3, 3000, "grow_grain")
	var world: World = parts[0]
	var module: EconomyModule = parts[1]
	var paid: Array[WagesPaid] = parts[3]
	assert_true(module.request_set_stock(parts[2], "grain", 188).ok)
	assert_true(module.request_transfer_goods(parts[2], SITE_BREAD, "grain", 188).ok, "188 grãos guardados: o inventário só tem espaço para mais UM lote de 8.")
	assert_true(module.request_set_stock(parts[2], "grain", 0).ok, "O mercado compra (há comprador).")
	_run_hour(world)
	assert_eq(paid.size(), 1)
	assert_eq(paid[0].paid_worker_ids.size(), 4, "17 pagariam 2 equipes de 4, mas o espaço só deixa 1 lote: paga só 1 equipe.")
	assert_eq(module.peek_site(SITE_BREAD).batch_progress_bp, 0, "Nenhum trabalho pago preso no teto do progresso.")
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()


func test_n7_a_market_with_exactly_the_price_of_a_batch_is_a_buyer_and_one_coin_less_is_not() -> void:
	var probe: Array = _rig(100, 3, 1, 3000)
	var probe_module: EconomyModule = probe[1]
	assert_true(probe_module.request_set_stock(probe[2], "bread", 60).ok)
	var quote: EconomyReplies.QuoteQuery = probe_module.peek_quote(SITE_BREAD, probe[2], "bread", 6, TradeEngine.SIDE_SELL)
	assert_true(quote.result.ok and quote.total > 0, quote.result.message)
	(probe[0] as World).teardown()
	for market_money: int in [quote.total - 1, quote.total]:
		var parts: Array = _rig(100, 3, 1, market_money)
		var world: World = parts[0]
		var module: EconomyModule = parts[1]
		var paid: Array[WagesPaid] = parts[3]
		assert_true(module.request_set_stock(parts[2], "flour", 60).ok)
		assert_true(module.request_set_stock(parts[2], "bread", 66).ok)
		assert_true(module.request_transfer_goods(parts[2], SITE_BREAD, "bread", 6).ok, "Um lote parado; o mercado fica com 60, a mesma cotação.")
		_run_hour(world)
		var site: EconomyReplies.SiteQuery = module.peek_site(SITE_BREAD)
		if market_money < quote.total:
			assert_eq([site.running, site.reason, paid.size()], [false, ProductionBook.OUTPUT_FULL, 0], "Caixa %d contra o lote de %d: sem comprador, sem folha." % [market_money, quote.total])
		else:
			assert_eq([site.running, paid.size()], [true, 1], "Caixa igual ao lote (%d): há comprador, roda." % quote.total)
		world.teardown()


func test_n8_a_closed_account_in_the_rotation_window_moves_the_team_to_the_next_window() -> void:
	var parts: Array = _rig(40, 6, 1, 3000)
	var world: World = parts[0]
	var module: EconomyModule = parts[1]
	var paid: Array[WagesPaid] = parts[3]
	var data: Dictionary = module.serialize()
	((data[EconomyPersistence.KEY_OWNERS] as Dictionary)[str(FIRST_WORKER)] as Dictionary)[OwnerBook.KEY_CLOSED] = true
	var parsed: Variant = JSON.parse_string(JSON.stringify(data))
	assert_true(module.on_load(parsed).ok, "Um save em que o trabalhador 100 tem a conta fechada e ainda está na equipe (o único jeito de chegar a esse estado pela porta).")
	var no_funds_hours: int = 0
	for _hour: int in 6:
		assert_true(module.request_set_stock(parts[2], "flour", 30).ok)
		assert_true(module.request_transfer_goods(parts[2], SITE_BREAD, "flour", 6).ok)
		assert_true(module.request_set_stock(parts[2], "bread", 0).ok)
		_run_hour(world)
		if module.peek_site(SITE_BREAD).reason == ProductionBook.NO_FUNDS:
			no_funds_hours += 1
	assert_eq([paid.size(), no_funds_hours], [6, 0], "A folha inteira nunca cabe (uma conta fechada), mas toda hora há uma janela de 3 sem ela: 6 horas pagas.")
	for event: WagesPaid in paid:
		assert_false(event.paid_worker_ids.has(FIRST_WORKER), "Nenhum pagamento à conta fechada.")
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()
