extends GutTest
## Horas de serviço dos postos (PROPOSTA, desligada por padrão; economia, seção 6): a tabela `ServiceHours`, o `ServiceHoursLoader`, a folha só nas horas ABERTAS do `ServicePostBook` e a ligação no `EconomySetup`. Economia REAL (data/economy) com um posto de `guard` montado à mão e as
## horas montadas em memória: o arquivo `service_hours.json` NÃO existe em data/ (é opcional); os arquivos de disco deste teste ficam numa pasta temporária. Sem janelas o resultado é o de antes (paga as 24 horas).

const SEED: int = 62
const MINUTES_PER_HOUR: int = 60
const SETTLEMENT_A: String = "test_settlement_a"
const PLACE_POST: String = "a_work_05"
## Sem locais de produção o posto leva o ID depois dos três mercados (1 a 3).
const POST: int = 4
const MARKET_A: int = 1
const GUARDS: Array[int] = [100, 101, 102]
const WAGE: int = 3
const NPC_START_MONEY: int = 60
## A rotina do guarda (`data/routine_blocks.json`) trabalha de 7 às 13 e de 15 às 20: são as 11 horas em que o posto paga.
const GUARD_HOURS: Array[int] = [7, 8, 9, 10, 11, 12, 15, 16, 17, 18, 19]
const TEMP_PREFIX: String = "lw_service_hours"


func _guard_hours() -> ServiceHours:
	var windows: Array[ServiceHours.ServiceWindow] = [ServiceHours.ServiceWindow.new("guard", 7, 13), ServiceHours.ServiceWindow.new("guard", 15, 20)]
	return ServiceHours.new(windows)


func _row(line_id: String, occupation: String = "guard", from_hour: int = 7, to_hour: int = 13) -> Dictionary:
	return {"id": line_id, "occupation_id": occupation, "from_hour": from_hour, "to_hour": to_hour}


func _tables(rows: Array[Dictionary]) -> Dictionary[String, Array]:
	var tables: Dictionary[String, Array] = {}
	tables[ServiceHoursLoader.HOURS_TABLE] = rows
	return tables


## As horas do dia (0 a 23) em que o posto do ofício está aberto.
func _open_hours(hours: ServiceHours, occupation_id: String) -> Array[int]:
	var open: Array[int] = []
	for hour: int in SimClock.HOURS_PER_DAY:
		if hours.is_open(occupation_id, hour):
			open.append(hour)
	return open


## `market_money`: o saldo inicial do tipo `market`; `hours`: a tabela das definições (vazia = o jogo de antes).
func _definitions(market_money: int, hours: ServiceHours) -> EconomyDefinitions:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	var definitions: EconomyDefinitions = setup.definitions
	var posts: Array[PostDef] = [PostDef.new("post_a_guard", SETTLEMENT_A, PLACE_POST, "guard", 8, WAGE)]
	definitions.service_posts = posts
	var no_sites: Array[SiteDef] = []
	definitions.production_sites = no_sites
	definitions.service_hours = hours
	for kind: OwnerKindDef in definitions.kinds:
		if kind.id == MarketBook.KIND_MARKET:
			kind.initial_balance = market_money
	return definitions


func _world(module: EconomyModule) -> World:
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(SEED), IdGenerator.new()))
	assert_true(world.register_module("economy", module).ok)
	world.setup()
	world.post_setup()
	world.on_new_game(SEED)
	return world


func _run_minutes(world: World, minutes: int) -> void:
	for _minute: int in minutes:
		world.context.clock.advance_step()
		world.tick(1)
	world.context.events.dispatch()


func _hire(module: EconomyModule) -> void:
	for npc_id: int in GUARDS:
		assert_true(module.request_open_owner(npc_id, "npc", PLACE_POST).ok)


func _money(module: EconomyModule) -> Array[int]:
	var money: Array[int] = []
	for owner_id: int in GUARDS:
		money.append(module.peek_balance(owner_id).balance)
	return money


## Roda `hours` horas, uma de cada vez, e devolve as horas do dia em que o posto pagou (a hora é processada no primeiro minuto dela; depois de cada bloco o relógio está na hora processada).
func _paid_hours(world: World, paid: Array[WagesPaid], hours: int) -> Array[int]:
	var paid_at: Array[int] = []
	for _hour: int in hours:
		var before: int = paid.size()
		_run_minutes(world, MINUTES_PER_HOUR)
		if paid.size() > before:
			paid_at.append(world.context.clock.hour_of_day())
	return paid_at


