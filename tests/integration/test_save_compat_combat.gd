extends GutTest
## LW-150, tarefa C-2b: compatibilidade de save com o módulo `combat` REAL. O mundo é o do JOGO (`GameModules.register`, dados de `data/`). O jogo "de antes do combate" são os mesmos módulos reais, menos o `combat`: o `register` os monta num runner que nunca começa e eles são registrados, na ordem, num runner sem o combate.

const GAME_VERSION: String = "0.0.1-test"
const DAYS_BEFORE_SAVE: int = 2
const MINUTES_AFTER_LOAD: int = SimClock.MINUTES_PER_DAY + 100
const TARGET: String = "training_target_01"
## 2 m à frente (+X) do alvo de treino (data/combat/training_targets.json: 27700, 54200, virado para 270 graus).
const FRONT_X_M: float = 279.0
const FRONT_Z_M: float = 542.0
const SLOT: int = 1

var _data: NpcLifeCheck.GameData
var _codec: JsonSaveCodec = JsonSaveCodec.new()
## Mundos criados pelo teste em curso, encerrados no `after_each`.
var _games: Array[Game] = []


class Game:
	extends RefCounted

	var runner: SimulationRunner
	var modules: GameModules
	var actor: int


func before_all() -> void:
	_data = NpcLifeCheck.load_game_data()
	assert_eq(_data.problem, "")


func after_each() -> void:
	for game: Game in _games:
		game.runner.finish()
	_games.clear()


func _new_runner() -> Game:
	var game: Game = Game.new()
	game.runner = SimulationRunner.new(GameAppNode.DEFAULT_WORLD_SEED, GameAppNode.NEW_GAME_START_MINUTE)
	_games.append(game)
	return game


## O mundo do jogo de hoje (com o combate), ainda não iniciado.
func _full_game() -> Game:
	var game: Game = _new_runner()
	var npc_setup: NpcSetup = NpcSetup.from_dir(NpcLifeCheck.DATA_DIR, SettlementService.new(_data.settlements, _data.places), true)
	assert_true(npc_setup.result.ok, npc_setup.result.message)
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	var world_setup: WorldSetup = WorldSetup.from_dir(NpcLifeCheck.WORLD_DIR, _data.settlements, true)
	var character_setup: CharacterSetup = CharacterSetup.from_dir(CharacterSetup.DEFAULT_DIR, _data.places)
	game.modules = GameModules.register(game.runner, _data.terrain, _data.points, npc_setup, economy_setup, world_setup, character_setup)
	assert_true(game.modules.result.ok, game.modules.result.message)
	return game


func _game_without_combat() -> Game:
	var built: GameModules = _full_game().modules
	var game: Game = _new_runner()
	game.modules = built
	var parts: Dictionary[String, SimModule] = {GameModules.CHARACTER_NAME: built.character, GameModules.WORLD_NAME: built.world, GameModules.ECONOMY_NAME: built.economy, GameModules.NPC_NAME: built.npc}
	for module_name: String in parts:
		assert_true(game.runner.register_module(module_name, parts[module_name]).ok)
	game.modules.gather_skill_adapter = GatherSkillAdapter.new(game.runner.world.context.events, built.character)
	return game


## Jogo novo com o jogador nascido (origem padrão, com o kit) e com conta na economia.
func _start(game: Game) -> Game:
	game.runner.start_new_game()
	var spawn: SpawnResult = game.modules.character.request_spawn()
	assert_true(spawn.result.ok, spawn.result.message)
	assert_true(game.modules.economy.request_open_owner(spawn.actor_id, ContractTemplateLoader.KIND_PLAYER).ok)
	game.actor = spawn.actor_id
	return game


## No meio da luta: espada do kit equipada, ataque automático ligado e a especial em preparo.
func _fighting_game() -> Game:
	var game: Game = _start(_full_game())
	var character: CharacterModule = game.modules.character
	for view: ItemView in character.peek_inventory(game.actor).items:
		if view.def_id == "item_sword":
			assert_true(character.request_equip(game.actor, view.item_id).ok)
	var height: float = character.peek_character(game.actor).position.y
	assert_true(character.report_position(game.actor, Vector3(FRONT_X_M, height, FRONT_Z_M), 0.0).ok)
	# O passo entrega o `ItemEquipped`: com evento pendente não se salva.
	game.runner.step_once()
	var combat: CombatModule = game.modules.combat
	assert_true(combat.request_select_target(game.actor, TARGET).ok)
	assert_true(combat.request_set_auto_attack(game.actor, true).ok)
	var special: CombatRules.AttackResult = combat.request_use_special(game.actor)
	assert_true(special.result.ok, special.result.message)
	combat.request_advance_encounters(330)
	return game


func _saved(game: Game) -> PackedByteArray:
	assert_eq(game.runner.peek_capture_block(), "")
	return _codec.encode(game.runner.capture_game(), GAME_VERSION)


## Payload decodificado de novo a cada chamada: o teste pode adulterá-lo.
func _payload(bytes: PackedByteArray) -> Dictionary:
	var decoded: DecodedSave = _codec.decode(bytes)
	assert_true(decoded.result.ok, decoded.result.message)
	return decoded.payload


func _load(payload: Dictionary) -> Game:
	var game: Game = _full_game()
	var loaded: Result = game.runner.load_game(payload)
	assert_true(loaded.ok, loaded.message)
	return game


