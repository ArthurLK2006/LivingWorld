extends GutTest
## LW-148 T6: a interface da OFICINA (`WorkshopView`, `WorkshopLayout` e `WorkshopViewModel`, com o ramo da oficina da `InteractionView`), SEM janela, com o jogo REAL (`GameAppNode.start_default_game`: terreno, pontos, economia, `character`, receitas e a porta de entrega reais), a ponte real e os textos reais (`data/text/pt_br.json`), no molde de `test_gather_view.gd` e de `test_craft_cycle.gd`: o `PlayerBody` real nasce
## (com o kit: espada e armadura leve de qualidade 30) e abre a conta, a `InteractionView` e a `WorkshopView` são ligadas como a cena principal as liga (`workshop_requested` chama `activate`; `opened` e `closed` bloqueiam e liberam a `InteractionView`) e o jogador fica a 2 m da oficina (`poi_workshop_a`) com 6 de metal na mochila (dois ciclos; o metal vem do mercado por transferência de depuração).
## Confere: a tecla abre o painel (lista, dicas das travadas, linha da habilidade e da mochila); o Fabricar PARTE a sessão e FECHA o painel; a barra anda com o relógio do JOGO; a tecla antes da hora só abre o painel; com a sessão pronta o aviso vira Concluir e a tecla conclui (a espada de qualidade 30 na lista, o metal desce 3, a habilidade sobe 1 uso, a mensagem sai); o segundo ciclo; afastar-se cancela e avisa; sem metal, longe, pesado demais
## e travada (botão desabilitado e nenhum pedido enviado, inclusive com a receita ensinada por instrutor, que passa a valer); o número nunca é velho; o relógio pausado não envia nada; salvar e carregar no meio da fabricação (a mesma barra volta; o load não vira "cancelada"); ler nunca muda o `state_hash`; nenhum texto de chave que falta.

const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const SWORD_RECIPE: String = "forge_sword"
const LIGHT_RECIPE: String = "forge_armor_light"
const HEAVY_RECIPE: String = "forge_armor_heavy"
const METAL: String = "metal"
const SKILL: String = "forging"
const HELD: int = 6
const SWORD_METAL: int = 3
const SWORD_MINUTES: int = 20
const LIGHT_MINUTES: int = 30
const HALF_MINUTES: int = 10
const QUARTER_MINUTES: int = 5
const DIFFICULTY: int = 20
const BESIDE_M: float = 2.0
const FAR_M: float = 80.0
const HEAVY_ARMORS: int = 4
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4
const BAR_TOLERANCE: float = 0.001
const KEY_FOR_MISSING_TEXT: String = "\\[[a-z_]+(\\.[a-z_]+)+\\]"
## Os textos do catálogo real que o jogador lê (a conta à mão do teste, sem montar frase com as chaves da tela).
const TEXT_STARTED: String = "Você começa a fabricar."
const TEXT_FINISHED: String = "Você fabricou: Espada (Comum)."
const TEXT_CANCELLED: String = "Você se afastou: a fabricação foi cancelada."
const TEXT_NO_MATERIAL: String = "Você não tem material suficiente."
const TEXT_TOO_HEAVY: String = "Você não consegue carregar mais nada."
const TEXT_TOO_FAR: String = "Você está longe demais. Chegue mais perto da oficina."
const TEXT_UNAVAILABLE: String = "A oficina não está disponível agora."
const TEXT_SWORD_DETAILS: String = "Metal 3 (você tem %d) · 20 min · Qualidade: Comum (30)"
const TEXT_LIGHT_HINT: String = "Travada: patamar Profissional ou instrutor por 400 moedas"
const TEXT_HEAVY_HINT: String = "Travada: patamar Mestre ou instrutor por 1200 moedas"
const TEXT_KIT_PACK: String = "Na mochila: Espada (Comum) · Armadura leve (Comum)"

