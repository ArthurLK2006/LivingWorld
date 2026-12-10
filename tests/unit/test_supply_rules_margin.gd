extends GutTest
## "Só produz se compensa" (PROPOSTA; `only_if_profitable`, PR #338): dois números da conta de `ProductionBook._pays_off` que `test_supply_rules_book.gd` não separava (os mutantes M2 e M3 da revisão independente), com a economia REAL
## (data/economy) e um local no povoado A. M2: a saída que o mercado não compra vale ZERO na venda esperada, não -1. M3: a manutenção da hora é `quantidade × preço de compra × 1000 ÷ (dias do período × 24)` milésimos de moeda,
## com o piso da divisão inteira; o ganho esperado que fecha em zero compensa e um milésimo a menos não. O ganho é `equipes × eficiência × margem × 1000 ÷ 10000 - folha × 1000 - manutenção`, tudo em milésimos.

const SEED: int = 59
const MINUTES_PER_HOUR: int = 60
const SETTLEMENT_A: String = "test_settlement_a"
const PLACE_WORK: String = "a_work_01"
const SITE_ID: int = 4
const FIRST_WORKER: int = 100
const TEAM: int = 3
const UPKEEP_DAYS: int = 7


## Um local de `recipe_id` no povoado A com `workers` atribuídos (`per_batch` por equipe, uma equipe por hora), salário `wage`, "só produz se compensa" ligado e a manutenção trocada por `upkeep` (só a cópia em memória muda).
func _rig(recipe_id: String, workers: int, per_batch: int, wage: int, upkeep: Array[UpkeepRule]) -> Array:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	var definitions: EconomyDefinitions = setup.definitions
	definitions.is_development_build = true
	var sites: Array[SiteDef] = [SiteDef.new("site_margin", SETTLEMENT_A, PLACE_WORK, recipe_id, workers)]
	definitions.production_sites = sites
	var recipe: RecipeDef = definitions.recipes[recipe_id]
	recipe.max_batches_per_hour = 1
	recipe.workers_per_batch = per_batch
	recipe.wage_per_hour = wage
	recipe.only_if_profitable = true
	recipe.upkeep = upkeep
	for kind: OwnerKindDef in definitions.kinds:
		if kind.id == ProductionBook.KIND_SITE:
			kind.initial_balance = 1000
	var module: EconomyModule = EconomyModule.new(false, definitions)
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(SEED), IdGenerator.new()))
	assert_true(world.register_module("economy", module).ok)
	world.setup()
	world.post_setup()
	world.on_new_game(SEED)
	for offset: int in workers:
		assert_true(module.request_open_owner(FIRST_WORKER + offset, "npc", PLACE_WORK).ok)
	return [world, module]


## A manutenção de `tools` ferramentas a cada `UPKEEP_DAYS` dias (nenhuma regra se `tools` é 0).
func _tool_upkeep(tools: int) -> Array[UpkeepRule]:
	var rules: Array[UpkeepRule] = []
	if tools > 0:
		rules.append(UpkeepRule.new("tool", tools, UPKEEP_DAYS))
	return rules


func _run_hour(world: World) -> void:
	for _minute: int in MINUTES_PER_HOUR:
		world.context.clock.advance_step()
		world.tick(1)
	world.context.events.dispatch()


func _held(module: EconomyModule, good_id: String) -> int:
	for row: Dictionary in module.peek_inventory(SITE_ID).rows:
		if row["good_id"] == good_id:
			return int(row["quantity"])
	return 0


## Roda UMA hora do pão de A (3 atribuídos, folha de `wage` por cabeça, `tools` ferramentas de manutenção por 7 dias, eficiência `efficiency_bp`) e diz se o local trabalhou.
func _runs_the_hour(tools: int, wage: int, efficiency_bp: int) -> bool:
	var rig: Array = _rig("bake_bread", TEAM, TEAM, wage, _tool_upkeep(tools))
	var world: World = rig[0]
	var module: EconomyModule = rig[1]
	var saved: Dictionary = module.serialize()
	(saved["production"]["sites"] as Dictionary).values()[0]["efficiency_bp"] = efficiency_bp
	var loaded: Result = module.on_load(saved)
	assert_true(loaded.ok, loaded.message)
	_run_hour(world)
	var running: bool = module.peek_site(SITE_ID).running
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	world.teardown()
	return running


