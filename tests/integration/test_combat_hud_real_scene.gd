extends GutTest
## LW-151, C-5 (correção da revisão independente; regra do MAESTRO, seção 2, item 9): a tela do combate na CENA PRINCIPAL REAL (`res://scenes/main.tscn`), SEM janela, na janela padrão de 1152x648. Os testes de unidade olham a tela sozinha e não pegam o que só a cena mostra: o `HUD` (aviso de interação, resultado e status) por cima, a margem, o lado para onde a barra de baixo cresce.
## Confere: com o jogo novo a tela aparece com os três espaços das habilidades reais e o quarto vazio escondido; no PIOR CASO (quatro espaços, estamina zero, golpe em curso, alvo caído, ataque automático desligado e o aviso de recusa) todo controle visível cabe na janela, nenhum texto é cortado e nada se sobrepõe, inclusive o `HUD/InteractionPrompt`, o `HUD/InteractionText` e o `HUD/StatusLabel` (`UiProbe.overlaps` só vê botões e irmãos de uma mesma caixa, então o cruzamento com o `HUD` é conferido aqui, retângulo a retângulo); a barra de baixo fica embaixo, o alvo em cima, os dois centrados; a mochila, a oficina e o mercado ABERTOS escondem a tela e ela para de ler a ponte, e fechar a devolve.
## Jogo NOVO num host próprio (o dos autoloads volta no fim). Para o pior caso a ponte da tela real (`_bridge`) é trocada por uma que devolve a leitura preparada: nós, textos, cena e janela são os reais. [LIM] Sem janela não há pixel: cor, contraste e desenho não são conferidos.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const WINDOW: Vector2i = Vector2i(1152, 648)
const SETTLEMENT: String = "test_settlement_a"
const HUD_NAME: String = "CombatHudView"
const PROMPT_PATH: String = "HUD/InteractionPrompt"
const RESULT_PATH: String = "HUD/InteractionText"
const STATUS_PATH: String = "HUD/StatusLabel"
const PROMPT_TEXT: String = "[E] Oficina"
const RESULT_TEXT: String = "Você vendeu 3 pães por 12 moedas. O mercado ficou sem estoque de pão e vai demorar a repor."
const REFUSAL_CODE: String = "COMBAT_TOO_FAR"
const TARGET_ID: String = "training_target_01"
const WEAPON_KEY: String = "weapon.weapon_sword.name"
const SPECIAL_ID: String = "sword_power_strike"
## Um golpe em curso que não é de nenhuma linha da barra: faz a tela mostrar o aviso do especial.
const OTHER_STRIKE_ID: String = "special_slash"
const NOW_MS: int = 10000
const PREPARING: int = BridgePlayerCombatReplies.PHASE_PREPARING
const REAL_SKILL_COUNT: int = 3
const SLOT_COUNT: int = 4
## Quantos controles da tela precisam estar à vista para a conferência valer (caso normal e pior caso).
const NORMAL_MIN_CONTROLS: int = 20
const WORST_MIN_CONTROLS: int = 30
const CENTER_SLACK_PX: float = 1.0
## [id, custo] das quatro habilidades do pior caso (a ordem é a das teclas 1 a 4).
const WORST_SKILLS: Array = [["heavy_strike", 30], ["piercing_strike", 20], [SPECIAL_ID, 40], ["quick_strike", 12]]

var _app: GameAppNode
var _original_host: SimulationHostNode
var _original_size: Vector2i
var _host: SimulationHostNode
var _main: Node
var _inventory: InventoryView
var _workshop: WorkshopView
var _market: MarketView
var _interaction: InteractionView
var _fake: FakeBridge
var _actor_id: int = 0


## A ponte que devolve a leitura preparada e conta as leituras.
class FakeBridge:
	extends SimBridge

	var reply: BridgePlayerCombatReplies.CombatHudReply
	var reads: int = 0

	func _init() -> void:
		super(null, null)

	func peek_combat_hud(_actor_id: int) -> BridgePlayerCombatReplies.CombatHudReply:
		reads += 1
		return reply


