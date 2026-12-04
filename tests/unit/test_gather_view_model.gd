extends GutTest
## LW-160e: o `GatherViewModel` (src/presentation/ui/gather/gather_view_model.gd; contrato em docs/modules/presentation.md), sem janela e sem jogo: uma ponte que estende `SimBridge` e devolve as três leituras (`peek_gather`, `peek_player_economy` e
## `peek_gather_nodes`) escritas à mão pelo teste, com os valores esperados também à mão. Confere que sem coleta o modelo é válido mas ocioso; que o progresso anda de 0 a 100% (0%, 50%, 90% e 100%; a porcentagem inteira é por conta de inteiros e
## arredonda para BAIXO) e que `is_done` só vale no fim; que minutos negativos e coleta de duração zero não quebram; que a coleta, a mochila (por `good_id` crescente) e os nós são copiados; que cada leitura que falha (e a ponte nula ou sem jogo)
## deixa o modelo VAZIO e inválido, sem número velho, e que cada `refresh` troca tudo; e a chave do texto de um `finish` (a da resposta, ou "nada mais para coletar" quando deu certo e entregou 0).

const ACTOR_ID: int = 7
const WOOD: String = "wood"
const ORE: String = "ore"
const BREAD: String = "bread"
const WOOD_NODE: String = "node_wood_a"
const ORE_NODE: String = "node_ore_b"
const WOOD_POI: String = "poi_wood_a"
const ORE_POI: String = "poi_ore_b"
const START_MINUTE: int = 1000
const WOOD_MINUTES: int = 10
const YIELD_UNITS: int = 6
const FUNDS: int = 100
const WEIGHT: int = 30
const CAPACITY: int = 60
const BROKEN: String = "ECON_BROKEN"
const TIER_APPRENTICE: String = "apprentice"
const TIER_PROFESSIONAL: String = "professional"

var _model: GatherViewModel
var _bridge: ScriptedBridge


## Uma ponte que devolve, para qualquer ator, as três respostas que o teste pôs nela.
class ScriptedBridge:
	extends SimBridge

	var gather: BridgePlayerGatheringReplies.GatherViewReply
	var player: BridgePlayerEconomyReplies.PlayerEconomyReply
	var nodes: BridgePlayerGatheringReplies.GatherNodesReply
	var skill: BridgePlayerGatheringReplies.GatherSkillReply

	func peek_gather(_actor_id: int) -> BridgePlayerGatheringReplies.GatherViewReply:
		return gather

	func peek_player_economy(_actor_id: int) -> BridgePlayerEconomyReplies.PlayerEconomyReply:
		return player

	func peek_gather_nodes() -> BridgePlayerGatheringReplies.GatherNodesReply:
		return nodes

	func peek_gather_skill(_actor_id: int) -> BridgePlayerGatheringReplies.GatherSkillReply:
		return skill


func before_each() -> void:
	_model = GatherViewModel.new()
	_bridge = ScriptedBridge.new(null, null)
	_bridge.gather = _idle()
	_bridge.player = _player([], 0)
	_bridge.nodes = _nodes([])
	_bridge.skill = _skill(1, 0, TIER_APPRENTICE)


func _idle() -> BridgePlayerGatheringReplies.GatherViewReply:
	return BridgePlayerGatheringReplies.GatherViewReply.new(Result.success())


func _skill(level: int, points: int, tier: String) -> BridgePlayerGatheringReplies.GatherSkillReply:
	return BridgePlayerGatheringReplies.GatherSkillReply.new(Result.success(), level, points, tier)


## Uma coleta de madeira de `started` a `ends` com `remaining` minutos por esperar.
func _running(started: int, ends: int, remaining: int) -> BridgePlayerGatheringReplies.GatherViewReply:
	return BridgePlayerGatheringReplies.GatherViewReply.new(Result.success(), true, WOOD_NODE, WOOD_POI, WOOD, started, ends, remaining, YIELD_UNITS)


