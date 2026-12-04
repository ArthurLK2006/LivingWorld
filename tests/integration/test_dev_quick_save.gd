extends GutTest
## LW-176a: salvar e carregar RÁPIDO de desenvolvimento (`DevQuickSave` sobre o `SaveStore`, com `SimulationHostNode.load_game`), sem janela e em pastas temporárias: ida e volta com o
## mesmo hash; falhas claras (sem arquivo, byte trocado, truncado, versão nova, estado inválido) que deixam o jogo vivo INTOCADO; nada gravado quando o jogo não pode ser salvo; o save
## anterior fica como backup; a pasta e o slot dos salvamentos normais não são tocados; o formato do save não muda; F5 e F9 só agem em build de desenvolvimento.

const GAME_VERSION: String = "0.0.1-test"
const WORLD_SEED: int = 11
const STEPS_BEFORE_SAVE: int = 30
const STEPS_AFTER_SAVE: int = 45
const NORMAL_SLOT: int = 1


## Módulo de teste que guarda se o mundo dono dele foi finalizado (`teardown`): prova que o runner ANTIGO só é finalizado quando o novo carregou.
class TeardownProbe extends WalkerModule:
	var was_torn_down: bool = false


	func teardown() -> void:
		was_torn_down = true
		super.teardown()


var _dev_dir: DirAccess
var _normal_dir: DirAccess
var _service: DevQuickSave
var _host: SimulationHostNode


func before_each() -> void:
	_dev_dir = DirAccess.create_temp("lw176a_dev")
	_normal_dir = DirAccess.create_temp("lw176a_normal")
	_service = DevQuickSave.new(_dev_dir.get_current_dir(), GAME_VERSION)
	_host = SimulationHostNode.new()
	_host.start_new_game(WORLD_SEED)
	_host.runner.run_steps(STEPS_BEFORE_SAVE)


func after_each() -> void:
	_host.runner.finish()
	_host.free()
	for dir: DirAccess in [_dev_dir, _normal_dir]:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())


func _hash() -> String:
	return _host.runner.world.state_hash()


func _dev_file() -> String:
	return SaveStore.new(_dev_dir.get_current_dir(), JsonSaveCodec.new()).final_path(DevQuickSave.DEV_SLOT)


