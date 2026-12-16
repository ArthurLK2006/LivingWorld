extends GutTest
## LW-160f: o que a LW-160e deixou sem cobertura na interface da coleta (`InteractionView` e `GatherView`), sem janela, com o MESMO jogo real, a ponte real e os textos reais de `test_gather_view.gd` (o corpo do jogador a 2 m do ponto, com a ferramenta vinda do mercado por
## transferência de depuração). Confere: um NPC mais perto que o bosque GANHA a tecla (ela vai para a conversa, o aviso é o de conversa e nenhuma coleta começa; protege a ordem NPC antes da coleta, que só vale para ponto comum de coleta); a tecla junto da JAZIDA (`poi_ore_b`)
## inicia a coleta do MINÉRIO; e a coleta pronta, com a entrega da tela RECUSADA por peso, vira o aviso de cancelamento se o jogador se afasta (nada é entregue), mas NÃO se a tecla entrega depois da recusa. O mercado ao alcance junto do bosque não é montado aqui (exigiria uma ponte
## falsa que ignora a posição); a ordem ponto e NPC antes do mercado segue em `test_market_open.gd`.

const SETTLEMENT: String = "test_settlement_a"
const WOOD_POI: String = "poi_wood_a"
const ORE_POI: String = "poi_ore_b"
const ORE_NODE: String = "node_ore_b"
const WOOD: String = "wood"
const ORE: String = "ore"
const BREAD: String = "bread"
## A ferramenta que o nó de madeira pede (S6b: machado nível 1; o bem genérico `tool` já não coleta madeira).
const TOOL: String = "axe_stone"
const PICKAXE_STONE: String = "pickaxe_stone"
const NPC_ID: int = 424242
const WOOD_MINUTES: int = 10
const BESIDE_M: float = 2.0
const NPC_BESIDE_M: float = 1.0
const FAR_M: float = 80.0
const WOOD_WEIGHT: int = 5
const MAX_FILL: int = 80
const ORE_TAKEN_BACK: int = 5
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4
const CANCELLED_TEXT: String = "Você se afastou: a coleta foi cancelada."
const TOO_HEAVY_TEXT: String = "Você não consegue carregar mais nada."
const NPC_GONE_TEXT: String = "Essa pessoa não está mais aqui."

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


## Corpos de NPC de mentira: o NPC `NPC_ID` parado onde o teste o pôs. A simulação não conhece esse NPC e recusa a conversa; é essa recusa, e o aviso, que provam que a tecla foi para o NPC.
class FakeBodies:
	extends NpcBodiesView

	var fake_pool: NpcViewPool

	func active_ids() -> Array[int]:
		return fake_pool.active_ids()

	func pool() -> NpcViewPool:
		return fake_pool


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


func after_each() -> void:
	_app.free()
	_host.runner.finish()
	_host.free()


func _label(node_name: String) -> Label:
	return _gather.find_child(node_name, true, false) as Label


func _point_position(poi_id: String) -> Vector3:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == poi_id:
			return Vector3(point.x, point.y, point.z)
	assert_true(false, "O ponto %s existe nos dados reais." % poi_id)
	return Vector3.ZERO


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


func _start_gathering() -> void:
	assert_true(_give(TOOL, 1).ok, "A ferramenta vai do mercado para a mochila.")
	_stand_beside(WOOD_POI)
	assert_true(_interaction.interact(), "A tecla perto do bosque, com a ferramenta, inicia a coleta.")


## Enche a mochila até nem uma madeira caber (minério e depois pão, de um em um, até a economia recusar).
func _fill_the_pack() -> void:
	for good_id: String in [ORE, BREAD]:
		for _unit: int in MAX_FILL:
			if not _give(good_id, 1).ok:
				break
	var player: BridgePlayerEconomyReplies.PlayerEconomyReply = _bridge.peek_player_economy(_actor_id)
	assert_lt(player.capacity - player.weight, WOOD_WEIGHT, "A mochila está cheia: nem uma madeira cabe.")


