extends GutTest
## S3b (a oficina ANTIGA com receita de BEM; contrato em docs/modules/presentation.md e 18.14 da economia): o `WorkshopViewModel` copia da ponte a SAÍDA em bem, sem nó e com o jogo REAL (`GameAppNode.start_default_game`) e a ponte real, no molde de `test_workshop_view_model.gd`. Confere: a linha das receitas de BEM do jogo (`forge_smelt_bronze` e `forge_pickaxe_bronze`) copia `output_good_id` e `output_quantity`, `produces_good()` é verdadeiro e não há item;
## a linha das receitas de ITEM (a espada e as duas armaduras) tem `produces_good()` falso e os dois campos vazios e 0; a sessão de bem em curso expõe `output_good_id()` e `output_quantity()` (e a de item não); e o `refresh` seguinte SEM sessão (concluída) ou que FALHA zera os dois, sem número velho.

const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const SWORD_RECIPE: String = "forge_sword"
const LIGHT_RECIPE: String = "forge_armor_light"
const HEAVY_RECIPE: String = "forge_armor_heavy"
const SMELT_RECIPE: String = "forge_smelt_bronze"
const PICKAXE_RECIPE: String = "forge_pickaxe_bronze"
const SWORD: String = "item_sword"
const ORE: String = "ore"
const METAL: String = "metal"
const PICKAXE: String = "pickaxe_bronze"
const BESIDE_M: float = 2.0
## Os números das receitas do jogo (`forge_recipes.json`): a fundição faz 3 de metal com 6 de minério em 15 minutos; a picareta, 1 com 3 de metal em 20; a espada leva 2 de metal e 18 minutos.
const SMELT_ORE: int = 6
const SMELT_METAL: int = 3
const SMELT_MINUTES: int = 15
const PICKAXE_METAL: int = 3
const PICKAXE_MINUTES: int = 20
const SWORD_METAL: int = 2
const SWORD_MINUTES: int = 18

var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _model: WorkshopViewModel = WorkshopViewModel.new()
var _actor_id: int = 0
var _market_id: int = 0
var _workshop_position: Vector3


## Uma ponte em que a SESSÃO falha (e o resto como a real): o modelo inteiro fica inválido e a saída da sessão anterior some.
class SessionFailing:
	extends SimBridge

	func _init(host: SimulationHostNode) -> void:
		super(host, null)

	func peek_craft(_actor_id: int) -> BridgePlayerCraftingReplies.CraftViewReply:
		return BridgePlayerCraftingReplies.CraftViewReply.new(Result.failure("TEST_CRAFT_DOWN", "a sessão caiu"))


func after_each() -> void:
	if _host == null:
		return
	_app.free()
	if _host.runner != null:
		_host.runner.finish()
	_host.free()
	_host = null


## O jogo real com o jogador nascido (com o kit), a conta aberta e a 2 m da oficina, SEM minério nem metal.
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
		if point.id == WORKSHOP_POI:
			_workshop_position = point.position
	assert_true(_bridge.request_report_position(_actor_id, _workshop_position + Vector3(-BESIDE_M, 0.0, 0.0), 0.0).ok, "O jogador começa junto à oficina.")


## Transferência de depuração da economia: do mercado para a mochila do jogador.
func _give(good_id: String, amount: int) -> void:
	assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, good_id, amount).ok, "%s vai do mercado para a mochila." % good_id)


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


func _refresh() -> void:
	assert_true(_model.refresh(_bridge, _actor_id), "A leitura da oficina vale.")


func test_the_goods_recipe_rows_copy_the_output_fields_and_produce_a_good() -> void:
	_open_game()
	_give(ORE, SMELT_ORE)
	_give(METAL, PICKAXE_METAL)
	_refresh()
	var smelt: WorkshopViewModel.RecipeRow = _model.recipe_row(SMELT_RECIPE)
	assert_not_null(smelt, "A fundição consta da lista.")
	var pickaxe: WorkshopViewModel.RecipeRow = _model.recipe_row(PICKAXE_RECIPE)
	assert_not_null(pickaxe, "A picareta consta da lista.")
	if smelt == null or pickaxe == null:
		return
	assert_true(smelt.produces_good(), "A fundição entrega um BEM.")
	assert_eq([smelt.item_def_id, smelt.good_id, smelt.quantity, smelt.held, smelt.duration_minutes, smelt.is_known], ["", ORE, SMELT_ORE, SMELT_ORE, SMELT_MINUTES, true], "O material, quanto se tem e a duração seguem como sempre; o item é vazio.")
	assert_eq([smelt.output_good_id, smelt.output_quantity], [METAL, SMELT_METAL], "A saída em bem da fundição: 3 de metal.")
	assert_true(pickaxe.produces_good(), "A picareta entrega um BEM.")
	assert_eq([pickaxe.item_def_id, pickaxe.good_id, pickaxe.quantity, pickaxe.held, pickaxe.duration_minutes, pickaxe.is_known], ["", METAL, PICKAXE_METAL, PICKAXE_METAL, PICKAXE_MINUTES, true], "O material da picareta: 3 de metal, e se tem 3.")
	assert_eq([pickaxe.output_good_id, pickaxe.output_quantity], [PICKAXE, 1], "A saída em bem da picareta: 1 picareta de bronze.")


