extends GutTest
## Protótipo de compatibilidade de save: um módulo novo que omite estado vazio (como o `combat` foi) não invalida o save feito antes dele. O mundo é o do JOGO (dados reais de `data/` e
## `GameModules.register`, sem configuração no agendador, como o `SimulationHostNode`); o módulo de mentira é registrado SÓ aqui, depois dos reais. O `save_version` não muda.
## O nome de mentira era "combat" até o módulo real existir (C-2b); a prova com o real é o `test_save_compat_combat`.

const NEW_MODULE: String = "future_module"
const GAME_VERSION: String = "0.0.1-test"
const DAYS_BEFORE_SAVE: int = 2
const MINUTES_AFTER_LOAD: int = SimClock.MINUTES_PER_DAY + 100
const ENCOUNTER_MINUTES: int = 90
const FOE_ID: int = 77
const SLOT: int = 1
const HOURLY: int = 60
const HOURLY_OFFSET: int = 15

var _data: NpcLifeCheck.GameData
var _codec: JsonSaveCodec = JsonSaveCodec.new()
## O jogo anterior ao módulo (com o jogador e alguns dias), parado no momento do save: nenhum teste o avança.
var _old_game: Game
var _old_bytes: PackedByteArray
## Mundos criados pelo teste em curso, encerrados no `after_each`.
var _games: Array[Game] = []


## O módulo de mentira: sem encontro, estado vazio; com encontro, o adversário e os minutos que o agendador entregou no `tick`.
class FakeCombat:
	extends SimModule

	const KEY_FOE: String = "foe_id"
	const KEY_MINUTES: String = "minutes"

	## Cada dado que o `on_load` recebeu.
	var loaded_data: Array[Dictionary] = []
	var _encounter: Dictionary = {}

	func omits_empty_state() -> bool:
		return true

	func begin(foe_id: int) -> void:
		_encounter = {KEY_FOE: foe_id, KEY_MINUTES: 0}

	func tick(elapsed_minutes: int) -> void:
		if not _encounter.is_empty():
			_encounter[KEY_MINUTES] += elapsed_minutes

	func serialize() -> Dictionary:
		return _encounter.duplicate()

	func on_load(data: Dictionary) -> Result:
		loaded_data.append(data.duplicate())
		if data.is_empty():
			_encounter = {}
			return Result.success()
		var foe: Variant = data.get(KEY_FOE)
		var minutes: Variant = data.get(KEY_MINUTES)
		if data.size() != 2 or not (foe is int or foe is float) or not (minutes is int or minutes is float):
			return Result.failure("FAKE_INVALID_SAVE", "FakeCombat.on_load: esperado {} ou '%s' e '%s' numéricos." % [KEY_FOE, KEY_MINUTES])
		_encounter = {KEY_FOE: int(foe), KEY_MINUTES: int(minutes)}
		return Result.success()


class Game:
	extends RefCounted

	var runner: SimulationRunner
	var modules: GameModules
	var combat: FakeCombat


func before_all() -> void:
	_data = NpcLifeCheck.load_game_data()
	assert_eq(_data.problem, "")
	_old_game = _played_game(false)
	_old_bytes = _save_bytes(_old_game)
	_games.clear()


func after_each() -> void:
	for game: Game in _games:
		game.runner.finish()
	_games.clear()


func after_all() -> void:
	_old_game.runner.finish()


## Mundo do jogo ainda não iniciado (dados lidos de novo a cada mundo); `with_combat` registra o módulo de mentira depois dos reais.
func _new_game(with_combat: bool) -> Game:
	var game: Game = Game.new()
	game.runner = SimulationRunner.new(GameAppNode.DEFAULT_WORLD_SEED, GameAppNode.NEW_GAME_START_MINUTE)
	var npc_setup: NpcSetup = NpcSetup.from_dir(NpcLifeCheck.DATA_DIR, SettlementService.new(_data.settlements, _data.places), true)
	assert_true(npc_setup.result.ok, npc_setup.result.message)
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	var world_setup: WorldSetup = WorldSetup.from_dir(NpcLifeCheck.WORLD_DIR, _data.settlements, true)
	var character_setup: CharacterSetup = CharacterSetup.from_dir(CharacterSetup.DEFAULT_DIR, _data.places)
	game.modules = GameModules.register(game.runner, _data.terrain, _data.points, npc_setup, economy_setup, world_setup, character_setup)
	assert_true(game.modules.result.ok, game.modules.result.message)
	if with_combat:
		game.combat = FakeCombat.new()
		var registered: Result = game.runner.register_module(NEW_MODULE, game.combat)
		assert_true(registered.ok, registered.message)
	_games.append(game)
	return game


