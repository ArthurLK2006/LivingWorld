extends GutTest
## LW-151, tarefa C-5: a TELA do combate (`CombatHudView`), sem janela, com uma ponte falsa que devolve a leitura preparada e os textos REAIS de data/text/pt_br.json. Confere: a tela nasce escondida, mostra e some com a leitura, lê a ponte UMA vez por quadro, escreve as barras e os rótulos pelos textos (nenhuma chave crua), o estado de cada habilidade (pronta, sem estamina, em curso com o progresso),
## o golpe especial em curso, o alvo caído e a dica sem alvo, o aviso de recusa (conhecida e desconhecida) e que ele some em 2,0 s de `_process`, que TODO `Control` ignora o mouse e que a tela não trata entrada.

const ACTOR_ID: int = 7
const NOW_MS: int = 10000
const EPSILON: float = 0.001
const MIN_CONTROLS: int = 25
const PREPARING: int = BridgePlayerCombatReplies.PHASE_PREPARING
const RECOVERING: int = BridgePlayerCombatReplies.PHASE_RECOVERING

var _texts: UiText
var _bridge: FakeBridge
var _view: CombatHudView


## A ponte que devolve a leitura preparada e anota de quem foi cada leitura.
class FakeBridge:
	extends SimBridge

	var reply: BridgePlayerCombatReplies.CombatHudReply
	var actors: Array[int] = []

	func _init() -> void:
		super(null, null)

	func peek_combat_hud(actor_id: int) -> BridgePlayerCombatReplies.CombatHudReply:
		actors.append(actor_id)
		return reply


func before_all() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	_texts = loaded.texts


func before_each() -> void:
	_bridge = FakeBridge.new()
	_bridge.reply = _reply()
	_view = CombatHudView.new()
	add_child_autofree(_view)
	assert_true(_view.setup(_bridge, _texts, ACTOR_ID))


## Uma leitura que vale: espada, estamina 72 de 100, as três habilidades regulares (custos 30, 12 e 20: todas prontas), livre e sem alvo.
func _reply() -> BridgePlayerCombatReplies.CombatHudReply:
	var reply: BridgePlayerCombatReplies.CombatHudReply = BridgePlayerCombatReplies.CombatHudReply.new(Result.success())
	reply.now_ms = NOW_MS
	reply.weapon_name_key = "weapon.weapon_sword.name"
	reply.special_skill_id = "sword_power_strike"
	reply.stamina = 72
	reply.stamina_max = 100
	_add_skill(reply, "heavy_strike", 30, 700, 900)
	_add_skill(reply, "quick_strike", 12, 200, 400)
	_add_skill(reply, "piercing_strike", 20, 400, 600)
	return reply


func _add_skill(reply: BridgePlayerCombatReplies.CombatHudReply, skill_id: String, cost: int, prepare_ms: int, recover_ms: int) -> void:
	reply.skills.append(BridgePlayerCombatReplies.HudSkill.new(skill_id, "combat_skill.%s.name" % skill_id, cost, prepare_ms, recover_ms))


func _with_target(hp: int, is_alive: bool) -> BridgePlayerCombatReplies.CombatHudReply:
	var reply: BridgePlayerCombatReplies.CombatHudReply = _reply()
	reply.has_target = true
	reply.target_def_id = "training_target_01"
	reply.target_hp = hp
	reply.target_hp_max = 200
	reply.target_alive = is_alive
	return reply


## Põe a leitura na ponte e faz a tela relê-la.
func _show(reply: BridgePlayerCombatReplies.CombatHudReply) -> void:
	_bridge.reply = reply
	_view.refresh()


func _node(parent: Node, node_name: String) -> Node:
	var found: Node = parent.find_child(node_name, true, false)
	assert_not_null(found, "Nó %s" % node_name)
	return found


func _label(node_name: String) -> Label:
	return _node(_view, node_name) as Label


func _slot_label(number: int, node_name: String) -> Label:
	return _node(_node(_view, CombatHudView.SLOT_NAME % number), node_name) as Label


func _slot_bar(number: int) -> ProgressBar:
	return _node(_node(_view, CombatHudView.SLOT_NAME % number), CombatHudView.SLOT_BAR_NAME) as ProgressBar


