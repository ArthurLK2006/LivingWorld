extends GutTest
## LW-160d2 (docs/modules/bridge.md, "Coleta"; docs/modules/economy.md, 18.10): a ponte da coleta do JOGADOR (`BridgePlayerGathering`, atrás do `SimBridge`) com o jogo REAL (`GameAppNode.start_default_game`: terreno, pontos, economia e habilidades reais; só `--headless`).
## O jogador nasce, abre a conta (100 moedas) e fica a 2 m do `poi_wood_a`. Confere a ORDEM das recusas (ator, ponto sem nó, alcance, ferramenta: longe vence a economia), o patamar lido da habilidade, o fim da coleta (antes, no fim, longe, sem atividade), o cancelamento (e que ele não entrega),
## o cancelamento ao SAIR do alcance pelo relato de posição (com a posição GUARDADA; sem atividade o relato só pergunta uma vez à economia), as consultas (`peek_gather`, `peek_gather_nodes`, o `poi_id` do nó), a ponte sem jogo ou sem módulos, as chaves de texto e o `SKILL_ID`.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1603
const START_MINUTE: int = 1000
const WOOD_POI: String = "poi_wood_a"
const WOOD_NODE: String = "node_wood_a"
const ORE_NODE: String = "node_ore_b"
const IRON_NODE: String = "node_iron_c"
const WOOD: String = "wood"
## A ferramenta que o nó de madeira pede (S6b: machado nível 1; o bem genérico `tool` já não coleta madeira).
const TOOL: String = "axe_stone"
const MARKER_POI: String = "test_marker_near"
const UNKNOWN_POI: String = "poi_nowhere"
const SETTLEMENT: String = "test_settlement_a"
const UNKNOWN_ACTOR: int = 999999
## Madeira (`resource_nodes.json`): 5 minutos por coleta. O rendimento do patamar é a conta de `gather_tiers.json` (pontos-base sobre 10000), feita aqui com os dados lidos.
const WOOD_MINUTES: int = 5
const BASIS_POINTS: int = 10000
const BESIDE_M: float = 2.0
const FAR_M: float = 80.0
const SKILL_DIFFICULTY: int = 100
const MAX_SKILL_USES: int = 5000
const MAX_STEPS: int = 200
## Os patamares de `gather_tiers.json`, do menor ao maior.
const TIERS: Array[String] = ["apprentice", "professional", "master"]
const KEY_STARTED: String = "gather.started"
const KEY_FINISHED: String = "gather.finished"
const KEY_FAILED: String = "gather.failed"

var _terrain: TerrainData
var _definitions: EconomyDefinitions
var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _actor_id: int = 0
var _wood_position: Vector3


## Uma economia que só CONTA as perguntas e os comandos que a ponte lhe faz (sem estado: responde como a de um dono sem atividade).
class CountingEconomy:
	extends EconomyModule

	var activity_peeks: int = 0
	var node_peeks: int = 0
	var cancels: int = 0

	func peek_activity(_owner_id: int) -> ActivityReplies.ActivityQuery:
		activity_peeks += 1
		return ActivityReplies.ActivityQuery.new(Result.success())

	func peek_resource_node(_node_id: String) -> ResourceNodeReplies.ResourceNodeQuery:
		node_peeks += 1
		return ResourceNodeReplies.ResourceNodeQuery.new(Result.success())

	func request_cancel_activity(_owner_id: int, _carried_item_weight: int = 0) -> Result:
		cancels += 1
		return Result.success()


## Um `InteractionService` falso: a decisão do alcance é a que o teste mandar, SEM olhar a distância (prova que a ponte PERGUNTA ao `world` e usa a resposta dele, em vez de medir por conta própria).
class FakeReach:
	extends InteractionService

	var answer: Result = Result.success()
	var asked: int = 0

	func peek_within_reach(_actor_position: Vector3, _poi_id: String) -> Result:
		asked += 1
		return answer


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	_definitions = setup.definitions


func after_each() -> void:
	if _host == null:
		return
	_app.free()
	if _host.runner != null:
		_host.runner.finish()
	_host.free()
	_host = null


## O jogo real com o jogador nascido, com a conta aberta e a 2 m do bosque (`poi_wood_a`), SEM ferramenta (`_give_tool` a dá).
func _open_game() -> void:
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	var spawned: BridgeReplies.SpawnCharacterReply = _bridge.request_spawn_character()
	assert_true(spawned.result.ok, spawned.result.message)
	_actor_id = spawned.actor_id
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	_wood_position = _point_position(WOOD_POI)
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok, "O jogador começa junto ao bosque.")