## Jogo novo com o jogador (nascido e com conta na economia) e `DAYS_BEFORE_SAVE` dias simulados.
func _played_game(with_combat: bool) -> Game:
	var game: Game = _new_game(with_combat)
	game.runner.start_new_game()
	var spawn: SpawnResult = game.modules.character.request_spawn()
	assert_true(spawn.result.ok, spawn.result.message)
	var opened: Result = game.modules.economy.request_open_owner(spawn.actor_id, ContractTemplateLoader.KIND_PLAYER)
	assert_true(opened.ok, opened.message)
	game.runner.run_days(DAYS_BEFORE_SAVE)
	return game


func _save_bytes(game: Game) -> PackedByteArray:
	assert_eq(game.runner.peek_capture_block(), "")
	return _codec.encode(game.runner.capture_game(), GAME_VERSION)


## Payload decodificado de novo a cada chamada: o teste pode adulterá-lo.
func _payload(bytes: PackedByteArray) -> Dictionary:
	var decoded: DecodedSave = _codec.decode(bytes)
	assert_true(decoded.result.ok, decoded.result.message)
	return decoded.payload


func _load(payload: Dictionary, with_combat: bool, configure: Callable = Callable()) -> Game:
	var game: Game = _new_game(with_combat)
	var loaded: Result = game.runner.load_game(payload, configure)
	assert_true(loaded.ok, loaded.message)
	return game


func _assert_refused(payload: Dictionary, with_combat: bool, code: String, fragment: String) -> void:
	var refused: Result = _new_game(with_combat).runner.load_game(payload)
	assert_false(refused.ok, "Devia recusar com %s." % code)
	assert_eq(refused.code, code, refused.message)
	assert_string_contains(refused.message, fragment)


func _entry(game: Game, module_name: String) -> Dictionary:
	return game.runner.scheduler.serialize()["modules"][module_name]


func _now(game: Game) -> int:
	return game.runner.world.context.clock.total_minutes()


func test_a_save_made_before_the_new_module_loads_with_it_empty() -> void:
	assert_false(_payload(_old_bytes)["world"]["modules"].has(NEW_MODULE))
	assert_false(_payload(_old_bytes)["scheduler"]["modules"].has(NEW_MODULE))
	var restored: Game = _load(_payload(_old_bytes), true)
	assert_eq(restored.runner.world.state_hash(), _old_game.runner.world.state_hash(), "Mesmo hash do jogo sem o módulo.")
	assert_eq(restored.combat.loaded_data.size(), 1)
	assert_eq(restored.combat.loaded_data[0], {}, "Sem bloco no save, o módulo recebe {}.")
	assert_eq(restored.combat.serialize(), {})
	assert_false(restored.runner.world.serialize()["modules"].has(NEW_MODULE), "Vazio, o bloco não vai para o save.")
	assert_eq(_entry(restored, NEW_MODULE), {"last_run": _now(restored), "next_due": _now(restored) + 1})
	for module_name: String in _old_game.runner.world.module_names():
		assert_eq(_entry(restored, module_name), _entry(_old_game, module_name), module_name)


func test_the_missing_entry_follows_the_frequency_and_offset_of_the_module() -> void:
	var hourly: Callable = func(scheduler: Scheduler) -> void: scheduler.configure_module(NEW_MODULE, HOURLY, 1, HOURLY_OFFSET)
	var restored: Game = _load(_payload(_old_bytes), true, hourly)
	var expected_next: int = _now(restored) + 1
	while posmod(expected_next - HOURLY_OFFSET, HOURLY) != 0:
		expected_next += 1
	assert_eq(_entry(restored, NEW_MODULE), {"last_run": _now(restored), "next_due": expected_next})


