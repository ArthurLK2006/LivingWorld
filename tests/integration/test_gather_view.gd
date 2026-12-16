extends GutTest
## LW-160e: a interface da coleta (`GatherView`, `GatherViewModel` e o ramo de coleta da `InteractionView`), sem janela, com o jogo REAL (`GameAppNode.start_default_game`: terreno, pontos, economia e habilidades reais), a ponte real e os textos reais
## (`data/text/pt_br.json`), no molde de `test_market_view.gd` e de `test_bridge_player_gathering.gd`: o `PlayerBody` real nasce e abre a conta (100 moedas), a `InteractionView` e a `GatherView` são ligadas como a cena principal as liga (`gather_requested`
## chama `refresh`) e o jogador fica a 2 m do bosque (`poi_wood_a`) com a ferramenta na mochila (vinda do mercado por transferência de depuração, como no teste da ponte: a compra é de outros testes). Confere: a tecla INICIA a coleta (a atividade existe,
## a barra aparece, o texto é o da chave); o tempo faz a barra andar e, no fim, a tela ENTREGA sozinha UMA vez (a mochila ganha a madeira, a barra some, o resultado aparece, `GoodsGathered` sai uma vez e nada se repete); a entrega recusada por peso NÃO se repete
## sozinha (só pela tecla); sair do alcance cancela; com o relógio pausado nada é enviado; o ponto de teste, o aviso e a recusa sem ferramenta seguem as chaves certas; os marcadores têm cor por tipo; a tela some sem conta; nenhum texto de chave que falta;
## e ler (abrir, atualizar) nunca muda o `state_hash`. O NPC e o mercado como alvo da tecla seguem em `test_interaction_view.gd` e `test_market_view.gd`, sem mudança.

const SETTLEMENT: String = "test_settlement_a"
const WOOD_POI: String = "poi_wood_a"
const ORE_POI: String = "poi_ore_b"
const TEST_POI: String = "test_marker_near"
const WOOD_NODE: String = "node_wood_a"
const WOOD: String = "wood"
const ORE: String = "ore"
const BREAD: String = "bread"
## A ferramenta que o nó de madeira pede (S6b: machado nível 1; o bem genérico `tool` já não coleta madeira).
const TOOL: String = "axe_stone"
const UNKNOWN_ACTOR: int = 999999
const WOOD_MINUTES: int = 5
const HALF_MINUTES: int = 3
const BESIDE_M: float = 2.0
const NEAR_M: float = 1.0
const FAR_M: float = 80.0
const WOOD_WEIGHT: int = 5
const MAX_FILL: int = 80
const ORE_TAKEN_BACK: int = 5
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4
const BAR_TOLERANCE: float = 0.001
const KEY_FOR_MISSING_TEXT: String = "\\[[a-z_]+(\\.[a-z_]+)+\\]"

var _texts: UiText
var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _terrain_view: TerrainView
var _reference: Node3D
var _body: PlayerBody
var _prompt: Label
var _result: Label
var _interaction: InteractionView
var _gather: GatherView
var _actor_id: int = 0
var _market_id: int = 0
## O que cada `GoodsGathered` entregou (o evento sai UM por coleta concluída).
var _delivered: Array[int] = []


func before_all() -> void:
	var texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts.result.ok, texts.result.message)
	_texts = texts.texts


## O jogo real com o `PlayerBody` nascido (conta aberta, 100 moedas, sem ferramenta), a `InteractionView` e a `GatherView` ligadas como a cena principal as liga. Nenhum quadro de física depois daqui: o corpo só vai aonde o teste o põe.
func before_each() -> void:
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	_terrain_view = TerrainView.new()
	add_child_autofree(_terrain_view)
	_terrain_view.setup(_bridge)
	_terrain_view.set_focus(_point_position(WOOD_POI))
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
	_gather = GatherView.new()
	add_child_autofree(_gather)
	assert_true(_gather.setup(_bridge, _texts, _actor_id))
	_interaction.gather_requested.connect(_gather.refresh)
	_delivered.clear()
	_host.runner.world.context.events.subscribe("GoodsGathered", func(event: SimEvent) -> void: _delivered.append((event as GoodsGathered).quantity))


func after_each() -> void:
	_app.free()
	_host.runner.finish()
	_host.free()


func _text(key: String, values: Dictionary = {}) -> String:
	return _texts.get_text(key, values)


func _label(node_name: String) -> Label:
	return _gather.find_child(node_name, true, false) as Label