## M2: grão de A, receita de extração (sem insumo), sem manutenção e um trabalhador por equipe, com o mercado no teto de compra do grão: a venda esperada é só a da saída sem comprador e a margem fica exatamente igual ao que ela vale.
## Salário 0: a margem é 0 e o ganho 0 compensa (o local colhe). Salário 1: o ganho é -1000 e para. Valendo -1 em vez de 0 o salário 0 pararia; valendo +1 o salário 1 colheria.
func test_only_if_profitable_values_an_output_the_market_does_not_buy_at_exactly_zero() -> void:
	for wage: int in [0, 1]:
		var rig: Array = _rig("grow_grain", 1, 1, wage, _tool_upkeep(0))
		var world: World = rig[0]
		var module: EconomyModule = rig[1]
		var market_id: int = module.peek_market_of(SETTLEMENT_A).market_id
		assert_true(module.request_set_stock(market_id, "grain", 240).ok, "O mercado no teto de compra do grão (2 x 120).")
		assert_false(module.peek_quote(SITE_ID, market_id, "grain", 8, TradeEngine.SIDE_SELL).result.ok, "Sem comprador: a cotação de venda de um lote falha.")
		_run_hour(world)
		var site: EconomyReplies.SiteQuery = module.peek_site(SITE_ID)
		var harvests: bool = wage == 0
		assert_eq([site.running, site.reason, _held(module, "grain")], [harvests, "" if harvests else ProductionBook.OUTPUT_FULL, 8 if harvests else 0], "Saída sem comprador vale zero: salário 0 colhe um lote, salário 1 para. Salário: %d." % wage)
		assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
		world.teardown()


## M3, o empate exato: um lote de pão deixa 6 de margem em A (6 pães pagam 48, 6 farinhas custam 42) e a ferramenta custa 28. A folha de uma equipe com salário 1 é 3 e 18 ferramentas por 7 dias dão
## 18 × 28 × 1000 ÷ (7 × 24) = 3000 milésimos EXATOS: 6000 - 3000 - 3000 = 0 compensa. Com a eficiência em 9999 a venda rende 5999 e o ganho é -1: não compensa. Só a fórmula certa fecha nos dois lados.
func test_only_if_profitable_upkeep_closes_at_the_exact_tie_and_one_thousandth_below() -> void:
	var probe: Array = _rig("bake_bread", TEAM, TEAM, 1, _tool_upkeep(0))
	var probe_module: EconomyModule = probe[1]
	var market_id: int = probe_module.peek_market_of(SETTLEMENT_A).market_id
	var sale: int = probe_module.peek_quote(SITE_ID, market_id, "bread", 6, TradeEngine.SIDE_SELL).total
	var flour: int = probe_module.peek_quote(SITE_ID, market_id, "flour", 6, TradeEngine.SIDE_BUY).total
	var tool: int = probe_module.peek_quote(SITE_ID, market_id, "tool", 1, TradeEngine.SIDE_BUY).total
	assert_eq([sale, flour, tool], [48, 42, 28], "Preços iniciais de A: 6 pães pagam 48, 6 farinhas custam 42 (margem 6) e uma ferramenta custa 28.")
	(probe[0] as World).teardown()
	assert_true(_runs_the_hour(18, 1, 10000), "Empate exato: 6000 - 3000 - 3000 = 0 e o ganho zero compensa.")
	assert_false(_runs_the_hour(18, 1, 9999), "Um milésimo a menos: 5999 - 3000 - 3000 = -1 não compensa.")


## M3, o piso: sem folha, 19 ferramentas por 7 dias dão 19 × 28 × 1000 ÷ (7 × 24) = 3166,67 e a conta inteira usa o piso, 3166 milésimos. A margem 6 com eficiência 5277 rende ⌊5277 × 6 × 1000 ÷ 10000⌋ = 3166: empata e compensa.
## Com 5276 rende 3165: -1, não compensa. Arredondar para cima (3167) ou dividir por outro número muda uma das duas decisões.
func test_only_if_profitable_upkeep_per_hour_is_floored_to_the_thousandth() -> void:
	assert_true(_runs_the_hour(19, 0, 5277), "3166 - 3166 = 0 compensa.")
	assert_false(_runs_the_hour(19, 0, 5276), "3165 - 3166 = -1 não compensa.")
