extends GutTest
## LW-100e: a FIAÇÃO do fluxo agregado no jogo MONTADO (docs/modules/economy.md, 9.16.6 "Desligado = nada muda" e a linha da 100e de 9.16.9). O jogo REAL de `res://data` sai do `GameModules.register`, a função que o host do app chama, com o `EconomySetup` e o `WorldSetup` reais (rotas A-B 143 minutos, A-C 124 e B-C 96 por trecho): o `world` chega à economia pelo construtor e `flow_params.json` chega pelas definições.
## Sem NPCs: o cenário sai de `request_set_stock` (pão em sobra no A e em falta no B). Aqui se prova que o jogo montado lê o arquivo; que, com a chave de nenhuma rota ligada, ele é igual ao jogo sem o arquivo (`serialize`, `state_hash` e IDs); que, ligada pelo comando de desenvolvimento, um lote sai e chega; que arquivo ausente ou inválido é UMA falha tratada e, sem os parâmetros, o comando devolve
## `ECON_NO_ROUTE`; e que o `validate()` aponta a rota do fluxo que o `world` não conhece (`FlowRunner.route_problems`, o par de `CaravanRunner.route_problems`). Os três hashes de referência do jogo real (oráculo, soak, `run_sim`) têm teste próprio e não mudam.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 100
const START_MINUTE: int = 1000
const DAY: int = 1440
const ROUTE_A_B: String = "route_a_b"
const ROUTE_B_C: String = "route_b_c"
const SETTLEMENT_A: String = "test_settlement_a"
const SETTLEMENT_B: String = "test_settlement_b"
## A A-B tem 143 minutos à mão: o envio do dia sai no minuto 1440 e chega no 1583; a primeira hora cheia depois da chegada é a 27 (minuto 1620).
const ARRIVAL: int = DAY + 143
const DELIVERY: int = 1620

var _terrain: TerrainData
var _settlements: Array[Settlement] = []
var _runners: Array[SimulationRunner] = []
var _temp_dirs: Array[DirAccess] = []


class Rig:
	extends RefCounted

	var runner: SimulationRunner
	var world: WorldModule
	var economy: EconomyModule
	var market_a: int
	var market_b: int


func before_all() -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	_terrain = terrain.terrain
	var loaded: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(loaded.result.ok, loaded.result.message)
	_settlements = loaded.settlements


## Encerra os mundos (os ouvintes do `EventBus` seguram o `Rig`, que segura o mundo) e apaga as pastas temporárias que o teste criou.
func after_each() -> void:
	for runner: SimulationRunner in _runners:
		runner.finish()
	_runners.clear()
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


## As definições reais da economia, em build de desenvolvimento (`request_set_stock` e o comando do fluxo valem). `with_flow` falso tira os parâmetros do fluxo das definições: é o jogo de antes da LW-100e (arquivo de fluxo ausente do jogo montado).
func _setup(with_flow: bool = true) -> EconomySetup:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	assert_true(setup.result.ok, setup.result.message)
	if not with_flow and setup.definitions != null:
		setup.definitions.flow_params = null
	return setup


## O jogo no minuto 1000, montado como o host do app o monta (`GameModules.register`, sem NPCs), com o `world` real e o mundo iniciado.
func _mount(setup: EconomySetup) -> Rig:
	var rig: Rig = Rig.new()
	var world_setup: WorldSetup = WorldSetup.from_dir(WORLD_DIR, _settlements, true)
	assert_true(world_setup.result.ok, world_setup.result.message)
	rig.runner = SimulationRunner.new(SEED, START_MINUTE)
	_runners.append(rig.runner)
	var modules: GameModules = GameModules.register(rig.runner, _terrain, [], null, setup, world_setup)
	assert_true(modules.result.ok, modules.result.message)
	rig.world = modules.world
	rig.economy = modules.economy
	rig.runner.start_new_game()
	rig.market_a = rig.economy.peek_market_of(SETTLEMENT_A).market_id
	rig.market_b = rig.economy.peek_market_of(SETTLEMENT_B).market_id
	return rig


## Pão em sobra no A e em falta no B: o lote do dia sai desse sentido.
func _gap(rig: Rig) -> void:
	assert_true(rig.economy.request_set_stock(rig.market_a, "bread", 600).ok)
	assert_true(rig.economy.request_set_stock(rig.market_b, "bread", 0).ok)


## A porta de rotas de um `world` que NÃO conhece `missing_route_id` (as outras rotas são as reais).
func _world_without(missing_route_id: String) -> WorldModule:
	var loaded: RouteLoader.LoadResult = RouteLoader.load_dir(WORLD_DIR, _settlements)
	assert_true(loaded.result.ok, loaded.result.message)
	var kept: Array[Route] = []
	for route: Route in loaded.routes:
		if route.id != missing_route_id:
			kept.append(route)
	return WorldModule.new(RouteService.new(kept, _settlements), true)