func _bar() -> ProgressBar:
	return _gather.find_child(GatherView.BAR_NAME, true, false) as ProgressBar


func _point(poi_id: String) -> BridgeReplies.PointReply:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == poi_id:
			return point
	assert_true(false, "O ponto %s existe nos dados reais." % poi_id)
	return null


func _point_position(poi_id: String) -> Vector3:
	var point: BridgeReplies.PointReply = _point(poi_id)
	return Vector3(point.x, point.y, point.z)


## Põe o corpo em `position` e relata a posição pela PONTE (o relato cancela a coleta se sair do alcance), sem avançar a física; a `InteractionView` reavalia o alvo.
func _stand_at(position: Vector3) -> void:
	_body.global_position = position
	var reported: Result = _bridge.request_report_position(_actor_id, position, 0.0)
	assert_true(reported.ok, reported.message)
	_interaction.refresh()


func _stand_beside(poi_id: String) -> void:
	_stand_at(_point_position(poi_id) + Vector3(-BESIDE_M, 0.0, 0.0))


## Transferência de depuração da economia: do mercado para a mochila do jogador.
func _give(good_id: String, quantity: int) -> Result:
	return _host.economy.request_transfer_goods(_market_id, _actor_id, good_id, quantity)


func _owned(good_id: String) -> int:
	for held: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if held["good_id"] == good_id:
			return int(held["quantity"])
	return 0


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


## O jogador com a ferramenta, ao lado do bosque, aperta a tecla: a coleta de madeira parte.
func _start_gathering() -> void:
	assert_true(_give(TOOL, 1).ok, "A ferramenta vai do mercado para a mochila.")
	_stand_beside(WOOD_POI)
	assert_true(_interaction.interact(), "A tecla perto do bosque, com a ferramenta, inicia a coleta.")


## A linha da mochila que a tela deve mostrar, com `items` já escritos e o peso lido da ponte.
func _expected_pack(items: String) -> String:
	var player: BridgePlayerEconomyReplies.PlayerEconomyReply = _bridge.peek_player_economy(_actor_id)
	return "Mochila: %s · Peso: %d de %d" % [items, player.carried_weight, player.capacity]


## Enche a mochila até nem uma madeira caber (minério e depois pão, de um em um, até a economia recusar).
func _fill_the_pack() -> void:
	for good_id: String in [ORE, BREAD]:
		for _unit: int in MAX_FILL:
			if not _give(good_id, 1).ok:
				break
	var player: BridgePlayerEconomyReplies.PlayerEconomyReply = _bridge.peek_player_economy(_actor_id)
	assert_lt(player.capacity - player.weight, WOOD_WEIGHT, "A mochila está cheia: nem uma madeira cabe.")


func _marker_color(poi_id: String) -> Color:
	return ((_interaction.marker_of(poi_id).mesh as CylinderMesh).material as StandardMaterial3D).albedo_color


## Nenhum texto na tela (aviso, resultado da tecla e os rótulos da tela da coleta) é de chave que falta (`[chave.sem.texto]`).
func _assert_no_missing_text() -> void:
	var regex: RegEx = RegEx.create_from_string(KEY_FOR_MISSING_TEXT)
	var shown: Array[String] = [_prompt.text, _result.text]
	for node: Node in _gather.find_children("*", "Label", true, false):
		shown.append((node as Label).text)
	for text: String in shown:
		assert_null(regex.search(text), "Texto de chave que falta na tela: %s" % text)


func test_the_key_near_the_wood_starts_the_gathering_and_the_bar_appears() -> void:
	assert_true(_gather.visible, "Com a conta aberta a tela existe, mesmo sem coleta.")
	assert_false(_bar().visible, "Sem coleta, sem barra.")
	_start_gathering()
	var view: BridgePlayerGatheringReplies.GatherViewReply = _bridge.peek_gather(_actor_id)
	assert_eq([view.active, view.node_id, view.poi_id, view.good_id], [true, WOOD_NODE, WOOD_POI, WOOD], "A atividade existe na economia.")
	assert_eq(_result.text, "Você começa a coletar.", "O texto da chave da resposta, no rótulo da `InteractionView`.")
	assert_true(_result.visible)
	assert_true(_bar().visible and _label(GatherView.PROGRESS_NAME).visible, "A barra aparece com a coleta.")
	assert_eq(_label(GatherView.PROGRESS_NAME).text, "Coletando Madeira… 0%")
	assert_almost_eq(_bar().value, 0.0, BAR_TOLERANCE)
	assert_eq(_label(GatherView.PACK_NAME).text, _expected_pack("Machado de pedra 1"), "A mochila só tem o machado.")
	assert_false(_interaction.interact(), "Apertar de novo durante a coleta é recusado pela ponte.")
	assert_eq(_result.text, "Você já está coletando.")
	_assert_no_missing_text()


