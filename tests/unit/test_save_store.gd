extends GutTest

const GAME_VERSION: String = "0.0.1-test"
const STEPS: Array[String] = [SaveStore.STEP_TMP_WRITTEN, SaveStore.STEP_TMP_VERIFIED, SaveStore.STEP_BACKUPS_ROTATED, SaveStore.STEP_FINAL_REPLACED]

var _dir: DirAccess
var _store: SaveStore


func before_each() -> void:
	_dir = DirAccess.create_temp("lw027")
	_store = SaveStore.new(_dir.get_current_dir(), JsonSaveCodec.new())


func after_each() -> void:
	for file_name: String in _dir.get_files():
		_dir.remove(file_name)
	DirAccess.remove_absolute(_dir.get_current_dir())


func _payload(marker: int) -> Dictionary:
	return {"world": {"marker": marker}, "scheduler": {}}


func _marker_of(decoded: DecodedSave) -> int:
	return int(decoded.payload["world"]["marker"])


func _inject_at(step: String) -> void:
	_store.fault_injector = func(done_step: String) -> bool: return done_step == step


func _corrupt(path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("lixo que não é um save")
	file.close()


func test_save_then_load_returns_the_same_payload() -> void:
	assert_true(_store.save(1, _payload(10), GAME_VERSION).ok)
	var decoded: DecodedSave = _store.load_slot(1)
	assert_true(decoded.result.ok, decoded.result.message)
	assert_eq(_marker_of(decoded), 10)
	assert_eq(decoded.source, "final")
	assert_eq(decoded.warnings.size(), 0)
	assert_false(FileAccess.file_exists(_store.final_path(1) + SaveStore.TMP_SUFFIX), "Depois de salvar não sobra .tmp.")


## Payloads que o `SaveStore.save` tem de recusar (emenda 2 do contrato 4, T5a): o `{}` de um `capture_game()` recusado e variantes sem `world` ou `scheduler`, ou de tipo errado.
func _refused_payloads() -> Dictionary:
	return {
		"vazio": {},
		"sem world": {"scheduler": {}},
		"sem scheduler": {"world": {"marker": 3}},
		"world de tipo errado": {"world": 5, "scheduler": {}},
		"scheduler de tipo errado": {"world": {}, "scheduler": [1]},
	}


func test_a_payload_without_world_and_scheduler_is_refused_before_any_file_is_written() -> void:
	var cases: Dictionary = _refused_payloads()
	for case_name: String in cases:
		var outcome: Result = _store.save(1, cases[case_name], GAME_VERSION)
		assert_false(outcome.ok, case_name)
		assert_eq(outcome.code, "SAVE_INVALID_PAYLOAD", case_name)
	assert_eq(_dir.get_files().size(), 0, "Recusado antes de escrever: nem .tmp, nem arquivo final.")
	assert_eq(_store.load_slot(1).result.code, "SAVE_SLOT_EMPTY", "O slot continua vazio.")


func test_a_refused_payload_never_turns_the_previous_good_save_into_a_backup() -> void:
	assert_true(_store.save(1, _payload(10), GAME_VERSION).ok)
	var main_bytes: PackedByteArray = FileAccess.get_file_as_bytes(_store.final_path(1))
	var files_before: PackedStringArray = _dir.get_files()
	var cases: Dictionary = _refused_payloads()
	for _round: int in SaveStore.DEFAULT_BACKUP_COUNT + 2:
		for case_name: String in cases:
			assert_eq(_store.save(1, cases[case_name], GAME_VERSION).code, "SAVE_INVALID_PAYLOAD", case_name)
	assert_eq(_dir.get_files(), files_before, "Nenhum arquivo novo: nem .tmp, nem backup girado (mais recusas que backups).")
	assert_eq(FileAccess.get_file_as_bytes(_store.final_path(1)), main_bytes, "O arquivo principal é byte a byte o mesmo.")
	assert_false(FileAccess.file_exists(_store.backup_path(1, 1)), "O save bom NÃO virou .bak1.")
	var decoded: DecodedSave = _store.load_slot(1)
	assert_true(decoded.result.ok, decoded.result.message)
	assert_eq(decoded.source, "final", "O save bom continua sendo o PRINCIPAL.")
	assert_eq(_marker_of(decoded), 10)


func test_a_refused_payload_does_not_even_promote_a_leftover_tmp_file() -> void:
	assert_true(_store.save(1, _payload(10), GAME_VERSION).ok)
	_inject_at(SaveStore.STEP_BACKUPS_ROTATED)
	assert_eq(_store.save(1, _payload(11), GAME_VERSION).code, "SAVE_INJECTED_FAILURE", "Preparo: a gravação para depois de mover o final.")
	_store.fault_injector = Callable()
	assert_false(FileAccess.file_exists(_store.final_path(1)), "Sem arquivo principal, com .tmp válido e o save antigo em .bak1.")
	var files_before: PackedStringArray = _dir.get_files()
	assert_eq(_store.save(1, {}, GAME_VERSION).code, "SAVE_INVALID_PAYLOAD")
	assert_eq(_dir.get_files(), files_before, "Recusado antes de qualquer arquivo: nem o .tmp pendente foi promovido.")
	assert_false(FileAccess.file_exists(_store.final_path(1)), "O arquivo principal não reapareceu.")


func test_failure_injected_after_each_step_never_loses_the_previous_save() -> void:
	after_each()
	for step: String in STEPS:
		_dir = DirAccess.create_temp("lw027")
		_store = SaveStore.new(_dir.get_current_dir(), JsonSaveCodec.new())
		assert_true(_store.save(0, _payload(1), GAME_VERSION).ok)
		_inject_at(step)
		var result: Result = _store.save(0, _payload(2), GAME_VERSION)
		var expected_new: bool = step == SaveStore.STEP_FINAL_REPLACED
		assert_eq(result.code, "SAVE_INJECTED_FAILURE", step)
		var decoded: DecodedSave = _store.load_slot(0)
		assert_true(decoded.result.ok, "Depois de falha em '%s' o slot precisa carregar: %s" % [step, decoded.result.message])
		var marker: int = _marker_of(decoded)
		var is_old_or_new: bool = marker == 1 or marker == 2
		assert_true(is_old_or_new, "Falha em '%s': só o save antigo ou o novo, nunca estado inventado." % step)
		if step == SaveStore.STEP_TMP_WRITTEN or step == SaveStore.STEP_TMP_VERIFIED:
			assert_eq(marker, 1, "Antes de mexer no final, o save antigo segue intacto (%s)." % step)
			assert_eq(decoded.source, "final")
		if step == SaveStore.STEP_BACKUPS_ROTATED:
			assert_eq(decoded.source, "tmp", "Sem final, usa o .tmp verificado, que é o save mais novo.")
			assert_eq(marker, 2)
		if expected_new:
			assert_eq(marker, 2)
		after_each()
	_dir = DirAccess.create_temp("lw027")


func test_next_save_after_an_interrupted_one_promotes_the_pending_file_and_keeps_history() -> void:
	assert_true(_store.save(0, _payload(1), GAME_VERSION).ok)
	_inject_at(SaveStore.STEP_BACKUPS_ROTATED)
	assert_false(_store.save(0, _payload(2), GAME_VERSION).ok)
	_store.fault_injector = Callable()
	assert_true(_store.save(0, _payload(3), GAME_VERSION).ok)
	assert_eq(_marker_of(_store.load_slot(0)), 3)
	var backup: DecodedSave = JsonSaveCodec.new().decode(FileAccess.get_file_as_bytes(_store.backup_path(0, 1)))
	assert_eq(_marker_of(backup), 2, "O save interrompido (2) foi promovido e virou o backup mais recente.")


func test_backups_rotate_and_respect_the_limit() -> void:
	for marker: int in range(1, 6):
		assert_true(_store.save(2, _payload(marker), GAME_VERSION).ok)
	var codec: JsonSaveCodec = JsonSaveCodec.new()
	assert_eq(_marker_of(codec.decode(FileAccess.get_file_as_bytes(_store.final_path(2)))), 5)
	for index: int in range(1, SaveStore.DEFAULT_BACKUP_COUNT + 1):
		assert_eq(_marker_of(codec.decode(FileAccess.get_file_as_bytes(_store.backup_path(2, index)))), 5 - index)
	assert_false(FileAccess.file_exists(_store.backup_path(2, SaveStore.DEFAULT_BACKUP_COUNT + 1)), "Nunca mais que o limite de backups.")


func test_corrupt_main_file_falls_back_to_the_latest_backup_with_a_warning() -> void:
	assert_true(_store.save(0, _payload(1), GAME_VERSION).ok)
	assert_true(_store.save(0, _payload(2), GAME_VERSION).ok)
	_corrupt(_store.final_path(0))
	var decoded: DecodedSave = _store.load_slot(0)
	assert_true(decoded.result.ok, decoded.result.message)
	assert_eq(_marker_of(decoded), 1)
	assert_eq(decoded.source, "bak1")
	assert_eq(decoded.warnings.size(), 1)
	assert_string_contains(decoded.warnings[0], "final descartado")


func test_checksum_failure_of_the_main_file_also_falls_back() -> void:
	assert_true(_store.save(0, _payload(1), GAME_VERSION).ok)
	assert_true(_store.save(0, _payload(2), GAME_VERSION).ok)
	var text: String = FileAccess.get_file_as_bytes(_store.final_path(0)).decompress_dynamic(JsonSaveCodec.MAX_UNCOMPRESSED_BYTES, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var file: FileAccess = FileAccess.open(_store.final_path(0), FileAccess.WRITE)
	file.store_buffer(text.replace("\"marker\":2", "\"marker\":9").to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	file.close()
	var decoded: DecodedSave = _store.load_slot(0)
	assert_eq(_marker_of(decoded), 1)
	assert_string_contains(decoded.warnings[0], "checksum")


func test_all_files_invalid_and_empty_slot_report_clear_errors() -> void:
	assert_eq(_store.load_slot(0).result.code, "SAVE_SLOT_EMPTY")
	assert_true(_store.save(0, _payload(1), GAME_VERSION).ok)
	_corrupt(_store.final_path(0))
	var decoded: DecodedSave = _store.load_slot(0)
	assert_eq(decoded.result.code, "SAVE_NO_VALID_FILE")
	assert_string_contains(decoded.result.message, "final descartado")


func test_list_slots_and_delete() -> void:
	assert_eq(_store.list_slots(), [] as Array[int])
	assert_true(_store.save(3, _payload(1), GAME_VERSION).ok)
	assert_true(_store.save(1, _payload(1), GAME_VERSION).ok)
	assert_true(_store.save(1, _payload(2), GAME_VERSION).ok)
	assert_eq(_store.list_slots(), [1, 3] as Array[int])
	assert_true(_store.delete(1).ok)
	assert_eq(_store.list_slots(), [3] as Array[int])
	assert_eq(_store.load_slot(1).result.code, "SAVE_SLOT_EMPTY")
	assert_true(_store.delete(1).ok, "Apagar slot vazio não é erro.")


func test_invalid_slot_and_unwritable_directory_are_reported() -> void:
	assert_eq(_store.save(-1, _payload(1), GAME_VERSION).code, "SAVE_INVALID_SLOT")
	assert_eq(_store.load_slot(-1).result.code, "SAVE_INVALID_SLOT")
	assert_eq(_store.delete(-1).code, "SAVE_INVALID_SLOT")
	var missing: SaveStore = SaveStore.new(_dir.get_current_dir().path_join("nao_existe"), JsonSaveCodec.new())
	var result: Result = missing.save(0, _payload(1), GAME_VERSION)
	assert_eq(result.code, "SAVE_WRITE_FAILED")
	assert_string_contains(result.message, "nao_existe")
	assert_eq(missing.list_slots(), [] as Array[int])


func test_store_without_backups_keeps_only_the_final_file() -> void:
	var lean: SaveStore = SaveStore.new(_dir.get_current_dir(), JsonSaveCodec.new(), 0)
	assert_true(lean.save(0, _payload(1), GAME_VERSION).ok)
	assert_true(lean.save(0, _payload(2), GAME_VERSION).ok)
	assert_eq(_marker_of(lean.load_slot(0)), 2)
	assert_false(FileAccess.file_exists(lean.backup_path(0, 1)))
