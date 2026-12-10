extends GutTest
## DEC-248 (parte do `npc`; npc.md, 14.12): terminada a refeição, o morador compra 1 do bem de casa no dia de compra, se ele cabe na mochila e o que sobra cobre 2 dias de comida, e o gasta noutro dia; a mochila é a memória.
## Marca a lenha em memória e usa a economia REAL (data/economy): não depende de a regra estar ligada nos dados.

const SEED: int = 81
const SETTLEMENT_A: String = "test_settlement_a"
const MARKET: int = 1
const NPC: int = 100
const MERCHANT: int = 102
const STORE: int = 103
## Com 2 dias de compra por semana, todo morador compra quando dia % 7 é 3 ou 6 (o dia de feira é o mesmo para todos): os dias 3 e 6.
const BUYING_DAY: int = 3
const NOON: int = 720
const FOODS: Array[String] = ["bread", "grain"]
## 2 dias de fome (5 pontos por hora) são 240 pontos: 4 pães (60 cada) ou 8 grãos (30 cada).
const BREADS_IN_TWO_DAYS: int = 4
const GRAINS_IN_TWO_DAYS: int = 8

var _states: Dictionary[int, NpcState] = {}


func before_each() -> void:
	_states = {}


## `balance` e `capacity` trocam, em memória, o saldo inicial e a mochila do tipo `npc` (-1 = os dos dados).
func _rig(marked: bool = true, balance: int = -1, capacity: int = -1) -> Array:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	for good: GoodDef in setup.definitions.goods:
		good.household_use = marked and good.id == "wood"
	for kind: OwnerKindDef in setup.definitions.kinds:
		if kind.id == "npc":
			kind.initial_balance = balance if balance >= 0 else kind.initial_balance
			kind.weight_capacity = capacity if capacity >= 0 else kind.weight_capacity
	var module: EconomyModule = EconomyModule.new(false, setup.definitions)
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(SEED), IdGenerator.new()))
	assert_true(world.register_module("economy", module).ok)
	world.setup()
	world.post_setup()
	world.on_new_game(SEED)
	assert_true(module.request_open_owner(NPC, "npc").ok)
	assert_true(module.request_open_owner(MERCHANT, "merchant").ok)
	for npc_id: int in [NPC, MERCHANT]:
		var state: NpcState = NpcState.new(npc_id)
		state.settlement_id = SETTLEMENT_A
		_states[npc_id] = state
	_states[MERCHANT].occupation_id = "merchant"
	return [module, world]


func _needs() -> Array[NeedDef]:
	var loaded: NeedLoader.LoadResult = NeedLoader.load_dir()
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.needs


func _trade(module: EconomyModule, units_per_week: int, reserve_days: int, routine: RoutineTable = null) -> NpcTrade:
	return NpcTrade.new(module, _states, 2, 0, 0, routine, units_per_week, NpcTrade.reserve_relief(_needs(), reserve_days))


func _eat_on(trade: NpcTrade, npc_id: int, day: int) -> ActionConditionProvider.Completion:
	_states[npc_id].needs_updated_at = day * SimClock.MINUTES_PER_DAY + NOON
	var meal: ActionConditionProvider.Completion = trade.complete(npc_id, "eat")
	assert_eq(meal.problem, "")
	return meal


func _wood(module: EconomyModule, owner_id: int) -> int:
	for row: Dictionary in module.peek_inventory(owner_id).rows:
		if row["good_id"] == "wood":
			return int(row["quantity"])
	return 0


func _price(module: EconomyModule, good_id: String) -> int:
	return module.peek_quote(NPC, MARKET, good_id, 1, "buy").total


## Quantos pontos de fome 1 unidade do bem alivia, como a economia carregada dos dados o diz.
func _relief_of(good_id: String) -> int:
	var rig: Array = _rig()
	var relief: int = (rig[0] as EconomyModule).peek_good(good_id).need_relief
	(rig[1] as World).teardown()
	return relief


## O morador com `balance` moedas faz uma refeição num dia de compra: quanta lenha levou e quanto sobrou.
func _shop_with(balance: int, without_food: bool = false) -> Array:
	var rig: Array = _rig(true, balance)
	var module: EconomyModule = rig[0]
	if without_food:
		assert_true(module.request_open_owner(STORE, "flow").ok)
		for food: String in FOODS:
			assert_true(module.request_transfer_goods(MARKET, STORE, food, module.peek_stock(MARKET, food).value).ok)
	_eat_on(_trade(module, 2, 2), NPC, BUYING_DAY)
	var outcome: Array = [_wood(module, NPC), module.peek_balance(NPC).balance]
	(rig[1] as World).teardown()
	return outcome