func before_each() -> void:
	_app = get_node("/root/GameApp") as GameAppNode
	_original_host = _app._host
	_host = SimulationHostNode.new()
	_app.bind_host(_host)
	_app._bridge = null
	_app.start_default_game(_host)
	_original_size = get_tree().root.size
	get_tree().root.size = WINDOW
	assert_true(_app.peek_bridge().request_pause(false).ok)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	var player: PlayerBody = _main.get_node("PlayerBody") as PlayerBody
	player.set_physics_process(false)
	_actor_id = player.get_actor_id()
	_inventory = _main.get_node("InventoryView") as InventoryView
	_workshop = _main.get_node("WorkshopView") as WorkshopView
	_market = _main.get_node("MarketView") as MarketView
	_interaction = _main.get_node("InteractionView") as InteractionView
	_fake = null
	await _settle()


func after_each() -> void:
	remove_child(_main)
	_main.free()
	_main = null
	get_tree().root.size = _original_size
	_app.bind_host(_original_host)
	_app._bridge = null
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func test_the_real_scene_shows_the_hud_with_the_three_real_slots_and_a_clean_layout() -> void:
	var view: CombatHudView = _view()
	assert_not_null(view, "A cena principal monta a tela do combate.")
	assert_eq(get_viewport().get_visible_rect().size, Vector2(WINDOW), "A janela do teste é a de 1152x648.")
	assert_true(view.is_visible_in_tree(), "Com o jogo novo a leitura vale e a tela do combate aparece.")
	var real: BridgePlayerCombatReplies.CombatHudReply = _app.peek_bridge().peek_combat_hud(_actor_id)
	assert_true(real.result.ok, real.result.message)
	assert_eq(real.skills.size(), REAL_SKILL_COUNT, "Os dados reais têm três habilidades regulares.")
	assert_eq(_shown_slots(view), [true, true, true, false], "Só os espaços das habilidades aparecem: o quarto, vazio, fica escondido.")
	await _assert_clean_layout("caso normal, leitura real", NORMAL_MIN_CONTROLS)


func test_the_worst_case_stays_in_the_window_without_cut_text_or_crossing() -> void:
	for special_in_progress: bool in [false, true]:
		_read_from(_worst_reply(special_in_progress))
		_view().show_refusal(REFUSAL_CODE)
		await _settle()
		var label: String = "pior caso com %s" % ("o especial em curso" if special_in_progress else "o golpe da barra em curso")
		assert_true(_view().is_visible_in_tree(), "%s: a tela aparece." % label)
		assert_eq(_shown_slots(_view()), [true, true, true, true], "%s: os quatro espaços aparecem." % label)
		assert_true(_shown(CombatHudView.REFUSAL_NAME), "%s: o aviso de recusa aparece." % label)
		assert_true(_shown(CombatHudView.FALLEN_NAME), "%s: o aviso do alvo caído aparece." % label)
		assert_eq(_shown(CombatHudView.SPECIAL_NAME), special_in_progress, "%s: o aviso do especial só com o especial em curso." % label)
		await _assert_clean_layout(label, WORST_MIN_CONTROLS)


func test_the_bottom_bar_is_at_the_bottom_the_target_at_the_top_and_both_are_centered() -> void:
	_read_from(_worst_reply(false))
	_view().show_refusal(REFUSAL_CODE)
	await _settle()
	var window: Rect2 = get_viewport().get_visible_rect()
	var top: Rect2 = UiProbe.screen_rect(_block(CombatHudView.TOP_NAME))
	var bottom: Rect2 = UiProbe.screen_rect(_block(CombatHudView.BOTTOM_NAME))
	gut.p("MEDIDA posição: janela %s, bloco de cima %s, bloco de baixo %s" % [window, top, bottom])
	assert_lt(top.get_center().y, window.size.y * 0.5, "O alvo fica na metade de cima.")
	assert_gt(bottom.get_center().y, window.size.y * 0.5, "A barra de estamina e habilidades fica na metade de baixo.")
	assert_lt(top.end.y, bottom.position.y, "O alvo fica inteiro acima da barra de baixo.")
	assert_almost_eq(top.get_center().x, window.size.x * 0.5, CENTER_SLACK_PX, "O alvo fica centrado.")
	assert_almost_eq(bottom.get_center().x, window.size.x * 0.5, CENTER_SLACK_PX, "A barra de baixo fica centrada.")
	assert_almost_eq(bottom.end.y, window.size.y - float(CombatHudView.MARGIN_PX), CENTER_SLACK_PX, "A barra de baixo cresce para cima: a borda de baixo fica na margem.")
	assert_almost_eq(top.position.y, float(CombatHudView.MARGIN_PX), CENTER_SLACK_PX, "O alvo cresce para baixo: a borda de cima fica na margem.")