func _watch_wages(world: World) -> Array[WagesPaid]:
	var paid: Array[WagesPaid] = []
	world.context.events.subscribe("WagesPaid", func(event: SimEvent) -> void: paid.append(event))
	return paid


func test_a_job_without_windows_is_always_open_and_a_window_ends_before_its_last_hour() -> void:
	var empty: ServiceHours = ServiceHours.new()
	assert_true(empty.is_empty())
	assert_eq(_open_hours(empty, "guard").size(), SimClock.HOURS_PER_DAY, "Sem janela nenhuma, todo ofício está sempre aberto.")
	var hours: ServiceHours = _guard_hours()
	assert_false(hours.is_empty())
	assert_eq(_open_hours(hours, "guard"), GUARD_HOURS, "Abre na hora inicial (7 e 15) e fecha na final (13 e 20), que não conta.")
	assert_eq(_open_hours(hours, "innkeeper").size(), SimClock.HOURS_PER_DAY, "O ofício sem linha continua sempre aberto.")


func test_valid_rows_become_windows_and_an_empty_table_is_valid() -> void:
	var rows: Array[Dictionary] = [_row("guard_morning", "guard", 7, 13), _row("guard_afternoon", "guard", 15, 20), _row("inn_midday", "innkeeper", 9, 14), _row("inn_evening", "innkeeper", 15, 21), _row("watch_all_day", "watch", 0, 24)]
	var loaded: ServiceHoursLoader.LoadResult = ServiceHoursLoader.from_tables(_tables(rows), "res://data/economy")
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(_open_hours(loaded.hours, "guard"), GUARD_HOURS, "Duas linhas do mesmo ofício são duas janelas.")
	assert_eq(_open_hours(loaded.hours, "innkeeper"), [9, 10, 11, 12, 13, 15, 16, 17, 18, 19, 20] as Array[int])
	assert_eq(_open_hours(loaded.hours, "watch").size(), SimClock.HOURS_PER_DAY, "A janela de 0 a 24 cobre o dia inteiro.")
	assert_eq(_open_hours(loaded.hours, "merchant").size(), SimClock.HOURS_PER_DAY, "Ofício sem linha: sempre aberto.")
	var none: ServiceHoursLoader.LoadResult = ServiceHoursLoader.from_tables(_tables([] as Array[Dictionary]), "res://data/economy")
	assert_true(none.result.ok and none.hours.is_empty(), "A tabela vazia é válida e não fecha ninguém.")


func test_overlapping_and_adjacent_windows_of_one_job_make_one_continuous_stretch() -> void:
	var seven_to_nineteen: Array[int] = [7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19]
	var adjacent: Array[ServiceHours.ServiceWindow] = [ServiceHours.ServiceWindow.new("guard", 13, 20), ServiceHours.ServiceWindow.new("guard", 7, 13)]
	assert_eq(_open_hours(ServiceHours.new(adjacent), "guard"), seven_to_nineteen, "Janelas coladas (7 a 13 e 13 a 20), dadas fora de ordem, abrem de 7 a 19 sem buraco.")
	var overlapping: Array[ServiceHours.ServiceWindow] = [ServiceHours.ServiceWindow.new("guard", 7, 15), ServiceHours.ServiceWindow.new("guard", 13, 20)]
	assert_eq(_open_hours(ServiceHours.new(overlapping), "guard"), seven_to_nineteen, "Janelas que se sobrepõem (7 a 15 e 13 a 20) valem pela união.")
	assert_eq(_open_hours(ServiceHours.new(overlapping), "innkeeper").size(), SimClock.HOURS_PER_DAY, "A janela de um ofício não fecha o outro.")