var _texts: UiText
var _host: SimulationHostNode
var _app: GameAppNode
var _dir: DirAccess
var _bridge: SimBridge
var _terrain_view: TerrainView
var _reference: Node3D
var _body: PlayerBody
var _prompt: Label
var _result: Label
var _interaction: InteractionView
var _workshop: WorkshopView
var _actor_id: int = 0
var _market_id: int = 0


func before_all() -> void:
	var texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts.result.ok, texts.result.message)
	_texts = texts.texts


## O jogo real com o `PlayerBody` nascido (conta aberta, kit, sem metal), a `InteractionView` e a `WorkshopView` ligadas como a cena principal as liga, e o jogador a 2 m da oficina com `HELD` de metal. Nenhum quadro de física depois daqui: o corpo só vai aonde o teste o põe.
func before_each() -> void:
	_dir = DirAccess.create_temp("lw148t6_view")
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.dev_save_directory = _dir.get_current_dir()
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	_terrain_view = TerrainView.new()
	add_child_autofree(_terrain_view)
	_terrain_view.setup(_bridge)
	_terrain_view.set_focus(_point_position(WORKSHOP_POI))
	_terrain_view.process_budget(HUGE_BUDGET_MS)
	for _frame: int in COLLISION_FRAMES:
		await get_tree().physics_frame
	_reference = Node3D.new()
	add_child_autofree(_reference)
	_body = PlayerBody.new()
	add_child_autofree(_body)
	assert_true(_body.setup(_bridge, _terrain_view, _reference))
	_body.set_physics_process(false)
	_actor_id = _body.get_actor_id()
	_market_id = _host.economy.peek_market_of(SETTLEMENT).market_id
	_prompt = Label.new()
	_result = Label.new()
	add_child_autofree(_prompt)
	add_child_autofree(_result)
	_interaction = InteractionView.new()
	add_child_autofree(_interaction)
	assert_true(_interaction.setup(_bridge, _body, _terrain_view, _texts, _prompt, _result))
	_workshop = WorkshopView.new()
	add_child_autofree(_workshop)
	var frozen: Array[Node] = [_body]
	assert_true(_workshop.setup(_bridge, _texts, _actor_id, frozen))
	_interaction.workshop_requested.connect(_workshop.activate)
	_workshop.opened.connect(_interaction.set_blocked.bind(true))
	_workshop.closed.connect(_interaction.set_blocked.bind(false))
	_give_metal(HELD)
	_stand_beside(WORKSHOP_POI)


func after_each() -> void:
	_app.free()
	_host.runner.finish()
	_host.free()
	for file_name: String in _dir.get_files():
		_dir.remove(file_name)
	DirAccess.remove_absolute(_dir.get_current_dir())


func _text(key: String, values: Dictionary = {}) -> String:
	return _texts.get_text(key, values)


func _label(node_name: String) -> Label:
	return _workshop.find_child(node_name, true, false) as Label


func _button(node_name: String) -> Button:
	return _workshop.find_child(node_name, true, false) as Button


func _make_button(recipe_id: String) -> Button:
	return _button(WorkshopLayout.MAKE_PREFIX + recipe_id)


func _bar() -> ProgressBar:
	return _workshop.find_child(WorkshopLayout.BAR_NAME, true, false) as ProgressBar


func _panel() -> Control:
	return _workshop.find_child(WorkshopLayout.PANEL_NAME, true, false) as Control


func _point_position(poi_id: String) -> Vector3:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == poi_id:
			return Vector3(point.x, point.y, point.z)
	assert_true(false, "O ponto %s existe nos dados reais." % poi_id)
	return Vector3.ZERO


## Põe o corpo em `position` e relata a posição pela PONTE (o relato cancela a sessão se sair do alcance), sem avançar a física; a `InteractionView` reavalia o alvo.
func _stand_at(position: Vector3) -> void:
	_body.global_position = position
	var reported: Result = _bridge.request_report_position(_actor_id, position, 0.0)
	assert_true(reported.ok, reported.message)
	_interaction.refresh()