func test_the_bar_walks_with_the_time_and_the_view_delivers_by_itself_exactly_once() -> void:
	_start_gathering()
	_advance(HALF_MINUTES)
	_gather.refresh()
	assert_eq(_label(GatherView.PROGRESS_NAME).text, "Coletando Madeira… 60%")
	assert_almost_eq(_bar().value, 3.0 / 5.0, BAR_TOLERANCE)
	_advance(WOOD_MINUTES - HALF_MINUTES - 1)
	_gather.refresh()
	assert_eq(_label(GatherView.PROGRESS_NAME).text, "Coletando Madeira… 80%")
	var expected: int = _bridge.peek_gather(_actor_id).quantity
	assert_gt(expected, 0, "A coleta rende madeira.")
	assert_eq([_delivered.size(), _owned(WOOD)], [0, expected - 1], "Faltando 1 minuto, as unidades cumpridas já estão na mochila; o evento é só no fim.")
	assert_eq(_label(GatherView.PACK_NAME).text, _expected_pack("Machado de pedra 1 · Madeira %d" % (expected - 1)), "A linha da mochila mostra as unidades entrando.")
	_advance(1)
	_gather.refresh()
	assert_false(_bridge.peek_gather(_actor_id).active, "Entregue: a atividade acabou.")
	assert_eq(_owned(WOOD), expected, "A mochila ganhou a madeira.")
	_advance(1)
	assert_eq(_delivered, [expected] as Array[int], "O `GoodsGathered` saiu uma vez (o evento sai no passo seguinte à entrega).")
	assert_false(_bar().visible or _label(GatherView.PROGRESS_NAME).visible, "Depois da entrega a barra some.")
	assert_true(_label(GatherView.RESULT_NAME).visible)
	assert_eq(_label(GatherView.RESULT_NAME).text, "Coleta concluída.")
	assert_eq(_label(GatherView.PACK_NAME).text, _expected_pack("Machado de pedra 1 · Madeira %d" % expected))
	for _round: int in 5:
		_gather.tick(GatherView.REFRESH_INTERVAL_S)
	assert_eq([_delivered, _owned(WOOD), _label(GatherView.RESULT_NAME).text], [[expected] as Array[int], expected, "Coleta concluída."], "Nada se repete depois da entrega.")
	_assert_no_missing_text()


func test_the_result_text_goes_away_after_a_few_seconds() -> void:
	_start_gathering()
	_advance(WOOD_MINUTES)
	_gather.refresh()
	assert_true(_label(GatherView.RESULT_NAME).visible)
	_gather.tick(GatherView.RESULT_TEXT_SECONDS - 0.5)
	assert_true(_label(GatherView.RESULT_NAME).visible, "Antes dos 5 s o texto ainda está na tela.")
	_gather.tick(1.0)
	assert_false(_label(GatherView.RESULT_NAME).visible, "Depois dos 5 s o texto some.")


func test_a_delivery_refused_by_weight_is_not_repeated_by_itself_and_the_key_delivers_later() -> void:
	_start_gathering()
	_fill_the_pack()  # antes de tudo: as unidades entram durante a coleta (18.10)
	_advance(WOOD_MINUTES)
	var expected: int = _bridge.peek_gather(_actor_id).quantity
	_gather.refresh()
	assert_true(_bridge.peek_gather(_actor_id).active, "Recusada: a coleta continua pronta.")
	assert_eq(_label(GatherView.RESULT_NAME).text, "Você não consegue carregar mais nada.")
	assert_eq([_delivered.size(), _owned(WOOD)], [0, 0], "Nada foi entregue.")
	assert_true(_host.economy.request_transfer_goods(_actor_id, _market_id, ORE, ORE_TAKEN_BACK).ok, "Abre espaço: agora uma nova tentativa daria certo.")
	_gather.refresh()
	for _round: int in 4:
		_gather.tick(GatherView.REFRESH_INTERVAL_S)
	assert_eq([_bridge.peek_gather(_actor_id).active, _delivered.size(), _owned(WOOD)], [true, 0, 0], "A tela NÃO repete sozinha a entrega recusada.")
	assert_true(_interaction.interact(), "A tecla de novo entrega.")
	assert_eq(_result.text, "Coleta concluída.")
	_advance(1)
	assert_eq([_delivered, _owned(WOOD)], [[expected] as Array[int], expected])
	assert_false(_bar().visible, "Entregue pela tecla: a tela segue na hora (o sinal) e a barra some.")


