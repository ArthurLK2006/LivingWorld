extends GutTest
## LW-148 T5a, emenda 2 do contrato 4: a TRAVA DE SALVAR. O jogo se recusa a salvar um estado inconsistente: `can_capture_game()` exige também `world.validate()` vazio; `peek_capture_block()` devolve o primeiro
## motivo e é vazio SE E SOMENTE SE pode salvar; `capture_game()` recusa (`push_error` e `{}`); o `SaveStore.save` recusa o `{}`; o salvar rápido (F5) mostra a FRASE FIXA e NÃO escreve arquivo (nem .tmp, nem
## backup girado). Vale para o runner do jogo novo, o carregado e o montado à mão, sem registrar nada. A falha de integridade real da economia só nasce na T2b: aqui um módulo falso (`FakeModule`) faz o
## `validate()` acusar um problema; no jogo REAL (sem como plantar um módulo falso) o problema vem do núcleo (o contador de IDs fora da faixa). Sem janela.

const GAME_VERSION: String = "0.0.1-test"
const WORLD_SEED: int = 21
const SLOT: int = 3
const STEPS: int = 20
const REAL_GAME_STEPS: int = 60
const MEASURE_ROUNDS: int = 20
## Mais recusas do que backups (`SaveStore.DEFAULT_BACKUP_COUNT` = 3): nenhuma delas pode empurrar o save bom para fora da rotação.
const REFUSALS_BEYOND_BACKUPS: int = 5
## O problema que o módulo falso acusa: imita a falha de integridade da forja (dono, item e bem), com o detalhe técnico que o jogador NUNCA pode ver.
const FAULT: String = "falha de integridade de teste: dono 7, item 42, bem 'forged'"
const FIXED_PHRASE: String = "O jogo encontrou uma falha de integridade e não pode ser salvo agora; reabra o jogo e carregue o último salvamento."


## Runner montado à mão: o núcleo e um módulo falso cujo `validate()` devolve o que o teste puser em `fault.problems`.
class Rig:
	var runner: SimulationRunner
	var fault: FakeModule


var _log: Array[String] = []
var _runners: Array[SimulationRunner] = []
var _dir: DirAccess
var _host: SimulationHostNode
var _app: GameAppNode


func before_each() -> void:
	_dir = DirAccess.create_temp("lw148t5a")
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.dev_save_directory = _dir.get_current_dir()


func after_each() -> void:
	_app.free()
	if _host.runner != null and not _runners.has(_host.runner):
		_host.runner.finish()
	for runner: SimulationRunner in _runners:
		runner.finish()
	_runners.clear()
	_host.free()
	for file_name: String in _dir.get_files():
		_dir.remove(file_name)
	DirAccess.remove_absolute(_dir.get_current_dir())


## Runner montado à mão com o módulo falso; iniciado como jogo NOVO, a menos que `started` seja falso (para o `load_game` ou para o "jogo não iniciado").
func _rig(started: bool = true) -> Rig:
	var rig: Rig = Rig.new()
	rig.runner = SimulationRunner.new(WORLD_SEED)
	rig.fault = FakeModule.new("fault", _log)
	assert_true(rig.runner.register_module("fault", rig.fault).ok)
	if started:
		rig.runner.start_new_game()
	_runners.append(rig.runner)
	return rig