func _stand_beside(poi_id: String) -> void:
	_stand_at(_point_position(poi_id) + Vector3(-BESIDE_M, 0.0, 0.0))


func _stand_far() -> void:
	_stand_at(_point_position(WORKSHOP_POI) + Vector3(-FAR_M, 0.0, 0.0))


## Transferência de depuração da economia: do mercado para a mochila do jogador.
func _give_metal(quantity: int) -> void:
	assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, METAL, quantity).ok, "O metal vai do mercado para a mochila.")


func _metal() -> int:
	for held: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if held["good_id"] == METAL:
			return int(held["quantity"])
	return 0


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


func _swords() -> int:
	var count: int = 0
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in _bridge.peek_player_items(_actor_id).items:
		if entry.def_id == "item_sword":
			count += 1
	return count


func _event(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


## A tecla perto da oficina (como a `InteractionView` a trata) e o clique no Fabricar da receita.
func _key() -> bool:
	return _interaction.interact()


func _click_make(recipe_id: String) -> void:
	_make_button(recipe_id).pressed.emit()


## O jogador abre o painel e manda fabricar a espada: a sessão parte e o painel fecha.
func _start_a_sword() -> void:
	assert_true(_key(), "A tecla perto da oficina abre o painel.")
	assert_true(_workshop.is_open())
	_click_make(SWORD_RECIPE)
	assert_false(_workshop.is_open(), "O painel fecha ao partir.")
	assert_true(_bridge.peek_craft(_actor_id).active, "A sessão existe na economia.")


## A conta à mão da habilidade depois de `uses` usos da espada: `[nível, pontos]`.
func _expected_skill(uses: int) -> Array:
	var setup: CharacterSetup = CharacterSetup.from_dir()
	var forging: SkillDef
	for def: SkillDef in setup.skills.skills:
		if def.id == SKILL:
			forging = def
	var level: int = 0
	var points: int = 0
	for _use: int in uses:
		var outcome: SkillRule.Outcome = SkillRule.apply_use(forging, level, points, DIFFICULTY)
		level = outcome.level
		points = outcome.points
	return [level, points]


func _skill_text(uses: int) -> String:
	var expected: Array = _expected_skill(uses)
	return "Forja: Aprendiz, nível %d, pontos: %d" % [expected[0], expected[1]]


## Nenhum texto na tela (aviso, resultado da tecla e todos os rótulos e botões da oficina) é de chave que falta (`[chave.sem.texto]`).
func _assert_no_missing_text() -> void:
	var regex: RegEx = RegEx.create_from_string(KEY_FOR_MISSING_TEXT)
	var shown: Array[String] = [_prompt.text, _result.text]
	for node: Node in _workshop.find_children("*", "Label", true, false):
		shown.append((node as Label).text)
	for node: Node in _workshop.find_children("*", "Button", true, false):
		shown.append((node as Button).text)
	for text: String in shown:
		assert_null(regex.search(text), "Texto de chave que falta na tela: %s" % text)


func test_the_key_near_the_workshop_opens_the_panel_with_recipes_hints_skill_and_pack() -> void:
	assert_false(_workshop.is_open(), "Nasce fechado.")
	assert_false(_panel().visible)
	assert_eq(_prompt.text, "[E] Oficina", "Perto da oficina, o aviso próprio.")
	assert_true(_prompt.visible)
	assert_true(_key(), "A tecla perto da oficina vale.")
	assert_true(_workshop.is_open(), "O painel abriu.")
	assert_true(_panel().visible)
	assert_eq(_body.process_mode, Node.PROCESS_MODE_DISABLED, "O jogador fica parado enquanto o painel está aberto, como no mercado.")
	_interaction.refresh()
	assert_false(_prompt.visible, "A `InteractionView` fica bloqueada: sem aviso.")
	assert_false(_key(), "E sem efeito: só o painel lê a tecla.")
	assert_eq(_label(WorkshopLayout.TITLE_NAME).text, "Oficina")
	assert_eq(_label(WorkshopLayout.NAME_PREFIX + SWORD_RECIPE).text, "Espada")
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % HELD, "O material, quanto o jogador tem, a duração e a qualidade prevista.")
	assert_eq(_make_button(SWORD_RECIPE).text, "Fabricar")
	assert_false(_make_button(SWORD_RECIPE).disabled, "A espada é conhecida: botão ativo.")
	assert_false(_label(WorkshopLayout.HINT_PREFIX + SWORD_RECIPE).visible, "Sem dica na conhecida.")
	assert_eq(_label(WorkshopLayout.NAME_PREFIX + LIGHT_RECIPE).text, "Armadura leve")
	assert_eq(_label(WorkshopLayout.NAME_PREFIX + HEAVY_RECIPE).text, "Armadura pesada")
	for recipe_id: String in [LIGHT_RECIPE, HEAVY_RECIPE]:
		assert_true(_make_button(recipe_id).disabled, "%s é travada: botão desabilitado." % recipe_id)
		assert_true(_label(WorkshopLayout.HINT_PREFIX + recipe_id).visible, "E mostra a dica.")
	assert_eq(_label(WorkshopLayout.HINT_PREFIX + LIGHT_RECIPE).text, TEXT_LIGHT_HINT)
	assert_eq(_label(WorkshopLayout.HINT_PREFIX + HEAVY_RECIPE).text, TEXT_HEAVY_HINT)
	assert_eq(_label(WorkshopLayout.SKILL_NAME).text, _skill_text(0), "A linha da habilidade de forja.")
	assert_eq(_label(WorkshopLayout.PACK_NAME).text, TEXT_KIT_PACK, "O kit na mochila.")
	assert_false(_bar().visible, "Sem sessão, sem barra.")
	_assert_no_missing_text()
	_workshop.close()
	assert_false(_workshop.is_open())
	assert_eq(_body.process_mode, Node.PROCESS_MODE_INHERIT, "O jogador volta ao que era.")
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Oficina", "A `InteractionView` foi liberada.")