func _assert_refused(payload: Dictionary, code: String) -> void:
	var refused: Result = _full_game().runner.load_game(payload)
	assert_false(refused.ok, "Devia recusar com %s." % code)
	assert_eq(refused.code, code, refused.message)


func _hits(results: Array[CombatRules.AttackResult]) -> Array:
	return results.map(func(hit: CombatRules.AttackResult) -> Array: return [hit.skill_id, hit.damage, hit.target_hp])


func test_the_combat_is_registered_after_the_npc_and_a_new_game_does_not_change() -> void:
	var old: Game = _game_without_combat()
	old.runner.start_new_game()
	var game: Game = _full_game()
	game.runner.start_new_game()
	var expected: Array[String] = [GameModules.CHARACTER_NAME, GameModules.WORLD_NAME, GameModules.ECONOMY_NAME, GameModules.NPC_NAME, GameModules.COMBAT_NAME]
	assert_eq(game.runner.world.module_names(), expected)
	assert_false(game.runner.world.serialize()["modules"].has(GameModules.COMBAT_NAME))
	assert_eq(game.runner.world.state_hash(), old.runner.world.state_hash(), "Sem ID pedido nem evento publicado.")


func test_a_save_without_the_combat_loads_with_the_same_hash_and_both_walk_alike() -> void:
	var old: Game = _start(_game_without_combat())
	old.runner.run_days(DAYS_BEFORE_SAVE)
	var bytes: PackedByteArray = _saved(old)
	assert_false(_payload(bytes)["scheduler"]["modules"].has(GameModules.COMBAT_NAME), "O save é mesmo de antes do combate.")
	var restored: Game = _load(_payload(bytes))
	var hash_at_save: String = old.runner.world.state_hash()
	assert_eq(restored.runner.world.state_hash(), hash_at_save)
	assert_eq(restored.modules.combat.serialize(), {})
	old.runner.run_steps(MINUTES_AFTER_LOAD)
	restored.runner.run_steps(MINUTES_AFTER_LOAD)
	assert_ne(old.runner.world.state_hash(), hash_at_save, "O mundo realmente andou.")
	assert_eq(restored.runner.world.state_hash(), old.runner.world.state_hash())


func test_a_save_in_the_middle_of_a_fight_comes_back_identical() -> void:
	var game: Game = _fighting_game()
	var restored: Game = _load(_payload(_saved(game)))
	assert_eq(restored.modules.combat.serialize(), game.modules.combat.serialize())
	assert_eq(restored.runner.world.state_hash(), game.runner.world.state_hash())
	for _step: int in 40:
		assert_eq(_hits(restored.modules.combat.request_advance_encounters(100)), _hits(game.modules.combat.request_advance_encounters(100)))
		game.runner.step_once()
		restored.runner.step_once()
	assert_eq(restored.runner.world.state_hash(), game.runner.world.state_hash())
	assert_lt(game.modules.combat.serialize()["targets"][0]["hp"], 200, "A luta realmente seguiu.")


func test_tampered_truncated_and_invalid_combat_saves_are_refused() -> void:
	var bytes: PackedByteArray = _saved(_fighting_game())
	var text: String = bytes.decompress_dynamic(JsonSaveCodec.MAX_UNCOMPRESSED_BYTES, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var tampered: String = text.replace("\"stamina_milli\"", "\"stamina_mili\"")
	assert_true(tampered != text, "O teste precisa realmente alterar o conteúdo.")
	assert_eq(_codec.decode(tampered.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)).result.code, "SAVE_CHECKSUM_MISMATCH")
	var truncated: DecodedSave = _codec.decode(bytes.slice(0, IntMath.floor_div(bytes.size(), 2)))
	assert_true(truncated.result.code in ["SAVE_CORRUPT", "SAVE_CHECKSUM_MISMATCH"], truncated.result.code)
	assert_engine_error_count(1)
	var bad_content: Dictionary = _payload(bytes)
	bad_content["world"]["modules"][GameModules.COMBAT_NAME]["combatants"][0]["stamina_milli"] = -1
	_assert_refused(bad_content, CombatDefsLoader.CODE_INVALID)
	var bad_block: Dictionary = _payload(bytes)
	bad_block["world"]["modules"][GameModules.COMBAT_NAME] = 7
	_assert_refused(bad_block, "WORLD_MODULE_DATA_MISSING")
	var without_entry: Dictionary = _payload(bytes)
	without_entry["scheduler"]["modules"].erase(GameModules.COMBAT_NAME)
	_assert_refused(without_entry, "SCHEDULER_INVALID_SAVE")


func test_loading_an_old_file_does_not_change_it() -> void:
	var directory: DirAccess = DirAccess.create_temp("lw_save_combat")
	var folder: String = directory.get_current_dir()
	var store: SaveStore = SaveStore.new(folder, _codec)
	var saved: Result = store.save(SLOT, _start(_game_without_combat()).runner.capture_game(), GAME_VERSION)
	assert_true(saved.ok, saved.message)
	var original: PackedByteArray = FileAccess.get_file_as_bytes(store.final_path(SLOT))
	var files: PackedStringArray = DirAccess.get_files_at(folder)
	_load(store.load_slot(SLOT).payload)
	assert_eq(DirAccess.get_files_at(folder), files, "Carregar não cria nem remove arquivo.")
	assert_true(FileAccess.get_file_as_bytes(store.final_path(SLOT)) == original, "Carregar não altera o arquivo.")
	for file_name: String in directory.get_files():
		directory.remove(file_name)
	DirAccess.remove_absolute(folder)