func test_an_open_panel_hides_the_hud_and_stops_its_reading_and_closing_it_brings_it_back() -> void:
	_read_from(_worst_reply(false))
	await _settle()
	assert_true(_view().is_visible_in_tree(), "Sem painel nenhum a tela do combate aparece.")
	_inventory.open()
	await _assert_hidden_and_silent("A mochila", _inventory.is_open())
	_inventory.close()
	_assert_back("A mochila")
	_workshop.open()
	await _assert_hidden_and_silent("A oficina", _workshop.is_open())
	_workshop.close()
	_assert_back("A oficina")
	_interaction.market_requested.emit(_host.economy.peek_market_of(SETTLEMENT).market_id)
	await _assert_hidden_and_silent("O mercado", _market.is_open())
	_market.close()
	_assert_back("O mercado")


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _view() -> CombatHudView:
	return _main.get_node_or_null(HUD_NAME) as CombatHudView


func _block(block_name: String) -> Control:
	return _view().find_child(block_name, true, false) as Control


func _shown(node_name: String) -> bool:
	var control: Control = _view().find_child(node_name, true, false) as Control
	return control != null and control.is_visible_in_tree()


## Quais dos quatro espaços da barra de habilidades aparecem, na ordem das teclas.
func _shown_slots(view: CombatHudView) -> Array:
	var shown: Array = []
	for number: int in range(1, SLOT_COUNT + 1):
		var slot: Control = view.find_child(CombatHudView.SLOT_NAME % number, true, false) as Control
		shown.append(slot != null and slot.is_visible_in_tree())
	return shown


## Troca a ponte da tela real por uma que devolve `reply` (e conta as leituras).
func _read_from(reply: BridgePlayerCombatReplies.CombatHudReply) -> void:
	_fake = FakeBridge.new()
	_fake.reply = reply
	_view()._bridge = _fake


## A leitura mais carregada: quatro habilidades, estamina zero (o texto mais longo do estado), alvo caído com o ataque automático desligado (o texto mais longo) e um golpe em curso, ou o da barra (a barra do espaço aparece) ou um que não é de nenhuma linha (o aviso do especial aparece).
func _worst_reply(special_in_progress: bool) -> BridgePlayerCombatReplies.CombatHudReply:
	var reply: BridgePlayerCombatReplies.CombatHudReply = BridgePlayerCombatReplies.CombatHudReply.new(Result.success())
	reply.now_ms = NOW_MS
	reply.weapon_name_key = WEAPON_KEY
	reply.special_skill_id = SPECIAL_ID
	reply.stamina = 0
	reply.stamina_max = 100
	for pair: Array in WORST_SKILLS:
		var skill_id: String = str(pair[0])
		reply.skills.append(BridgePlayerCombatReplies.HudSkill.new(skill_id, "combat_skill.%s.name" % skill_id, int(pair[1]), 700, 900))
	reply.has_target = true
	reply.target_def_id = TARGET_ID
	reply.target_hp = 0
	reply.target_hp_max = 200
	reply.target_alive = false
	reply.target_respawn_at_ms = NOW_MS + 99000
	reply.auto_attack_on = false
	reply.phase = PREPARING
	reply.strike_skill_id = OTHER_STRIKE_ID if special_in_progress else "heavy_strike"
	reply.phase_ends_ms = NOW_MS + 300
	return reply


