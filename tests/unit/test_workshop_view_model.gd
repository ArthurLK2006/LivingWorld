extends GutTest
## LW-148 T6: o `WorkshopViewModel` (os DADOS da interface da oficina; contrato em docs/modules/presentation.md), sem nó e com o jogo REAL (`GameAppNode.start_default_game`) e a ponte real, no molde de `test_gather_view_model.gd`. Confere: as linhas por receita (a espada conhecida; a leve e a pesada travadas, com a dica do patamar e do instrutor), a conta do que o jogador TEM do material (só o que a ponte devolve) e que `known`
## é o da ponte (a receita ensinada por instrutor passa a ser lida como conhecida: o modelo não decide); a sessão (receita, item, minutos, progresso e percentual sobre o que a simulação decidiu, pronta no fim, e a instância nova depois da conclusão); a linha da habilidade de forja e a lista de equipamentos (o kit e a espada nova, a mais nova por `item_id`);
## as listas são CÓPIAS; ler nunca muda o mundo; e uma leitura que falha deixa o modelo VAZIO e inválido (nunca um número da leitura anterior), com a habilidade e a lista de equipamentos como leituras opcionais que não derrubam o modelo.

const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const SWORD_RECIPE: String = "forge_sword"
const LIGHT_RECIPE: String = "forge_armor_light"
const HEAVY_RECIPE: String = "forge_armor_heavy"
const SMELT_RECIPE: String = "forge_smelt_bronze"
const PICKAXE_RECIPE: String = "forge_pickaxe_bronze"
const SMELT_IRON_RECIPE: String = "forge_smelt_iron"
const PICKAXE_IRON_RECIPE: String = "forge_pickaxe_iron"
const SMELT_STEEL_RECIPE: String = "forge_smelt_steel"
const PICKAXE_STEEL_RECIPE: String = "forge_pickaxe_steel"
const AXE_BRONZE_RECIPE: String = "forge_axe_bronze"
const AXE_IRON_RECIPE: String = "forge_axe_iron"
const AXE_STEEL_RECIPE: String = "forge_axe_steel"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const METAL: String = "metal"
const BESIDE_M: float = 2.0
const UNKNOWN_ACTOR: int = 999999
const MAX_STEPS: int = 200
## Os números da espada (`forge_recipes.json`): 2 de metal, 18 minutos, qualidade 30 (Comum).
const SWORD_METAL: int = 2
const SWORD_MINUTES: int = 18
const SWORD_QUALITY: int = 30
const FIFTH: int = 5
## A armadura leve: 4 de metal e 30 minutos (terços que não dão porcentagem exata).
const LIGHT_METAL: int = 4
const TEN_MINUTES: int = 10
const READS: int = 3

var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _model: WorkshopViewModel = WorkshopViewModel.new()
var _actor_id: int = 0
var _market_id: int = 0
var _workshop_position: Vector3


## Uma ponte com a habilidade e a lista de equipamentos FALHANDO (e o resto como a real): prova que as duas leituras são opcionais.
class OptionalsFailing:
	extends SimBridge

	func _init(host: SimulationHostNode) -> void:
		super(host, null)

	func peek_craft_skill(_actor_id: int) -> BridgePlayerCraftingReplies.CraftSkillReply:
		return BridgePlayerCraftingReplies.CraftSkillReply.new(Result.failure("TEST_SKILL_DOWN", "a habilidade caiu"))

	func peek_player_items(_actor_id: int) -> BridgePlayerItemsReplies.PlayerItemsReply:
		return BridgePlayerItemsReplies.PlayerItemsReply.new(Result.failure("TEST_ITEMS_DOWN", "a lista caiu"))


## Uma ponte em que as RECEITAS falham (e o resto como a real) e outra em que a SESSÃO falha: o modelo inteiro fica inválido nas duas.
class RecipesFailing:
	extends SimBridge

	func _init(host: SimulationHostNode) -> void:
		super(host, null)

	func peek_recipes(_actor_id: int) -> BridgePlayerCraftingReplies.RecipesReply:
		return BridgePlayerCraftingReplies.RecipesReply.new(Result.failure("TEST_RECIPES_DOWN", "as receitas caíram"))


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


## O jogo real com o jogador nascido (com o kit), a conta aberta e a 2 m da oficina, SEM metal.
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


func _give_metal(amount: int) -> void:
	assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, METAL, amount).ok, "O metal vai do mercado para a mochila.")


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


func _refresh() -> void:
	assert_true(_model.refresh(_bridge, _actor_id), "A leitura da oficina vale.")


