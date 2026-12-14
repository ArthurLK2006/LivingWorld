extends GutTest
## O apresentador do cartão da coleta (`Gather2Presenter`): as frases e o momento de cada cartão, a partir de uma leitura que uma ponte falsa devolve. Nenhuma regra de jogo é conferida aqui: só que o cartão mostra o que a leitura traz, com os textos reais.

const WOOD: String = "wood"
const ORE: String = "ore"
const GRAIN: String = "grain"
const NODE_A: String = "node_grove_a"
const NODE_B: String = "node_grove_b"
const ACTOR: int = 1
const STARTED: int = 100
const ENDS: int = 113
const CARRIED_ITEMS_WEIGHT: int = 24
const CAPACITY: int = 60
const HELD: int = 6

var _texts: UiText


## Uma ponte só com as leituras da coleta (a perícia pode falhar, como no jogo).
class FakeBridge:
	extends SimBridge

	var gather: BridgePlayerGatheringReplies.GatherViewReply
	var economy: BridgePlayerEconomyReplies.PlayerEconomyReply
	var nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = []
	var skill: BridgePlayerGatheringReplies.GatherSkillReply = BridgePlayerGatheringReplies.GatherSkillReply.new(Result.failure("TEST_NO_SKILL", "sem habilidade"))

	func _init() -> void:
		super(null, null)

	func peek_gather(_actor_id: int) -> BridgePlayerGatheringReplies.GatherViewReply:
		return gather

	func peek_player_economy(_actor_id: int) -> BridgePlayerEconomyReplies.PlayerEconomyReply:
		return economy

	func peek_gather_nodes() -> BridgePlayerGatheringReplies.GatherNodesReply:
		return BridgePlayerGatheringReplies.GatherNodesReply.new(Result.success(), nodes)

	func peek_gather_skill(_actor_id: int) -> BridgePlayerGatheringReplies.GatherSkillReply:
		return skill


func before_each() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, "os textos carregam")
	_texts = loaded.texts


func test_a_collecting_card_shows_the_material_what_is_left_the_stock_and_the_stop_button() -> void:
	var card: Gather2CardData = Gather2Presenter.collecting(_model(WOOD, 3, [_node(NODE_A, WOOD, 12, 20)]), _texts)
	assert_eq([card.moment, card.good_id, card.title], [Gather2CardData.Moment.COLLECTING, WOOD, "Madeira"])
	assert_eq(card.lead, "faltam 3 min · rende 4")
	assert_almost_eq(card.progress, 10.0 / 13.0, 0.001, "dez dos treze minutos já passaram")
	assert_eq(card.notes, ["No bosque: 12 de 20"] as Array[String])
	assert_eq(card.stop_text, "Parar")


func test_the_ore_stock_is_said_as_the_mine() -> void:
	var card: Gather2CardData = Gather2Presenter.collecting(_model(ORE, 8, [_node(NODE_A, ORE, 3, 8)]), _texts)
	assert_eq([card.title, card.lead], ["Minério", "faltam 8 min · rende 4"])
	assert_eq(card.notes, ["Na jazida: 3 de 8"] as Array[String])


func test_one_minute_left_is_said_in_the_singular() -> void:
	var card: Gather2CardData = Gather2Presenter.collecting(_model(WOOD, 1, [_node(NODE_A, WOOD, 12, 20)]), _texts)
	assert_eq(card.lead, "falta 1 min · rende 4")


func test_a_good_without_its_own_stock_phrase_uses_the_general_one() -> void:
	var card: Gather2CardData = Gather2Presenter.collecting(_model(GRAIN, 3, [_node(NODE_A, GRAIN, 5, 5)]), _texts)
	assert_eq(card.notes, ["No ponto: 5 de 5"] as Array[String])


func test_the_stock_is_the_one_of_the_node_being_gathered_and_a_missing_node_has_no_line() -> void:
	var card: Gather2CardData = Gather2Presenter.collecting(_model(WOOD, 3, [_node(NODE_A, WOOD, 12, 20), _node(NODE_B, WOOD, 3, 20)], NODE_B), _texts)
	assert_eq(card.notes, ["No bosque: 3 de 20"] as Array[String], "o segundo bosque, não o primeiro do mesmo bem")
	var lonely: Gather2CardData = Gather2Presenter.collecting(_model(WOOD, 3, [], NODE_B), _texts)
	assert_eq(lonely.notes.size(), 0, "sem o nó na leitura, sem a linha")


func test_a_delivered_card_says_what_came_what_you_carry_and_the_skill() -> void:
	var model: GatherViewModel = _model(WOOD, 0, [_node(NODE_A, WOOD, 8, 20)], NODE_A, true)
	var card: Gather2CardData = Gather2Presenter.delivered(_finish(4, WOOD), model, _texts)
	assert_eq([card.moment, card.good_id, card.title], [Gather2CardData.Moment.DELIVERED, WOOD, "+4 Madeira"])
	assert_eq(card.lead, "Você leva 6 · Peso: 30 de 60", "o que tem na mochila (não o que veio) e o peso com as peças")
	assert_eq(card.notes, ["Coleta: Aprendiz, nível 2, pontos: 30"] as Array[String])
	assert_eq(card.stop_text, "", "entregue não há o que parar")