func test_the_item_recipe_rows_do_not_produce_a_good_and_keep_empty_output_fields() -> void:
	_open_game()
	_refresh()
	var item_rows: int = 0
	for row: WorkshopViewModel.RecipeRow in _model.recipes():
		if row.produces_good():
			continue
		item_rows += 1
		assert_false(row.item_def_id.is_empty(), "A receita de item '%s' tem o item." % row.recipe_id)
		assert_eq([row.output_good_id, row.output_quantity], ["", 0], "E a saída em bem de '%s' é vazia e 0." % row.recipe_id)
	assert_eq(item_rows, 3, "As três receitas de item do jogo: a espada e as duas armaduras.")
	for recipe_id: String in [SWORD_RECIPE, LIGHT_RECIPE, HEAVY_RECIPE]:
		var row: WorkshopViewModel.RecipeRow = _model.recipe_row(recipe_id)
		assert_not_null(row, "'%s' consta da lista." % recipe_id)
		if row != null:
			assert_false(row.produces_good(), "'%s' é receita de item." % recipe_id)


func test_a_goods_session_exposes_its_output_and_the_next_refresh_without_a_session_clears_it() -> void:
	_open_game()
	_give(ORE, SMELT_ORE)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _bridge.request_start_craft(_actor_id, SMELT_RECIPE)
	assert_true(started.result.ok, started.result.message)
	_refresh()
	assert_true(_model.is_active(), "A sessão da fundição está em curso.")
	assert_eq([_model.recipe_id(), _model.item_def_id(), _model.good_id(), _model.quantity()], [SMELT_RECIPE, "", ORE, SMELT_ORE], "A sessão de bem: sem item, com o material.")
	assert_eq([_model.output_good_id(), _model.output_quantity()], [METAL, SMELT_METAL], "E a saída em bem da sessão.")
	_advance(SMELT_MINUTES)
	_refresh()
	assert_true(_model.is_done(), "Pronta no fim.")
	assert_eq([_model.output_good_id(), _model.output_quantity()], [METAL, SMELT_METAL], "Pronta, a sessão ainda mostra a saída.")
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_true(done.result.ok, done.result.message)
	_refresh()
	assert_false(_model.is_active(), "Concluída: sem sessão.")
	assert_eq([_model.recipe_id(), _model.good_id(), _model.quantity(), _model.output_good_id(), _model.output_quantity()], ["", "", 0, "", 0], "O `refresh` seguinte sem sessão zera a saída: nenhum número velho.")
	assert_true(_model.recipe_row(SMELT_RECIPE).produces_good(), "A linha da receita segue sendo de bem.")


func test_a_second_goods_session_replaces_the_output_of_the_first() -> void:
	_open_game()
	_give(METAL, PICKAXE_METAL)
	assert_true(_bridge.request_start_craft(_actor_id, PICKAXE_RECIPE).result.ok)
	_refresh()
	assert_eq([_model.recipe_id(), _model.output_good_id(), _model.output_quantity()], [PICKAXE_RECIPE, PICKAXE, 1], "A sessão da picareta: 1 picareta de bronze.")
	_advance(PICKAXE_MINUTES)
	assert_true(_bridge.request_finish_craft(_actor_id).result.ok)
	_give(ORE, SMELT_ORE)
	assert_true(_bridge.request_start_craft(_actor_id, SMELT_RECIPE).result.ok)
	_refresh()
	assert_eq([_model.recipe_id(), _model.output_good_id(), _model.output_quantity()], [SMELT_RECIPE, METAL, SMELT_METAL], "A sessão nova troca a saída: nada da anterior sobra.")


func test_an_item_session_has_no_goods_output() -> void:
	_open_game()
	_give(METAL, SWORD_METAL)
	assert_true(_bridge.request_start_craft(_actor_id, SWORD_RECIPE).result.ok)
	_refresh()
	assert_true(_model.is_active())
	assert_eq([_model.recipe_id(), _model.item_def_id(), _model.good_id(), _model.quantity()], [SWORD_RECIPE, SWORD, METAL, SWORD_METAL], "A sessão de item de sempre.")
	assert_eq([_model.output_good_id(), _model.output_quantity()], ["", 0], "Sem saída em bem na sessão de item.")
	_advance(SWORD_MINUTES)
	_refresh()
	assert_true(_model.is_done())
	assert_eq([_model.output_good_id(), _model.output_quantity()], ["", 0], "Nem pronta.")


func test_a_failed_refresh_clears_the_goods_output_of_the_session() -> void:
	_open_game()
	_give(ORE, SMELT_ORE)
	assert_true(_bridge.request_start_craft(_actor_id, SMELT_RECIPE).result.ok)
	_refresh()
	assert_eq([_model.output_good_id(), _model.output_quantity()], [METAL, SMELT_METAL], "Primeiro a leitura vale e traz a saída.")
	assert_false(_model.refresh(SessionFailing.new(_host), _actor_id), "A sessão falha: o modelo todo falha.")
	assert_false(_model.is_valid(), "Inválido.")
	assert_eq([_model.output_good_id(), _model.output_quantity()], ["", 0], "E a saída da leitura anterior não aparece como se fosse atual.")
	assert_eq(_model.recipes().size(), 0, "Nem as linhas.")
	assert_null(_model.recipe_row(SMELT_RECIPE), "A linha de bem também some.")
	assert_false(_model.refresh(null, _actor_id), "Ponte nula: falha.")
	assert_eq([_model.output_good_id(), _model.output_quantity()], ["", 0])