func test_the_panel_closes_with_cancel_with_the_interact_key_and_with_the_button() -> void:
	assert_true(_key())
	_workshop._input(_event(&"ui_cancel"))
	assert_false(_workshop.is_open(), "ui_cancel fecha, como no mercado.")
	assert_true(_key())
	_workshop._input(_event(InputActions.INTERACT))
	assert_false(_workshop.is_open(), "interact também fecha.")
	assert_true(_key())
	_button(WorkshopLayout.CLOSE_NAME).pressed.emit()
	assert_false(_workshop.is_open(), "E o botão Fechar.")
	_workshop._input(_event(InputActions.INTERACT))
	assert_false(_workshop.is_open(), "Fechado, o painel não reage à tecla (a `InteractionView` a lê).")
	assert_eq(_body.process_mode, Node.PROCESS_MODE_INHERIT)


func test_the_whole_cycle_start_the_bar_the_early_key_the_finish_and_a_second_cycle() -> void:
	var hash_before: String = _host.runner.world.state_hash()
	_workshop.refresh()
	assert_eq(_host.runner.world.state_hash(), hash_before, "Ler nunca muda o `state_hash`.")
	_start_a_sword()
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_STARTED, "A frase da resposta, na caixa de estado.")
	assert_true(_label(WorkshopLayout.NOTICE_NAME).visible)
	assert_true(_bar().visible and _label(WorkshopLayout.PROGRESS_NAME).visible, "A barra aparece com a sessão.")
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, "Fabricando Espada… 0%")
	assert_eq(_label(WorkshopLayout.REMAINING_NAME).text, "Faltam 20 min")
	assert_almost_eq(_bar().value, 0.0, BAR_TOLERANCE)
	assert_eq(_metal(), HELD, "O metal só é gasto na conclusão.")
	assert_eq(_body.process_mode, Node.PROCESS_MODE_INHERIT, "Fechou: o jogador está solto.")
	_advance(HALF_MINUTES)
	_workshop.refresh()
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, "Fabricando Espada… 50%", "O tempo passa pelo relógio do jogo.")
	assert_eq(_label(WorkshopLayout.REMAINING_NAME).text, "Faltam 10 min")
	assert_almost_eq(_bar().value, 0.5, BAR_TOLERANCE)
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Oficina", "Antes da hora o aviso segue Oficina.")
	assert_true(_key(), "A tecla antes da hora só abre o painel.")
	assert_true(_workshop.is_open())
	assert_eq([_metal(), _swords(), _bridge.peek_craft(_actor_id).active], [HELD, 1, true], "Nada foi concluído antes da hora.")
	assert_true(_make_button(SWORD_RECIPE).disabled, "Com a sessão andando o Fabricar fica desabilitado.")
	_workshop.close()
	_advance(HALF_MINUTES - 1)
	_workshop.refresh()
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Oficina", "Faltando um minuto, ainda não é Concluir.")
	assert_true(_key())
	assert_eq([_metal(), _swords()], [HELD, 1], "E nenhuma tecla concluiu.")
	_workshop.close()
	_advance(1)
	_workshop.refresh()
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Concluir", "Com a sessão pronta o aviso vira Concluir.")
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, "Fabricando Espada… 100%")
	assert_false(_label(WorkshopLayout.REMAINING_NAME).visible, "Pronta: nada falta.")
	assert_true(_key(), "A tecla conclui.")
	assert_false(_workshop.is_open(), "Concluir não abre o painel.")
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_FINISHED, "A mensagem diz o que foi fabricado e a qualidade.")
	assert_false(_bridge.peek_craft(_actor_id).active, "A sessão acabou.")
	assert_false(_bar().visible, "E a barra some.")
	assert_eq([_metal(), _swords()], [HELD - SWORD_METAL, 2], "O metal desceu 3 e a espada nova chegou.")
	var items: BridgePlayerItemsReplies.PlayerItemsReply = _bridge.peek_player_items(_actor_id)
	assert_eq([items.items.size(), items.items[2].def_id, items.items[2].quality, items.items[2].quality_tier], [3, "item_sword", 30, "common"], "A espada de qualidade 30 (Comum), a mais nova.")
	assert_eq(_label(WorkshopLayout.PACK_NAME).text, TEXT_KIT_PACK + " · Espada (Comum)", "Na lista \"Na mochila\".")
	assert_eq(_label(WorkshopLayout.SKILL_NAME).text, _skill_text(1), "A habilidade de forja subiu UM uso.")
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Oficina", "O aviso volta a Oficina.")
	assert_true(_host.economy.peek_goods_conservation().ok and _host.economy.peek_conservation().ok, "Os bens e o dinheiro fecham.")
	_start_a_sword()
	_advance(SWORD_MINUTES)
	_workshop.refresh()
	assert_true(_key(), "O segundo ciclo termina do mesmo jeito.")
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_FINISHED)
	assert_eq([_metal(), _swords()], [HELD - 2 * SWORD_METAL, 3], "Metal 0 e a terceira espada.")
	assert_eq(_label(WorkshopLayout.SKILL_NAME).text, _skill_text(2), "Dois usos.")
	assert_true(_host.economy.peek_goods_conservation().ok, "Os bens fecham.")
	_workshop.open()
	assert_eq(_label(WorkshopLayout.PACK_NAME).text, TEXT_KIT_PACK + " · Espada (Comum) · Espada (Comum)", "A lista reflete as três espadas.")
	_assert_no_missing_text()