func test_the_food_reserve_is_counted_in_hunger_points() -> void:
	assert_eq(NpcTrade.reserve_relief(_needs(), 2), 240, "2 dias de fome a 5 pontos por hora.")
	assert_eq(NpcTrade.reserve_relief(_needs(), 0), 0)
	## Os 4 pães e os 8 grãos de 2 dias saem do alívio que os dados da economia dão a cada um (antes era uma constante comparada com ela mesma).
	assert_eq(BREADS_IN_TWO_DAYS * _relief_of("bread"), NpcTrade.reserve_relief(_needs(), 2), "4 pães, pelo alívio de `bread` nos dados, são os 2 dias de fome.")
	assert_eq(GRAINS_IN_TWO_DAYS * _relief_of("grain"), NpcTrade.reserve_relief(_needs(), 2), "8 grãos, pelo alívio de `grain` nos dados, são os 2 dias de fome.")


func test_buys_one_on_a_buying_day_only_once_and_burns_it_on_another_day() -> void:
	var rig: Array = _rig()
	var module: EconomyModule = rig[0]
	var trade: NpcTrade = _trade(module, 2, 2)
	assert_true(module.request_transfer_goods(MARKET, NPC, "bread", 1).ok)
	var price: int = _price(module, "wood")
	var meal: ActionConditionProvider.Completion = _eat_on(trade, NPC, BUYING_DAY)
	assert_true(meal.consumed_from_inventory, "A refeição continua a mesma.")
	assert_eq([_wood(module, NPC), module.peek_balance(NPC).balance], [1, 60 - price], "Pagou ao mercado e levou 1.")
	_eat_on(trade, NPC, BUYING_DAY)
	assert_eq([_wood(module, NPC), module.peek_balance(NPC).balance], [1, 60 - price], "No mesmo dia não compra de novo nem gasta.")
	_eat_on(trade, NPC, BUYING_DAY + 1)
	assert_eq(_wood(module, NPC), 0, "Noutro dia gasta.")
	_eat_on(trade, NPC, BUYING_DAY + 2)
	assert_eq([_wood(module, NPC), module.peek_balance(NPC).balance], [0, 60 - price], "Dia comum sem o bem: nada.")
	_eat_on(trade, NPC, BUYING_DAY + 3)
	assert_eq(_wood(module, NPC), 1, "O segundo dia de compra da semana.")
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	(rig[1] as World).teardown()


func test_what_is_left_must_pay_two_days_of_the_cheapest_food_to_the_exact_coin() -> void:
	var probe: Array = _rig()
	var wood: int = _price(probe[0], "wood")
	var reserve: int = mini(BREADS_IN_TWO_DAYS * _price(probe[0], "bread"), GRAINS_IN_TWO_DAYS * _price(probe[0], "grain"))
	(probe[1] as World).teardown()
	assert_eq(_shop_with(wood + reserve), [1, reserve], "Sobra exatamente a comida de 2 dias: compra.")
	assert_eq(_shop_with(wood + reserve - 1), [0, wood + reserve - 1], "Uma moeda a menos: não compra.")


func test_without_food_on_sale_the_reserve_counts_the_base_values() -> void:
	var probe: Array = _rig()
	var module: EconomyModule = probe[0]
	var reserve: int = mini(BREADS_IN_TWO_DAYS * module.peek_good("bread").base_value, GRAINS_IN_TWO_DAYS * module.peek_good("grain").base_value)
	var wood: int = _price(module, "wood")
	(probe[1] as World).teardown()
	assert_eq(_shop_with(wood + reserve, true), [1, reserve])
	assert_eq(_shop_with(wood + reserve - 1, true), [0, wood + reserve - 1])


func test_each_week_has_as_many_buying_days_as_the_param_says() -> void:
	for units: int in [1, 2, 3]:
		var rig: Array = _rig(true, 1000)
		var module: EconomyModule = rig[0]
		var trade: NpcTrade = _trade(module, units, 2)
		var bought: int = 0
		for day: int in range(14):
			var held: int = _wood(module, NPC)
			_eat_on(trade, NPC, day)
			bought += 1 if _wood(module, NPC) > held else 0
		assert_eq(bought, 2 * units, "Em 2 semanas, com %d por semana." % units)
		(rig[1] as World).teardown()


