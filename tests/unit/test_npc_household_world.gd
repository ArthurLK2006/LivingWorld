extends GutTest
## DEC-248 no jogo montado (economia + `npc`, 138 moradores): os parâmetros chegam ao ponto de decisão, os moradores compram e gastam a lenha, e salvar e carregar no meio não muda o resultado (não há estado novo).
## Sem os locais de produção, ninguém mais consome lenha: toda lenha destruída é a das casas. A lenha é marcada em memória: o teste não depende de a regra estar ligada nos dados.

const SEED: int = 91
const DATA_DIR: String = "res://data"
const WORLD_DIR: String = "res://data/world"
## O dia de compra é o mesmo para todos os moradores ("dia de feira"): com 3 por semana são os dias 2, 4 e 6 de cada semana (`dia % 7`). O mundo novo começa no dia 2 para os 2 dias da prova terem a compra (dia 2) e o gasto (dia 3).
const START_DAY: int = 2
const SAVE_AT: int = 2000
const END_AT: int = 2880
const DAY: int = SimClock.MINUTES_PER_DAY
const DAYS_PER_WEEK: int = 7
const MERCHANT_OCCUPATION: String = "merchant"
## Os dois números da regra, DIFERENTES de propósito (3 dias de compra por semana e 1 dia de reserva): se a ligação do `npc` os trocasse ou usasse um no lugar do outro, o resultado mudaria (ver os testes de baixo).
const HOUSEHOLD_UNITS: int = 3
const HOUSEHOLD_RESERVE_DAYS: int = 1
## Lenha de sobra em cada mercado (mais que os 138 moradores juntos).
const WOOD_STOCK_FOR_ALL: int = 200


func _rows(file_name: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(WORLD_DIR.path_join(file_name)))


func _places() -> SettlementService:
	var settlements: Array[Settlement] = []
	for record: Dictionary in _rows("settlements.json"):
		settlements.append(Settlement.new(str(record["id"]), str(record["name_key"]), Vector3(float(record["x_cm"]) / 100.0, 0.0, float(record["z_cm"]) / 100.0)))
	var places: Array[Place] = []
	for record: Dictionary in _rows("places.json"):
		places.append(Place.new(str(record["id"]), str(record["settlement_id"]), str(record["kind"]), Vector3(float(record["x_cm"]) / 100.0, 0.0, float(record["z_cm"]) / 100.0), int(record["capacity"])))
	return SettlementService.new(settlements, places)


## O mundo montado como no jogo (economia antes do `npc`), no mesmo ciclo do jogo (`SimulationRunner`), com a regra ligada pelos parâmetros (`units` por semana e `reserve_days` de reserva): [runner, economia, npc].
func _game(units: int = HOUSEHOLD_UNITS, reserve_days: int = HOUSEHOLD_RESERVE_DAYS) -> Array:
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(economy_setup.result.ok, economy_setup.result.message)
	for good: GoodDef in economy_setup.definitions.goods:
		good.household_use = good.id == "wood"
	## No dia de feira TODOS os moradores compram juntos; o estoque de lenha dos dados (40 no povoado B) não cobriria todos e o teste não poderia mais exigir que guarde lenha exatamente quem a conta manda comprar. Estoque de sobra (e meta igual, para o preço ficar o de hoje): o que se prova aqui são os dias, não o estoque.
	for target: MarketTargetDef in economy_setup.definitions.market_targets:
		if target.good_id == "wood":
			target.target_stock = maxi(target.target_stock, WOOD_STOCK_FOR_ALL)
			target.initial_stock = maxi(target.initial_stock, target.target_stock)
	economy_setup.definitions.production_sites.clear()
	economy_setup.definitions.service_posts.clear()
	var npc_setup: NpcSetup = NpcSetup.from_dir(DATA_DIR, _places())
	assert_true(npc_setup.result.ok, npc_setup.result.message)
	npc_setup.definitions.params.household_units_per_week = units
	npc_setup.definitions.params.household_reserve_days = reserve_days
	var economy: EconomyModule = EconomyModule.new(false, economy_setup.definitions)
	var npc: NpcModule = NpcModule.new(npc_setup.need_defs, npc_setup.routine, npc_setup.definitions, economy)
	var runner: SimulationRunner = SimulationRunner.new(SEED, START_DAY * SimClock.MINUTES_PER_DAY)
	assert_true(runner.register_module("economy", economy).ok)
	assert_true(runner.register_module("npc", npc).ok)
	return [runner, economy, npc]