func test_a_delivered_card_without_the_skill_reading_has_no_skill_line() -> void:
	var model: GatherViewModel = _model(WOOD, 0, [_node(NODE_A, WOOD, 8, 20)])
	var card: Gather2CardData = Gather2Presenter.delivered(_finish(4, WOOD), model, _texts)
	assert_eq(card.moment, Gather2CardData.Moment.DELIVERED)
	assert_eq(card.notes.size(), 0)


## A recusa e o ponto vazio mostram a frase de hoje, sem mudança: nenhum material, barra nem botão.
func test_a_refused_or_empty_delivery_keeps_the_phrase_of_today() -> void:
	var model: GatherViewModel = _model(WOOD, 0, [_node(NODE_A, WOOD, 8, 20)])
	var refused: BridgePlayerGatheringReplies.FinishReply = BridgePlayerGatheringReplies.FinishReply.new(Result.failure(EconomyCodes.CAPACITY_EXCEEDED, "pesado"))
	var empty: BridgePlayerGatheringReplies.FinishReply = _finish(0, WOOD)
	for pair: Array in [[refused, "Você não consegue carregar mais nada."], [empty, "Não há mais nada para coletar aqui por enquanto."]]:
		var card: Gather2CardData = Gather2Presenter.delivered(pair[0] as BridgePlayerGatheringReplies.FinishReply, model, _texts)
		assert_eq([card.moment, card.title, card.good_id, card.lead], [Gather2CardData.Moment.STOPPED, str(pair[1]), "", ""])


func test_the_stopped_and_the_walked_away_phrases() -> void:
	assert_eq(Gather2Presenter.phrase(Gather2Presenter.KEY_STOPPED, _texts).title, "Coleta cancelada.")
	assert_eq(Gather2Presenter.phrase("ui.gather.cancelled", _texts).title, "Você se afastou: a coleta foi cancelada.", "a frase que a tela de hoje já tem")


func test_every_text_key_the_presenter_uses_exists() -> void:
	var keys: Array[String] = [
		Gather2Presenter.KEY_REMAINING, Gather2Presenter.KEY_REMAINING_ONE, Gather2Presenter.KEY_STOCK % WOOD, Gather2Presenter.KEY_STOCK % ORE, Gather2Presenter.KEY_STOCK_OTHER,
		Gather2Presenter.KEY_STOP, Gather2Presenter.KEY_STOPPED, Gather2Presenter.KEY_RESULT, Gather2Presenter.KEY_CARRYING, Gather2Presenter.KEY_SKILL,
		Gather2Presenter.KEY_TIER % "apprentice", Gather2Presenter.KEY_GOOD_NAME % WOOD,
	]
	for key: String in keys:
		assert_true(_texts.has_key(key), key)


## O modelo de hoje lido de uma ponte falsa: coleta de `good` com `left` minutos por esperar (sobre 13 de duração), rendendo 4, com a mochila de `HELD` unidades e a perícia de aprendiz quando pedida.
func _model(good: String, left: int, nodes: Array, node_id: String = NODE_A, with_skill: bool = false) -> GatherViewModel:
	var bridge: FakeBridge = FakeBridge.new()
	bridge.gather = BridgePlayerGatheringReplies.GatherViewReply.new(Result.success(), true, node_id, "poi_grove", good, STARTED, ENDS, left, 4)
	var held: Array[Dictionary] = [{"good_id": good, "quantity": HELD}]
	bridge.economy = BridgePlayerEconomyReplies.PlayerEconomyReply.new(Result.success(), 50, HELD, CAPACITY, held, CARRIED_ITEMS_WEIGHT)
	bridge.nodes.assign(nodes)
	if with_skill:
		bridge.skill = BridgePlayerGatheringReplies.GatherSkillReply.new(Result.success(), 2, 30, "apprentice")
	var model: GatherViewModel = GatherViewModel.new()
	assert_true(model.refresh(bridge, ACTOR), "a leitura da ponte falsa é válida")
	return model


func _node(node_id: String, good: String, stock: int, max_stock: int) -> BridgePlayerGatheringReplies.GatherNodeEntry:
	return BridgePlayerGatheringReplies.GatherNodeEntry.new(node_id, "poi_grove", good, stock, max_stock, true)


func _finish(quantity: int, good: String) -> BridgePlayerGatheringReplies.FinishReply:
	return BridgePlayerGatheringReplies.FinishReply.new(Result.success(), quantity, good)


class TotalOnlyReply:
	extends RefCounted
	var quantity: int = 3


class UnitByUnitReply:
	extends RefCounted
	var quantity: int = 3
	var delivered_now: int = 1


func test_the_gain_uses_only_what_entered_in_that_request() -> void:
	assert_eq(Gather2Presenter.entered_now(TotalOnlyReply.new()), 3, "Regra de hoje: a entrega traz tudo.")
	assert_eq(Gather2Presenter.entered_now(UnitByUnitReply.new()), 1, "Uma a uma: só o que entrou agora, sem contar em dobro.")