func test_the_rows_are_the_bridge_data_the_sword_known_and_the_others_locked_with_their_hints() -> void:
	_open_game()
	_give_metal(1)
	_refresh()
	assert_true(_model.is_valid())
	assert_false(_model.is_active(), "Sem sessão.")
	var rows: Array[WorkshopViewModel.RecipeRow] = _model.recipes()
	var ids: Array[String] = []
	for row: WorkshopViewModel.RecipeRow in rows:
		ids.append(row.recipe_id)
	assert_eq(ids, [SWORD_RECIPE, LIGHT_RECIPE, HEAVY_RECIPE, SMELT_RECIPE, PICKAXE_RECIPE, SMELT_IRON_RECIPE, PICKAXE_IRON_RECIPE, SMELT_STEEL_RECIPE, PICKAXE_STEEL_RECIPE, AXE_BRONZE_RECIPE, AXE_IRON_RECIPE, AXE_STEEL_RECIPE] as Array[String], "Na ordem do arquivo: as três de item, as duas de bem do bronze, as duas do ferro, as duas do aço e os três machados.")
	var sword: WorkshopViewModel.RecipeRow = _model.recipe_row(SWORD_RECIPE)
	assert_eq([sword.item_def_id, sword.good_id, sword.quantity, sword.held, sword.duration_minutes, sword.is_known], [SWORD, METAL, SWORD_METAL, 1, SWORD_MINUTES, true], "A espada: 2 de metal, o jogador tem 1, 20 minutos, conhecida.")
	assert_eq([sword.quality_preview, sword.quality_tier_preview], [SWORD_QUALITY, "common"], "Qualidade prevista 30, Comum.")
	var light: WorkshopViewModel.RecipeRow = _model.recipe_row(LIGHT_RECIPE)
	assert_eq([light.item_def_id, light.is_known, light.milestone_tier, light.instructor_occupation_id, light.instructor_price, light.has_instructor()], [LIGHT, false, "professional", "artisan", 400, true], "A leve: travada, patamar Profissional ou instrutor por 400.")
	var heavy: WorkshopViewModel.RecipeRow = _model.recipe_row(HEAVY_RECIPE)
	assert_eq([heavy.is_known, heavy.milestone_tier, heavy.instructor_price, heavy.has_instructor()], [false, "master", 1200, true], "A pesada: travada, patamar Mestre ou instrutor por 1200.")
	assert_null(_model.recipe_row("forge_nothing"), "Receita que não existe: nulo.")
	var smelt: WorkshopViewModel.RecipeRow = _model.recipe_row(SMELT_RECIPE)
	assert_eq([smelt.item_def_id, smelt.good_id, smelt.quantity, smelt.duration_minutes, smelt.is_known, smelt.milestone_tier], ["", "ore", 6, 15, true, "apprentice"], "A fundição (receita de bem): 6 de minério, 15 minutos, conhecida desde o nível 0.")
	var pickaxe: WorkshopViewModel.RecipeRow = _model.recipe_row(PICKAXE_RECIPE)
	assert_eq([pickaxe.item_def_id, pickaxe.good_id, pickaxe.quantity, pickaxe.duration_minutes, pickaxe.is_known, pickaxe.milestone_tier], ["", METAL, 3, 20, true, "apprentice"], "A picareta de bronze (receita de bem): 3 de metal, 20 minutos, conhecida desde o nível 0.")
	var smelt_iron: WorkshopViewModel.RecipeRow = _model.recipe_row(SMELT_IRON_RECIPE)
	assert_eq([smelt_iron.item_def_id, smelt_iron.good_id, smelt_iron.quantity, smelt_iron.duration_minutes, smelt_iron.is_known, smelt_iron.milestone_tier, smelt_iron.instructor_occupation_id, smelt_iron.instructor_price], ["", "iron_ore", 6, 20, false, "professional", "artisan", 300], "A fundição do ferro (receita de bem): 6 de minério de ferro, 20 minutos, travada: marco Profissional ou instrutor por 300.")
	var pickaxe_iron: WorkshopViewModel.RecipeRow = _model.recipe_row(PICKAXE_IRON_RECIPE)
	assert_eq([pickaxe_iron.item_def_id, pickaxe_iron.good_id, pickaxe_iron.quantity, pickaxe_iron.duration_minutes, pickaxe_iron.is_known, pickaxe_iron.milestone_tier, pickaxe_iron.instructor_occupation_id, pickaxe_iron.instructor_price], ["", "iron_bar", 3, 30, false, "professional", "artisan", 400], "A picareta de ferro (receita de bem): 3 de barra de ferro, 30 minutos, travada: marco Profissional ou instrutor por 400.")
	var smelt_steel: WorkshopViewModel.RecipeRow = _model.recipe_row(SMELT_STEEL_RECIPE)
	assert_eq([smelt_steel.item_def_id, smelt_steel.good_id, smelt_steel.quantity, smelt_steel.duration_minutes, smelt_steel.is_known, smelt_steel.milestone_tier, smelt_steel.instructor_occupation_id, smelt_steel.instructor_price], ["", "iron_bar", 3, 30, false, "professional", "artisan", 500], "A fundição do aço (receita de bem): 3 de barra de ferro, 30 minutos, travada: marco Profissional ou instrutor por 500.")
	var pickaxe_steel: WorkshopViewModel.RecipeRow = _model.recipe_row(PICKAXE_STEEL_RECIPE)
	assert_eq([pickaxe_steel.item_def_id, pickaxe_steel.good_id, pickaxe_steel.quantity, pickaxe_steel.duration_minutes, pickaxe_steel.is_known, pickaxe_steel.milestone_tier, pickaxe_steel.instructor_occupation_id, pickaxe_steel.instructor_price], ["", "steel_bar", 3, 40, false, "professional", "artisan", 600], "A picareta de aço (receita de bem): 3 de barra de aço, 40 minutos, travada: marco Profissional ou instrutor por 600.")
	var axe_bronze: WorkshopViewModel.RecipeRow = _model.recipe_row(AXE_BRONZE_RECIPE)
	assert_eq([axe_bronze.item_def_id, axe_bronze.good_id, axe_bronze.quantity, axe_bronze.duration_minutes, axe_bronze.is_known, axe_bronze.milestone_tier, axe_bronze.instructor_occupation_id, axe_bronze.instructor_price], ["", METAL, 3, 20, true, "apprentice", "", 0], "O machado de bronze (receita de bem): 3 de metal, 20 minutos, conhecida desde o Aprendiz (P59), como a picareta de bronze.")
	var axe_iron: WorkshopViewModel.RecipeRow = _model.recipe_row(AXE_IRON_RECIPE)
	assert_eq([axe_iron.item_def_id, axe_iron.good_id, axe_iron.quantity, axe_iron.duration_minutes, axe_iron.is_known, axe_iron.milestone_tier, axe_iron.instructor_occupation_id, axe_iron.instructor_price], ["", "iron_bar", 3, 30, false, "professional", "artisan", 400], "O machado de ferro (receita de bem): 3 de barra de ferro, 30 minutos, travada: marco Profissional ou instrutor por 400.")
	var axe_steel: WorkshopViewModel.RecipeRow = _model.recipe_row(AXE_STEEL_RECIPE)
	assert_eq([axe_steel.item_def_id, axe_steel.good_id, axe_steel.quantity, axe_steel.duration_minutes, axe_steel.is_known, axe_steel.milestone_tier, axe_steel.instructor_occupation_id, axe_steel.instructor_price], ["", "steel_bar", 3, 40, false, "professional", "artisan", 600], "O machado de aço (receita de bem): 3 de barra de aço, 40 minutos, travada: marco Profissional ou instrutor por 600.")