## Mais um morador comum no povoado A (dono `npc` e estado), como o `NPC` do `_rig`.
func _add_resident(module: EconomyModule, npc_id: int) -> void:
	assert_true(module.request_open_owner(npc_id, "npc").ok)
	var state: NpcState = NpcState.new(npc_id)
	state.settlement_id = SETTLEMENT_A
	_states[npc_id] = state


func test_every_resident_buys_on_the_same_days_of_the_week() -> void:
	## O dia de feira não depende do morador: IDs com restos diferentes na divisão por 7 (100, 101, 104 e 105 dão 2, 3, 6 e 0) compram nos mesmos dias, e a demanda do povoado chega junta ao mercado.
	var rig: Array = _rig(true, 1000)
	var module: EconomyModule = rig[0]
	var residents: Array[int] = [NPC, 101, 104, 105]
	for npc_id: int in residents.slice(1):
		_add_resident(module, npc_id)
	var trade: NpcTrade = _trade(module, 2, 2)
	var bought_on: Dictionary[int, Array] = {}
	for npc_id: int in residents:
		bought_on[npc_id] = []
	for day: int in range(14):
		for npc_id: int in residents:
			var held: int = _wood(module, npc_id)
			_eat_on(trade, npc_id, day)
			if _wood(module, npc_id) > held:
				bought_on[npc_id].append(day)
	for npc_id: int in residents:
		assert_eq(bought_on[npc_id], [3, 6, 10, 13], "O morador %d compra nos dias 3 e 6 de cada semana, como todos." % npc_id)
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	(rig[1] as World).teardown()


## 3 por semana (o máximo): o dia de feira é o mesmo para todos, `p = dia % 7`, e `p` em {2, 4, 6} é dia de compra: os dias 2, 4 e 6 de cada semana. O morador compra neles e gasta no dia seguinte (3, 5 e 7); nos dias 0, 1 e 8 não há nada a gastar nem a comprar. Nunca dois dias de compra seguidos.
func test_three_a_week_buy_on_alternate_days_and_burn_on_the_next() -> void:
	var rig: Array = _rig(true, 1000)
	var module: EconomyModule = rig[0]
	var trade: NpcTrade = _trade(module, 3, 2)
	var bought: Array[int] = []
	var burned: Array[int] = []
	for day: int in range(14):
		var held: int = _wood(module, NPC)
		_eat_on(trade, NPC, day)
		var now: int = _wood(module, NPC)
		if now > held:
			bought.append(day)
		elif now < held:
			burned.append(day)
	assert_eq(bought, [2, 4, 6, 9, 11, 13] as Array[int], "3 dias de compra por semana, nas 2 semanas.")
	assert_eq(burned, [3, 5, 7, 10, 12] as Array[int], "Cada unidade é gasta no dia seguinte à compra, nunca no próprio dia (a do dia 13 seria gasta no 14, fora do período).")
	var back_to_back: int = 0
	for index: int in range(1, bought.size()):
		back_to_back += 1 if bought[index] - bought[index - 1] == 1 else 0
	assert_eq(back_to_back, 0, "Nunca dois dias de compra seguidos.")
	assert_true(module.peek_conservation().ok and module.peek_goods_conservation().ok)
	(rig[1] as World).teardown()


func test_a_resident_who_cannot_carry_it_or_has_no_market_eats_as_before() -> void:
	## Mochila de 2: cabe o pão (peso 1), não a lenha (peso 5). Povoado sem mercado: nada a comprar. Nos dois, a refeição vale e nada é erro.
	for case: Array in [[2, SETTLEMENT_A], [40, "test_settlement_without_market"]]:
		var rig: Array = _rig(true, 1000, case[0])
		var module: EconomyModule = rig[0]
		assert_true(module.request_transfer_goods(MARKET, NPC, "bread", 1).ok)
		_states[NPC].settlement_id = case[1]
		var meal: ActionConditionProvider.Completion = _eat_on(_trade(module, 2, 2), NPC, BUYING_DAY)
		assert_true(meal.consumed_from_inventory)
		assert_eq([_wood(module, NPC), module.peek_balance(NPC).balance], [0, 1000], str(case))
		(rig[1] as World).teardown()