func _point_position(poi_id: String) -> Vector3:
	for point: PointOfInterest in _host.interaction.peek_points():
		if point.id == poi_id:
			return point.position
	assert_true(false, "O ponto %s existe nos dados reais." % poi_id)
	return Vector3.ZERO


## Relata pela PONTE (o relato cancela a coleta se sair do alcance) a posição a `offset` metros do ponto do bosque.
func _move(offset: Vector3) -> Result:
	return _bridge.request_report_position(_actor_id, _wood_position + offset, 0.0)


func _move_far() -> Result:
	return _move(Vector3(-FAR_M, 0.0, 0.0))


func _give_tool() -> void:
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, TOOL, 1).ok, "A ferramenta vai do mercado para a mochila.")


func _start() -> BridgePlayerGatheringReplies.StartReply:
	return _bridge.request_start_gather(_actor_id, WOOD_POI)


## Parte a coleta que o teste espera que dê certo.
func _start_ok() -> BridgePlayerGatheringReplies.StartReply:
	var started: BridgePlayerGatheringReplies.StartReply = _start()
	assert_true(started.result.ok, started.result.message)
	return started


func _now() -> int:
	return _host.runner.world.context.clock.total_minutes()


func _advance_to(minute: int) -> void:
	for step: int in MAX_STEPS:
		if _now() >= minute:
			return
		_host.runner.run_steps(1)
	assert_true(_now() >= minute, "O relógio chegou ao minuto %d." % minute)


## Quantas unidades de `good_id` o jogador tem (a ponte copia o inventário da economia).
func _owned(good_id: String) -> int:
	for row: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if row["good_id"] == good_id:
			var quantity: int = row["quantity"]
			return quantity
	return 0


## O rendimento da madeira no patamar (a conta dos dados reais: unidades-base do nó vezes os pontos-base do patamar, para baixo).
func _expected_yield(tier_id: String) -> int:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_definitions, WOOD_NODE)
	for tier: GatherTierDef in _definitions.gather_tiers:
		if tier.id == tier_id:
			return IntMath.floor_div(node.yield_units * tier.yield_bp, BASIS_POINTS)
	return -1


## Usa a habilidade `gathering` até o patamar pedido (pela API pública do `character`).
func _raise_gathering_to(tier: String) -> void:
	for use: int in MAX_SKILL_USES:
		if _host.character.peek_skill(_actor_id, BridgePlayerGathering.SKILL_ID).tier == tier:
			return
		var used: SkillUseResult = _host.character.request_use_skill(_actor_id, BridgePlayerGathering.SKILL_ID, SKILL_DIFFICULTY)
		assert_true(used.result.ok, used.result.message)
	assert_eq(_host.character.peek_skill(_actor_id, BridgePlayerGathering.SKILL_ID).tier, tier, "A habilidade chegou ao patamar %s." % tier)


func _codes(bridge: SimBridge, actor_id: int) -> Array[String]:
	return [bridge.request_start_gather(actor_id, WOOD_POI).result.code, bridge.request_finish_gather(actor_id).result.code, bridge.request_cancel_gather(actor_id).code, bridge.peek_gather(actor_id).result.code, bridge.peek_gather_nodes().result.code]


func test_a_start_beside_the_wood_opens_the_activity_and_reports_it() -> void:
	_open_game()
	_give_tool()
	var now: int = _now()
	var started: BridgePlayerGatheringReplies.StartReply = _start_ok()
	assert_eq([started.node_id, started.ends_minute, started.text_key], [WOOD_NODE, now + WOOD_MINUTES, KEY_STARTED])
	var view: BridgePlayerGatheringReplies.GatherViewReply = _bridge.peek_gather(_actor_id)
	assert_true(view.result.ok, view.result.message)
	assert_eq([view.active, view.node_id, view.poi_id, view.good_id, view.started_minute, view.ends_minute, view.remaining_minutes, view.quantity], [true, WOOD_NODE, WOOD_POI, WOOD, now, now + WOOD_MINUTES, WOOD_MINUTES, _expected_yield(TIERS[0])])
	assert_true(_host.economy.peek_resource_node(WOOD_NODE).opened, "A partida abre o nó.")