func _event(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _store() -> SaveStore:
	return SaveStore.new(_dir.get_current_dir(), JsonSaveCodec.new())


## O arquivo principal do slot de teste do salvar rápido.
func _quick_file() -> String:
	return _store().final_path(DevQuickSave.DEV_SLOT)


func _assert_mirror(runner: SimulationRunner, label: String) -> void:
	assert_eq(runner.can_capture_game(), runner.peek_capture_block().is_empty(), "%s: pode salvar SE E SOMENTE SE não há motivo." % label)


## Corrompe o contador de IDs do núcleo (fora da faixa): o `world.validate()` do jogo REAL passa a acusar `[core] IdGenerator...`. Devolve o valor que ele tinha.
func _corrupt_ids(runner: SimulationRunner) -> int:
	var ids: IdGenerator = runner.world.context.ids
	var healthy_value: int = int(ids.get("_next_id"))
	ids.set("_next_id", IdGenerator.FIRST_ID - 1)
	return healthy_value


func test_a_healthy_hand_built_runner_can_be_captured() -> void:
	var rig: Rig = _rig()
	rig.runner.run_steps(STEPS)
	assert_true(rig.runner.can_capture_game())
	assert_eq(rig.runner.peek_capture_block(), "", "Sem motivo para recusar.")
	var payload: Dictionary = rig.runner.capture_game()
	assert_true(payload.has("world") and payload.has("scheduler"), "Pode salvar: o payload tem o mundo e o agendador.")


func test_a_module_problem_blocks_the_save_and_the_capture_is_refused_until_it_goes_away() -> void:
	var rig: Rig = _rig()
	rig.runner.run_steps(STEPS)
	rig.fault.problems.append(FAULT)
	assert_false(rig.runner.can_capture_game(), "O validate() acusa o problema: não pode salvar.")
	var block: String = rig.runner.peek_capture_block()
	assert_true(block.begins_with("[fault] "), "O motivo diz de que módulo vem: %s" % block)
	assert_true(block.contains(FAULT), "O motivo é o primeiro problema do validate(): %s" % block)
	assert_eq(rig.runner.capture_game(), {}, "Recusa: devolve {} (o SaveStore a recusa também).")
	assert_push_error(FAULT)
	rig.fault.problems.clear()
	assert_true(rig.runner.can_capture_game(), "Sem o problema, pode salvar de novo.")
	assert_eq(rig.runner.peek_capture_block(), "")
	assert_true(rig.runner.capture_game().has("world"))


func test_not_started_and_pending_events_are_their_own_reasons_and_come_before_the_validate() -> void:
	var never_started: Rig = _rig(false)
	assert_false(never_started.runner.can_capture_game())
	assert_eq(never_started.runner.peek_capture_block(), SimulationRunner.BLOCK_NOT_STARTED)
	assert_eq(never_started.runner.capture_game(), {}, "Sem jogo iniciado a captura é recusada (e não quebra).")
	assert_push_error("não foi iniciado")
	var rig: Rig = _rig()
	rig.runner.world.context.events.publish(TestEvent.new("TestPinged"))
	assert_eq(rig.runner.peek_capture_block(), SimulationRunner.BLOCK_EVENTS_PENDING)
	assert_eq(rig.runner.capture_game(), {}, "Com evento na fila a captura é recusada.")
	assert_push_error("fila de eventos")
	rig.fault.problems.append(FAULT)
	assert_eq(rig.runner.peek_capture_block(), SimulationRunner.BLOCK_EVENTS_PENDING, "A fila vem antes do validate() na ordem dos motivos.")
	rig.runner.world.context.events.dispatch()
	assert_true(rig.runner.peek_capture_block().contains(FAULT), "Fila vazia: sobra o problema do módulo.")


func test_can_capture_game_is_true_if_and_only_if_the_block_is_empty_in_every_state() -> void:
	var rig: Rig = _rig(false)
	_assert_mirror(rig.runner, "não iniciado")
	rig.runner.start_new_game()
	_assert_mirror(rig.runner, "íntegro")
	assert_true(rig.runner.can_capture_game())
	rig.runner.world.context.events.publish(TestEvent.new("TestPinged"))
	_assert_mirror(rig.runner, "fila pendente")
	assert_false(rig.runner.can_capture_game())
	rig.runner.world.context.events.dispatch()
	rig.fault.problems.append(FAULT)
	_assert_mirror(rig.runner, "problema do módulo")
	assert_false(rig.runner.can_capture_game())
	rig.fault.problems.clear()
	_assert_mirror(rig.runner, "íntegro de novo")
	assert_true(rig.runner.can_capture_game())


func test_a_clean_load_removes_the_block_and_a_new_fault_after_the_load_blocks_again() -> void:
	var original: Rig = _rig()
	original.runner.run_steps(STEPS)
	var payload: Dictionary = original.runner.capture_game()
	assert_false(payload.is_empty())
	original.fault.problems.append(FAULT)
	assert_false(original.runner.can_capture_game(), "O mundo vivo está com a falha.")
	var loaded: Rig = _rig(false)
	var outcome: Result = loaded.runner.load_game(payload)
	assert_true(outcome.ok, outcome.message)
	assert_true(loaded.runner.can_capture_game(), "A falha não foi salva: depois de uma carga limpa a trava some.")
	assert_eq(loaded.runner.peek_capture_block(), "")
	loaded.fault.problems.append(FAULT)
	assert_false(loaded.runner.can_capture_game(), "Uma NOVA falha depois da carga volta a travar o runner carregado.")
	assert_true(loaded.runner.peek_capture_block().contains(FAULT))
	assert_eq(loaded.runner.capture_game(), {})
	assert_push_error(FAULT)
	loaded.fault.problems.clear()
	assert_true(loaded.runner.can_capture_game())


func test_a_refused_capture_never_reaches_the_disk_and_the_good_save_stays_the_main_file() -> void:
	var store: SaveStore = _store()
	var rig: Rig = _rig()
	rig.runner.run_steps(STEPS)
	var hash_at_save: String = rig.runner.world.state_hash()
	assert_true(store.save(SLOT, rig.runner.capture_game(), GAME_VERSION).ok)
	var main_bytes: PackedByteArray = FileAccess.get_file_as_bytes(store.final_path(SLOT))
	var files_before: PackedStringArray = _dir.get_files()
	rig.runner.run_steps(STEPS)
	rig.fault.problems.append(FAULT)
	for _attempt: int in REFUSALS_BEYOND_BACKUPS:
		var outcome: Result = store.save(SLOT, rig.runner.capture_game(), GAME_VERSION)
		assert_push_error(FAULT)
		assert_eq(outcome.code, "SAVE_INVALID_PAYLOAD", "O {} da captura recusada nunca vira arquivo válido.")
	assert_eq(_dir.get_files(), files_before, "Nenhum arquivo novo: nem .tmp, nem backup girado.")
	assert_eq(FileAccess.get_file_as_bytes(store.final_path(SLOT)), main_bytes, "O arquivo principal é byte a byte o mesmo.")
	assert_false(FileAccess.file_exists(store.backup_path(SLOT, 1)), "O save bom NÃO virou .bak1.")
	var decoded: DecodedSave = store.load_slot(SLOT)
	assert_true(decoded.result.ok, decoded.result.message)
	assert_eq(decoded.source, "final", "O último save íntegro continua sendo o principal.")
	var reloaded: Rig = _rig(false)
	assert_true(reloaded.runner.load_game(decoded.payload).ok)
	assert_eq(reloaded.runner.world.state_hash(), hash_at_save, "Carregar o último save íntegro devolve o mundo de antes da falha.")


func test_f5_with_the_lock_posts_the_fixed_phrase_writes_no_file_and_keeps_the_good_save() -> void:
	var rig: Rig = _rig()
	rig.runner.run_steps(STEPS)
	_host.runner = rig.runner
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_SAVE), true))
	assert_eq(_app.take_dev_notice(), {"key": DevQuickSave.KEY_SAVED, "values": {}}, "Íntegro: o F5 salva.")
	var main_bytes: PackedByteArray = FileAccess.get_file_as_bytes(_quick_file())
	var files_before: PackedStringArray = _dir.get_files()
	rig.runner.run_steps(STEPS)
	rig.fault.problems.append(FAULT)
	for _attempt: int in REFUSALS_BEYOND_BACKUPS:
		assert_true(_app.handle_dev_key(_event(InputActions.QUICK_SAVE), true), "A tecla é consumida mesmo recusada.")
		assert_push_error(FAULT)
		assert_eq(_app.take_dev_notice(), {"key": DevQuickSave.KEY_BLOCKED_INTEGRITY, "values": {}}, "O aviso é a FRASE FIXA, sem valores: o detalhe técnico vai só para o log.")
	assert_eq(_dir.get_files(), files_before, "NENHUM arquivo escrito: nem .tmp, nem backup girado.")
	assert_eq(FileAccess.get_file_as_bytes(_quick_file()), main_bytes, "O save íntegro anterior continua o arquivo principal, byte a byte.")
	assert_false(FileAccess.file_exists(_store().backup_path(DevQuickSave.DEV_SLOT, 1)), "O save bom NÃO virou .bak1.")
	rig.fault.problems.clear()
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_SAVE), true))
	assert_eq(_app.take_dev_notice()["key"], DevQuickSave.KEY_SAVED, "Sem o problema, o F5 volta a salvar.")
	assert_true(FileAccess.file_exists(_store().backup_path(DevQuickSave.DEV_SLOT, 1)), "Agora sim o save anterior vira .bak1.")


