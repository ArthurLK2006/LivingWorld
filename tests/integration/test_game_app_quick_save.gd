extends GutTest
## LW-176a: as teclas de salvar e carregar rápido no `GameApp` (`handle_dev_key`, `quick_save`, `quick_load`), sem janela e numa pasta temporária: em release nada acontece; em desenvolvimento o F5 salva e
## avisa; o F9 do jogo REAL (`start_default_game`) devolve o mundo salvo com o hash igual, troca os módulos do host e RENOVA a ponte; a falha avisa e deixa mundo, módulos e ponte intocados.
## A recriação da cena (`reload_current_scene`) só roda com o GameApp na árvore, então fica para o teste manual de Arthur.

const WORLD_SEED: int = 5
const STEPS_BEFORE_SAVE: int = 60
const STEPS_AFTER_SAVE: int = 120

var _dir: DirAccess
var _host: SimulationHostNode
var _app: GameAppNode


func before_each() -> void:
	_dir = DirAccess.create_temp("lw176a_app")
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.dev_save_directory = _dir.get_current_dir()


func after_each() -> void:
	_app.free()
	if _host.runner != null:
		_host.runner.finish()
	_host.free()
	for file_name: String in _dir.get_files():
		_dir.remove(file_name)
	DirAccess.remove_absolute(_dir.get_current_dir())


## Mundo só com o núcleo (barato): serve ao que não precisa dos módulos do jogo.
func _start_core_only() -> void:
	_host.start_new_game(WORLD_SEED)
	_host.runner.run_steps(STEPS_BEFORE_SAVE)


## O jogo REAL: terreno, pontos, NPCs, economia e personagem, como o autoload o monta.
func _start_real_game() -> void:
	_app.start_default_game(_host)
	assert_not_null(_host.npc, "É o jogo de verdade, com os módulos.")
	_host.runner.run_steps(STEPS_BEFORE_SAVE)


func _event(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func test_the_default_slot_folder_is_the_own_dev_folder() -> void:
	var fresh: GameAppNode = GameAppNode.new()
	assert_eq(fresh.dev_save_directory, "user://dev_saves", "O slot de teste tem pasta própria.")
	assert_eq(fresh.dev_save_directory, DevQuickSave.DEFAULT_DIRECTORY)
	fresh.free()


## O F5 e o F9 só agem em build de desenvolvimento, e nenhum teste headless roda em release: o `_unhandled_input` do GameApp tem de entregar o sinal REAL de build (`OS.is_debug_build()`) a
## `handle_dev_key`. Teste de texto-fonte, no molde do `test_the_game_app_uses_no_fixed_key`: trocar o sinal por `true` deixaria as duas teclas agirem no jogo exportado.
func test_the_game_app_hands_the_real_build_signal_to_the_quick_keys() -> void:
	const GAME_APP_SOURCE: String = "res://src/app/game_app.gd"
	var source: String = FileAccess.get_file_as_string(GAME_APP_SOURCE)
	assert_false(source.is_empty(), "Não foi possível ler %s." % GAME_APP_SOURCE)
	assert_true(source.contains("handle_dev_key(event, OS.is_debug_build())"), "O `_unhandled_input` tem de chamar handle_dev_key(event, OS.is_debug_build()).")
	var fixed_signal: RegEx = RegEx.create_from_string("handle_dev_key\\([^)]*,\\s*(true|false)\\s*\\)")
	assert_null(fixed_signal.search(source), "Nenhuma chamada de handle_dev_key pode fixar o sinal de build em true ou false.")


func test_in_a_release_build_the_quick_keys_do_nothing() -> void:
	_start_core_only()
	assert_false(_app.handle_dev_key(_event(InputActions.QUICK_SAVE), false))
	assert_false(_app.handle_dev_key(_event(InputActions.QUICK_LOAD), false))
	assert_eq(_dir.get_files().size(), 0, "Em release nada é gravado.")
	assert_true(_app.take_dev_notice().is_empty(), "Em release não há aviso.")


func test_f5_in_a_development_build_saves_and_posts_the_notice() -> void:
	_start_core_only()
	var hash_before: String = _host.runner.world.state_hash()
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_SAVE), true), "A ação é consumida.")
	assert_gt(_dir.get_files().size(), 0, "O slot de teste foi gravado.")
	assert_eq(_app.take_dev_notice(), {"key": DevQuickSave.KEY_SAVED, "values": {}})
	assert_true(_app.take_dev_notice().is_empty(), "O aviso é entregue uma vez só.")
	assert_eq(_host.runner.world.state_hash(), hash_before, "Salvar não muda o mundo.")