func test_without_an_activity_the_view_is_inactive_and_empty() -> void:
	_open_game()
	var view: BridgePlayerGatheringReplies.GatherViewReply = _bridge.peek_gather(_actor_id)
	assert_true(view.result.ok, view.result.message)
	assert_eq([view.active, view.node_id, view.poi_id, view.good_id, view.started_minute, view.ends_minute, view.remaining_minutes, view.quantity], [false, "", "", "", 0, 0, 0, 0])
	assert_eq(_bridge.peek_gather(UNKNOWN_ACTOR).result.code, CharacterModule.CODE_UNKNOWN_ACTOR, "Ator desconhecido: o código do `character`.")


func test_the_refusals_come_in_the_order_of_the_contract() -> void:
	_open_game()
	var unknown: BridgePlayerGatheringReplies.StartReply = _bridge.request_start_gather(UNKNOWN_ACTOR, MARKER_POI)
	assert_eq([unknown.result.code, unknown.text_key], [CharacterModule.CODE_UNKNOWN_ACTOR, KEY_FAILED], "O ator desconhecido vence até o ponto sem nó.")
	assert_true(_move_far().ok)
	for poi_id: String in [MARKER_POI, UNKNOWN_POI]:
		var no_node: BridgePlayerGatheringReplies.StartReply = _bridge.request_start_gather(_actor_id, poi_id)
		assert_eq([no_node.result.code, no_node.text_key, no_node.node_id, no_node.ends_minute], [BridgePlayerGathering.CODE_NO_NODE_AT_POINT, "gather.no_node", "", 0], "Ponto %s sem nó: vence o alcance, mesmo com o jogador longe." % poi_id)
	var too_far: BridgePlayerGatheringReplies.StartReply = _start()
	assert_eq([too_far.result.code, too_far.text_key, too_far.ends_minute], [InteractionService.CODE_TOO_FAR, "gather.too_far", 0], "Longe vence a economia: sem ferramenta e com a mochila vazia.")
	assert_false(_bridge.peek_gather(_actor_id).active)
	assert_false(_host.economy.peek_resource_node(WOOD_NODE).opened, "Recusado: o nó nem abriu.")
	assert_true(_move(Vector3(-(InteractionService.INTERACT_REACH_M + JUST_BEYOND_M), 0.0, 0.0)).ok)
	assert_eq(_start().result.code, InteractionService.CODE_TOO_FAR, "Logo depois do alcance a regra é a do `world`: ainda longe.")
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok)
	var no_tool: BridgePlayerGatheringReplies.StartReply = _start()
	assert_eq([no_tool.result.code, no_tool.text_key], [EconomyCodes.TOOL_MISSING, "gather.tool_missing"], "Perto, a economia recusa: falta a ferramenta.")
	assert_false(_bridge.peek_gather(_actor_id).active)
	assert_false(_host.economy.peek_resource_node(WOOD_NODE).opened, "Recusado: o nó nem abriu.")


func test_a_second_start_is_refused_as_busy_and_the_first_activity_stays() -> void:
	_open_game()
	_give_tool()
	var first: BridgePlayerGatheringReplies.StartReply = _start_ok()
	var second: BridgePlayerGatheringReplies.StartReply = _start()
	assert_eq([second.result.code, second.text_key], [EconomyCodes.ACTIVITY_BUSY, "gather.busy"])
	assert_eq(_bridge.peek_gather(_actor_id).ends_minute, first.ends_minute, "A atividade de antes segue como estava.")


func test_the_tier_comes_from_the_gathering_skill_at_each_start() -> void:
	_open_game()
	_give_tool()
	var quantities: Array[int] = []
	for tier: String in TIERS:
		_raise_gathering_to(tier)
		_start_ok()
		var activity: ActivityReplies.ActivityQuery = _host.economy.peek_activity(_actor_id)
		assert_eq([activity.tier_id, activity.quantity], [tier, _expected_yield(tier)], "O patamar da habilidade vai à economia (%s)." % tier)
		assert_eq(_bridge.peek_gather(_actor_id).quantity, _expected_yield(tier))
		quantities.append(activity.quantity)
		assert_true(_bridge.request_cancel_gather(_actor_id).ok)
	assert_ne(quantities[0], quantities[2], "Com os dados reais o mestre rende mais que o aprendiz: o patamar não é fixo.")