func test_the_key_delivers_a_ready_gathering_even_before_the_view_does() -> void:
	_start_gathering()
	_advance(WOOD_MINUTES)
	var expected: int = _bridge.peek_gather(_actor_id).quantity
	assert_true(_interaction.interact(), "Coleta pronta: a tecla pede a entrega.")
	assert_eq(_result.text, "Coleta concluída.")
	_advance(1)
	assert_eq([_delivered, _owned(WOOD), _bridge.peek_gather(_actor_id).active], [[expected] as Array[int], expected, false])
	assert_false(_bar().visible, "A tela soube do pedido e já escondeu a barra.")
	_gather.refresh()
	assert_eq(_delivered.size(), 1, "A tela não entrega de novo.")
	assert_false(_label(GatherView.RESULT_NAME).visible, "Entregue pela tecla: a tela não confunde o sumiço da coleta com cancelamento.")


func test_walking_out_of_reach_cancels_and_the_bar_goes_away() -> void:
	_start_gathering()
	_advance(HALF_MINUTES)
	_stand_at(_point_position(WOOD_POI) + Vector3(-FAR_M, 0.0, 0.0))
	_gather.refresh()
	assert_false(_bridge.peek_gather(_actor_id).active, "Longe do bosque a ponte cancela a coleta.")
	assert_false(_bar().visible or _label(GatherView.PROGRESS_NAME).visible, "Cancelada: a barra some.")
	_advance(WOOD_MINUTES)
	_gather.refresh()
	assert_eq([_owned(WOOD), _delivered.size()], [1, 0], "Afastou no meio (3 de 5 minutos): entra a parte cumprida, sem o evento, e nada mais depois.")
	assert_true(_label(GatherView.RESULT_NAME).visible)
	assert_eq(_label(GatherView.RESULT_NAME).text, "Você se afastou: a coleta foi cancelada.", "Cancelada: o aviso da chave de cancelamento.")
	_assert_no_missing_text()
	_gather.tick(GatherView.RESULT_TEXT_SECONDS + 1.0)
	assert_false(_label(GatherView.RESULT_NAME).visible, "O aviso some depois de alguns segundos.")


func test_with_the_clock_paused_nothing_is_sent() -> void:
	_start_gathering()
	_advance(WOOD_MINUTES)
	var expected: int = _bridge.peek_gather(_actor_id).quantity
	assert_true(_bridge.request_pause(true).ok)
	var text_before: String = _result.text
	_gather.refresh()
	_gather.tick(GatherView.REFRESH_INTERVAL_S)
	assert_false(_interaction.interact(), "Pausado, a tecla não envia nada.")
	assert_eq([_bridge.peek_gather(_actor_id).active, _owned(WOOD), _delivered.size(), _result.text], [true, expected - 1, 0, text_before], "Pausado: a tela não entrega e a tecla não mostra nada novo (as cumpridas já tinham entrado).")
	assert_true(_bridge.request_pause(false).ok)
	_gather.refresh()
	_advance(1)
	assert_eq([_delivered.size(), _bridge.peek_gather(_actor_id).active], [1, false], "Com o relógio andando a tela entrega.")


func test_the_other_points_keep_their_text_and_prompt_and_nothing_is_gathered() -> void:
	var test_point: BridgeReplies.PointReply = _point(TEST_POI)
	_stand_at(Vector3(test_point.x + NEAR_M, test_point.y, test_point.z))
	assert_eq(_prompt.text, "[E] Interagir", "O ponto comum segue com o aviso de sempre.")
	assert_true(_interaction.interact())
	assert_eq(_result.text, _text(test_point.text_key), "O texto do ponto de teste continua o do ponto.")
	assert_false(_bridge.peek_gather(_actor_id).active, "Nada foi coletado.")
	assert_false(_bar().visible)
	_stand_beside(WOOD_POI)
	assert_eq(_prompt.text, "[E] Coletar", "O ponto de coleta tem o aviso próprio.")
	_assert_no_missing_text()