func _player(goods: Array[Dictionary], weight: int) -> BridgePlayerEconomyReplies.PlayerEconomyReply:
	return BridgePlayerEconomyReplies.PlayerEconomyReply.new(Result.success(), FUNDS, weight, CAPACITY, goods)


func _nodes(entries: Array[BridgePlayerGatheringReplies.GatherNodeEntry]) -> BridgePlayerGatheringReplies.GatherNodesReply:
	return BridgePlayerGatheringReplies.GatherNodesReply.new(Result.success(), entries)


func _two_nodes() -> BridgePlayerGatheringReplies.GatherNodesReply:
	var entries: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [
		BridgePlayerGatheringReplies.GatherNodeEntry.new(ORE_NODE, ORE_POI, ORE, 8, 20, false),
		BridgePlayerGatheringReplies.GatherNodeEntry.new(WOOD_NODE, WOOD_POI, WOOD, 25, 30, true),
	]
	return _nodes(entries)


## O modelo (já atualizado para a coleta de madeira com `remaining` minutos por esperar), só para ler o progresso.
func _read_progress(remaining: int) -> void:
	_bridge.gather = _running(START_MINUTE, START_MINUTE + WOOD_MINUTES, remaining)
	assert_true(_model.refresh(_bridge, ACTOR_ID))


func _assert_empty(why: String) -> void:
	var shown: Array = [_model.is_valid(), _model.is_active(), _model.is_done(), _model.node_id(), _model.good_id(), _model.started_minute(), _model.remaining_minutes(), _model.quantity()]
	shown.append_array([_model.progress(), _model.percent(), _model.weight(), _model.capacity(), _model.pack().size(), _model.nodes().size()])
	shown.append_array([_model.has_skill(), _model.skill_level(), _model.skill_points(), _model.skill_tier(), _model.ends_minute()])
	assert_eq(shown, [false, false, false, "", "", 0, 0, 0, 0.0, 0, 0, 0, 0, 0, false, 0, 0, "", 0], "Modelo vazio e inválido, sem nada da leitura anterior: %s." % why)


## Uma leitura cheia (coleta pela metade, mochila com madeira e minério, dois nós), que os testes de falha tentam apagar.
func _load_busy_state() -> void:
	var goods: Array[Dictionary] = [{"good_id": WOOD, "quantity": YIELD_UNITS}, {"good_id": ORE, "quantity": 2}]
	_bridge.gather = _running(START_MINUTE, START_MINUTE + WOOD_MINUTES, 4)
	_bridge.player = _player(goods, WEIGHT)
	_bridge.nodes = _two_nodes()
	_bridge.skill = _skill(3, 7, TIER_PROFESSIONAL)
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	assert_true(_model.is_valid() and _model.is_active() and _model.has_skill())


func test_without_a_gathering_the_model_is_valid_and_idle() -> void:
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	var shown: Array = [_model.is_valid(), _model.is_active(), _model.is_done(), _model.node_id(), _model.good_id(), _model.remaining_minutes(), _model.quantity(), _model.progress(), _model.percent()]
	assert_eq(shown, [true, false, false, "", "", 0, 0, 0.0, 0], "Sem coleta: válido, ocioso, nada pronto e progresso 0.")


func test_the_progress_walks_from_zero_to_the_end_and_only_then_is_done() -> void:
	var cases: Array[Array] = [[10, 0.0, 0, false], [5, 0.5, 50, false], [1, 0.9, 90, false], [0, 1.0, 100, true]]
	for case: Array in cases:
		_read_progress(int(case[0]))
		assert_almost_eq(_model.progress(), float(case[1]), 0.0001, "Progresso com %d minutos por esperar." % case[0])
		assert_eq([_model.percent(), _model.is_done(), _model.is_active()], [case[2], case[3], true], "Porcentagem e `is_done` com %d minutos por esperar." % case[0])