func test_a_failure_of_the_skill_comes_back_as_is_with_no_default_tier() -> void:
	_open_game()
	_give_tool()
	var runner: SimulationRunner = SimulationRunner.new(SEED, START_MINUTE)
	var bare: CharacterModule = CharacterModule.new(_terrain)
	assert_true(runner.register_module(GameModules.CHARACTER_NAME, bare).ok)
	runner.start_new_game()
	var spawned: SpawnResult = bare.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	assert_true(bare.report_position(spawned.actor_id, _wood_position + Vector3(-BESIDE_M, 0.0, 0.0), 0.0).ok)
	var skill: SkillQuery = bare.peek_skill(spawned.actor_id, BridgePlayerGathering.SKILL_ID)
	assert_false(skill.result.ok, "Sem catálogo de habilidades o `character` recusa.")
	var refused: BridgePlayerGatheringReplies.StartReply = BridgePlayerGathering.start(bare, _host.economy, _host.interaction, spawned.actor_id, WOOD_POI)
	assert_eq([refused.result.code, refused.text_key], [skill.result.code, KEY_FAILED], "A falha da habilidade volta como está.")
	assert_false(_host.economy.peek_activity(spawned.actor_id).active, "E nenhuma atividade foi aberta.")
	runner.finish()


func test_finishing_before_the_end_is_refused_and_at_the_end_delivers() -> void:
	_open_game()
	_give_tool()
	var started: BridgePlayerGatheringReplies.StartReply = _start_ok()
	_advance_to(started.ends_minute - 1)
	var early: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	assert_eq([early.result.code, early.text_key, early.quantity, early.good_id], [EconomyCodes.ACTIVITY_NOT_DONE, "gather.not_done", 0, ""])
	assert_true(_bridge.peek_gather(_actor_id).active, "Antes do fim a atividade continua.")
	var expected: int = _expected_yield(TIERS[0])
	assert_eq(_owned(WOOD), expected - 1, "As unidades cumpridas já entraram; a última é do fim.")
	_advance_to(started.ends_minute)
	var done: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.quantity, done.good_id, done.text_key, done.delivered_now], [expected, WOOD, KEY_FINISHED, 1])
	assert_eq(_owned(WOOD), expected, "Os bens do jogador subiram.")
	assert_false(_bridge.peek_gather(_actor_id).active, "A atividade acabou.")
	var again: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	assert_eq([again.result.code, again.text_key, _owned(WOOD)], [EconomyCodes.NO_ACTIVITY, KEY_FAILED, expected], "Terminar de novo não entrega de novo.")


func test_finishing_far_from_the_node_is_refused_and_the_activity_continues() -> void:
	_open_game()
	_give_tool()
	var started: BridgePlayerGatheringReplies.StartReply = _start_ok()
	_advance_to(started.ends_minute)
	# O corpo vai para longe SEM passar pela ponte (o relato cancelaria a coleta): a posição guardada muda direto no `character`.
	assert_true(_host.character.report_position(_actor_id, _wood_position + Vector3(-FAR_M, 0.0, 0.0), 0.0).ok)
	var refused: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	assert_eq([refused.result.code, refused.text_key, refused.quantity], [InteractionService.CODE_TOO_FAR, "gather.too_far", 0])
	assert_true(_bridge.peek_gather(_actor_id).active, "Longe, a atividade CONTINUA.")
	assert_eq(_owned(WOOD), _expected_yield(TIERS[0]) - 1, "O pedido recusado não entrega nada.")
	assert_true(_host.character.report_position(_actor_id, _wood_position + Vector3(-BESIDE_M, 0.0, 0.0), 0.0).ok)
	assert_true(_bridge.request_finish_gather(_actor_id).result.ok, "De volta ao alcance, termina.")


func test_finishing_without_an_activity_or_for_an_unknown_actor_is_refused() -> void:
	_open_game()
	var none: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	assert_eq([none.result.code, none.text_key, none.quantity], [EconomyCodes.NO_ACTIVITY, KEY_FAILED, 0])
	var unknown: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(UNKNOWN_ACTOR)
	assert_eq([unknown.result.code, unknown.text_key], [CharacterModule.CODE_UNKNOWN_ACTOR, KEY_FAILED])


func test_cancel_delivers_nothing_and_is_idempotent() -> void:
	_open_game()
	_give_tool()
	var started: BridgePlayerGatheringReplies.StartReply = _start_ok()
	assert_true(_bridge.request_cancel_gather(_actor_id).ok)
	assert_false(_bridge.peek_gather(_actor_id).active, "Cancelada.")
	_advance_to(started.ends_minute)
	assert_eq(_bridge.request_finish_gather(_actor_id).result.code, EconomyCodes.NO_ACTIVITY, "Não há o que terminar.")
	assert_eq(_owned(WOOD), 0, "O cancelamento não entrega nada.")
	assert_true(_bridge.request_cancel_gather(_actor_id).ok, "Cancelar de novo, sem atividade, não é erro.")
	assert_eq(_bridge.request_cancel_gather(UNKNOWN_ACTOR).code, CharacterModule.CODE_UNKNOWN_ACTOR, "Ator desconhecido: o código do `character`.")