func test_walking_away_cancels_the_session_and_the_message_comes_out() -> void:
	_start_a_sword()
	_advance(QUARTER_MINUTES)
	_workshop.refresh()
	assert_true(_bar().visible)
	assert_false(_label(WorkshopLayout.NOTICE_NAME).text == TEXT_CANCELLED, "Ainda não cancelou.")
	_stand_far()
	_workshop.refresh()
	assert_false(_bridge.peek_craft(_actor_id).active, "A ponte cancelou ao sair do alcance.")
	assert_true(_label(WorkshopLayout.NOTICE_NAME).visible)
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_CANCELLED, "A mensagem de cancelamento.")
	assert_false(_bar().visible, "A barra some.")
	assert_eq([_metal(), _swords()], [HELD, 1], "Nada foi gasto nem entregue.")
	_workshop.tick(WorkshopView.NOTICE_SECONDS + 0.1)
	assert_false(_label(WorkshopLayout.NOTICE_NAME).visible, "O aviso some depois de um tempo.")
	_stand_beside(WORKSHOP_POI)
	_workshop.refresh()
	assert_false(_label(WorkshopLayout.NOTICE_NAME).visible, "E não volta sozinho.")
	_assert_no_missing_text()


func test_without_metal_the_panel_says_so_and_stays_open_and_nothing_is_started() -> void:
	assert_true(_host.economy.request_transfer_goods(_actor_id, _market_id, METAL, HELD).ok, "O metal volta ao mercado.")
	assert_true(_key())
	_click_make(SWORD_RECIPE)
	assert_true(_workshop.is_open(), "Recusado: o painel continua aberto.")
	assert_eq(_label(WorkshopLayout.RESULT_NAME).text, TEXT_NO_MATERIAL, "A frase da resposta, na linha de resultado.")
	assert_false(_bridge.peek_craft(_actor_id).active, "Nenhuma sessão.")
	assert_eq([_metal(), _swords()], [0, 1])
	assert_false(_bar().visible)
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % 0, "E o número é o de agora: nenhum metal.")