func _burned_wood(economy: EconomyModule) -> int:
	for row: Dictionary in economy.peek_goods_conservation().rows:
		if row["good_id"] == "wood":
			return int(row["destroyed"])
	return 0


func _wood(economy: EconomyModule, owner_id: int) -> int:
	for row: Dictionary in economy.peek_inventory(owner_id).rows:
		if row["good_id"] == "wood":
			return int(row["quantity"])
	return 0


## Os moradores que guardam lenha na mochila agora, por id.
func _holders(economy: EconomyModule, npc: NpcModule) -> Array[int]:
	var holders: Array[int] = []
	for npc_id: int in npc.peek_npc_ids():
		if _wood(economy, npc_id) > 0:
			holders.append(npc_id)
	return holders


## A conta do `npc.md` (14.12), escrita à parte do código: o dia de compra é o MESMO para todos os moradores ("dia de feira"), `p = dia % 7`; com `u` unidades por semana é dia de compra se `floor((p+1)*u/7) > floor(p*u/7)`. Devolve os moradores que NÃO são comerciantes e compram no `day` (todos eles ou ninguém).
func _buyers_on(npc: NpcModule, units_per_week: int, day: int) -> Array[int]:
	var buyers: Array[int] = []
	var position: int = day % DAYS_PER_WEEK
	var buying_day: bool = IntMath.floor_div((position + 1) * units_per_week, DAYS_PER_WEEK) > IntMath.floor_div(position * units_per_week, DAYS_PER_WEEK)
	if not buying_day:
		return buyers
	for npc_id: int in npc.peek_npc_ids():
		if npc.peek_npc(npc_id).occupation_id != MERCHANT_OCCUPATION:
			buyers.append(npc_id)
	return buyers


## Os dias da semana (0 a 6) em que `_buyers_on` manda alguém comprar com `units_per_week` por semana.
func _buying_positions(npc: NpcModule, units_per_week: int) -> Array[int]:
	var positions: Array[int] = []
	for day: int in DAYS_PER_WEEK:
		if not _buyers_on(npc, units_per_week, day).is_empty():
			positions.append(day)
	return positions


## Roda o primeiro dia do jogo montado (o dia `START_DAY`) com os números dados: [quem guarda lenha no fim do dia, quem a conta de `_buyers_on` manda comprar nesse dia com essas `units` por semana].
func _first_day(units: int, reserve_days: int) -> Array:
	var game: Array = _game(units, reserve_days)
	var runner: SimulationRunner = game[0]
	var npc: NpcModule = game[2]
	runner.start_new_game()
	var buyers: Array[int] = _buyers_on(npc, units, START_DAY)
	runner.run_steps(DAY)
	var holders: Array[int] = _holders(game[1], npc)
	runner.world.teardown()
	return [holders, buyers]


func test_the_residents_burn_wood_in_the_assembled_game_and_a_save_in_the_middle_changes_nothing() -> void:
	var game: Array = _game()
	var runner: SimulationRunner = game[0]
	runner.start_new_game()
	runner.run_steps(SAVE_AT)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(runner.capture_game(), "", true, true))
	var again: Array = _game()
	var loaded_runner: SimulationRunner = again[0]
	var loaded: Result = loaded_runner.load_game(saved)
	assert_true(loaded.ok, loaded.message)
	assert_eq(loaded_runner.world.state_hash(), runner.world.state_hash())
	runner.run_steps(END_AT - SAVE_AT)
	loaded_runner.run_steps(END_AT - SAVE_AT)
	assert_eq(loaded_runner.world.state_hash(), runner.world.state_hash(), "Depois de carregar, o mundo segue igual ao que não parou.")
	var economy: EconomyModule = game[1]
	assert_gt(_burned_wood(economy), 0, "Moradores compraram e gastaram lenha em 2 dias.")
	assert_true(economy.peek_conservation().ok and economy.peek_goods_conservation().ok)
	assert_eq(runner.world.validate(), [] as Array[String])
	runner.world.teardown()
	loaded_runner.world.teardown()