## Com um painel aberto: a tela some e, nos quadros seguintes, não lê a ponte.
func _assert_hidden_and_silent(panel: String, is_open: bool) -> void:
	assert_true(is_open, "%s abre." % panel)
	assert_false(_view().is_visible_in_tree(), "%s aberta: a tela do combate some." % panel)
	var reads: int = _fake.reads
	await _settle()
	assert_false(_view().is_visible_in_tree(), "%s aberta: a tela segue escondida nos quadros seguintes." % panel)
	assert_eq(_fake.reads, reads, "%s aberta: a tela não lê a ponte." % panel)


## Painel fechado: a tela volta (a leitura que vale) e lê de novo.
func _assert_back(panel: String) -> void:
	assert_true(_view().is_visible_in_tree(), "%s fechada: a tela do combate volta." % panel)


## Os três do `HUD` que cruzariam a tela do combate: o aviso de interação, o resultado e o status do canto. Aparecem de verdade (texto escrito e visíveis) para a medida valer.
func _hud_labels() -> Array[Label]:
	var labels: Array[Label] = []
	for path: String in [PROMPT_PATH, RESULT_PATH, STATUS_PATH]:
		labels.append(_main.get_node(path) as Label)
	return labels


func _assert_clean_layout(label: String, min_controls: int) -> void:
	var prompt: Label = _main.get_node(PROMPT_PATH) as Label
	var result: Label = _main.get_node(RESULT_PATH) as Label
	prompt.text = PROMPT_TEXT
	prompt.visible = true
	result.text = RESULT_TEXT
	result.visible = true
	await _settle()
	var controls: Array[Control] = []
	controls.append_array(UiProbe.visible_controls(_view()))
	var hud_count: int = controls.size()
	controls.append(prompt)
	controls.append(result)
	var top: Rect2 = UiProbe.screen_rect(_block(CombatHudView.TOP_NAME))
	var bottom: Rect2 = UiProbe.screen_rect(_block(CombatHudView.BOTTOM_NAME))
	gut.p("MEDIDA %s: janela %s, bloco de cima %s, bloco de baixo %s, aviso %s, resultado %s, status %s, %d controles da tela" % [label, get_viewport().get_visible_rect().size, top, bottom, UiProbe.screen_rect(prompt), UiProbe.screen_rect(result), UiProbe.screen_rect(_main.get_node(STATUS_PATH) as Control), hud_count])
	assert_gt(hud_count, min_controls, "%s: há o que conferir." % label)
	var outside: Array[String] = UiProbe.outside_window(controls)
	assert_eq(outside.size(), 0, "%s, fora da janela: %s" % [label, "; ".join(outside)])
	var cut: Array[String] = UiProbe.cut_texts(controls)
	assert_eq(cut.size(), 0, "%s, texto cortado: %s" % [label, "; ".join(cut)])
	var over: Array[String] = UiProbe.overlaps(controls)
	assert_eq(over.size(), 0, "%s, sobreposição: %s" % [label, "; ".join(over)])
	var crossing: Array[String] = _crossings(top, bottom)
	assert_eq(crossing.size(), 0, "%s, cruzamento com o HUD: %s" % [label, "; ".join(crossing)])


## Os blocos da tela do combate (cima e baixo) contra os três textos do `HUD` e um contra o outro, pelos retângulos (visíveis ou não: o lugar deles é fixo).
func _crossings(top: Rect2, bottom: Rect2) -> Array[String]:
	var problems: Array[String] = []
	var blocks: Dictionary[String, Rect2] = {CombatHudView.TOP_NAME: top, CombatHudView.BOTTOM_NAME: bottom}
	for block_name: String in blocks:
		for other: Label in _hud_labels():
			_note_crossing(problems, block_name, blocks[block_name], String(other.name), UiProbe.screen_rect(other))
	_note_crossing(problems, CombatHudView.TOP_NAME, top, CombatHudView.BOTTOM_NAME, bottom)
	return problems


func _note_crossing(problems: Array[String], first_name: String, first: Rect2, second_name: String, second: Rect2) -> void:
	var common: Rect2 = first.intersection(second)
	if common.size.x > UiProbe.SLACK_PX and common.size.y > UiProbe.SLACK_PX:
		problems.append("%s %s cruza %s %s em %s" % [first_name, first, second_name, second, common])