func test_the_key_near_the_wood_without_a_tool_is_refused_with_its_text() -> void:
	_stand_beside(WOOD_POI)
	assert_false(_interaction.interact())
	assert_eq(_result.text, "Você precisa de uma ferramenta para coletar aqui.")
	assert_false(_bridge.peek_gather(_actor_id).active)
	assert_false(_bar().visible, "Recusada: nenhuma barra.")
	assert_true(_gather.visible, "A mochila segue à vista.")
	assert_eq(_label(GatherView.PACK_NAME).text, _expected_pack("sem bens"), "Sem bens: a frase diz isso (o peso ainda conta as peças) e o peso.")
	_assert_no_missing_text()


func test_each_kind_of_point_has_its_own_marker_color() -> void:
	var plain: Color = _marker_color(TEST_POI)
	var wood: Color = _marker_color(WOOD_POI)
	var ore: Color = _marker_color(ORE_POI)
	assert_eq(plain, InteractionView.MARKER_COLOR, "O ponto comum segue ciano.")
	assert_ne(wood, plain, "O bosque tem cor própria.")
	assert_ne(ore, plain, "A jazida tem cor própria.")
	assert_ne(wood, ore, "Bosque e jazida se distinguem.")


func test_without_an_account_or_a_game_the_panel_stays_hidden() -> void:
	var stranger: GatherView = GatherView.new()
	add_child_autofree(stranger)
	assert_true(stranger.setup(_bridge, _texts, UNKNOWN_ACTOR), "Ator sem conta: a tela se monta e fica escondida.")
	assert_false(stranger.visible)
	stranger.tick(GatherView.REFRESH_INTERVAL_S)
	assert_false(stranger.visible)
	var bare: GatherView = GatherView.new()
	add_child_autofree(bare)
	assert_true(bare.setup(SimBridge.new(null, null), _texts, _actor_id), "Ponte sem jogo: a tela se monta e fica escondida.")
	assert_false(bare.visible)
	assert_true(_gather.visible, "A tela do jogador com conta aparece.")


func test_reading_and_refreshing_never_change_the_state_hash() -> void:
	assert_true(_give(TOOL, 1).ok)
	_stand_beside(WOOD_POI)
	var idle_hash: String = _host.runner.world.state_hash()
	for _round: int in 5:
		_gather.refresh()
		_gather.tick(GatherView.REFRESH_INTERVAL_S)
		_interaction.refresh()
	assert_eq(_host.runner.world.state_hash(), idle_hash, "Abrir e atualizar a tela, sem coleta, não muda o estado.")
	assert_true(_interaction.interact())
	_advance(HALF_MINUTES)
	var running_hash: String = _host.runner.world.state_hash()
	for _round: int in 5:
		_gather.refresh()
		_gather.tick(GatherView.REFRESH_INTERVAL_S)
	assert_eq(_host.runner.world.state_hash(), running_hash, "Atualizar a tela com a coleta andando também não muda o estado.")


func test_the_skill_line_shows_the_proficiency_and_follows_it_up_after_a_delivery() -> void:
	var tier_names: Dictionary[String, String] = {"apprentice": "Aprendiz", "professional": "Profissional", "master": "Mestre"}
	var before: BridgePlayerGatheringReplies.GatherSkillReply = _bridge.peek_gather_skill(_actor_id)
	assert_true(before.result.ok, before.result.message)
	assert_eq([before.tier, before.points], ["apprentice", 0], "Quem nunca coletou é aprendiz, com 0 pontos.")
	assert_true(_label(GatherView.SKILL_NAME).visible)
	assert_eq(_label(GatherView.SKILL_NAME).text, "Coleta: Aprendiz, nível %d, pontos: 0" % before.level, "A linha da proficiência vem da ponte.")
	_start_gathering()
	_advance(WOOD_MINUTES)
	_gather.refresh()
	_advance(1)
	assert_eq(_delivered.size(), 1, "A tela entregou a coleta (o evento sai no passo seguinte).")
	_gather.refresh()
	var after: BridgePlayerGatheringReplies.GatherSkillReply = _bridge.peek_gather_skill(_actor_id)
	assert_gt(after.points, before.points, "A habilidade subiu no passo seguinte à entrega.")
	var expected: String = "Coleta: %s, nível %d, pontos: %d" % [tier_names[after.tier], after.level, after.points]
	assert_eq(_label(GatherView.SKILL_NAME).text, expected, "A linha reflete a habilidade no refresh seguinte.")
	_assert_no_missing_text()