## Revisão do #376: o peso das PEÇAS vai junto ao parar. O kit pesa 10 e a ferramenta 2; com 40 de pão sobram 8 dos 60: cabe 1 madeira (peso 5). Sem contar as peças caberiam 3.
const BREAD_THAT_LEAVES_ONE_WOOD: int = 40


func _start_with_a_nearly_full_pack() -> BridgePlayerGatheringReplies.StartReply:
	_open_game()
	_give_tool()
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, "bread", BREAD_THAT_LEAVES_ONE_WOOD).ok, "O pão vai do mercado para a mochila.")
	var pack: BridgePlayerEconomyReplies.PlayerEconomyReply = _bridge.peek_player_economy(_actor_id)
	assert_eq([pack.carried_weight - pack.weight, pack.capacity - pack.carried_weight], [10, 8], "As peças do kit pesam 10 e sobram 8.")
	var started: BridgePlayerGatheringReplies.StartReply = _start_ok()
	_advance_to(started.ends_minute)
	assert_eq([_bridge.peek_gather(_actor_id).quantity, _bridge.peek_gather(_actor_id).done_quantity], [3, 1], "A coleta valia 3; contando as peças, só 1 cabe.")
	assert_eq(_owned(WOOD), 1, "O passo da economia contou as peças (a porta está ligada).")
	return started


func test_stopping_counts_the_weight_of_the_pieces() -> void:
	_start_with_a_nearly_full_pack()
	assert_true(_bridge.request_cancel_gather(_actor_id).ok)
	assert_eq(_owned(WOOD), 1, "Parar entrega só o que cabe com as peças.")


func test_walking_away_counts_the_weight_of_the_pieces() -> void:
	_start_with_a_nearly_full_pack()
	assert_true(_move_far().ok)
	assert_false(_bridge.peek_gather(_actor_id).active, "Afastar cancela.")
	assert_eq(_owned(WOOD), 1, "O afastamento entrega só o que cabe com as peças.")


## Meio metro além do limite do `world`: a ponte não tem alcance próprio, então vale a decisão dele (3,0 m passa e 3,5 m não).
const JUST_BEYOND_M: float = 0.5


func test_reporting_a_position_beyond_the_reach_cancels_the_gather_and_within_it_does_not() -> void:
	_open_game()
	_give_tool()
	var started: BridgePlayerGatheringReplies.StartReply = _start_ok()
	assert_true(_move(Vector3(InteractionService.INTERACT_REACH_M, 0.0, 0.0)).ok)
	assert_true(_bridge.peek_gather(_actor_id).active, "No limite do alcance a coleta continua.")
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok)
	assert_true(_bridge.peek_gather(_actor_id).active, "Perto, continua.")
	assert_true(_move(Vector3(InteractionService.INTERACT_REACH_M + JUST_BEYOND_M, 0.0, 0.0)).ok)
	assert_false(_bridge.peek_gather(_actor_id).active, "Logo depois do alcance a coleta já é cancelada.")
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok)
	_start_ok()
	assert_true(_move_far().ok, "O relato em si segue aceito.")
	assert_false(_bridge.peek_gather(_actor_id).active, "Longe, a coleta é cancelada.")
	_advance_to(started.ends_minute)
	assert_eq([_bridge.request_finish_gather(_actor_id).result.code, _owned(WOOD)], [EconomyCodes.NO_ACTIVITY, 0], "Cancelada: nada a terminar e nada entregue.")


func test_walking_away_in_the_middle_keeps_what_entered_and_the_view_shows_it() -> void:
	_open_game()
	_give_tool()
	var started: BridgePlayerGatheringReplies.StartReply = _start_ok()
	_advance_to(started.ends_minute - 1)
	var view: BridgePlayerGatheringReplies.GatherViewReply = _bridge.peek_gather(_actor_id)
	assert_gt(view.done_quantity, 0, "Perto do fim já há parte cumprida.")
	assert_true(view.done_quantity < view.quantity, "E ainda não é tudo.")
	assert_eq(_owned(WOOD), view.done_quantity, "O que a tela mostra como cumprido já está na mochila.")
	assert_true(_move_far().ok)
	assert_eq([_bridge.peek_gather(_actor_id).active, _owned(WOOD)], [false, view.done_quantity], "Afastou: fica o que entrou, sem parte.")