func _is_shown(node_name: String) -> bool:
	return (_node(_view, node_name) as Control).visible


## Nenhum rótulo mostra uma chave de texto crua (UiText devolve "[chave.com.pontos]" para a ausente).
func _assert_no_raw_keys() -> void:
	var raw: RegEx = RegEx.create_from_string("\\[[a-z0-9_]+(\\.[a-z0-9_]+)+\\]")
	for node: Node in _view.find_children("*", "Label", true, false):
		var text: String = (node as Label).text
		assert_null(raw.search(text), "Chave crua em %s: %s" % [node.name, text])


func test_the_view_refuses_null_parts_and_starts_hidden() -> void:
	var bare: CombatHudView = CombatHudView.new()
	add_child_autofree(bare)
	assert_false(bare.visible, "Nasce escondida.")
	assert_eq(bare.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Ignora o mouse desde o nascimento.")
	assert_false(bare.setup(null, _texts, ACTOR_ID))
	assert_push_error("CombatHudView.setup")
	assert_false(bare.setup(_bridge, null, ACTOR_ID))
	assert_push_error("CombatHudView.setup")
	assert_eq(bare.get_child_count(), 0, "Sem setup nenhum nó nasce.")
	bare.show_refusal("COMBAT_BUSY")
	bare.refresh()
	assert_false(bare.visible)


func test_it_reads_the_bridge_once_per_frame_for_the_actor() -> void:
	var before: int = _bridge.actors.size()
	_view._process(0.016)
	assert_eq(_bridge.actors.size(), before + 1, "Um quadro, uma leitura.")
	_view._process(0.016)
	assert_eq(_bridge.actors.size(), before + 2)
	assert_eq(_bridge.actors[before], ACTOR_ID, "Lê o combate do jogador.")


func test_setup_turns_the_process_on_and_a_new_reading_shows_up_by_itself_after_the_frames() -> void:
	assert_true(_view.is_processing(), "O setup liga o processo da tela.")
	var bare: CombatHudView = CombatHudView.new()
	add_child_autofree(bare)
	assert_false(bare.is_processing(), "Sem setup a tela não processa.")
	assert_eq(_label(CombatHudView.STAMINA_VALUE_NAME).text, "72 / 100")
	var before: int = _bridge.actors.size()
	var changed: BridgePlayerCombatReplies.CombatHudReply = _reply()
	changed.stamina = 40
	_bridge.reply = changed
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(_label(CombatHudView.STAMINA_VALUE_NAME).text, "40 / 100", "Sem chamar `_process` nem `refresh` à mão, a leitura nova aparece sozinha.")
	assert_gt(_bridge.actors.size(), before, "A tela leu a ponte sozinha, nos quadros.")


func test_a_blocked_view_hides_at_once_stops_reading_and_comes_back_when_unblocked() -> void:
	var before: int = _bridge.actors.size()
	_view.set_blocked(true)
	assert_false(_view.visible, "Bloqueada, some na hora.")
	assert_eq(_bridge.actors.size(), before, "Bloquear não lê a ponte.")
	_show(_with_target(80, true))
	_view.show_refusal("COMBAT_BUSY")
	_view._process(0.016)
	_view._process(0.016)
	assert_false(_view.visible, "Bloqueada, nem a leitura nova, nem o aviso, nem os quadros a trazem de volta.")
	assert_eq(_bridge.actors.size(), before, "Bloqueada, não lê a ponte (nem por `refresh`, nem por `_process`).")
	_view.set_blocked(false)
	assert_true(_view.visible, "Desbloqueada, volta na hora.")
	assert_eq(_bridge.actors.size(), before + 1, "E lê UMA vez ao voltar.")
	assert_eq(_label(CombatHudView.TARGET_NAME).text, "Boneco de treino", "Volta com o que a ponte diz agora.")
	_show(BridgePlayerCombatReplies.CombatHudReply.new(Result.failure("BRIDGE_NO_COMBAT", "sem combate")))
	_view.set_blocked(true)
	_view.set_blocked(false)
	assert_false(_view.visible, "Desbloquear não força a tela: sem combate, ela segue escondida.")


func test_blocking_before_the_setup_keeps_the_view_hidden_until_unblocked() -> void:
	var bare: CombatHudView = CombatHudView.new()
	add_child_autofree(bare)
	bare.set_blocked(true)
	assert_false(bare.visible)
	assert_true(bare.setup(_bridge, _texts, ACTOR_ID))
	assert_false(bare.visible, "Bloqueada antes do setup, nasce escondida mesmo com leitura que vale.")
	bare.set_blocked(false)
	assert_true(bare.visible, "Desbloqueada, aparece.")


func test_it_shows_and_hides_with_the_reading() -> void:
	assert_true(_view.visible, "Leitura que vale: a tela aparece.")
	_show(BridgePlayerCombatReplies.CombatHudReply.new(Result.failure("BRIDGE_NO_COMBAT", "sem combate")))
	assert_false(_view.visible, "Sem combate, some inteira.")
	_view._process(0.016)
	assert_false(_view.visible)
	_show(_reply())
	assert_true(_view.visible, "A leitura voltou: a tela volta.")


func test_the_bars_and_labels_come_from_the_real_texts() -> void:
	var reply: BridgePlayerCombatReplies.CombatHudReply = _with_target(120, true)
	reply.auto_attack_on = true
	_show(reply)
	assert_almost_eq((_node(_view, CombatHudView.STAMINA_BAR_NAME) as ProgressBar).value, 0.72, EPSILON)
	assert_eq(_label(CombatHudView.STAMINA_CAPTION_NAME).text, "Estamina")
	assert_eq(_label(CombatHudView.STAMINA_VALUE_NAME).text, "72 / 100")
	assert_eq(_label(CombatHudView.WEAPON_NAME).text, "Espada")
	assert_eq(_label(CombatHudView.TARGET_NAME).text, "Boneco de treino")
	assert_almost_eq((_node(_view, CombatHudView.TARGET_BAR_NAME) as ProgressBar).value, 0.6, EPSILON)
	assert_eq(_label(CombatHudView.TARGET_VALUE_NAME).text, "120 / 200")
	assert_eq(_label(CombatHudView.AUTO_NAME).text, "Ataque automático: ligado")
	assert_false(_is_shown(CombatHudView.FALLEN_NAME))
	var titles: Array[String] = ["[1] Golpe pesado", "[2] Golpe rápido", "[3] Golpe perfurante"]
	var details: Array[String] = ["Custo: 30 · Pronta", "Custo: 12 · Pronta", "Custo: 20 · Pronta"]
	for index: int in 3:
		assert_eq(_slot_label(index + 1, CombatHudView.SLOT_TITLE_NAME).text, titles[index], "A tecla, o nome.")
		assert_eq(_slot_label(index + 1, CombatHudView.SLOT_DETAIL_NAME).text, details[index], "O custo e o estado.")
	reply.auto_attack_on = false
	_show(reply)
	assert_eq(_label(CombatHudView.AUTO_NAME).text, "Ataque automático: desligado")
	_assert_no_raw_keys()


func test_the_skill_states_show_in_text_color_and_progress_bar() -> void:
	var low: BridgePlayerCombatReplies.CombatHudReply = _reply()
	low.stamina = 15
	_show(low)
	var expected: Array[String] = ["Custo: 30 · Sem estamina", "Custo: 12 · Pronta", "Custo: 20 · Sem estamina"]
	var states: Array[CombatHudModel.SkillState] = [CombatHudModel.SkillState.NO_STAMINA, CombatHudModel.SkillState.READY, CombatHudModel.SkillState.NO_STAMINA]
	for index: int in 3:
		assert_eq(_slot_label(index + 1, CombatHudView.SLOT_DETAIL_NAME).text, expected[index])
		assert_eq((_node(_view, CombatHudView.SLOT_NAME % (index + 1)) as PanelContainer).modulate, CombatHudView.STATE_COLORS[states[index]])
		assert_false(_slot_bar(index + 1).visible, "Só o golpe em curso tem barra.")
	var striking: BridgePlayerCombatReplies.CombatHudReply = _reply()
	striking.stamina = 0
	striking.phase = PREPARING
	striking.strike_skill_id = "heavy_strike"
	striking.phase_ends_ms = NOW_MS + 350
	_show(striking)
	assert_eq(_slot_label(1, CombatHudView.SLOT_DETAIL_NAME).text, "Custo: 30 · Em curso")
	assert_true(_slot_bar(1).visible)
	assert_almost_eq(_slot_bar(1).value, 0.5, EPSILON)
	assert_eq((_node(_view, CombatHudView.SLOT_NAME % 1) as PanelContainer).modulate, CombatHudView.STATE_COLORS[CombatHudModel.SkillState.ACTIVE])
	assert_false(_slot_bar(2).visible)
	assert_false(_is_shown(CombatHudView.SPECIAL_NAME), "Golpe de espaço da barra: sem o aviso do especial.")
	striking.phase = RECOVERING
	striking.phase_ends_ms = NOW_MS + 225
	_show(striking)
	assert_almost_eq(_slot_bar(1).value, 0.75, EPSILON)
	_assert_no_raw_keys()


func test_the_special_strike_in_progress_shows_only_the_state_without_a_bar() -> void:
	var reply: BridgePlayerCombatReplies.CombatHudReply = _reply()
	reply.phase = PREPARING
	reply.strike_skill_id = reply.special_skill_id
	reply.phase_ends_ms = NOW_MS + 450
	_show(reply)
	assert_true(_is_shown(CombatHudView.SPECIAL_NAME))
	assert_eq(_label(CombatHudView.SPECIAL_NAME).text, "Em curso")
	for number: int in 3:
		assert_false(_slot_bar(number + 1).visible, "O especial não tem linha nem barra.")
	_show(_reply())
	assert_false(_is_shown(CombatHudView.SPECIAL_NAME))
	_assert_no_raw_keys()


func test_a_fallen_target_shows_when_it_returns_and_without_target_the_hint_shows() -> void:
	assert_true(_is_shown(CombatHudView.HINT_NAME), "Sem alvo: a dica.")
	assert_eq(_label(CombatHudView.HINT_NAME).text, "Clique no boneco de treino para selecioná-lo")
	assert_false(_is_shown(CombatHudView.TARGET_BOX_NAME))
	var fallen: BridgePlayerCombatReplies.CombatHudReply = _with_target(0, false)
	fallen.target_respawn_at_ms = NOW_MS + 2500
	_show(fallen)
	assert_false(_is_shown(CombatHudView.HINT_NAME), "Com alvo, a dica some.")
	assert_true(_is_shown(CombatHudView.TARGET_BOX_NAME))
	assert_true(_is_shown(CombatHudView.FALLEN_NAME))
	assert_eq(_label(CombatHudView.FALLEN_NAME).text, "Caído: volta em 3 s")
	_show(_with_target(80, true))
	assert_false(_is_shown(CombatHudView.FALLEN_NAME), "De pé de novo: sem o aviso.")
	_assert_no_raw_keys()


func test_known_and_unknown_refusals_show_their_texts() -> void:
	assert_false(_is_shown(CombatHudView.REFUSAL_NAME), "Nasce sem aviso.")
	var table: Array = [
		["COMBAT_NO_TARGET", "Selecione um alvo antes."], ["COMBAT_NO_STAMINA", "Sem estamina para esse golpe."], ["COMBAT_OUT_OF_RANGE", "O alvo está fora do alcance."],
		["COMBAT_BUSY", "Você ainda está no meio de um golpe."], ["COMBAT_NO_SPECIAL", "Esta arma não tem ação especial."], ["COMBAT_UNKNOWN_SKILL", "Essa habilidade não existe."],
		["COMBAT_TOO_FAR", "O alvo está longe demais para selecionar."], ["combat_busy", "Você ainda está no meio de um golpe."],
		["COMBAT_NEW_CODE", "Não foi possível agora."], ["", "Não foi possível agora."],
	]
	for row: Array in table:
		_view.show_refusal(str(row[0]))
		assert_true(_is_shown(CombatHudView.REFUSAL_NAME), "Aviso de '%s'." % str(row[0]))
		assert_eq(_label(CombatHudView.REFUSAL_NAME).text, str(row[1]), "Código '%s'." % str(row[0]))
	_assert_no_raw_keys()


func test_the_refusal_goes_away_after_two_seconds_of_process() -> void:
	_view.show_refusal("COMBAT_BUSY")
	_view._process(1.5)
	assert_true(_is_shown(CombatHudView.REFUSAL_NAME), "Aos 1,5 s ainda está lá.")
	_view.show_refusal("COMBAT_BUSY")
	_view._process(1.5)
	assert_true(_is_shown(CombatHudView.REFUSAL_NAME), "Um aviso novo recomeça a contagem.")
	_view._process(0.5)
	assert_false(_is_shown(CombatHudView.REFUSAL_NAME), "Aos 2,0 s some.")
	_view._process(5.0)
	assert_false(_is_shown(CombatHudView.REFUSAL_NAME))


func test_every_control_ignores_the_mouse_and_nothing_handles_input() -> void:
	var reply: BridgePlayerCombatReplies.CombatHudReply = _with_target(0, false)
	reply.phase = PREPARING
	reply.strike_skill_id = "quick_strike"
	reply.phase_ends_ms = NOW_MS + 100
	_show(reply)
	_view.show_refusal("COMBAT_BUSY")
	var controls: Array[Node] = _view.find_children("*", "Control", true, false)
	controls.append(_view)
	assert_gt(controls.size(), MIN_CONTROLS, "Todos os nós de tela foram conferidos.")
	for node: Node in controls:
		assert_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s pega o mouse." % node.name)
	assert_false(_view.is_processing_input() or _view.is_processing_unhandled_input() or _view.is_processing_unhandled_key_input() or _view.is_processing_shortcut_input(), "A tela não trata entrada.")


func test_every_state_has_a_text_and_a_color_and_a_fifth_skill_is_not_drawn() -> void:
	var state_count: int = CombatHudModel.SkillState.values().size()
	assert_eq(CombatHudView.STATE_KEYS.size(), state_count)
	assert_eq(CombatHudView.STATE_COLORS.size(), state_count)
	for key: String in CombatHudView.STATE_KEYS:
		assert_true(_texts.has_key(key), key)
	var many: BridgePlayerCombatReplies.CombatHudReply = _reply()
	_add_skill(many, "sword_power_strike", 40, 900, 1100)
	_add_skill(many, "heavy_strike", 30, 700, 900)
	_show(many)
	assert_eq(_slot_label(4, CombatHudView.SLOT_TITLE_NAME).text, "[4] Golpe de poder")
	assert_null(_view.find_child(CombatHudView.SLOT_NAME % 5, true, false), "Só há teclas para quatro habilidades.")


func test_the_three_states_differ_in_color_and_text_and_show_so_on_the_slots() -> void:
	var colors: Array[Color] = CombatHudView.STATE_COLORS
	for first: int in colors.size():
		for second: int in range(first + 1, colors.size()):
			assert_ne(colors[first], colors[second], "Os estados %d e %d têm a mesma cor." % [first, second])
			assert_ne(_texts.get_text(CombatHudView.STATE_KEYS[first]), _texts.get_text(CombatHudView.STATE_KEYS[second]), "Os estados %d e %d têm o mesmo texto." % [first, second])
	var mixed: BridgePlayerCombatReplies.CombatHudReply = _reply()
	mixed.stamina = 15
	mixed.phase = PREPARING
	mixed.strike_skill_id = "piercing_strike"
	mixed.phase_ends_ms = NOW_MS + 200
	_show(mixed)
	var shown: Array[Color] = []
	for number: int in 3:
		shown.append((_node(_view, CombatHudView.SLOT_NAME % (number + 1)) as PanelContainer).modulate)
	assert_ne(shown[0], shown[1], "Sem estamina e pronta: cores diferentes na tela.")
	assert_ne(shown[0], shown[2], "Sem estamina e em curso: cores diferentes na tela.")
	assert_ne(shown[1], shown[2], "Pronta e em curso: cores diferentes na tela.")


func test_a_living_target_with_a_return_time_in_the_future_shows_no_fallen_notice() -> void:
	var alive: BridgePlayerCombatReplies.CombatHudReply = _with_target(80, true)
	alive.target_respawn_at_ms = NOW_MS + 5000
	_show(alive)
	assert_true(_is_shown(CombatHudView.TARGET_BOX_NAME))
	assert_false(_is_shown(CombatHudView.FALLEN_NAME), "De pé, o horário de volta não vira aviso de caído.")
	assert_eq(_label(CombatHudView.TARGET_VALUE_NAME).text, "80 / 200")
