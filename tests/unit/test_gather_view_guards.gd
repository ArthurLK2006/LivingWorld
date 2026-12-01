extends GutTest
## LW-160f: guardas da `GatherView` (src/presentation/ui/gather/gather_view.gd) que os testes da LW-160e deixavam sem cobertura, sem janela e sem jogo: uma ponte que estende `SimBridge` e devolve as leituras escritas à mão pelo teste. Confere que `setup` com ponte ou
## textos nulos devolve falso, avisa com `push_error` e não cria nó nenhum; que a tela passa a ESCONDIDA quando a leitura da ponte deixa de valer (a conta some) e volta com ela; que a coleta que some depois de uma entrega da tela RECUSADA (peso), sem a mochila ganhar nada,
## é CANCELAMENTO (aviso `ui.gather.cancelled`), mas não quando a recusa foi "sem coleta" nem quando a mochila ganhou peso (a tecla entregou depois da recusa); e que o código de "sem coleta" que a tela lê é o da simulação.

const ACTOR_ID: int = 7
const WOOD: String = "wood"
const WOOD_NODE: String = "node_wood_a"
const WOOD_POI: String = "poi_wood_a"
const START_MINUTE: int = 1000
const WOOD_MINUTES: int = 10
const YIELD_UNITS: int = 6
const FUNDS: int = 100
const WEIGHT: int = 30
const CAPACITY: int = 60
const DELIVERED_WEIGHT: int = 15
const BROKEN: String = "ECON_BROKEN"
const CANCELLED_TEXT: String = "Você se afastou: a coleta foi cancelada."
const TOO_HEAVY_TEXT: String = "Você não consegue carregar mais nada."
const FAILED_TEXT: String = "Não foi possível coletar."

var _texts: UiText
var _bridge: ScriptedBridge


## Uma ponte que devolve, para qualquer ator, as respostas que o teste pôs nela. Sem jogo a hora volta indisponível, que a tela conta como relógio andando e ainda fora do minuto do fim.
class ScriptedBridge:
	extends SimBridge

	var gather: BridgePlayerGatheringReplies.GatherViewReply
	var player: BridgePlayerEconomyReplies.PlayerEconomyReply
	var nodes: BridgePlayerGatheringReplies.GatherNodesReply
	var finish: BridgePlayerGatheringReplies.FinishReply

	func peek_gather(_actor_id: int) -> BridgePlayerGatheringReplies.GatherViewReply:
		return gather

	func peek_player_economy(_actor_id: int) -> BridgePlayerEconomyReplies.PlayerEconomyReply:
		return player

	func peek_gather_nodes() -> BridgePlayerGatheringReplies.GatherNodesReply:
		return nodes

	func request_finish_gather(_actor_id: int) -> BridgePlayerGatheringReplies.FinishReply:
		return finish


func before_all() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	_texts = loaded.texts


func before_each() -> void:
	_bridge = ScriptedBridge.new(null, null)
	_bridge.gather = _idle()
	_bridge.player = _player(WEIGHT)
	var no_nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = []
	_bridge.nodes = BridgePlayerGatheringReplies.GatherNodesReply.new(Result.success(), no_nodes)


func _idle() -> BridgePlayerGatheringReplies.GatherViewReply:
	return BridgePlayerGatheringReplies.GatherViewReply.new(Result.success())


## Uma coleta de madeira PRONTA (nenhum minuto por esperar).
func _ready_gathering() -> BridgePlayerGatheringReplies.GatherViewReply:
	return BridgePlayerGatheringReplies.GatherViewReply.new(Result.success(), true, WOOD_NODE, WOOD_POI, WOOD, START_MINUTE, START_MINUTE + WOOD_MINUTES, 0, YIELD_UNITS)


## Uma coleta de madeira ainda CORRENDO (faltam minutos): a tela não tenta entregar.
func _running_gathering() -> BridgePlayerGatheringReplies.GatherViewReply:
	return BridgePlayerGatheringReplies.GatherViewReply.new(Result.success(), true, WOOD_NODE, WOOD_POI, WOOD, START_MINUTE, START_MINUTE + WOOD_MINUTES, WOOD_MINUTES, YIELD_UNITS)


func _player(weight: int) -> BridgePlayerEconomyReplies.PlayerEconomyReply:
	var goods: Array[Dictionary] = []
	return BridgePlayerEconomyReplies.PlayerEconomyReply.new(Result.success(), FUNDS, weight, CAPACITY, goods)


## Uma tela nova ligada à ponte do teste, com a coleta pronta e a entrega recusada com `code` (a tela tenta entregar no `setup`).
func _view_with_refused_delivery(code: String) -> GatherView:
	var view: GatherView = GatherView.new()
	add_child_autofree(view)
	_bridge.gather = _ready_gathering()
	_bridge.finish = BridgePlayerGatheringReplies.FinishReply.new(Result.failure(code, "recusa"))
	assert_true(view.setup(_bridge, _texts, ACTOR_ID), "A tela se liga à ponte do teste (%s)." % code)
	return view


func _result_text(view: GatherView) -> String:
	return (view.find_child(GatherView.RESULT_NAME, true, false) as Label).text


func _result_visible(view: GatherView) -> bool:
	return (view.find_child(GatherView.RESULT_NAME, true, false) as Label).visible