## A conta explícita, com os números do teste (3 por semana, 1 dia de reserva). O dia de feira é o MESMO para todos (`p = dia % 7`): `floor((p+1)*3/7) - floor(p*3/7)` vale 0, 0, 1, 0, 1, 0, 1 para `p` de 0 a 6, então se compra nos dias 2, 4 e 6, nunca em dois dias seguidos. O mundo começa no dia 2: compram no 2, gastam no 3 (sem compra) e compram de novo no 4.
## Com os dados de hoje, a reserva de 1 dia (120 pontos de fome = 4 grãos a 5 moedas) cabe nas 60 moedas do `npc` junto da lenha; com lenha de sobra nos mercados (ver `_game`), compra exatamente quem a conta manda.
func test_three_buying_days_a_week_and_one_day_of_reserve_decide_who_buys_and_burns() -> void:
	var game: Array = _game()
	var runner: SimulationRunner = game[0]
	var economy: EconomyModule = game[1]
	var npc: NpcModule = game[2]
	runner.start_new_game()
	assert_eq(_buying_positions(npc, HOUSEHOLD_UNITS), [2, 4, 6] as Array[int], "3 dias de compra por semana (p em {2, 4, 6}), não 1 nem 2.")
	var buy_on_day_2: Array[int] = _buyers_on(npc, HOUSEHOLD_UNITS, START_DAY)
	var buy_on_day_3: Array[int] = _buyers_on(npc, HOUSEHOLD_UNITS, START_DAY + 1)
	var buy_on_day_4: Array[int] = _buyers_on(npc, HOUSEHOLD_UNITS, START_DAY + 2)
	assert_false(buy_on_day_2.is_empty() or buy_on_day_4.is_empty(), "Os dias 2 e 4 são de compra.")
	assert_true(buy_on_day_3.is_empty(), "O dia 3 não é de compra: nunca dois dias seguidos.")
	runner.run_steps(DAY)
	var holders_day_2: Array[int] = _holders(economy, npc)
	assert_gt(holders_day_2.size(), 0, "Fim do dia 2: há quem guarde a lenha comprada.")
	assert_eq(holders_day_2, buy_on_day_2, "Fim do dia 2: guarda a lenha quem a conta mandava comprar, e só esses.")
	assert_eq(_burned_wood(economy), 0, "Ninguém gasta no próprio dia da compra.")
	runner.run_steps(DAY)
	assert_eq(_burned_wood(economy), holders_day_2.size(), "Dia 3: cada comprador do dia 2 gastou 1 lenha, nem mais nem menos.")
	assert_eq(_holders(economy, npc), [] as Array[int], "Fim do dia 3: ninguém guarda lenha (o dia 3 não é de compra).")
	runner.run_steps(DAY)
	var holders_day_4: Array[int] = _holders(economy, npc)
	assert_gt(holders_day_4.size(), 0, "Fim do dia 4: compram de novo.")
	assert_eq(holders_day_4, buy_on_day_4, "Fim do dia 4: guarda a lenha quem a conta mandava comprar, e só esses.")
	assert_true(economy.peek_goods_conservation().ok)
	runner.world.teardown()


## Os controles do teste de cima: o que cada ligação errada dos dois números daria no dia 2. Com os dados de hoje, nas 60 moedas do `npc` 3 dias de reserva (360 pontos de fome = 12 grãos a 5 moedas = 60 moedas) não cabem junto da lenha: ninguém compra; com 1 por semana o dia 2 não é dia de compra (só o `p` = 6 é).
## Cada controle tem de dar um resultado DIFERENTE do certo, senão trocar os dois números na construção do `NpcTrade` (npc_decision_runtime.gd) passaria despercebido.
func test_swapping_or_mixing_up_the_two_numbers_would_change_the_first_day() -> void:
	var right: Array = _first_day(HOUSEHOLD_UNITS, HOUSEHOLD_RESERVE_DAYS)
	assert_gt((right[0] as Array).size(), 0, "O certo: no dia de feira (dia 2) os moradores compram.")
	for npc_id: int in right[0]:
		assert_true((right[1] as Array).has(npc_id), "Só guarda lenha quem a conta manda comprar (morador %d)." % npc_id)
	var swapped: Array = _first_day(HOUSEHOLD_RESERVE_DAYS, HOUSEHOLD_UNITS)
	assert_eq(swapped[0], [] as Array[int], "Trocados (1 por semana e 3 dias de reserva): o dia 2 não é de compra e a reserva de 3 dias não caberia: ninguém compra.")
	var units_from_days: Array = _first_day(HOUSEHOLD_RESERVE_DAYS, HOUSEHOLD_RESERVE_DAYS)
	assert_eq(units_from_days[0], [] as Array[int], "Só as unidades erradas (1 por semana): o dia 2 não é de compra.")
	var days_from_units: Array = _first_day(HOUSEHOLD_UNITS, HOUSEHOLD_UNITS)
	assert_eq(days_from_units[0], [] as Array[int], "Só a reserva errada (3 dias): ninguém compra.")
	for wrong: Array in [swapped, units_from_days, days_from_units]:
		assert_ne(wrong[0], right[0], "Os controles diferem do certo; o teste distingue a troca.")
