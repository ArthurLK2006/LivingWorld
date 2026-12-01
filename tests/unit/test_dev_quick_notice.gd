extends GutTest
## LW-176a: o aviso curto do salvar e carregar rápido de desenvolvimento: pega o aviso que o `GameApp` deixou, mostra o texto da chave por `NOTICE_SECONDS` e some sozinho; um aviso
## deixado ANTES de a camada existir (o F9 recarrega a cena) aparece na cena nova; fora do build de desenvolvimento nada é criado. Sem janela.

const REASON: String = "falta o arquivo"

var _app: GameAppNode
var _texts: UiText
var _parent: Node


func before_each() -> void:
	_app = GameAppNode.new()
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	_texts = loaded.texts
	_parent = Node.new()
	add_child_autofree(_parent)


func after_each() -> void:
	_app.free()


func _label_of(notice: DevQuickNotice) -> Label:
	return notice.find_child(DevQuickNotice.LABEL_NAME, true, false) as Label


func test_the_real_text_file_has_the_four_keys() -> void:
	for key: String in [DevQuickSave.KEY_SAVED, DevQuickSave.KEY_LOADED, DevQuickSave.KEY_SAVE_FAILED, DevQuickSave.KEY_LOAD_FAILED]:
		assert_true(_texts.has_key(key), "Falta a chave '%s' em data/text/pt_br.json." % key)
		assert_ne(_texts.get_text(key, {"reason": REASON}), "[%s]" % key)
	assert_true(_texts.get_text(DevQuickSave.KEY_LOAD_FAILED, {"reason": REASON}).contains(REASON), "A falha mostra o motivo.")


func test_outside_a_development_build_nothing_is_created() -> void:
	assert_null(DevQuickNotice.mount(_parent, _app, _texts, false))
	assert_eq(_parent.get_child_count(), 0)


func test_the_notice_shows_the_text_of_the_key_and_hides_itself() -> void:
	var notice: DevQuickNotice = DevQuickNotice.mount(_parent, _app, _texts, true)
	assert_not_null(notice)
	var label: Label = _label_of(notice)
	assert_false(label.visible, "Sem aviso, nada à vista.")
	_app.post_dev_notice(DevQuickSave.KEY_SAVED)
	notice.tick(0.0)
	assert_true(label.visible)
	assert_eq(label.text, _texts.get_text(DevQuickSave.KEY_SAVED))
	notice.tick(DevQuickNotice.NOTICE_SECONDS - 1.0)
	assert_true(label.visible, "Ainda dentro do tempo.")
	notice.tick(1.5)
	assert_false(label.visible, "Passado o tempo, o aviso some sozinho.")
	assert_true(_app.take_dev_notice().is_empty(), "O aviso mostrado foi consumido.")


func test_a_failure_notice_carries_the_reason() -> void:
	var notice: DevQuickNotice = DevQuickNotice.mount(_parent, _app, _texts, true)
	_app.post_dev_notice(DevQuickSave.KEY_LOAD_FAILED, {"reason": REASON})
	notice.tick(0.0)
	assert_true(_label_of(notice).visible)
	assert_true(_label_of(notice).text.contains(REASON))


func test_a_notice_left_before_the_scene_reload_shows_up_in_the_new_scene() -> void:
	_app.post_dev_notice(DevQuickSave.KEY_LOADED)
	var notice: DevQuickNotice = DevQuickNotice.mount(_parent, _app, _texts, true)
	notice.tick(0.0)
	assert_true(_label_of(notice).visible)
	assert_eq(_label_of(notice).text, _texts.get_text(DevQuickSave.KEY_LOADED))