func test_a_refused_report_does_not_cancel_and_the_position_used_is_the_stored_one() -> void:
	_open_game()
	_give_tool()
	_start_ok()
	assert_false(_bridge.request_report_position(_actor_id, Vector3(INF, 0.0, 0.0), 0.0).ok, "Posição não finita é recusada.")
	assert_false(_bridge.request_report_position(_actor_id, Vector3(-1.0e6, 0.0, 0.0), 0.0).ok, "Posição fora do mapa é recusada.")
	assert_true(_bridge.peek_gather(_actor_id).active, "Relato recusado não cancela: a posição guardada segue perto.")
	assert_false(BridgePlayerGathering.cancel_if_out_of_reach(_host.character, _host.economy, _host.interaction, _actor_id), "Guardada perto: nada a cancelar.")
	assert_true(_host.character.report_position(_actor_id, _wood_position + Vector3(-FAR_M, 0.0, 0.0), 0.0).ok)
	assert_true(_bridge.peek_gather(_actor_id).active, "Sem passar pela ponte, a coleta segue.")
	assert_true(BridgePlayerGathering.cancel_if_out_of_reach(_host.character, _host.economy, _host.interaction, _actor_id), "Guardada longe: cancela e avisa.")
	assert_false(_bridge.peek_gather(_actor_id).active)
	assert_false(BridgePlayerGathering.cancel_if_out_of_reach(_host.character, _host.economy, _host.interaction, _actor_id), "Sem atividade: falso.")


func test_without_an_activity_the_position_report_asks_the_economy_once_and_never_cancels() -> void:
	_open_game()
	var counting: CountingEconomy = CountingEconomy.new()
	for report: int in 3:
		assert_false(BridgePlayerGathering.cancel_if_out_of_reach(_host.character, counting, _host.interaction, _actor_id), "Relato %d: sem atividade, nada a cancelar." % report)
	assert_eq([counting.activity_peeks, counting.node_peeks, counting.cancels], [3, 0, 0], "Uma só pergunta por relato, sem consultar nó e sem comando.")


func test_the_nodes_come_by_node_id_and_carry_the_poi_and_the_projected_stock() -> void:
	_open_game()
	var listed: BridgePlayerGatheringReplies.GatherNodesReply = _bridge.peek_gather_nodes()
	assert_true(listed.result.ok, listed.result.message)
	var ids: Array[String] = []
	for entry: BridgePlayerGatheringReplies.GatherNodeEntry in listed.nodes:
		ids.append(entry.node_id)
	assert_eq(ids, [IRON_NODE, ORE_NODE, WOOD_NODE] as Array[String], "Por node_id crescente (os dados reais têm três nós: a madeira, o minério e o minério de ferro, S5b).")
	for entry: BridgePlayerGatheringReplies.GatherNodeEntry in listed.nodes:
		var definition: ResourceNodeDef = ResourceNodeBook.definition_in(_definitions, entry.node_id)
		var queried: ResourceNodeReplies.ResourceNodeQuery = _host.economy.peek_resource_node(entry.node_id)
		assert_ne(definition.poi_id, "", "O dado de %s tem ponto." % entry.node_id)
		assert_eq(queried.poi_id, definition.poi_id, "A resposta do nó da economia traz o `poi_id` dos dados.")
		assert_eq([entry.poi_id, entry.good_id, entry.stock, entry.max_stock, entry.opened], [definition.poi_id, definition.good_id, queried.stock, queried.max_stock, false], "A linha é a cópia da consulta do nó (%s)." % entry.node_id)
	_give_tool()
	_start_ok()
	for entry: BridgePlayerGatheringReplies.GatherNodeEntry in _bridge.peek_gather_nodes().nodes:
		assert_eq(entry.opened, entry.node_id == WOOD_NODE, "Só o nó em uso está aberto (%s)." % entry.node_id)