func test_the_merchant_the_switched_off_resident_and_the_unmarked_good_stay_out() -> void:
	var rig: Array = _rig()
	var module: EconomyModule = rig[0]
	var routine: RoutineTable = RoutineLoader.load_dir().table
	var on: NpcTrade = _trade(module, 2, 2, routine)
	assert_true(on.is_merchant(MERCHANT))
	var off: NpcTrade = _trade(module, 0, 0, routine)
	for day: int in range(7):
		_eat_on(on, MERCHANT, day)
		_eat_on(off, NPC, day)
	assert_eq([_wood(module, MERCHANT), module.peek_balance(MERCHANT).balance], [0, 300], "O comerciante não compra para a casa.")
	assert_eq([_wood(module, NPC), module.peek_balance(NPC).balance], [0, 60], "Desligado: nada.")
	(rig[1] as World).teardown()
	var plain: Array = _rig(false)
	var unmarked: NpcTrade = _trade(plain[0], 2, 2)
	for day: int in range(7):
		_eat_on(unmarked, NPC, day)
	assert_eq([_wood(plain[0], NPC), (plain[0] as EconomyModule).peek_balance(NPC).balance], [0, 60], "Sem bem de casa marcado: nada.")
	(plain[1] as World).teardown()


func test_the_two_numbers_come_together_and_are_range_checked() -> void:
	var record: Dictionary = {
		"id": "default", "urgency_weight_comfortable": 0, "urgency_weight_attention": 1, "urgency_weight_urgent": 3, "urgency_weight_critical": 6,
		"time_cost_per_hour": 2, "distance_cost_per_100m": 2, "risk_cost_percent": 100, "inertia_bonus": 25, "routine_bonus": 40,
		"think_interval_min": 10, "max_thinks_per_step": 20, "decision_top_k": 3, "decision_margin": 15,
	}
	var none: NpcParamsLoader.LoadResult = _load(record)
	assert_true(none.result.ok, none.result.message)
	assert_eq([none.params.household_units_per_week, none.params.household_reserve_days], [0, 0], "Ausentes: desligado.")
	record["household_units_per_week"] = 2
	assert_false(_load(record).result.ok, "Um sem o outro é dado errado.")
	record["household_reserve_days"] = 2
	var both: NpcParamsLoader.LoadResult = _load(record)
	assert_true(both.result.ok, both.result.message)
	assert_eq([both.params.household_units_per_week, both.params.household_reserve_days], [2, 2])
	record["household_units_per_week"] = 4
	assert_false(_load(record).result.ok, "Mais de 3 dias de compra por semana é recusado.")
	## Casos que faltavam (revisão independente do PR): os limites aceitos (3 por semana, 30 dias de reserva; `MAX_HOUSEHOLD_UNITS` e `MAX_HOUSEHOLD_RESERVE_DAYS` do carregador), os recusados dos dois lados e a reserva sozinha.
	record["household_units_per_week"] = 3
	var three: NpcParamsLoader.LoadResult = _load(record)
	assert_true(three.result.ok, three.result.message)
	assert_eq([three.params.household_units_per_week, three.params.household_reserve_days], [3, 2], "3 por semana (o máximo) é aceito e guardado.")
	record["household_units_per_week"] = -1
	_assert_refused(record, "household_units_per_week", "Unidades por semana negativas são recusadas.")
	record["household_units_per_week"] = 3
	record["household_reserve_days"] = 30
	var longest: NpcParamsLoader.LoadResult = _load(record)
	assert_true(longest.result.ok, longest.result.message)
	assert_eq([longest.params.household_units_per_week, longest.params.household_reserve_days], [3, 30], "30 dias de reserva (o máximo) é aceito e guardado.")
	record["household_reserve_days"] = 31
	_assert_refused(record, "household_reserve_days", "Reserva acima de 30 dias é recusada.")
	record["household_reserve_days"] = -1
	_assert_refused(record, "household_reserve_days", "Reserva negativa é recusada.")
	record.erase("household_units_per_week")
	record["household_reserve_days"] = 2
	_assert_refused(record, "household_units_per_week", "A reserva sem as unidades por semana é dado errado (o inverso já era).")


## O carregador recusa o registro e a mensagem aponta o campo.
func _assert_refused(record: Dictionary, field: String, text: String) -> void:
	var loaded: NpcParamsLoader.LoadResult = _load(record)
	assert_false(loaded.result.ok, text)
	assert_string_contains(loaded.result.message, field)


func _load(record: Dictionary) -> NpcParamsLoader.LoadResult:
	var bundle: DataBundle = DataBundle.new()
	bundle.tables[NpcParamsLoader.PARAMS_TABLE] = [record.duplicate()] as Array[Dictionary]
	bundle.file_paths[NpcParamsLoader.PARAMS_TABLE] = "mem"
	DataValidator.new().validate(bundle, [NpcParamsLoader.build_schema()])
	return NpcParamsLoader.from_bundle(bundle)
