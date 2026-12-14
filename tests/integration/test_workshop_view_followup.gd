extends GutTest
## LW-148 T6 (revisão independente): a conclusão RECUSADA e o minuto que falta no SINGULAR na `WorkshopView`, SEM janela, com o jogo REAL (`GameAppNode.start_default_game`), a ponte real e os textos reais; em ARQUIVO NOVO porque o `test_workshop_view.gd` está no teto de linhas.
## A recusa escolhida é a do peso: com a sessão pronta o jogador enche a mochila de equipamentos, então a espada nova não cabe e a ponte devolve a recusa; a tela mostra a frase da resposta e nada muda (a sessão e o metal ficam).

const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const SWORD_RECIPE: String = "forge_sword"
const HEAVY_ITEM: String = "item_armor_heavy"
const METAL: String = "metal"
const HELD: int = 6
const SWORD_MINUTES: int = 18
const HEAVY_ARMORS: int = 4
const TWO_MINUTES: int = 2
const BESIDE_M: float = 2.0
const TEXT_TOO_HEAVY: String = "Você não consegue carregar mais nada."

var _texts: UiText
var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _workshop: WorkshopView
var _actor_id: int = 0


func before_all() -> void:
	var texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts.result.ok, texts.result.message)
	_texts = texts.texts


## O jogo real com o jogador nascido (com o kit), a conta aberta, 6 de metal e a 2 m da oficina, com a `WorkshopView` ligada.
func before_each() -> void:
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	var spawned: BridgeReplies.SpawnCharacterReply = _bridge.request_spawn_character()
	assert_true(spawned.result.ok, spawned.result.message)
	_actor_id = spawned.actor_id
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, METAL, HELD).ok, "O metal vai do mercado para a mochila.")
	for point: PointOfInterest in _host.interaction.peek_points():
		if point.id == WORKSHOP_POI:
			assert_true(_bridge.request_report_position(_actor_id, point.position + Vector3(-BESIDE_M, 0.0, 0.0), 0.0).ok)
	_workshop = WorkshopView.new()
	add_child_autofree(_workshop)
	assert_true(_workshop.setup(_bridge, _texts, _actor_id, []))


func after_each() -> void:
	_app.free()
	_host.runner.finish()
	_host.free()


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


func _label(node_name: String) -> Label:
	return _workshop.find_child(node_name, true, false) as Label


func _metal() -> int:
	for held: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if held["good_id"] == METAL:
			return int(held["quantity"])
	return 0


## O jogador abre o painel e manda fabricar a espada.
func _start_a_sword() -> void:
	_workshop.open()
	_workshop.start_craft(SWORD_RECIPE)
	assert_true(_bridge.peek_craft(_actor_id).active, "A sessão partiu.")


func test_a_refused_conclusion_shows_the_phrase_of_the_answer_and_keeps_the_session_and_the_metal() -> void:
	_start_a_sword()
	_advance(SWORD_MINUTES)
	for _armor: int in HEAVY_ARMORS:
		assert_true(_host.character.request_create_item(_actor_id, HEAVY_ITEM, 30).result.ok, "Armadura pesada na mochila.")
	var items_before: int = _bridge.peek_player_items(_actor_id).items.size()
	_workshop.activate()
	var notice: Label = _label(WorkshopLayout.NOTICE_NAME)
	assert_true(notice.visible, "A recusa aparece.")
	assert_eq(notice.text, TEXT_TOO_HEAVY, "A frase da resposta da ponte, nunca um aviso vazio.")
	assert_false(_workshop.is_open(), "A conclusão recusada não abre o painel.")
	var session: BridgePlayerCraftingReplies.CraftViewReply = _bridge.peek_craft(_actor_id)
	assert_eq([session.active, session.remaining_minutes], [true, 0], "A sessão fica, pronta para tentar de novo.")
	assert_eq(_metal(), HELD, "O metal fica.")
	assert_eq(_bridge.peek_player_items(_actor_id).items.size(), items_before, "Nenhuma instância nova.")
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, "Fabricando Espada… 100%", "A barra segue pronta.")


func test_the_last_minute_is_singular() -> void:
	_start_a_sword()
	_advance(SWORD_MINUTES - TWO_MINUTES)
	_workshop.refresh()
	assert_eq(_label(WorkshopLayout.REMAINING_NAME).text, "Faltam 2 min", "Plural com dois.")
	_advance(1)
	_workshop.refresh()
	assert_eq(_label(WorkshopLayout.REMAINING_NAME).text, "Falta 1 min", "Singular no último minuto.")
	_advance(1)
	_workshop.refresh()
	assert_false(_label(WorkshopLayout.REMAINING_NAME).visible, "Pronta: nada falta.")