func test_too_far_and_too_heavy_use_the_text_of_the_response() -> void:
	assert_true(_key())
	_stand_far()
	_click_make(SWORD_RECIPE)
	assert_true(_workshop.is_open())
	assert_eq(_label(WorkshopLayout.RESULT_NAME).text, TEXT_TOO_FAR, "Longe da oficina: a frase da ponte.")
	assert_false(_bridge.peek_craft(_actor_id).active)
	_stand_beside(WORKSHOP_POI)
	for _armor: int in HEAVY_ARMORS:
		assert_true(_host.character.request_create_item(_actor_id, "item_armor_heavy", 30).result.ok, "Armadura pesada na mochila.")
	_workshop.refresh()
	_click_make(SWORD_RECIPE)
	assert_eq(_label(WorkshopLayout.RESULT_NAME).text, TEXT_TOO_HEAVY, "A espada nova não cabe: a frase da ponte.")
	assert_false(_bridge.peek_craft(_actor_id).active)
	assert_eq(_metal(), HELD)
	_assert_no_missing_text()


func test_a_locked_recipe_sends_nothing_even_when_forced_and_a_taught_one_becomes_usable() -> void:
	assert_true(_key())
	for recipe_id: String in [LIGHT_RECIPE, HEAVY_RECIPE]:
		assert_true(_make_button(recipe_id).disabled)
		_make_button(recipe_id).pressed.emit()
		_workshop.start_craft(recipe_id)
	assert_eq(_label(WorkshopLayout.RESULT_NAME).text, "", "Nenhum pedido foi enviado: nem a recusa da ponte apareceu.")
	assert_false(_bridge.peek_craft(_actor_id).active, "Nenhuma sessão.")
	assert_eq(_metal(), HELD)
	_workshop.start_craft("forge_nothing")
	assert_false(_bridge.peek_craft(_actor_id).active, "Receita que não existe: nada.")
	assert_true(_host.character.request_learn_recipe(_actor_id, LIGHT_RECIPE).ok, "O instrutor ensina a armadura leve.")
	_workshop.refresh()
	assert_false(_make_button(LIGHT_RECIPE).disabled, "A ponte diz conhecida: o botão vale (a tela não decide).")
	assert_false(_label(WorkshopLayout.HINT_PREFIX + LIGHT_RECIPE).visible, "E a dica some.")
	assert_true(_make_button(HEAVY_RECIPE).disabled, "A pesada segue travada.")
	_click_make(LIGHT_RECIPE)
	assert_false(_workshop.is_open())
	var session: BridgePlayerCraftingReplies.CraftViewReply = _bridge.peek_craft(_actor_id)
	assert_eq([session.active, session.recipe_id, session.item_def_id], [true, LIGHT_RECIPE, "item_armor_light"], "A sessão é a da armadura leve.")
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, "Fabricando Armadura leve… 0%")
	assert_eq(_label(WorkshopLayout.REMAINING_NAME).text, "Faltam %d min" % LIGHT_MINUTES)