func test_what_the_player_holds_follows_the_pack_and_known_is_whatever_the_bridge_says() -> void:
	_open_game()
	_give_metal(2)
	_refresh()
	assert_eq(_model.recipe_row(SWORD_RECIPE).held, 2)
	_give_metal(4)
	_refresh()
	assert_eq(_model.recipe_row(SWORD_RECIPE).held, 6, "O que a mochila tem agora, sem número da leitura anterior.")
	assert_false(_model.recipe_row(LIGHT_RECIPE).is_known, "Antes do instrutor a leve é travada.")
	assert_true(_host.character.request_learn_recipe(_actor_id, LIGHT_RECIPE).ok, "O instrutor ensina a armadura leve.")
	_refresh()
	var light: WorkshopViewModel.RecipeRow = _model.recipe_row(LIGHT_RECIPE)
	assert_true(light.is_known, "Depois do instrutor a ponte diz conhecida e o modelo a lê assim (ele não decide por conta própria).")
	var listed: BridgePlayerCraftingReplies.RecipesReply = _bridge.peek_recipes(_actor_id)
	for entry: BridgePlayerCraftingReplies.RecipeEntry in listed.recipes:
		var row: WorkshopViewModel.RecipeRow = _model.recipe_row(entry.recipe_id)
		assert_eq([row.is_known, row.held, row.quantity, row.quality_preview], [entry.known, entry.held, entry.quantity, entry.quality_preview], "A linha de %s é a da ponte." % entry.recipe_id)