func test_invalid_rows_are_refused_pointing_at_the_file_the_item_and_the_field() -> void:
	var cases: Array = [
		[_row("bad_from_low", "guard", -1, 13), "from_hour"],
		[_row("bad_from_high", "guard", 24, 24), "from_hour"],
		[_row("bad_to_low", "guard", 7, 0), "to_hour"],
		[_row("bad_to_high", "guard", 7, 25), "to_hour"],
		[_row("backwards", "guard", 13, 7), "to_hour"],
		[_row("empty_window", "guard", 7, 7), "to_hour"],
		[_row("blank_job", "   "), "occupation_id"],
		[{"id": "no_job", "from_hour": 7, "to_hour": 13}, "occupation_id"],
		[{"id": "text_hour", "occupation_id": "guard", "from_hour": "sete", "to_hour": 13}, "from_hour"],
		[{"id": "half_hour", "occupation_id": "guard", "from_hour": 7.5, "to_hour": 13}, "from_hour"],
		[{"id": "typo", "occupation_id": "guard", "from_hour": 7, "to_hour": 13, "until": 12}, "until"],
	]
	for case: Array in cases:
		var rows: Array[Dictionary] = [case[0]]
		var loaded: ServiceHoursLoader.LoadResult = ServiceHoursLoader.from_tables(_tables(rows), "res://data/economy")
		assert_false(loaded.result.ok, "Deveria recusar a linha com problema em '%s'." % case[1])
		assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID)
		assert_string_contains(loaded.result.message, "service_hours.json")
		assert_string_contains(loaded.result.message, (case[0] as Dictionary)["id"])
		assert_string_contains(loaded.result.message, case[1])
		assert_true(loaded.hours.is_empty(), "Recusado: nenhuma janela sai.")
	var no_id: ServiceHoursLoader.LoadResult = ServiceHoursLoader.from_tables(_tables([{"occupation_id": "guard", "from_hour": 7, "to_hour": 13}] as Array[Dictionary]), "res://data/economy")
	assert_false(no_id.result.ok)
	assert_string_contains(no_id.result.message, "#0")
	assert_string_contains(no_id.result.message, "id")


func test_without_windows_the_post_pays_every_one_of_the_24_hours() -> void:
	var module: EconomyModule = EconomyModule.new(false, _definitions(3000, ServiceHours.new()))
	var world: World = _world(module)
	_hire(module)
	var paid: Array[WagesPaid] = _watch_wages(world)
	var market_before: int = module.peek_balance(MARKET_A).balance
	var every_hour: Array[int] = []
	for hour: int in range(1, SimClock.HOURS_PER_DAY + 1):
		every_hour.append(hour % SimClock.HOURS_PER_DAY)
	assert_eq(_paid_hours(world, paid, SimClock.HOURS_PER_DAY), every_hour, "Sem janelas todas as horas do dia pagam, como antes.")
	assert_eq(_money(module), [NPC_START_MONEY + 24 * WAGE, NPC_START_MONEY + 24 * WAGE, NPC_START_MONEY + 24 * WAGE] as Array[int])
	assert_eq(module.peek_balance(MARKET_A).balance, market_before - 24 * WAGE * GUARDS.size())
	world.teardown()


func test_a_guard_post_pays_exactly_the_eleven_hours_of_the_routine_and_the_money_is_conserved() -> void:
	var module: EconomyModule = EconomyModule.new(false, _definitions(3000, _guard_hours()))
	var world: World = _world(module)
	_hire(module)
	var paid: Array[WagesPaid] = _watch_wages(world)
	var market_before: int = module.peek_balance(MARKET_A).balance
	assert_eq(_paid_hours(world, paid, SimClock.HOURS_PER_DAY), GUARD_HOURS, "Paga nas horas 7 a 12 e 15 a 19, e só nelas.")
	assert_eq(paid.size(), 11, "Onze horas por dia, um evento por hora.")
	assert_eq([paid[0].workplace_id, paid[0].amount_each], [POST, WAGE])
	assert_eq(_money(module), [NPC_START_MONEY + 11 * WAGE, NPC_START_MONEY + 11 * WAGE, NPC_START_MONEY + 11 * WAGE] as Array[int], "Cada guarda recebeu 11 horas.")
	assert_eq(module.peek_balance(MARKET_A).balance, market_before - 11 * WAGE * GUARDS.size(), "O dinheiro saiu da conta do mercado, pelo `Ledger`, e chegou aos guardas.")
	assert_true(module.peek_conservation().ok)
	assert_eq(module.validate(), [] as Array[String])
	world.teardown()