func test_without_a_game_or_without_modules_the_calls_fail_with_the_usual_codes() -> void:
	var idle_host: SimulationHostNode = SimulationHostNode.new()
	var idle_bridge: SimBridge = SimBridge.new(idle_host, null)
	assert_eq(_codes(idle_bridge, 1), [SimBridge.CODE_NO_GAME, SimBridge.CODE_NO_GAME, SimBridge.CODE_NO_GAME, SimBridge.CODE_NO_GAME, SimBridge.CODE_NO_GAME] as Array[String], "Sem jogo iniciado.")
	idle_host.free()
	var terrainless: SimulationHostNode = SimulationHostNode.new()
	terrainless.start_new_game(5)
	var terrainless_bridge: SimBridge = SimBridge.new(terrainless, null)
	assert_eq(_codes(terrainless_bridge, 1), [SimBridge.CODE_NO_CHARACTER, SimBridge.CODE_NO_CHARACTER, SimBridge.CODE_NO_CHARACTER, SimBridge.CODE_NO_CHARACTER, SimBridge.CODE_NO_ECONOMY] as Array[String], "Jogo sem terreno: sem personagem e sem economia.")
	terrainless.runner.finish()
	terrainless.free()
	_open_game()
	_give_tool()
	_start_ok()
	var economy: EconomyModule = _host.economy
	_host.economy = null
	assert_eq(_codes(_bridge, _actor_id), [SimBridge.CODE_NO_ECONOMY, SimBridge.CODE_NO_ECONOMY, SimBridge.CODE_NO_ECONOMY, SimBridge.CODE_NO_ECONOMY, SimBridge.CODE_NO_ECONOMY] as Array[String], "Há personagem, mas o jogo não tem economia.")
	assert_true(_move_far().ok, "Sem economia o relato de posição segue aceito.")
	_host.economy = economy
	var interaction: InteractionService = _host.interaction
	_host.interaction = null
	assert_eq([_bridge.request_start_gather(_actor_id, WOOD_POI).result.code, _bridge.request_finish_gather(_actor_id).result.code], [SimBridge.CODE_NO_INTERACTION, SimBridge.CODE_NO_INTERACTION] as Array[String], "Sem pontos de interesse, partir e terminar falham.")
	assert_true(_bridge.request_cancel_gather(_actor_id).ok, "Cancelar não precisa de alcance.")
	assert_true(_bridge.peek_gather(_actor_id).result.ok and _bridge.peek_gather_nodes().result.ok, "As consultas também não.")
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok, "Sem pontos de interesse o relato segue aceito.")
	_host.interaction = interaction


func test_the_skill_id_is_the_one_the_adapter_uses() -> void:
	assert_eq(BridgePlayerGathering.SKILL_ID, GatherSkillAdapter.SKILL_ID)


func test_every_refusal_has_its_text_key_and_every_key_is_in_the_texts() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	var keys_by_code: Dictionary[String, String] = {
		EconomyCodes.TOOL_MISSING: "gather.tool_missing",
		EconomyCodes.NODE_EMPTY: "gather.node_empty",
		EconomyCodes.ACTIVITY_BUSY: "gather.busy",
		EconomyCodes.CAPACITY_EXCEEDED: "gather.too_heavy",
		EconomyCodes.ACTIVITY_NOT_DONE: "gather.not_done",
		EconomyCodes.NO_ACTIVITY: KEY_FAILED,
		EconomyCodes.BAD_TIER: KEY_FAILED,
		EconomyCodes.NOT_GATHERER: KEY_FAILED,
		InteractionService.CODE_TOO_FAR: "gather.too_far",
		BridgePlayerGathering.CODE_NO_NODE_AT_POINT: "gather.no_node",
		CharacterModule.CODE_UNKNOWN_ACTOR: KEY_FAILED,
		SimBridge.CODE_NO_ECONOMY: KEY_FAILED,
	}
	for code: String in keys_by_code:
		var refusal: Result = Result.failure(code, "recusa de teste")
		var start_key: String = BridgePlayerGatheringReplies.StartReply.new(refusal).text_key
		var finish_key: String = BridgePlayerGatheringReplies.FinishReply.new(refusal).text_key
		assert_eq([start_key, finish_key], [keys_by_code[code], keys_by_code[code]] as Array[String], "A chave do código %s." % code)
		assert_true(loaded.texts.has_key(keys_by_code[code]), "Falta a chave '%s' em data/text/pt_br.json." % keys_by_code[code])
	assert_eq(BridgePlayerGatheringReplies.StartReply.new(Result.success(), WOOD_NODE, 1).text_key, KEY_STARTED)
	assert_eq(BridgePlayerGatheringReplies.FinishReply.new(Result.success(), 1, WOOD).text_key, KEY_FINISHED)
	for key: String in [KEY_STARTED, KEY_FINISHED, KEY_FAILED]:
		assert_true(loaded.texts.has_key(key), "Falta a chave '%s' em data/text/pt_br.json." % key)
		assert_ne(loaded.texts.get_text(key), "[%s]" % key, "A chave '%s' devolveu a própria chave." % key)