func test_the_percent_is_whole_integer_math_rounded_down() -> void:
	_bridge.gather = _running(START_MINUTE, START_MINUTE + 3, 2)
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	assert_eq(_model.percent(), 33, "1 de 3 minutos é 33% (para baixo), não 34%.")
	_bridge.gather = _running(START_MINUTE, START_MINUTE + 100, 71)
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	assert_eq(_model.percent(), 29, "29 de 100 minutos é 29% exatos (sem erro de ponto flutuante).")
	_bridge.gather = _running(START_MINUTE, START_MINUTE + 7, 1)
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	assert_eq(_model.percent(), 85, "6 de 7 minutos é 85,7%: 85.")


func test_a_remaining_time_longer_than_the_gathering_never_gives_a_negative_progress() -> void:
	_read_progress(WOOD_MINUTES + 5)
	assert_true(_model.is_active() and not _model.is_done(), "Faltam 15 minutos de uma coleta de 10: ela está andando.")
	assert_eq([_model.progress(), _model.percent()], [0.0, 0], "Resposta falsa, com mais minutos por esperar que a duração: o progresso fica em 0 e a porcentagem em 0, nunca negativos.")


func test_minutes_below_zero_and_a_zero_length_gathering_do_not_break() -> void:
	_read_progress(-3)
	assert_eq([_model.remaining_minutes(), _model.progress(), _model.percent(), _model.is_done()], [0, 1.0, 100, true], "Minutos negativos contam como 0: pronta.")
	_bridge.gather = _running(START_MINUTE, START_MINUTE, 4)
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	assert_eq([_model.progress(), _model.percent(), _model.is_done()], [0.0, 0, false], "Duração zero com tempo por esperar: sem divisão por zero, 0% e não pronta.")
	_bridge.gather = _running(START_MINUTE, START_MINUTE, 0)
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	assert_eq([_model.progress(), _model.percent(), _model.is_done()], [1.0, 100, true], "Duração zero sem tempo por esperar: pronta.")


func test_the_gathering_is_copied_from_the_bridge() -> void:
	_read_progress(4)
	assert_eq([_model.node_id(), _model.good_id(), _model.started_minute(), _model.ends_minute(), _model.remaining_minutes(), _model.quantity()], [WOOD_NODE, WOOD, START_MINUTE, START_MINUTE + WOOD_MINUTES, 4, YIELD_UNITS])


func test_the_pack_is_ordered_by_good_id_and_the_list_is_a_copy() -> void:
	var goods: Array[Dictionary] = [{"good_id": WOOD, "quantity": 6}, {"good_id": ORE, "quantity": 2}, {"good_id": BREAD, "quantity": 3}]
	_bridge.player = _player(goods, WEIGHT)
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	var shown: Array[String] = []
	for line: GatherViewModel.PackLine in _model.pack():
		shown.append("%s:%d" % [line.good_id, line.quantity])
	assert_eq(shown, ["bread:3", "ore:2", "wood:6"] as Array[String], "Por good_id crescente, com as quantidades certas.")
	assert_eq([_model.weight(), _model.capacity()], [WEIGHT, CAPACITY])
	_model.pack().clear()
	assert_eq(_model.pack().size(), 3, "A lista devolvida é uma cópia: esvaziá-la não mexe no modelo.")


func test_the_nodes_are_copied_and_found_by_point() -> void:
	_bridge.nodes = _two_nodes()
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	assert_eq(_model.nodes().size(), 2)
	var wood: GatherViewModel.NodeRow = _model.node_at_point(WOOD_POI)
	assert_eq([wood.node_id, wood.good_id, wood.stock, wood.max_stock], [WOOD_NODE, WOOD, 25, 30])
	var ore: GatherViewModel.NodeRow = _model.node_at_point(ORE_POI)
	assert_eq([ore.node_id, ore.good_id, ore.stock, ore.max_stock], [ORE_NODE, ORE, 8, 20])
	assert_null(_model.node_at_point("poi_nowhere"), "Ponto sem nó: nulo.")