func test_the_key_talks_to_an_npc_closer_than_the_wood_instead_of_starting_the_gathering() -> void:
	assert_true(_give(TOOL, 1).ok, "Com a ferramenta a coleta seria possível: só o NPC a impede.")
	var bodies: FakeBodies = FakeBodies.new()
	add_child_autofree(bodies)
	bodies.fake_pool = NpcViewPool.new(bodies, 1)
	assert_not_null(bodies.fake_pool.take(NPC_ID, _point_position(WOOD_POI) + Vector3(-NPC_BESIDE_M, 0.0, 0.0)), "O NPC está a 1 m do bosque.")
	_interaction.set_npc_bodies(bodies)
	_stand_beside(WOOD_POI)
	assert_eq(_interaction.nearest_point_id(), WOOD_POI, "O bosque está ao alcance (a 2 m) e o NPC, a 1 m, está mais perto.")
	assert_eq(_prompt.text, "[E] Interagir", "Com o NPC como alvo o aviso é o de conversa, não o de coleta.")
	assert_false(_interaction.interact(), "A simulação recusa a conversa: o NPC do teste não existe.")
	assert_eq(_result.text, NPC_GONE_TEXT, "A tecla foi para o NPC: o texto é o da conversa, não o da coleta.")
	assert_false(_bridge.peek_gather(_actor_id).active, "Nenhuma coleta começou.")
	assert_false(_label(GatherView.PROGRESS_NAME).visible, "Nenhuma barra.")


func test_the_key_beside_the_ore_starts_the_ore_gathering() -> void:
	assert_true(_give(PICKAXE_STONE, 1).ok, "A picareta de pedra (o nó do minério pede picareta nível 1) vai do mercado para a mochila.")
	_stand_beside(ORE_POI)
	assert_eq(_prompt.text, "[E] Coletar", "A jazida tem o aviso de coleta.")
	assert_true(_interaction.interact(), "A tecla junto da jazida, com a ferramenta, inicia a coleta.")
	var view: BridgePlayerGatheringReplies.GatherViewReply = _bridge.peek_gather(_actor_id)
	assert_eq([view.active, view.node_id, view.poi_id, view.good_id], [true, ORE_NODE, ORE_POI, ORE], "A atividade é a do minério.")
	assert_eq(_result.text, "Você começa a coletar.", "O texto é o da chave `gather.started`.")
	assert_true(_label(GatherView.PROGRESS_NAME).visible, "A barra aparece com a coleta.")
	assert_eq(_label(GatherView.PROGRESS_NAME).text, "Coletando Minério… 0%")


func test_a_ready_gathering_refused_by_weight_and_left_behind_shows_the_cancellation_and_delivers_nothing() -> void:
	_start_gathering()
	_fill_the_pack()  # antes de tudo: as unidades entram durante a coleta (18.10)
	_advance(WOOD_MINUTES)
	_gather.refresh()
	assert_true(_bridge.peek_gather(_actor_id).active, "Recusada por peso: a coleta continua pronta.")
	assert_eq(_label(GatherView.RESULT_NAME).text, TOO_HEAVY_TEXT, "A tela tentou entregar e foi recusada.")
	_stand_at(_point_position(WOOD_POI) + Vector3(-FAR_M, 0.0, 0.0))
	_gather.refresh()
	assert_false(_bridge.peek_gather(_actor_id).active, "Longe do bosque a ponte cancela a coleta.")
	assert_eq(_owned(WOOD), 0, "Nada foi entregue.")
	assert_true(_label(GatherView.RESULT_NAME).visible)
	assert_eq(_label(GatherView.RESULT_NAME).text, CANCELLED_TEXT, "A madeira não some em silêncio: o aviso de cancelamento.")


func test_a_refused_delivery_followed_by_the_key_delivering_is_not_shown_as_a_cancellation() -> void:
	_start_gathering()
	_fill_the_pack()  # antes de tudo: as unidades entram durante a coleta (18.10)
	_advance(WOOD_MINUTES)
	var expected: int = _bridge.peek_gather(_actor_id).quantity
	_gather.refresh()
	assert_eq(_label(GatherView.RESULT_NAME).text, TOO_HEAVY_TEXT, "A tela tentou entregar e foi recusada.")
	assert_true(_host.economy.request_transfer_goods(_actor_id, _market_id, ORE, ORE_TAKEN_BACK).ok, "Abre espaço na mochila.")
	_gather.refresh()
	assert_true(_interaction.interact(), "A tecla entrega a coleta pronta.")
	assert_eq([_owned(WOOD), _bridge.peek_gather(_actor_id).active], [expected, false], "A madeira foi entregue e a coleta acabou.")
	assert_ne(_label(GatherView.RESULT_NAME).text, CANCELLED_TEXT, "Entregue pela tecla: a tela nunca avisa cancelamento.")