func test_both_games_walk_the_same_minutes_with_the_same_hash() -> void:
	var original: Game = _played_game(false)
	var restored: Game = _load(_payload(_save_bytes(original)), true)
	var hash_at_save: String = original.runner.world.state_hash()
	original.runner.run_steps(MINUTES_AFTER_LOAD)
	restored.runner.run_steps(MINUTES_AFTER_LOAD)
	assert_ne(original.runner.world.state_hash(), hash_at_save, "O mundo realmente andou.")
	assert_eq(restored.runner.world.state_hash(), original.runner.world.state_hash())
	var expected_names: Array[String] = original.runner.world.module_names()
	for module_name: String in expected_names:
		assert_eq(_entry(restored, module_name), _entry(original, module_name), module_name)
	expected_names.append(NEW_MODULE)
	assert_eq(restored.runner.world.module_names(), expected_names, "O módulo novo é o último.")
	assert_eq(_entry(restored, NEW_MODULE), {"last_run": _now(restored), "next_due": _now(restored) + 1})
	# Como o app: sem orçamento no agendador, ninguém é adiado e o módulo novo não tira a vez de nenhum real.
	for game: Game in [original, restored]:
		var summary: Dictionary = game.runner.scheduler.debug_summary()
		assert_eq(summary["budget_units"], Scheduler.UNLIMITED_BUDGET)
		assert_eq(summary["deferred_total"], 0)


func test_an_encounter_in_progress_survives_the_round_trip() -> void:
	var original: Game = _load(_payload(_old_bytes), true)
	var idle_hash: String = original.runner.world.state_hash()
	original.combat.begin(FOE_ID)
	assert_ne(original.runner.world.state_hash(), idle_hash, "Com dados, o bloco entra no hash.")
	original.runner.run_steps(ENCOUNTER_MINUTES)
	assert_eq(original.combat.serialize(), {"foe_id": FOE_ID, "minutes": ENCOUNTER_MINUTES})
	var restored: Game = _load(_payload(_save_bytes(original)), true)
	assert_eq(restored.combat.serialize(), original.combat.serialize())
	assert_eq(restored.runner.world.state_hash(), original.runner.world.state_hash())
	assert_eq(_entry(restored, NEW_MODULE), _entry(original, NEW_MODULE))
	original.runner.run_steps(ENCOUNTER_MINUTES)
	restored.runner.run_steps(ENCOUNTER_MINUTES)
	assert_eq(restored.combat.serialize(), {"foe_id": FOE_ID, "minutes": 2 * ENCOUNTER_MINUTES})
	assert_eq(restored.runner.world.state_hash(), original.runner.world.state_hash())


func test_data_of_the_new_module_still_has_to_be_whole() -> void:
	var original: Game = _load(_payload(_old_bytes), true)
	original.combat.begin(FOE_ID)
	original.runner.run_steps(ENCOUNTER_MINUTES)
	var bytes: PackedByteArray = _save_bytes(original)
	var without_entry: Dictionary = _payload(bytes)
	without_entry["scheduler"]["modules"].erase(NEW_MODULE)
	_assert_refused(without_entry, true, "SCHEDULER_INVALID_SAVE", NEW_MODULE)
	var bad_content: Dictionary = _payload(bytes)
	bad_content["world"]["modules"][NEW_MODULE] = {"foe_id": "x", "minutes": 0}
	_assert_refused(bad_content, true, "FAKE_INVALID_SAVE", NEW_MODULE)
	var bad_block: Dictionary = _payload(bytes)
	bad_block["world"]["modules"][NEW_MODULE] = 7
	_assert_refused(bad_block, true, "WORLD_MODULE_DATA_MISSING", NEW_MODULE)
	var bad_entry: Dictionary = _payload(_old_bytes)
	bad_entry["scheduler"]["modules"][NEW_MODULE] = 7
	_assert_refused(bad_entry, true, "SCHEDULER_INVALID_SAVE", NEW_MODULE)
	_assert_refused(_payload(bytes), false, "WORLD_UNKNOWN_MODULE", NEW_MODULE)