func test_f5_refused_by_pending_events_posts_the_failure_and_writes_nothing() -> void:
	_start_core_only()
	_host.runner.world.context.events.publish(TestEvent.new("TestPinged"))
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_SAVE), true))
	var notice: Dictionary = _app.take_dev_notice()
	assert_eq(notice["key"], DevQuickSave.KEY_SAVE_FAILED)
	var values: Dictionary = notice["values"]
	assert_true(String(values["reason"]).contains("eventos pendentes"), "O aviso traz o motivo.")
	assert_eq(_dir.get_files().size(), 0, "Nada foi gravado.")


func test_f5_then_f9_in_the_real_game_bring_back_the_world_and_renew_the_bridge() -> void:
	_start_real_game()
	var old_runner: SimulationRunner = _host.runner
	var old_npc: NpcModule = _host.npc
	var old_bridge: SimBridge = _app.peek_bridge()
	var saved_hash: String = _host.runner.world.state_hash()
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_SAVE), true))
	assert_eq(_app.take_dev_notice()["key"], DevQuickSave.KEY_SAVED)
	_host.runner.run_steps(STEPS_AFTER_SAVE)
	assert_ne(_host.runner.world.state_hash(), saved_hash, "O mundo andou depois do F5.")
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_LOAD), true))
	assert_eq(_app.take_dev_notice()["key"], DevQuickSave.KEY_LOADED)
	assert_ne(_host.runner, old_runner, "O host usa o runner carregado.")
	assert_eq(_host.runner.world.state_hash(), saved_hash, "O F9 devolve o mundo salvo, com o mesmo hash.")
	assert_ne(_host.npc, old_npc, "Os módulos do host são os do mundo novo.")
	assert_not_null(_host.character)
	assert_not_null(_host.economy)
	assert_not_null(_host.interaction)
	assert_ne(_app.peek_bridge(), old_bridge, "A ponte guardava o `npc` do mundo antigo: foi recriada.")
	_host.runner.run_steps(STEPS_BEFORE_SAVE)
	assert_eq(_host.runner.world.validate().size(), 0, "O mundo carregado segue andando sem problemas.")


func test_f9_without_a_file_in_the_real_game_posts_the_failure_and_keeps_everything() -> void:
	_start_real_game()
	var old_runner: SimulationRunner = _host.runner
	var old_npc: NpcModule = _host.npc
	var old_bridge: SimBridge = _app.peek_bridge()
	var hash_before: String = _host.runner.world.state_hash()
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_LOAD), true))
	var notice: Dictionary = _app.take_dev_notice()
	assert_eq(notice["key"], DevQuickSave.KEY_LOAD_FAILED)
	var values: Dictionary = notice["values"]
	assert_true(String(values["reason"]).contains(_dir.get_current_dir()), "O aviso diz onde procurou.")
	assert_same(_host.runner, old_runner)
	assert_same(_host.npc, old_npc)
	assert_same(_app.peek_bridge(), old_bridge, "Falhou: a ponte não é recriada.")
	assert_eq(_host.runner.world.state_hash(), hash_before)


func test_f9_with_an_invalid_state_in_the_real_game_is_refused_by_the_host_and_keeps_everything() -> void:
	_start_real_game()
	var old_runner: SimulationRunner = _host.runner
	var old_npc: NpcModule = _host.npc
	var old_bridge: SimBridge = _app.peek_bridge()
	var hash_before: String = _host.runner.world.state_hash()
	# O `SaveStore.save` já não grava payload sem `world` (trava de salvar, T5a): o arquivo válido com estado inválido é montado direto pelo codec, no caminho do slot.
	var bytes: PackedByteArray = JsonSaveCodec.new().encode({"scheduler": {}}, GameAppNode.GAME_VERSION)
	assert_true(JsonSaveCodec.new().decode(bytes).result.ok, "Arquivo válido com estado inválido dentro.")
	var file: FileAccess = FileAccess.open(SaveStore.new(_dir.get_current_dir(), JsonSaveCodec.new()).final_path(DevQuickSave.DEV_SLOT), FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	assert_true(_app.handle_dev_key(_event(InputActions.QUICK_LOAD), true))
	var notice: Dictionary = _app.take_dev_notice()
	assert_eq(notice["key"], DevQuickSave.KEY_LOAD_FAILED)
	assert_same(_host.runner, old_runner, "O host recusou: o runner vivo continua.")
	assert_same(_host.npc, old_npc)
	assert_same(_app.peek_bridge(), old_bridge)
	assert_eq(_host.runner.world.state_hash(), hash_before, "O mundo vivo ficou intocado.")
	assert_eq(_host.runner.world.validate().size(), 0)