func test_the_session_numbers_and_progress_come_from_what_the_simulation_decided() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _bridge.request_start_craft(_actor_id, SWORD_RECIPE)
	assert_true(started.result.ok, started.result.message)
	_refresh()
	assert_true(_model.is_active())
	assert_false(_model.is_done())
	assert_eq([_model.recipe_id(), _model.item_def_id(), _model.good_id(), _model.quantity()], [SWORD_RECIPE, SWORD, METAL, SWORD_METAL], "A sessão: a receita, o item, o bem e a quantidade.")
	assert_eq([_model.ends_minute(), _model.ends_minute() - _model.started_minute(), _model.remaining_minutes()], [started.ends_minute, SWORD_MINUTES, SWORD_MINUTES], "Parte agora e termina em 20 minutos.")
	assert_almost_eq(_model.progress(), 0.0, 0.0001)
	assert_eq(_model.percent(), 0)
	_advance(FIFTH)
	_refresh()
	assert_eq([_model.remaining_minutes(), _model.percent()], [SWORD_MINUTES - FIFTH, 27], "Cinco de dezoito: 27%.")
	assert_almost_eq(_model.progress(), 5.0 / 18.0, 0.0001)
	assert_false(_model.is_done(), "Ainda não.")
	_advance(SWORD_MINUTES - FIFTH - 1)
	_refresh()
	assert_eq([_model.remaining_minutes(), _model.percent(), _model.is_done()], [1, 94, false], "Falta um minuto: 94% e ainda não pronta (nunca arredonda para cima).")
	_advance(1)
	_refresh()
	assert_true(_model.is_done(), "Sem minutos por esperar: pronta.")
	assert_eq([_model.remaining_minutes(), _model.percent()], [0, 100])
	assert_almost_eq(_model.progress(), 1.0, 0.0001)
	var kit_ids: Array[int] = []
	for row: WorkshopViewModel.ItemRow in _model.items():
		kit_ids.append(row.item_id)
	assert_true(_bridge.request_finish_craft(_actor_id).result.ok, "A conclusão da economia.")
	_refresh()
	assert_false(_model.is_active(), "Concluída: sem sessão.")
	assert_eq([_model.recipe_id(), _model.percent(), _model.remaining_minutes()], ["", 0, 0], "E nada da sessão anterior sobra.")
	var made: WorkshopViewModel.ItemRow = _model.newest_item(SWORD)
	assert_gt(made.item_id, kit_ids.max(), "A espada nova é a de maior `item_id`, depois da do kit.")
	assert_eq([made.quality, made.quality_tier, made.equipped_slot], [SWORD_QUALITY, "common", ""], "Qualidade 30, Comum, na mochila.")
	assert_eq(_model.recipe_row(SWORD_RECIPE).held, 0, "O metal foi gasto.")


func test_the_percent_is_never_rounded_up_even_when_the_division_is_not_exact() -> void:
	_open_game()
	assert_true(_host.character.request_learn_recipe(_actor_id, LIGHT_RECIPE).ok, "O instrutor ensina a armadura leve (26 minutos).")
	_give_metal(LIGHT_METAL)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _bridge.request_start_craft(_actor_id, LIGHT_RECIPE)
	assert_true(started.result.ok, started.result.message)
	_advance(TEN_MINUTES)
	_refresh()
	assert_eq([_model.remaining_minutes(), _model.percent()], [16, 38], "10 de 26 é 38,5%: mostra 38 (arredondar para cima daria 39).")
	assert_almost_eq(_model.progress(), 10.0 / 26.0, 0.0001)
	_advance(TEN_MINUTES)
	_refresh()
	assert_eq([_model.remaining_minutes(), _model.percent()], [6, 76], "20 de 26 é 76,9%: mostra 76 (arredondar daria 77).")


func test_the_skill_line_the_equipment_list_and_the_copies() -> void:
	_open_game()
	_refresh()
	assert_true(_model.has_skill(), "A habilidade de forja foi lida.")
	assert_eq([_model.skill_level(), _model.skill_points(), _model.skill_tier()], [0, 0, "apprentice"], "Aprendiz, nível 0, 0 pontos.")
	assert_true(_model.has_items(), "A lista de equipamentos foi lida.")
	var items: Array[WorkshopViewModel.ItemRow] = _model.items()
	assert_eq(items.size(), 2, "O kit: espada e armadura leve.")
	assert_eq([items[0].def_id, items[1].def_id], [SWORD, LIGHT], "Por `item_id` crescente.")
	assert_eq(_model.newest_item(SWORD).item_id, items[0].item_id, "A única espada é a do kit.")
	assert_null(_model.newest_item("item_armor_heavy"), "Quem não tem a definição: nulo.")
	items.clear()
	var recipes: Array[WorkshopViewModel.RecipeRow] = _model.recipes()
	recipes.clear()
	assert_eq([_model.items().size(), _model.recipes().size()], [2, 12], "Mexer nas listas devolvidas não mexe nas do modelo.")