func test_the_quick_save_gives_a_distinct_code_for_each_kind_of_block_and_no_detail_to_the_player() -> void:
	var service: DevQuickSave = DevQuickSave.new(_dir.get_current_dir(), GAME_VERSION)
	assert_eq(service.save(_rig(false).runner).code, DevQuickSave.CODE_NOT_READY, "Jogo não iniciado: a mensagem de sempre.")
	var rig: Rig = _rig()
	rig.runner.world.context.events.publish(TestEvent.new("TestPinged"))
	rig.fault.problems.append(FAULT)
	assert_eq(service.save(rig.runner).code, DevQuickSave.CODE_NOT_READY, "Fila pendente (que vem antes do validate): a mensagem de sempre, sem push_error.")
	rig.runner.world.context.events.dispatch()
	var outcome: Result = service.save(rig.runner)
	assert_push_error(FAULT)
	assert_false(outcome.ok)
	assert_eq(outcome.code, DevQuickSave.CODE_BLOCKED_INTEGRITY)
	assert_false(outcome.message.contains("item 42"), "O resultado não carrega o detalhe técnico do dono, do item e do bem.")
	assert_eq(_dir.get_files().size(), 0, "Nada foi gravado em nenhum dos três casos.")


func test_the_fixed_phrase_lives_in_the_text_catalog_without_technical_detail() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(DevQuickSave.KEY_BLOCKED_INTEGRITY, "ui.save.blocked_integrity")
	assert_true(loaded.texts.has_key(DevQuickSave.KEY_BLOCKED_INTEGRITY), "Falta a chave em data/text/pt_br.json.")
	assert_eq(loaded.texts.get_text(DevQuickSave.KEY_BLOCKED_INTEGRITY), FIXED_PHRASE)
	assert_false(FIXED_PHRASE.contains("{"), "A frase é fixa: sem marcador de valor para o detalhe técnico.")