func test_a_closed_post_never_stops_even_without_funds_and_an_open_one_still_stops_for_no_funds() -> void:
	var module: EconomyModule = EconomyModule.new(false, _definitions(5, _guard_hours()))
	var world: World = _world(module)
	_hire(module)
	var paid: Array[WagesPaid] = _watch_wages(world)
	_run_minutes(world, MINUTES_PER_HOUR)
	var closed: EconomyReplies.PostQuery = module.peek_post(POST)
	assert_eq([closed.running, closed.reason], [true, ""], "Hora 1: fechado, mesmo com o mercado sem a folha inteira, não está parado.")
	_run_minutes(world, 6 * MINUTES_PER_HOUR)
	var open: EconomyReplies.PostQuery = module.peek_post(POST)
	assert_eq([open.running, open.reason], [false, ServicePostBook.NO_FUNDS], "Hora 7: aberto; 5 no mercado não cobrem a folha de 9 e o posto para por NO_FUNDS.")
	_run_minutes(world, 6 * MINUTES_PER_HOUR)
	assert_true(module.peek_post(POST).running, "Hora 13: fechou de novo e deixou de estar parado.")
	assert_eq([paid.size(), module.peek_balance(MARKET_A).balance, _money(module)], [0, 5, [NPC_START_MONEY, NPC_START_MONEY, NPC_START_MONEY] as Array[int]], "Ninguém recebeu e o mercado ficou como estava.")
	world.teardown()


func _book() -> ServicePostBook:
	var book: OwnerBook = OwnerBook.new()
	var goods: GoodsLoader.LoadResult = GoodsLoader.load_dir(GoodsLoader.DEFAULT_DIR)
	var market: MarketLoader.LoadResult = MarketLoader.load_dir(GoodsLoader.DEFAULT_DIR)
	assert_true(goods.result.ok and market.result.ok)
	var store: GoodsStore = GoodsStore.new(book, goods.goods, goods.kinds)
	var markets: MarketBook = MarketBook.new(book, store, goods.goods, market.targets, market.params)
	return ServicePostBook.new(markets, WagePayer.new(book, Ledger.new(book)))


func test_the_post_book_takes_the_absolute_hour_and_the_day_hour_is_what_counts() -> void:
	## Sem mercado registrado o posto ABERTO para (não há de onde pagar) e o FECHADO não: é o teste mais curto de quem abre e de quem fecha.
	var posts: ServicePostBook = _book()
	assert_true(posts.register_post(5, PostDef.new("post_a_guard", SETTLEMENT_A, PLACE_POST, "guard", 8, WAGE)).ok)
	assert_true(posts.assign_worker(5, 10).ok)
	posts.hour_step(7)
	assert_false(posts.state_of(5)["running"], "Sem as horas de serviço o posto está aberto toda hora (aqui, sem mercado, para).")
	posts.set_service_hours(_guard_hours())
	for absolute_hour: int in [0, 6, 7, 12, 13, 14, 15, 19, 20, 24 + 6, 24 + 7, 48 + 12, 48 + 13, 7 * 24 + 15]:
		posts.hour_step(absolute_hour)
		assert_eq(posts.state_of(5)["running"], not GUARD_HOURS.has(posmod(absolute_hour, SimClock.HOURS_PER_DAY)), "Hora absoluta %d." % absolute_hour)
	posts.hour_step()
	assert_true(posts.state_of(5)["running"], "Sem argumento vale a hora 0, que fecha o guarda.")
	posts.set_service_hours(null)
	posts.hour_step(6)
	assert_false(posts.state_of(5)["running"], "Sem tabela nenhum posto fecha.")


## Um jogo montado como o do app (a economia num `SimulationRunner`) com os guardas contratados e `minutes` minutos jogados: [runner, módulo].
func _played(minutes: int) -> Array:
	var game: Array = _fresh_game()
	var runner: SimulationRunner = game[0]
	runner.start_new_game()
	_hire(game[1])
	runner.run_steps(minutes)
	return game


func _fresh_game() -> Array:
	var module: EconomyModule = EconomyModule.new(false, _definitions(3000, _guard_hours()))
	var runner: SimulationRunner = SimulationRunner.new(SEED)
	assert_true(runner.register_module("economy", module).ok)
	return [runner, module]


func test_the_same_input_gives_the_same_result_and_a_loaded_game_keeps_the_hours() -> void:
	var first: Array = _played(8 * MINUTES_PER_HOUR)
	var twin: Array = _played(8 * MINUTES_PER_HOUR)
	var runner: SimulationRunner = first[0]
	var twin_runner: SimulationRunner = twin[0]
	assert_eq(runner.world.state_hash(), twin_runner.world.state_hash(), "Mesma entrada, mesmo resultado.")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(runner.capture_game(), "", true, true))
	var again: Array = _fresh_game()
	var loaded_runner: SimulationRunner = again[0]
	var loaded: Result = loaded_runner.load_game(saved)
	assert_true(loaded.ok, loaded.message)
	assert_eq(loaded_runner.world.state_hash(), runner.world.state_hash(), "Carregou igual ao que foi salvo.")
	runner.run_steps(16 * MINUTES_PER_HOUR)
	loaded_runner.run_steps(16 * MINUTES_PER_HOUR)
	assert_eq(loaded_runner.world.state_hash(), runner.world.state_hash(), "O jogo carregado segue igual ao que não parou: as horas de serviço vêm das definições, não do save.")
	assert_eq(_money(again[1]), [NPC_START_MONEY + 11 * WAGE, NPC_START_MONEY + 11 * WAGE, NPC_START_MONEY + 11 * WAGE] as Array[int], "No fim do dia cada guarda recebeu as 11 horas, nem uma a mais.")
	assert_eq(_money(first[1]), _money(again[1]))
	runner.world.teardown()
	twin_runner.world.teardown()
	loaded_runner.world.teardown()