func _fake_reach(answer: Result) -> FakeReach:
	var fake: FakeReach = FakeReach.new([] as Array[PointOfInterest], null)
	fake.answer = answer
	return fake


func test_the_bridge_asks_the_world_for_the_reach_and_uses_its_answer() -> void:
	_open_game()
	_give_tool()
	assert_true(_move_far().ok, "O jogador está a 80 m do bosque.")
	var generous: FakeReach = _fake_reach(Result.success())
	var started: BridgePlayerGatheringReplies.StartReply = BridgePlayerGathering.start(_host.character, _host.economy, generous, _actor_id, WOOD_POI)
	assert_true(started.result.ok, "O `world` (falso) diz que está ao alcance: a ponte confia nele e não mede a distância sozinha.")
	assert_eq(generous.asked, 1, "Uma pergunta ao `world` no `start`.")
	assert_false(BridgePlayerGathering.cancel_if_out_of_reach(_host.character, _host.economy, generous, _actor_id), "O `world` (falso) diz que continua ao alcance: não cancela, mesmo longe.")
	assert_true(_bridge.peek_gather(_actor_id).active)
	assert_eq(generous.asked, 2, "E uma pergunta no relato.")
	var finished: BridgePlayerGatheringReplies.FinishReply = BridgePlayerGathering.finish(_host.character, _host.economy, generous, _actor_id)
	assert_eq(finished.result.code, EconomyCodes.ACTIVITY_NOT_DONE, "O alcance do `world` (falso) passou: quem recusa agora é a economia, pelo tempo.")
	assert_eq(generous.asked, 3, "E uma pergunta no `finish` com atividade.")
	assert_true(_bridge.request_cancel_gather(_actor_id).ok)
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok, "Agora o jogador está a 2 m do bosque.")
	var strict: FakeReach = _fake_reach(Result.failure(InteractionService.CODE_TOO_FAR, "alcance recusado pelo `world` (falso)"))
	var refused: BridgePlayerGatheringReplies.StartReply = BridgePlayerGathering.start(_host.character, _host.economy, strict, _actor_id, WOOD_POI)
	assert_eq([refused.result.code, refused.text_key], [InteractionService.CODE_TOO_FAR, "gather.too_far"], "O `world` (falso) recusa: a ponte devolve a recusa dele, mesmo com o jogador a 2 m.")
	assert_false(_bridge.peek_gather(_actor_id).active, "Recusa não muda nada.")


func test_cancel_after_the_end_brings_the_whole_part() -> void:
	_open_game()
	_give_tool()
	var started: BridgePlayerGatheringReplies.StartReply = _start_ok()
	_advance_to(started.ends_minute)
	var at_the_end: BridgePlayerGatheringReplies.GatherViewReply = _bridge.peek_gather(_actor_id)
	assert_eq([at_the_end.active, at_the_end.remaining_minutes, at_the_end.done_quantity], [true, 0, at_the_end.quantity - 1], "Pronta para terminar: a última entra no fim.")
	assert_true(_bridge.request_cancel_gather(_actor_id).ok)
	assert_eq(_owned(WOOD), at_the_end.quantity, "Parar DEPOIS do fim deixa a coleta inteira: tudo já se cumpriu (18.10).")
	assert_false(_bridge.peek_gather(_actor_id).active)
	assert_eq(_bridge.request_finish_gather(_actor_id).result.code, EconomyCodes.NO_ACTIVITY, "Não há mais o que terminar.")


func test_the_nodes_show_the_stock_after_a_delivered_gather() -> void:
	_open_game()
	_give_tool()
	var started: BridgePlayerGatheringReplies.StartReply = _start_ok()
	_advance_to(started.ends_minute)
	var finished: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	assert_true(finished.result.ok, finished.result.message)
	assert_gt(finished.quantity, 0, "A coleta rendeu algo.")
	var wood_entry: BridgePlayerGatheringReplies.GatherNodeEntry = null
	for entry: BridgePlayerGatheringReplies.GatherNodeEntry in _bridge.peek_gather_nodes().nodes:
		if entry.node_id == WOOD_NODE:
			wood_entry = entry
	assert_not_null(wood_entry)
	assert_eq([wood_entry.opened, wood_entry.stock], [true, wood_entry.max_stock - finished.quantity], "O estoque projetado cai do estoque cheio pelo que foi entregue (e não repete o `max_stock`).")
	assert_eq(wood_entry.stock, _host.economy.peek_resource_node(WOOD_NODE).stock, "É a mesma conta da consulta do nó.")