func test_with_the_switch_never_on_the_mounted_game_equals_the_game_without_the_flow_file() -> void:
	var setup: EconomySetup = _setup()
	assert_eq(setup.definitions.flow_params.to_record(), FlowParamsLoader.load_dir(EconomySetup.DEFAULT_DIR).params.to_record(), "O jogo montado lê o `flow_params.json` real.")
	var wired: Rig = _mount(setup)
	var plain: Rig = _mount(_setup(false))
	for rig: Rig in [wired, plain]:
		rig.runner.run_days(2)
	var block: Dictionary = wired.economy.serialize()
	assert_false(block.has("trade_flow"), "Chave nunca ligada: o bloco `economy` não tem `trade_flow`.")
	assert_true(block == plain.economy.serialize(), "O `serialize()` da economia é idêntico ao do jogo sem o arquivo de fluxo.")
	assert_eq(wired.runner.world.state_hash(), plain.runner.world.state_hash(), "O `state_hash` do mundo inteiro é idêntico em 2 dias (as horas de envio do fluxo passam).")
	assert_eq(wired.runner.world.context.ids.serialize(), plain.runner.world.context.ids.serialize(), "Nenhum ID é gasto: os IDs são os do jogo sem o arquivo.")
	assert_eq([wired.economy.peek_flow_routes().rows.size(), wired.economy.validate()], [0, [] as Array[String]], "Nenhuma rota ligada e o `validate` limpo.")


func test_turned_on_by_the_development_command_a_mounted_scenario_sends_and_delivers() -> void:
	var setup: EconomySetup = _setup()
	var rig: Rig = _mount(setup)
	assert_true(rig.economy.request_set_flow_enabled(ROUTE_A_B, true).ok)
	_gap(rig)
	rig.runner.run_steps(DAY + 1 - START_MINUTE)
	var lots: Array[FlowReplies.LotQuery] = rig.economy.peek_flow_lots().rows
	assert_eq(lots.size(), 1, "O envio do dia saiu no minuto 1440: um lote.")
	var lot: FlowReplies.LotQuery = lots[0]
	var cap: int = int(setup.definitions.flow_params.to_record()["daily_cap_units"])
	assert_eq([lot.route_id, lot.origin_market_id, lot.destination_market_id, lot.state, lot.departed_at, lot.arrives_at], [ROUTE_A_B, rig.market_a, rig.market_b, "travelling", DAY, ARRIVAL], "O lote vai do A ao B pela A-B, sai no 1440 e chega no 1583 (143 minutos).")
	assert_between(lot.quantity, 1, cap, "O lote respeita o teto diário do arquivo real.")
	assert_eq(rig.economy.peek_flow_routes().rows.map(func(row: FlowReplies.RouteQuery) -> Array: return [row.route_id, row.enabled, row.route_state, row.lots_count]), [[ROUTE_A_B, true, WorldModule.STATE_OPEN, 1]], "A chave ligada aparece em `peek_flow_routes`.")
	var stock: int = rig.economy.peek_stock(lot.destination_market_id, lot.good_id).value
	rig.runner.run_steps(DELIVERY - 1 - (DAY + 1))
	assert_eq([rig.economy.peek_flow_lots().rows.size(), rig.economy.peek_stock(lot.destination_market_id, lot.good_id).value], [1, stock], "No minuto 1619 o lote ainda anda: o estoque do destino só sobe na hora cheia de entrega.")
	rig.runner.run_steps(1)
	assert_eq([rig.economy.peek_flow_lots().rows.size(), rig.economy.peek_stock(lot.destination_market_id, lot.good_id).value], [0, stock + lot.quantity], "A hora 27 (minuto 1620) entrega o lote todo.")
	assert_eq([rig.economy.peek_goods_conservation().ok, rig.economy.peek_conservation().ok, rig.economy.validate()], [true, true, [] as Array[String]], "As duas conservações fecham e o `validate` segue limpo.")