func test_the_numbers_follow_the_game_and_are_never_stale() -> void:
	assert_true(_key())
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % HELD)
	_give_metal(2)
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % HELD, "Sem releitura a tela ainda mostra o que leu.")
	_workshop.tick(WorkshopView.REFRESH_INTERVAL_S + 0.01)
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % (HELD + 2), "A leitura periódica traz o número de agora.")
	assert_true(_host.economy.request_transfer_goods(_actor_id, _market_id, METAL, 5).ok, "Parte do metal volta ao mercado.")
	_workshop.refresh()
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % (HELD + 2 - 5))
	_workshop.close()
	assert_true(_key(), "Ao reabrir também.")
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % (HELD + 2 - 5))


func test_with_the_clock_paused_nothing_is_sent() -> void:
	assert_true(_key())
	assert_true(_bridge.request_pause(true).ok)
	_workshop.refresh()
	assert_true(_make_button(SWORD_RECIPE).disabled, "Pausado, o botão fica desabilitado.")
	_click_make(SWORD_RECIPE)
	assert_false(_bridge.peek_craft(_actor_id).active, "Nada foi enviado.")
	assert_eq(_label(WorkshopLayout.RESULT_NAME).text, "")
	assert_true(_bridge.request_pause(false).ok)
	_workshop.refresh()
	assert_false(_make_button(SWORD_RECIPE).disabled, "Andando, o botão vale de novo.")
	_click_make(SWORD_RECIPE)
	assert_true(_bridge.peek_craft(_actor_id).active, "E parte.")
	_advance(SWORD_MINUTES)
	_workshop.refresh()
	assert_true(_bridge.request_pause(true).ok)
	_interaction.refresh()
	_workshop.activate()
	assert_true(_bridge.peek_craft(_actor_id).active, "Pausado, a tecla não conclui.")
	assert_eq([_metal(), _swords()], [HELD, 1])


func test_save_and_load_in_the_middle_of_the_craft_bring_the_same_bar_back_without_a_cancel_warning() -> void:
	_start_a_sword()
	_advance(8)
	_workshop.refresh()
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, "Fabricando Espada… 40%")
	assert_true(_app.quick_save().ok, "O jogo salva no meio da fabricação.")
	_advance(6)
	_workshop.refresh()
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, "Fabricando Espada… 70%", "O jogo seguiu.")
	assert_true(_app.quick_load().ok, "E o load devolve o mundo salvo.")
	_workshop.refresh()
	assert_true(_bar().visible, "A vista antiga volta com a barra.")
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, "Fabricando Espada… 40%", "A mesma barra de antes do load.")
	assert_almost_eq(_bar().value, 0.4, BAR_TOLERANCE)
	assert_eq(_label(WorkshopLayout.REMAINING_NAME).text, "Faltam 12 min")
	assert_ne(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_CANCELLED, "O load não é cancelamento.")
	var fresh: WorkshopView = WorkshopView.new()
	add_child_autofree(fresh)
	assert_true(fresh.setup(_app.peek_bridge(), _texts, _actor_id, []), "A cena recriada monta uma vista nova sobre a ponte renovada.")
	assert_eq((fresh.find_child(WorkshopLayout.PROGRESS_NAME, true, false) as Label).text, "Fabricando Espada… 40%", "A vista nova mostra a mesma barra.")
	assert_almost_eq((fresh.find_child(WorkshopLayout.BAR_NAME, true, false) as ProgressBar).value, 0.4, BAR_TOLERANCE)
	_advance(12)
	_workshop.refresh()
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Concluir", "Passados os 12 minutos, pronta.")
	assert_true(_key())
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_FINISHED)
	assert_eq([_metal(), _swords()], [HELD - SWORD_METAL, 2], "Depois do load a espada sai do mesmo jeito.")