func _write_rows(dir_path: String, rows: Array[Dictionary]) -> void:
	var file: FileAccess = FileAccess.open(dir_path.path_join(ServiceHoursLoader.HOURS_FILE), FileAccess.WRITE)
	assert_not_null(file, "Abriu o arquivo das horas na pasta temporária.")
	file.store_string(JSON.stringify(rows))
	file.close()


func test_without_the_file_the_table_is_empty_and_with_it_the_setup_carries_it_to_the_definitions() -> void:
	var temp: DirAccess = DirAccess.create_temp(TEMP_PREFIX)
	assert_not_null(temp, "A pasta temporária foi criada.")
	if temp == null:
		return
	var dir_path: String = temp.get_current_dir()
	for file_name: String in DirAccess.get_files_at(EconomySetup.DEFAULT_DIR):
		if file_name.ends_with(".json") and file_name != ServiceHoursLoader.HOURS_FILE:
			assert_eq(DirAccess.copy_absolute(EconomySetup.DEFAULT_DIR.path_join(file_name), dir_path.path_join(file_name)), OK, "Copiou %s." % file_name)
	assert_false(FileAccess.file_exists(dir_path.path_join(ServiceHoursLoader.HOURS_FILE)), "A pasta temporária não tem o arquivo das horas.")
	var absent: ServiceHoursLoader.LoadResult = ServiceHoursLoader.load_dir(dir_path)
	assert_true(absent.result.ok, absent.result.message)
	assert_true(absent.hours.is_empty())
	var without: EconomySetup = EconomySetup.from_dir(dir_path)
	assert_true(without.result.ok, without.result.message)
	assert_true(without.definitions.service_hours.is_empty(), "Sem o arquivo as definições não têm janela e o jogo é o de sempre.")
	_write_rows(dir_path, [_row("guard_morning", "guard", 7, 13), _row("guard_afternoon", "guard", 15, 20)] as Array[Dictionary])
	var with_file: EconomySetup = EconomySetup.from_dir(dir_path)
	assert_true(with_file.result.ok, with_file.result.message)
	assert_eq(_open_hours(with_file.definitions.service_hours, "guard"), GUARD_HOURS, "O arquivo de disco chega às definições.")
	assert_eq(_open_hours(with_file.definitions.service_hours, "innkeeper").size(), SimClock.HOURS_PER_DAY)
	_write_rows(dir_path, [_row("backwards", "guard", 13, 7)] as Array[Dictionary])
	var bad: EconomySetup = EconomySetup.from_dir(dir_path)
	assert_false(bad.result.ok, "Arquivo inválido: o setup inteiro falha com a mensagem do carregador.")
	assert_eq(bad.result.code, EconomySetup.CODE_INVALID)
	assert_string_contains(bad.result.message, "to_hour")
	assert_string_contains(bad.result.message, "backwards")
	for file_name: String in DirAccess.get_files_at(dir_path):
		DirAccess.remove_absolute(dir_path.path_join(file_name))


func test_an_empty_list_on_disk_is_valid_and_closes_nobody() -> void:
	var temp: DirAccess = DirAccess.create_temp(TEMP_PREFIX)
	assert_not_null(temp, "A pasta temporária foi criada.")
	if temp == null:
		return
	var dir_path: String = temp.get_current_dir()
	_write_rows(dir_path, [] as Array[Dictionary])
	var loaded: ServiceHoursLoader.LoadResult = ServiceHoursLoader.load_dir(dir_path)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_true(loaded.hours.is_empty(), "A lista vazia no arquivo não fecha ninguém: todo posto paga toda hora, como sem o arquivo.")
	DirAccess.remove_absolute(dir_path.path_join(ServiceHoursLoader.HOURS_FILE))