func test_reading_never_changes_the_game() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	var hash_before: String = _host.runner.world.state_hash()
	var saved_before: Dictionary = _host.character.serialize()
	for _read: int in READS:
		_refresh()
	assert_eq(_host.runner.world.state_hash(), hash_before, "Ler não muda o `state_hash` do mundo.")
	assert_eq(_host.character.serialize(), saved_before, "Nem o `character`.")


func test_a_failing_bridge_leaves_the_model_empty_and_invalid_never_a_stale_number() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	assert_true(_bridge.request_start_craft(_actor_id, SWORD_RECIPE).result.ok)
	_advance(FIFTH)
	_refresh()
	assert_true(_model.is_active() and _model.percent() > 0 and _model.has_skill() and _model.has_items() and _model.recipes().size() == 12, "A leitura boa tem de tudo.")
	var bare: SimBridge = SimBridge.new(null, null)
	assert_false(_model.refresh(bare, _actor_id), "Sem jogo a leitura falha.")
	_assert_empty()
	_refresh()
	assert_true(_model.is_valid())
	assert_false(_model.refresh(null, _actor_id), "Ponte nula: falha.")
	_assert_empty()
	_refresh()
	assert_false(_model.refresh(_bridge, UNKNOWN_ACTOR), "Ator desconhecido: falha.")
	_assert_empty()
	_refresh()
	assert_false(_model.refresh(RecipesFailing.new(_host), _actor_id), "As receitas falham: o modelo todo falha.")
	_assert_empty()
	_refresh()
	assert_false(_model.refresh(SessionFailing.new(_host), _actor_id), "A sessão falha: o modelo todo falha.")
	_assert_empty()


func test_the_skill_and_the_equipment_list_are_optional_and_leave_no_stale_value() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	assert_true(_bridge.request_start_craft(_actor_id, SWORD_RECIPE).result.ok)
	_advance(SWORD_MINUTES)
	assert_true(_bridge.request_finish_craft(_actor_id).result.ok)
	_refresh()
	assert_gt(_model.skill_points(), 0, "A habilidade subiu com a fabricação.")
	assert_eq(_model.items().size(), 3, "O kit e a espada nova.")
	assert_true(_model.refresh(OptionalsFailing.new(_host), _actor_id), "Sem a habilidade e sem a lista o modelo segue válido.")
	assert_true(_model.is_valid())
	assert_eq(_model.recipes().size(), 12, "As receitas continuam.")
	assert_eq([_model.has_skill(), _model.skill_level(), _model.skill_points(), _model.skill_tier()], [false, 0, 0, ""], "Sem a linha da habilidade e sem número velho.")
	assert_eq([_model.has_items(), _model.items().size()], [false, 0], "Sem a lista de equipamentos e sem linha velha.")
	assert_null(_model.newest_item(SWORD), "Nem a instância nova da leitura anterior.")


## O modelo vazio e inválido: nenhuma receita, nenhuma sessão, nenhuma habilidade, nenhum equipamento e todos os números zerados.
func _assert_empty() -> void:
	assert_false(_model.is_valid(), "Inválido.")
	assert_eq([_model.recipes().size(), _model.items().size()], [0, 0], "Sem receitas nem equipamentos.")
	assert_eq([_model.is_active(), _model.is_done(), _model.recipe_id(), _model.item_def_id(), _model.good_id(), _model.quantity()], [false, false, "", "", "", 0], "Sem sessão.")
	assert_eq([_model.started_minute(), _model.ends_minute(), _model.remaining_minutes(), _model.percent()], [0, 0, 0, 0], "Sem minutos nem percentual.")
	assert_almost_eq(_model.progress(), 0.0, 0.0001)
	assert_eq([_model.has_skill(), _model.skill_level(), _model.skill_points(), _model.skill_tier(), _model.has_items()], [false, 0, 0, "", false], "Sem habilidade nem lista.")
	assert_null(_model.recipe_row(SWORD_RECIPE), "Nenhuma linha de receita.")
	assert_null(_model.newest_item(SWORD), "Nenhuma instância.")