func test_a_missing_or_invalid_flow_file_is_one_handled_failure() -> void:
	var real: String = FileAccess.get_file_as_string(EconomySetup.DEFAULT_DIR.path_join(FlowParamsLoader.PARAMS_FILE))
	var cases: Array[Dictionary] = [
		{"label": "arquivo ausente", "text": null, "expect": ["parâmetros do fluxo", "flow_params.json", "arquivo não encontrado"]},
		{"label": "linha sem campos", "text": "[{\"id\": \"flow_defaults\"}]", "expect": ["parâmetros do fluxo", "flow_params.json", "item 'flow_defaults'", "campo 'daily_cap_units'", "obrigatório ausente"]},
		{"label": "pasta copiada com o arquivo real", "text": real, "expect": []},
	]
	for test_case: Dictionary in cases:
		var setup: EconomySetup = EconomySetup.from_dir(_economy_dir_with(test_case["text"]), true)
		var label: String = test_case["label"]
		if test_case["expect"].is_empty():
			assert_true(setup.result.ok, "%s: %s" % [label, setup.result.message])
			assert_eq(setup.definitions.flow_params.to_record(), FlowParamsLoader.load_dir(EconomySetup.DEFAULT_DIR).params.to_record(), "%s: os parâmetros vão para as definições." % label)
			continue
		assert_eq(setup.result.code, EconomySetup.CODE_INVALID, label)
		for fragment: String in test_case["expect"]:
			assert_string_contains(setup.result.message, fragment, label)
		var runner: SimulationRunner = SimulationRunner.new(SEED)
		_runners.append(runner)
		assert_eq(GameModules.register(runner, _terrain, [], null, setup).result.code, EconomySetup.CODE_INVALID, "%s: o jogo não monta com a economia inválida." % label)


func test_without_the_flow_params_the_command_finds_no_route_and_nothing_changes() -> void:
	var rig: Rig = _mount(_setup(false))
	var hash_before: String = rig.runner.world.state_hash()
	var ids_before: Dictionary = rig.runner.world.context.ids.serialize()
	var asked: Result = rig.economy.request_set_flow_enabled(ROUTE_A_B, true)
	assert_eq(asked.code, EconomyCodes.NO_ROUTE, "Sem `flow_params` nas definições o comando devolve `ECON_NO_ROUTE`.")
	assert_eq([rig.runner.world.state_hash() == hash_before, rig.runner.world.context.ids.serialize() == ids_before, rig.economy.peek_flow_routes().rows.size()], [true, true, 0], "Nada muda: nem estado, nem ID, nem linha de rota.")


func test_validate_reports_a_flow_route_the_world_does_not_know() -> void:
	var setup: EconomySetup = _setup()
	var rig: Rig = _mount(setup)
	assert_true(rig.economy.request_set_flow_enabled(ROUTE_A_B, true).ok)
	_gap(rig)
	rig.runner.run_steps(DAY + 1 - START_MINUTE)
	assert_eq(rig.economy.peek_flow_lots().rows.size(), 1, "O livro tem a linha da A-B e um lote.")
	assert_eq(rig.economy.validate(), [] as Array[String], "Rota conhecida: nada a dizer.")
	var saved: Dictionary = rig.economy.serialize()
	assert_true(rig.world.request_close_route(ROUTE_A_B).ok)
	assert_eq(rig.economy.validate(), [] as Array[String], "Rota FECHADA ainda existe no `world`: não é problema.")
	var lost: EconomyModule = EconomyModule.new(false, setup.definitions, _world_without(ROUTE_A_B))
	assert_true(lost.on_load(saved).ok)
	assert_eq(lost.validate(), ["[trade_flow] a rota 'route_a_b' da linha do fluxo não existe no world", "[trade_flow] o lote 1: a rota 'route_a_b' não existe no world"] as Array[String], "O `world` sem a A-B: um problema para a linha e outro para o lote.")
	var unrelated: EconomyModule = EconomyModule.new(false, setup.definitions, _world_without(ROUTE_B_C))
	assert_true(unrelated.on_load(saved).ok)
	assert_eq(unrelated.validate(), [] as Array[String], "Falta só uma rota que o fluxo não usa: nada a dizer.")


## Pasta temporária com cópias dos arquivos de `data/economy`; `flow_text` é o texto de `flow_params.json` (nulo: o arquivo não existe).
func _economy_dir_with(flow_text: Variant) -> String:
	var dir: DirAccess = DirAccess.create_temp("lw100e")
	_temp_dirs.append(dir)
	var files: Dictionary[String, String] = {}
	for file_name: String in DirAccess.get_files_at(EconomySetup.DEFAULT_DIR):
		if file_name.ends_with(".json") and file_name != FlowParamsLoader.PARAMS_FILE:
			files[file_name] = FileAccess.get_file_as_string(EconomySetup.DEFAULT_DIR.path_join(file_name))
	if flow_text != null:
		files[FlowParamsLoader.PARAMS_FILE] = str(flow_text)
	for file_name: String in files:
		var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(file_name), FileAccess.WRITE)
		file.store_string(files[file_name])
		file.close()
	return dir.get_current_dir()
