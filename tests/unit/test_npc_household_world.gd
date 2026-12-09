extends GutTest
## DEC-248 no jogo montado (economia + `npc`, 138 moradores): os parâmetros chegam ao ponto de decisão, os moradores compram e gastam a lenha, e salvar e carregar no meio não muda o resultado (não há estado novo).
## Sem os locais de produção, ninguém mais consome lenha: toda lenha destruída é a das casas. A lenha é marcada em memória: o teste não depende de a regra estar ligada nos dados.

const SEED: int = 91
const DATA_DIR: String = "res://data"
const WORLD_DIR: String = "res://data/world"
## O dia de compra é o mesmo para todos os moradores ("dia de feira"): com 2 por semana é o dia 3 (e o 6) de cada semana. O mundo novo começa no dia 3 para os 2 dias da prova terem a compra (dia 3) e o gasto (dia 4).
const START_DAY: int = 3
const SAVE_AT: int = 2000
const END_AT: int = 2880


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


## O mundo montado como no jogo (economia antes do `npc`), no mesmo ciclo do jogo (`SimulationRunner`), com a regra ligada pelos parâmetros: [runner, economia].
func _game() -> Array:
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(economy_setup.result.ok, economy_setup.result.message)
	for good: GoodDef in economy_setup.definitions.goods:
		good.household_use = good.id == "wood"
	economy_setup.definitions.production_sites.clear()
	economy_setup.definitions.service_posts.clear()
	var npc_setup: NpcSetup = NpcSetup.from_dir(DATA_DIR, _places())
	assert_true(npc_setup.result.ok, npc_setup.result.message)
	npc_setup.definitions.params.household_units_per_week = 2
	npc_setup.definitions.params.household_reserve_days = 2
	var economy: EconomyModule = EconomyModule.new(false, economy_setup.definitions)
	var runner: SimulationRunner = SimulationRunner.new(SEED, START_DAY * SimClock.MINUTES_PER_DAY)
	assert_true(runner.register_module("economy", economy).ok)
	assert_true(runner.register_module("npc", NpcModule.new(npc_setup.need_defs, npc_setup.routine, npc_setup.definitions, economy)).ok)
	return [runner, economy]


func _burned_wood(economy: EconomyModule) -> int:
	for row: Dictionary in economy.peek_goods_conservation().rows:
		if row["good_id"] == "wood":
			return int(row["destroyed"])
	return 0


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