func test_loading_a_save_made_before_the_session_is_not_a_cancellation() -> void:
	assert_true(_app.quick_save().ok, "Salva antes de fabricar.")
	_start_a_sword()
	_advance(5)
	_workshop.refresh()
	assert_true(_bar().visible)
	assert_true(_app.quick_load().ok, "O load troca o mundo: a sessão some.")
	_workshop.refresh()
	assert_false(_bar().visible, "Sem sessão no mundo carregado.")
	assert_ne(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_CANCELLED, "E sem aviso de cancelamento: o relógio recuou, foi troca de mundo (só resta o aviso da partida).")


func test_without_a_game_the_view_stays_quiet_and_says_unavailable() -> void:
	var bare: SimBridge = SimBridge.new(null, null)
	var lonely: WorkshopView = WorkshopView.new()
	add_child_autofree(lonely)
	assert_true(lonely.setup(bare, _texts, _actor_id, []), "Ponte sem jogo: monta e fica quieta.")
	assert_false((lonely.find_child(WorkshopLayout.STATUS_NAME, true, false) as Control).visible, "Sem leitura, nada de barra nem aviso.")
	lonely.activate()
	assert_true(lonely.is_open(), "O painel abre...")
	assert_eq((lonely.find_child(WorkshopLayout.RESULT_NAME, true, false) as Label).text, TEXT_UNAVAILABLE, "...e diz que a oficina não está disponível.")
	assert_false((lonely.find_child(WorkshopLayout.RECIPES_NAME, true, false) as Control).visible, "Sem lista de receitas.")
	lonely.start_craft(SWORD_RECIPE)
	lonely.finish_craft()
	lonely.tick(1.0)
	lonely.close()
	assert_false(lonely.is_open(), "E fecha: nada travou.")


func test_every_craft_response_key_has_a_real_text() -> void:
	var keys: Array[String] = [BridgePlayerCraftingReplies.KEY_STARTED, BridgePlayerCraftingReplies.KEY_FINISHED, BridgePlayerCraftingReplies.FALLBACK_KEY]
	keys.append_array(BridgePlayerCraftingReplies.FAILURE_KEYS.values())
	assert_eq(keys.size(), 11, "As 11 chaves `craft.*` do contrato com a ponte.")
	for key: String in keys:
		assert_true(_texts.has_key(key), "A chave %s existe no catálogo." % key)
	assert_eq(_text("craft.failed"), "Não foi possível fabricar agora.", "A falha de integridade tem uma frase fixa e genérica, sem detalhe técnico.")


func test_the_pack_line_marks_the_equipped_pieces_and_unmarks_the_stored_one() -> void:
	var sword_id: int = 0
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		if item.def_id == "item_sword":
			sword_id = item.item_id
	assert_true(_host.character.request_equip(_actor_id, sword_id).ok)
	_workshop.open()
	assert_eq(_label(WorkshopLayout.PACK_NAME).text, "Na mochila: Espada (Comum, equipada) · Armadura leve (Comum)", "Só a peça equipada é marcada.")
	assert_true(_host.character.request_unequip(_actor_id, "weapon").ok)
	_workshop.refresh()
	assert_eq(_label(WorkshopLayout.PACK_NAME).text, TEXT_KIT_PACK, "Guardada, a marca sai.")
