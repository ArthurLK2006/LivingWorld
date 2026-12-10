extends GutTest
## LW-148 T6: o ramo da OFICINA na `InteractionView` (marcador de cor própria, aviso "[E] Oficina" e "[E] Concluir", sinal `workshop_requested`), SEM janela, com o jogo REAL (`GameAppNode.start_default_game`), a ponte real e os textos reais, em ARQUIVO NOVO (os testes de `InteractionView` que já existem não mudam; molde: `test_gather_view.gd`).
## Confere: o marcador da oficina tem a cor própria (diferente do ciano padrão e da coleta) e os outros pontos seguem como eram; o aviso perto da oficina é "[E] Oficina" e, só com a sessão PRONTA (lida na ponte, minutos a esperar = 0), "[E] Concluir"; a tecla emite o sinal UMA vez e NÃO conclui nem abre nada por conta própria (quem trata é a `WorkshopView`); e SEM ninguém ligado ao sinal a oficina continua um ponto comum (aviso "[E] Interagir" e o texto do ponto).

const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const WOOD_POI: String = "poi_wood_a"
const ORE_POI: String = "poi_ore_b"
const TEST_POI: String = "test_marker_near"
const SWORD_RECIPE: String = "forge_sword"
const SWORD_MINUTES: int = 20
const METAL: String = "metal"
const HELD: int = 6
const BESIDE_M: float = 2.0
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4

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
var _actor_id: int = 0
var _market_id: int = 0
var _requests: int = 0


func before_all() -> void:
	var texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts.result.ok, texts.result.message)
	_texts = texts.texts


## O jogo real com o `PlayerBody` nascido (conta aberta) e a `InteractionView` ligada, SEM `WorkshopView` e sem ninguém no sinal da oficina; o metal vem do mercado (transferência de depuração).
func before_each() -> void:
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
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
	_requests = 0


func after_each() -> void:
	_app.free()
	_host.runner.finish()
	_host.free()


func _point_position(poi_id: String) -> Vector3:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == poi_id:
			return Vector3(point.x, point.y, point.z)
	assert_true(false, "O ponto %s existe nos dados reais." % poi_id)
	return Vector3.ZERO


## Põe o corpo a 2 m do ponto, relata a posição pela PONTE e deixa a `InteractionView` reavaliar o alvo.
func _stand_beside(poi_id: String) -> void:
	var position: Vector3 = _point_position(poi_id) + Vector3(-BESIDE_M, 0.0, 0.0)
	_body.global_position = position
	assert_true(_bridge.request_report_position(_actor_id, position, 0.0).ok)
	_interaction.refresh()


func _listen() -> void:
	_interaction.workshop_requested.connect(_count_request)


func _count_request() -> void:
	_requests += 1


func _marker_color(poi_id: String) -> Color:
	return ((_interaction.marker_of(poi_id).mesh as CylinderMesh).material as StandardMaterial3D).albedo_color


func _metal() -> int:
	for held: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if held["good_id"] == METAL:
			return int(held["quantity"])
	return 0


## A sessão da espada começa pela PONTE (a tela não existe aqui): 2 de metal, 20 minutos.
func _start_a_sword() -> void:
	assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, METAL, HELD).ok, "O metal vai do mercado para a mochila.")
	var started: BridgePlayerCraftingReplies.StartCraftReply = _bridge.request_start_craft(_actor_id, SWORD_RECIPE)
	assert_true(started.result.ok, started.result.message)


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


func test_the_workshop_marker_has_its_own_color_and_the_other_points_keep_theirs() -> void:
	var workshop: Color = _marker_color(WORKSHOP_POI)
	assert_eq(workshop, InteractionView.MARKER_COLORS_BY_KIND[InteractionView.KIND_WORKSHOP], "A cor dos dados da tela.")
	assert_ne(workshop, InteractionView.MARKER_COLOR, "Diferente do ciano padrão.")
	assert_ne(workshop, _marker_color(WOOD_POI), "Diferente do verde da coleta de madeira.")
	assert_ne(workshop, _marker_color(ORE_POI), "Diferente do cinza-azulado da jazida.")
	assert_eq(_marker_color(TEST_POI), InteractionView.MARKER_COLOR, "Um ponto comum segue ciano.")
	assert_eq(InteractionView.KIND_WORKSHOP, "workshop", "O tipo é o dos dados do mundo.")


func test_the_prompt_near_the_workshop_is_oficina_and_becomes_concluir_only_with_the_session_ready() -> void:
	_listen()
	_stand_beside(TEST_POI)
	assert_eq(_prompt.text, "[E] Interagir", "Um ponto comum segue com o aviso de sempre.")
	_stand_beside(WOOD_POI)
	assert_eq(_prompt.text, "[E] Coletar", "E a coleta também.")
	_stand_beside(WORKSHOP_POI)
	assert_true(_prompt.visible)
	assert_eq(_prompt.text, "[E] Oficina", "Perto da oficina, o aviso próprio.")
	_start_a_sword()
	_advance(SWORD_MINUTES - 1)
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Oficina", "Faltando um minuto, ainda Oficina.")
	_advance(1)
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Concluir", "Pronta: Concluir.")
	assert_true(_bridge.request_cancel_craft(_actor_id).ok)
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Oficina", "Sem sessão, de novo Oficina.")


func test_the_key_emits_the_signal_once_and_never_finishes_or_opens_anything_by_itself() -> void:
	_listen()
	_stand_beside(WORKSHOP_POI)
	assert_true(_interaction.interact(), "A tecla perto da oficina vale.")
	assert_eq(_requests, 1, "O sinal sai UMA vez por aperto.")
	assert_false(_result.visible, "A `InteractionView` não escreve texto: quem trata é a `WorkshopView`.")
	_start_a_sword()
	assert_true(_interaction.interact())
	assert_eq(_requests, 2)
	_advance(SWORD_MINUTES)
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Concluir")
	assert_true(_interaction.interact(), "Com a sessão pronta a tecla também só avisa.")
	assert_eq(_requests, 3)
	assert_true(_bridge.peek_craft(_actor_id).active, "Nenhum pedido de conclusão saiu daqui: a sessão continua.")
	assert_eq(_metal(), HELD, "E o metal está intacto.")
	_interaction.set_blocked(true)
	assert_false(_interaction.interact(), "Bloqueada, a tecla não faz nada.")
	assert_eq(_requests, 3)


func test_without_anyone_on_the_signal_the_workshop_is_a_plain_point() -> void:
	_stand_beside(WORKSHOP_POI)
	assert_eq(_prompt.text, "[E] Interagir", "Sem a tela da oficina o aviso é o de sempre.")
	assert_true(_interaction.interact(), "A tecla pede a interação comum ao ponto.")
	assert_eq(_result.text, "Uma oficina com forja e bigorna.", "O texto do ponto, como antes.")
	assert_eq(_requests, 0)