func test_the_old_refusals_stay() -> void:
	var no_block: Dictionary = _payload(_old_bytes)
	no_block["world"]["modules"].erase(GameModules.ECONOMY_NAME)
	_assert_refused(no_block, true, "WORLD_MODULE_DATA_MISSING", GameModules.ECONOMY_NAME)
	var no_entry: Dictionary = _payload(_old_bytes)
	no_entry["scheduler"]["modules"].erase(GameModules.NPC_NAME)
	_assert_refused(no_entry, true, "SCHEDULER_INVALID_SAVE", GameModules.NPC_NAME)
	var unknown_block: Dictionary = _payload(_old_bytes)
	unknown_block["world"]["modules"]["ghost"] = {}
	_assert_refused(unknown_block, true, "WORLD_UNKNOWN_MODULE", "ghost")
	# Uma entrada desconhecida "no lugar" da que falta: o total bate com o número de módulos e mesmo assim é recusado.
	var unknown_entry: Dictionary = _payload(_old_bytes)
	var entries: Dictionary = unknown_entry["scheduler"]["modules"]
	entries["ghost"] = {"last_run": 0, "next_due": 1}
	assert_eq(entries.size(), _old_game.runner.world.module_names().size() + 1)
	_assert_refused(unknown_entry, true, "SCHEDULER_INVALID_SAVE", "não conhece")


func test_corrupted_bytes_are_refused_by_the_codec() -> void:
	var text: String = _old_bytes.decompress_dynamic(JsonSaveCodec.MAX_UNCOMPRESSED_BYTES, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var tampered: String = text.replace("\"last_run\"", "\"last_ran\"")
	assert_true(tampered != text, "O teste precisa realmente alterar o conteúdo.")
	assert_eq(_codec.decode(tampered.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)).result.code, "SAVE_CHECKSUM_MISMATCH")
	var truncated: DecodedSave = _codec.decode(_old_bytes.slice(0, IntMath.floor_div(_old_bytes.size(), 2)))
	assert_false(truncated.result.ok)
	assert_true(truncated.result.code in ["SAVE_CORRUPT", "SAVE_CHECKSUM_MISMATCH"], truncated.result.code)
	assert_engine_error_count(1)


func test_loading_the_old_file_changes_nothing_and_the_next_save_keeps_it_as_bak1() -> void:
	var directory: DirAccess = DirAccess.create_temp("lw_save_compat")
	var folder: String = directory.get_current_dir()
	var store: SaveStore = SaveStore.new(folder, _codec)
	var saved: Result = store.save(SLOT, _old_game.runner.capture_game(), GAME_VERSION)
	assert_true(saved.ok, saved.message)
	var original: PackedByteArray = FileAccess.get_file_as_bytes(store.final_path(SLOT))
	var files: PackedStringArray = DirAccess.get_files_at(folder)
	var decoded: DecodedSave = store.load_slot(SLOT)
	assert_eq(decoded.source, "final")
	var restored: Game = _load(decoded.payload, true)
	assert_eq(DirAccess.get_files_at(folder), files, "Carregar não cria nem remove arquivo.")
	assert_true(FileAccess.get_file_as_bytes(store.final_path(SLOT)) == original, "Carregar não altera o arquivo.")
	restored.runner.run_steps(ENCOUNTER_MINUTES)
	var saved_again: Result = store.save(SLOT, restored.runner.capture_game(), GAME_VERSION)
	assert_true(saved_again.ok, saved_again.message)
	assert_true(FileAccess.get_file_as_bytes(store.backup_path(SLOT, 1)) == original, "O arquivo antigo fica intacto no .bak1.")
	assert_true(FileAccess.get_file_as_bytes(store.final_path(SLOT)) != original, "O arquivo principal é o save novo.")
	# O save novo (sem o bloco, vazio, e com a entrada do módulo no agendador) também carrega.
	var newest: Dictionary = store.load_slot(SLOT).payload
	assert_false(newest["world"]["modules"].has(NEW_MODULE))
	assert_true(newest["scheduler"]["modules"].has(NEW_MODULE))
	assert_eq(_load(newest, true).runner.world.state_hash(), restored.runner.world.state_hash())
	for file_name: String in directory.get_files():
		directory.remove(file_name)
	DirAccess.remove_absolute(folder)