func test_the_real_game_saves_when_healthy_is_blocked_by_a_core_problem_and_blocks_again_after_a_load() -> void:
	_app.start_default_game(_host)
	assert_not_null(_host.npc, "É o jogo de verdade, com os módulos.")
	var fresh: SimulationRunner = _host.runner
	var fresh_ms: float = _measure_validate_ms(fresh)
	_host.runner.run_steps(REAL_GAME_STEPS)
	var after_steps_ms: float = _measure_validate_ms(fresh)
	var peek_ms: float = _measure_peek_ms(fresh)
	print("MEDIDA T5a: world.validate() no jogo real recem-iniciado = %.3f ms; depois de %d passos = %.3f ms; peek_capture_block() = %.3f ms (media de %d chamadas)." % [fresh_ms, REAL_GAME_STEPS, after_steps_ms, peek_ms, MEASURE_ROUNDS])
	assert_eq(fresh.world.validate().size(), 0, "O jogo real recém-andado é íntegro.")
	assert_true(fresh.can_capture_game(), "O jogo real íntegro continua podendo salvar.")
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_SAVE), true))
	assert_eq(_app.take_dev_notice()["key"], DevQuickSave.KEY_SAVED)
	var files_before: PackedStringArray = _dir.get_files()
	_corrupt_ids(fresh)
	assert_false(fresh.can_capture_game(), "Jogo NOVO real com o núcleo inconsistente: trava.")
	assert_true(fresh.peek_capture_block().begins_with("[core] "), fresh.peek_capture_block())
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_SAVE), true))
	assert_push_error("IdGenerator")
	assert_eq(_app.take_dev_notice(), {"key": DevQuickSave.KEY_BLOCKED_INTEGRITY, "values": {}})
	assert_eq(_dir.get_files(), files_before, "A trava do jogo real não escreve arquivo.")
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_LOAD), true))
	assert_eq(_app.take_dev_notice()["key"], DevQuickSave.KEY_LOADED, "O último save íntegro carrega.")
	assert_ne(_host.runner, fresh, "O host usa o runner CARREGADO.")
	assert_true(_host.runner.can_capture_game(), "Depois da carga limpa a falha some junto com o mundo antigo.")
	_corrupt_ids(_host.runner)
	assert_false(_host.runner.can_capture_game(), "Uma NOVA falha depois da carga volta a travar o runner carregado do jogo real.")
	assert_eq(_host.runner.capture_game(), {})
	assert_push_error("IdGenerator")


## Média, em milissegundos, de `MEASURE_ROUNDS` chamadas de `world.validate()`.
func _measure_validate_ms(runner: SimulationRunner) -> float:
	var started_usec: int = Time.get_ticks_usec()
	for _round: int in MEASURE_ROUNDS:
		runner.world.validate()
	return float(Time.get_ticks_usec() - started_usec) / 1000.0 / MEASURE_ROUNDS


func _measure_peek_ms(runner: SimulationRunner) -> float:
	var started_usec: int = Time.get_ticks_usec()
	for _round: int in MEASURE_ROUNDS:
		runner.peek_capture_block()
	return float(Time.get_ticks_usec() - started_usec) / 1000.0 / MEASURE_ROUNDS