func test_setup_without_the_bridge_or_the_texts_reports_the_error_and_creates_nothing() -> void:
	var view: GatherView = GatherView.new()
	add_child_autofree(view)
	assert_false(view.setup(null, _texts, ACTOR_ID))
	assert_push_error("GatherView.setup")
	assert_false(view.setup(_bridge, null, ACTOR_ID))
	assert_push_error("GatherView.setup")
	assert_eq(view.get_child_count(), 0, "Nenhum nó foi criado.")
	view.tick(GatherView.REFRESH_INTERVAL_S)
	assert_false(view.visible, "Sem ponte ou sem textos a tela segue escondida, mesmo depois de passar o tempo.")


func test_the_panel_hides_when_the_account_is_lost_and_comes_back_with_it() -> void:
	var view: GatherView = GatherView.new()
	add_child_autofree(view)
	assert_true(view.setup(_bridge, _texts, ACTOR_ID))
	assert_true(view.visible, "Com a conta, a tela aparece.")
	_bridge.player = BridgePlayerEconomyReplies.PlayerEconomyReply.new(Result.failure(BROKEN, "sem conta"))
	view.refresh()
	assert_false(view.visible, "A leitura da conta falhou: a tela se esconde.")
	view.tick(GatherView.REFRESH_INTERVAL_S)
	assert_false(view.visible, "E segue escondida enquanto a leitura falha.")
	_bridge.player = _player(WEIGHT)
	view.refresh()
	assert_true(view.visible, "A conta voltou: a tela volta.")


func test_a_vanished_gathering_after_a_refused_delivery_is_a_cancellation_unless_the_refusal_was_no_gathering() -> void:
	var cases: Array[Array] = [[EconomyCodes.CAPACITY_EXCEEDED, CANCELLED_TEXT], [EconomyCodes.NO_ACTIVITY, FAILED_TEXT]]
	for case: Array in cases:
		var view: GatherView = _view_with_refused_delivery(str(case[0]))
		_bridge.gather = _idle()
		view.refresh()
		assert_eq(_result_text(view), str(case[1]), "Recusa %s: o que a tela mostra depois que a coleta some." % str(case[0]))


func test_a_vanished_gathering_after_a_refusal_is_a_delivery_when_the_pack_gained_weight() -> void:
	var view: GatherView = _view_with_refused_delivery(EconomyCodes.CAPACITY_EXCEEDED)
	assert_eq(_result_text(view), TOO_HEAVY_TEXT, "A tela tentou entregar e foi recusada.")
	_bridge.gather = _idle()
	_bridge.player = _player(WEIGHT + DELIVERED_WEIGHT)
	view.refresh()
	assert_eq(_result_text(view), TOO_HEAVY_TEXT, "A mochila ganhou peso: a tecla entregou depois da recusa, e a tela não avisa cancelamento.")


func test_a_second_gathering_delivered_by_the_view_is_not_a_cancellation() -> void:
	var view: GatherView = _view_with_refused_delivery(EconomyCodes.CAPACITY_EXCEEDED)
	_bridge.gather = _idle()
	view.refresh()
	assert_eq(_result_text(view), CANCELLED_TEXT, "A primeira coleta sumiu depois da recusa: cancelamento.")
	_bridge.finish = BridgePlayerGatheringReplies.FinishReply.new(Result.success(), YIELD_UNITS, WOOD)
	_bridge.gather = _ready_gathering()
	view.refresh()
	_bridge.gather = _idle()
	_bridge.player = _player(WEIGHT + DELIVERED_WEIGHT)
	view.refresh()
	assert_ne(_result_text(view), CANCELLED_TEXT, "A segunda coleta foi entregue (a mochila ganhou peso): sem aviso de cancelamento.")


func test_the_refusal_is_forgotten_when_the_gathering_vanishes() -> void:
	var view: GatherView = _view_with_refused_delivery(EconomyCodes.CAPACITY_EXCEEDED)
	_bridge.gather = _idle()
	view.refresh()
	assert_eq(_result_text(view), CANCELLED_TEXT, "A primeira coleta sumiu depois da recusa: cancelamento.")
	view.tick(GatherView.RESULT_TEXT_SECONDS)
	assert_false(_result_visible(view), "O texto do resultado já saiu da tela.")
	_bridge.gather = _running_gathering()
	view.refresh()
	_bridge.gather = _idle()
	view.refresh()
	assert_false(_result_visible(view), "Uma segunda coleta, que a tela nunca tentou entregar, some sem ganho de peso: a recusa da primeira NÃO vale para ela (nenhum aviso).")


func test_the_refusal_is_forgotten_when_the_account_is_lost() -> void:
	var view: GatherView = _view_with_refused_delivery(EconomyCodes.CAPACITY_EXCEEDED)
	_bridge.player = BridgePlayerEconomyReplies.PlayerEconomyReply.new(Result.failure(BROKEN, "sem conta"))
	view.refresh()
	assert_false(view.visible, "A conta sumiu: a tela se esconde.")
	_bridge.player = _player(WEIGHT)
	_bridge.gather = _running_gathering()
	view.refresh()
	view.tick(GatherView.RESULT_TEXT_SECONDS)
	assert_false(_result_visible(view), "O texto da recusa antiga já saiu da tela.")
	_bridge.gather = _idle()
	view.refresh()
	assert_false(_result_visible(view), "A recusa de antes de perder a conta NÃO vale para a coleta que veio depois (nenhum aviso).")


func test_the_no_gathering_code_the_view_reads_is_the_one_of_the_simulation() -> void:
	assert_eq(GatherView.CODE_NO_ACTIVITY, EconomyCodes.NO_ACTIVITY, "A tela não pode citar o `sim`: o código é copiado e este teste confere.")
