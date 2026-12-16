extends GutTest
## LW-160e: `SimBridge.peek_gather_skill` (a leitura da habilidade de coleta do jogador, em `BridgePlayerGathering.skill`; contrato da ponte em docs/modules/bridge.md, "Coleta") com o jogo REAL (`GameAppNode.start_default_game`: terreno, pontos, economia e
## habilidades reais), no molde de `test_bridge_player_gathering.gd`. Confere que o ator conhecido lê a habilidade (aprendiz, 0 pontos) e que ela SOBE depois de uma coleta de verdade (a economia entrega, o adaptador da habilidade age no passo seguinte
## à entrega); que ler não muda o `state_hash`; e que o ator desconhecido e a ponte sem jogo são recusados com o código das outras consultas do `character`, sem valor nenhum na resposta.

const SETTLEMENT: String = "test_settlement_a"
const WOOD_POI: String = "poi_wood_a"
## A ferramenta que o nó de madeira pede (S6b: machado nível 1; o bem genérico `tool` já não coleta madeira).
const TOOL: String = "axe_stone"
const BESIDE_M: float = 2.0
const UNKNOWN_ACTOR: int = 999999
const MAX_STEPS: int = 200
const READS: int = 3
## Os patamares de `gather_tiers.json`, do menor ao maior.
const TIERS: Array[String] = ["apprentice", "professional", "master"]

var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _actor_id: int = 0
var _market_id: int = 0
var _wood_position: Vector3


func after_each() -> void:
	if _host == null:
		return
	_app.free()
	if _host.runner != null:
		_host.runner.finish()
	_host.free()
	_host = null


## O jogo real com o jogador nascido, com a conta aberta e a 2 m do bosque (`poi_wood_a`), SEM ferramenta.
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
	_market_id = _host.economy.peek_market_of(SETTLEMENT).market_id
	for point: PointOfInterest in _host.interaction.peek_points():
		if point.id == WOOD_POI:
			_wood_position = point.position
	assert_true(_bridge.request_report_position(_actor_id, _wood_position + Vector3(-BESIDE_M, 0.0, 0.0), 0.0).ok, "O jogador começa junto ao bosque.")


func _advance_to(minute: int) -> void:
	for _step: int in MAX_STEPS:
		if _host.runner.world.context.clock.total_minutes() >= minute:
			return
		_host.runner.step_once()
	assert_true(false, "O relógio chegou ao minuto %d." % minute)


func test_a_known_actor_reads_the_skill_and_it_rises_after_a_real_gathering() -> void:
	_open_game()
	var before: BridgePlayerGatheringReplies.GatherSkillReply = _bridge.peek_gather_skill(_actor_id)
	assert_true(before.result.ok, before.result.message)
	assert_eq([before.tier, before.points], [TIERS[0], 0], "Quem nunca coletou é aprendiz, com 0 pontos.")
	var hash_before: String = _host.runner.world.state_hash()
	for _read: int in READS:
		_bridge.peek_gather_skill(_actor_id)
	assert_eq(_host.runner.world.state_hash(), hash_before, "Ler a habilidade não muda o estado.")
	assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, TOOL, 1).ok, "A ferramenta vai do mercado para a mochila.")
	var started: BridgePlayerGatheringReplies.StartReply = _bridge.request_start_gather(_actor_id, WOOD_POI)
	assert_true(started.result.ok, started.result.message)
	_advance_to(started.ends_minute)
	var finished: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	assert_true(finished.result.ok, finished.result.message)
	_host.runner.step_once()
	var after: BridgePlayerGatheringReplies.GatherSkillReply = _bridge.peek_gather_skill(_actor_id)
	assert_true(after.result.ok, after.result.message)
	assert_gt(after.points, before.points, "A coleta de verdade sobe a habilidade (o adaptador age no passo seguinte à entrega).")
	assert_true(after.level >= before.level, "O nível nunca desce.")
	assert_true(TIERS.has(after.tier), "O patamar é um dos ids dos dados.")


func test_an_unknown_actor_is_refused_with_the_character_code() -> void:
	_open_game()
	var refused: BridgePlayerGatheringReplies.GatherSkillReply = _bridge.peek_gather_skill(UNKNOWN_ACTOR)
	assert_false(refused.result.ok, "Ator que não existe não tem habilidade.")
	assert_eq(refused.result.code, _bridge.peek_gather(UNKNOWN_ACTOR).result.code, "O mesmo código de ator desconhecido das outras consultas do `character`.")
	assert_eq([refused.level, refused.points, refused.tier], [0, 0, ""], "Recusada: nenhum valor na resposta.")


func test_a_bridge_without_a_game_is_refused() -> void:
	var bare: SimBridge = SimBridge.new(null, null)
	var refused: BridgePlayerGatheringReplies.GatherSkillReply = bare.peek_gather_skill(UNKNOWN_ACTOR)
	assert_false(refused.result.ok, "Sem jogo não há habilidade.")
	assert_eq(refused.result.code, bare.peek_gather(UNKNOWN_ACTOR).result.code, "O mesmo código de módulo ausente das outras consultas da coleta.")
	assert_eq([refused.level, refused.points, refused.tier], [0, 0, ""], "Recusada: nenhum valor na resposta.")