func _write(path: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _action_event(action: StringName, is_pressed: bool = true) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = is_pressed
	return event


## Hash do mundo que um save decodificado devolve ao ser carregado num runner novo.
func _hash_of(decoded: DecodedSave) -> String:
	var runner: SimulationRunner = SimulationRunner.new(WORLD_SEED)
	var loaded: Result = runner.load_game(decoded.payload)
	assert_true(loaded.ok, loaded.message)
	var world_hash: String = runner.world.state_hash()
	runner.finish()
	return world_hash


## Carrega pelo host e confere que FALHOU com a mensagem dizendo onde, e que o jogo vivo ficou INTOCADO (mesmo runner e mesmo hash). Devolve o resultado.
func _assert_load_refused(case_name: String) -> Result:
	var runner_before: SimulationRunner = _host.runner
	var hash_before: String = _hash()
	var outcome: Result = _service.load(_host.load_game)
	assert_false(outcome.ok, "%s: o carregamento tinha de falhar." % case_name)
	assert_true(outcome.message.contains(_dev_dir.get_current_dir()), "%s: a mensagem tem de dizer ONDE (a pasta): %s" % [case_name, outcome.message])
	assert_same(_host.runner, runner_before, "%s: o runner vivo não pode ser trocado." % case_name)
	assert_eq(_hash(), hash_before, "%s: o mundo vivo tem de ficar intocado." % case_name)
	return outcome


func test_save_then_load_brings_back_the_same_world_hash() -> void:
	var saved_hash: String = _hash()
	var saved: Result = _service.save(_host.runner)
	assert_true(saved.ok, saved.message)
	_host.runner.run_steps(STEPS_AFTER_SAVE)
	assert_ne(_hash(), saved_hash, "O mundo andou depois do salvamento.")
	var runner_before: SimulationRunner = _host.runner
	var loaded: Result = _service.load(_host.load_game)
	assert_true(loaded.ok, loaded.message)
	assert_ne(_host.runner, runner_before, "O host passou a usar o runner novo.")
	assert_eq(_hash(), saved_hash, "Carregado, o mundo tem o hash do momento em que foi salvo.")
	_host.runner.run_steps(STEPS_AFTER_SAVE)
	assert_eq(_host.runner.world.validate().size(), 0, "O mundo carregado segue andando sem problemas.")


func test_loading_without_a_file_fails_clearly_and_keeps_the_running_world() -> void:
	var outcome: Result = _assert_load_refused("sem arquivo")
	assert_eq(outcome.code, "SAVE_SLOT_EMPTY")


func test_a_changed_byte_is_refused_by_the_checksum_and_the_world_survives() -> void:
	assert_true(_service.save(_host.runner).ok)
	var text: PackedByteArray = FileAccess.get_file_as_bytes(_dev_file()).decompress_dynamic(JsonSaveCodec.MAX_UNCOMPRESSED_BYTES, FileAccess.COMPRESSION_GZIP)
	var middle: int = text.size() >> 1
	text[middle] = text[middle] ^ 0x01
	_write(_dev_file(), text.compress(FileAccess.COMPRESSION_GZIP))
	var outcome: Result = _assert_load_refused("um byte trocado")
	assert_eq(outcome.code, "SAVE_NO_VALID_FILE", "Nenhum arquivo do slot é válido.")
	assert_true(outcome.message.contains("checksum"), "A mensagem diz o que falhou: %s" % outcome.message)


func test_a_truncated_file_is_refused_and_the_world_survives() -> void:
	assert_true(_service.save(_host.runner).ok)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(_dev_file())
	_write(_dev_file(), bytes.slice(0, bytes.size() >> 1))
	var outcome: Result = _assert_load_refused("arquivo truncado")
	assert_eq(outcome.code, "SAVE_NO_VALID_FILE")
	assert_engine_error_count(1) # o Godot registra a descompressão que falhou, como no teste do codec


func test_a_newer_version_and_a_foreign_file_are_refused_and_the_world_survives() -> void:
	_write(_dev_file(), JsonSaveCodec.new().encode_with_version(_host.runner.capture_game(), GAME_VERSION, JsonSaveCodec.CURRENT_SAVE_VERSION + 1))
	var newer: Result = _assert_load_refused("versão nova demais")
	assert_true(newer.message.contains("mais nova"), "A mensagem diz o que falhou: %s" % newer.message)
	_write(_dev_file(), "isto não é um save".to_utf8_buffer())
	var foreign: Result = _assert_load_refused("arquivo estranho")
	assert_eq(foreign.code, "SAVE_NO_VALID_FILE")


func test_a_valid_file_with_an_invalid_state_is_refused_and_the_world_survives() -> void:
	# O `SaveStore.save` já não grava payload sem `world` (trava de salvar, T5a): o arquivo válido com estado inválido é montado direto pelo codec, no caminho do slot.
	var bytes: PackedByteArray = JsonSaveCodec.new().encode({"scheduler": {}}, GAME_VERSION)
	assert_true(JsonSaveCodec.new().decode(bytes).result.ok, "O arquivo em si é válido; o que está dentro dele não é.")
	_write(_dev_file(), bytes)
	var outcome: Result = _assert_load_refused("estado inválido")
	assert_eq(outcome.code, "LOAD_INVALID_PAYLOAD")


func test_a_damaged_main_file_is_not_replaced_silently_by_an_older_backup() -> void:
	assert_true(_service.save(_host.runner).ok)
	_host.runner.run_steps(STEPS_AFTER_SAVE)
	assert_true(_service.save(_host.runner).ok)
	_write(_dev_file(), "arquivo principal estragado".to_utf8_buffer())
	var outcome: Result = _assert_load_refused("principal estragado, backup bom")
	assert_eq(outcome.code, DevQuickSave.CODE_NOT_FINAL)
	assert_true(outcome.message.contains("bak1"), "A mensagem diz que só o backup é válido: %s" % outcome.message)


func test_only_a_recovery_tmp_file_is_not_used_by_the_quick_load() -> void:
	assert_true(_service.save(_host.runner).ok)
	var final_path: String = _dev_file()
	assert_eq(DirAccess.rename_absolute(final_path, final_path + SaveStore.TMP_SUFFIX), OK, "Só o .tmp fica no slot (uma gravação interrompida).")
	var outcome: Result = _assert_load_refused("só o .tmp válido")
	assert_eq(outcome.code, DevQuickSave.CODE_NOT_FINAL)
	assert_true(outcome.message.contains("tmp"), "A mensagem diz que só o arquivo de recuperação tmp é válido: %s" % outcome.message)
	assert_false(outcome.message.contains("()"), "Sem parênteses vazios na mensagem: %s" % outcome.message)


func test_the_old_runner_is_finished_only_after_the_new_one_loaded() -> void:
	var payload: Dictionary = _host.runner.capture_game()
	_host.runner.finish()
	var old_runner: SimulationRunner = SimulationRunner.new(WORLD_SEED)
	var probe: TeardownProbe = TeardownProbe.new()
	assert_true(old_runner.register_module("probe", probe).ok)
	old_runner.start_new_game()
	_host.runner = old_runner
	assert_false(_host.load_game({"scheduler": {}}).ok, "Carga recusada.")
	assert_same(_host.runner, old_runner)
	assert_false(probe.was_torn_down, "Carga recusada: o runner antigo segue vivo, sem `finish()`.")
	assert_true(_host.load_game(payload).ok)
	assert_ne(_host.runner, old_runner, "O host passou a usar o runner novo.")
	assert_true(probe.was_torn_down, "Carga aceita: o runner antigo foi finalizado (`finish()`).")


func test_a_save_is_refused_and_writes_nothing_while_events_are_pending() -> void:
	_host.runner.world.context.events.publish(TestEvent.new("TestPinged"))
	var outcome: Result = _service.save(_host.runner)
	assert_false(outcome.ok)
	assert_eq(outcome.code, DevQuickSave.CODE_NOT_READY)
	assert_eq(_dev_dir.get_files().size(), 0, "Nada foi gravado.")
	var never_started: SimulationRunner = SimulationRunner.new(WORLD_SEED)
	assert_eq(_service.save(never_started).code, DevQuickSave.CODE_NOT_READY, "Sem jogo iniciado também não salva.")
	assert_eq(_service.save(null).code, DevQuickSave.CODE_NOT_READY)
	never_started.finish()
	assert_eq(_dev_dir.get_files().size(), 0, "Nada foi gravado.")


func test_a_second_save_keeps_the_first_one_as_a_backup() -> void:
	var first_hash: String = _hash()
	assert_true(_service.save(_host.runner).ok)
	_host.runner.run_steps(STEPS_AFTER_SAVE)
	var second_hash: String = _hash()
	assert_ne(first_hash, second_hash)
	assert_true(_service.save(_host.runner).ok)
	var store: SaveStore = SaveStore.new(_dev_dir.get_current_dir(), JsonSaveCodec.new())
	var codec: JsonSaveCodec = JsonSaveCodec.new()
	var backup: DecodedSave = codec.decode(FileAccess.get_file_as_bytes(store.backup_path(DevQuickSave.DEV_SLOT, 1)))
	assert_true(backup.result.ok, "O save anterior ficou como .bak1: %s" % backup.result.message)
	assert_eq(_hash_of(backup), first_hash)
	var latest: DecodedSave = codec.decode(FileAccess.get_file_as_bytes(store.final_path(DevQuickSave.DEV_SLOT)))
	assert_eq(_hash_of(latest), second_hash)


func test_the_quick_save_never_touches_the_normal_saves() -> void:
	var codec: JsonSaveCodec = JsonSaveCodec.new()
	var normal: SaveStore = SaveStore.new(_normal_dir.get_current_dir(), codec)
	assert_true(normal.save(NORMAL_SLOT, _host.runner.capture_game(), GAME_VERSION).ok)
	var normal_path: String = normal.final_path(NORMAL_SLOT)
	var normal_bytes: PackedByteArray = FileAccess.get_file_as_bytes(normal_path)
	var normal_files: PackedStringArray = _normal_dir.get_files()
	_host.runner.run_steps(STEPS_AFTER_SAVE)
	# Pasta própria: o serviço nem sabe onde ficam os salvamentos normais.
	assert_true(_service.save(_host.runner).ok)
	assert_true(_service.save(_host.runner).ok)
	assert_true(_service.load(_host.load_game).ok)
	assert_eq(FileAccess.get_file_as_bytes(normal_path), normal_bytes, "O salvamento normal continua byte a byte igual.")
	assert_eq(_normal_dir.get_files(), normal_files)
	# Número de slot próprio: mesmo apontado para a pasta dos normais, o slot 1 não é tocado.
	var shared: DevQuickSave = DevQuickSave.new(_normal_dir.get_current_dir(), GAME_VERSION)
	assert_true(shared.save(_host.runner).ok)
	assert_eq(FileAccess.get_file_as_bytes(normal_path), normal_bytes, "Na mesma pasta, o slot normal continua intacto.")
	assert_ne(DevQuickSave.DEV_SLOT, NORMAL_SLOT)
	for file_name: String in _normal_dir.get_files():
		assert_true(file_name == normal_path.get_file() or file_name.begins_with("%s%d" % [SaveStore.FILE_PREFIX, DevQuickSave.DEV_SLOT]), "Arquivo inesperado na pasta dos normais: %s" % file_name)


func test_the_file_keeps_the_current_save_format() -> void:
	assert_true(_service.save(_host.runner).ok)
	var decoded: DecodedSave = JsonSaveCodec.new().decode(FileAccess.get_file_as_bytes(_dev_file()))
	assert_true(decoded.result.ok, decoded.result.message)
	assert_eq(decoded.save_version, 2, "O formato do save não mudou: save_version 2.")
	assert_eq(decoded.save_version, JsonSaveCodec.CURRENT_SAVE_VERSION)
	assert_eq(decoded.game_version, GAME_VERSION)
	assert_eq(decoded.payload.size(), 2, "O conteúdo é o do jogo: só o mundo e o agendador.")
	assert_true(decoded.payload.has("world") and decoded.payload.has("scheduler"))


func test_the_quick_keys_are_f5_and_f9_and_only_a_development_build_acts_on_them() -> void:
	var expected_keys: Dictionary[StringName, Key] = {InputActions.QUICK_SAVE: KEY_F5, InputActions.QUICK_LOAD: KEY_F9}
	var expected_requests: Dictionary[StringName, DevQuickSave.Request] = {InputActions.QUICK_SAVE: DevQuickSave.Request.SAVE, InputActions.QUICK_LOAD: DevQuickSave.Request.LOAD}
	for action: StringName in expected_keys:
		assert_true(InputMap.has_action(action), "A ação '%s' não existe no InputMap." % action)
		var key_event: InputEventKey = InputMap.action_get_events(action)[0] as InputEventKey
		assert_eq(key_event.physical_keycode, expected_keys[action], "Tecla errada em '%s'." % action)
		assert_eq(DevQuickSave.request_for(_action_event(action), true), expected_requests[action], "Em desenvolvimento a ação '%s' age." % action)
		assert_eq(DevQuickSave.request_for(_action_event(action), false), DevQuickSave.Request.NONE, "Em release a tecla não faz nada.")
		assert_eq(DevQuickSave.request_for(_action_event(action, false), true), DevQuickSave.Request.NONE, "Soltar a tecla não conta.")
	assert_eq(DevQuickSave.request_for(_action_event(InputActions.PAUSE), true), DevQuickSave.Request.NONE, "Outra ação não pede nada.")