func test_any_failed_read_leaves_the_model_empty() -> void:
	var failure: Result = Result.failure(BROKEN, "leitura quebrada")
	_load_busy_state()
	_bridge.gather = BridgePlayerGatheringReplies.GatherViewReply.new(failure)
	assert_false(_model.refresh(_bridge, ACTOR_ID))
	_assert_empty("a consulta da coleta falhou")
	_load_busy_state()
	_bridge.player = BridgePlayerEconomyReplies.PlayerEconomyReply.new(failure)
	assert_false(_model.refresh(_bridge, ACTOR_ID))
	_assert_empty("a consulta do jogador falhou (sem conta ou sem economia)")
	_load_busy_state()
	_bridge.nodes = BridgePlayerGatheringReplies.GatherNodesReply.new(failure)
	assert_false(_model.refresh(_bridge, ACTOR_ID))
	_assert_empty("a consulta dos nós falhou")
	_load_busy_state()
	assert_false(_model.refresh(null, ACTOR_ID))
	_assert_empty("ponte nula")
	_load_busy_state()
	assert_false(_model.refresh(SimBridge.new(null, null), ACTOR_ID))
	_assert_empty("ponte sem jogo")


func test_each_refresh_replaces_everything() -> void:
	_load_busy_state()
	_bridge.gather = _idle()
	_bridge.player = _player([], 0)
	_bridge.nodes = _nodes([])
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	var shown: Array = [_model.is_active(), _model.node_id(), _model.good_id(), _model.quantity(), _model.progress(), _model.pack().size(), _model.weight(), _model.nodes().size()]
	assert_eq(shown, [false, "", "", 0, 0.0, 0, 0, 0], "A leitura nova apaga a coleta, a mochila e os nós da anterior.")


func test_the_finish_key_is_the_reply_one_unless_it_worked_and_delivered_nothing() -> void:
	var delivered: BridgePlayerGatheringReplies.FinishReply = BridgePlayerGatheringReplies.FinishReply.new(Result.success(), YIELD_UNITS, WOOD)
	assert_eq(GatherViewModel.finish_key(delivered), "gather.finished", "Entregou: o texto de coleta concluída.")
	var nothing: BridgePlayerGatheringReplies.FinishReply = BridgePlayerGatheringReplies.FinishReply.new(Result.success(), 0, WOOD)
	assert_eq(GatherViewModel.finish_key(nothing), "gather.node_empty", "Deu certo mas entregou 0: o nó já estava vazio.")
	var refused: BridgePlayerGatheringReplies.FinishReply = BridgePlayerGatheringReplies.FinishReply.new(Result.failure(EconomyCodes.CAPACITY_EXCEEDED, "pesado"))
	assert_eq(GatherViewModel.finish_key(refused), "gather.too_heavy", "Recusa: a chave da própria resposta.")


func test_the_skill_is_copied_and_a_failed_skill_read_only_hides_the_skill() -> void:
	_bridge.skill = _skill(2, 7, TIER_APPRENTICE)
	assert_true(_model.refresh(_bridge, ACTOR_ID))
	assert_eq([_model.has_skill(), _model.skill_level(), _model.skill_points(), _model.skill_tier()], [true, 2, 7, TIER_APPRENTICE], "A habilidade é a cópia fiel da leitura.")
	_bridge.skill = BridgePlayerGatheringReplies.GatherSkillReply.new(Result.failure(BROKEN, "sem habilidade"))
	assert_true(_model.refresh(_bridge, ACTOR_ID), "Sem a habilidade o modelo segue válido: só a linha da proficiência some.")
	assert_eq([_model.is_valid(), _model.has_skill(), _model.skill_level(), _model.skill_points(), _model.skill_tier()], [true, false, 0, 0, ""], "Sem número velho da habilidade.")
