extends GutTest
## LW-148 T5b2 (docs/modules/economy.md, 18.11; docs/modules/character.md, E10): a ponte da FABRICAÇÃO do JOGADOR (`BridgePlayerCrafting`, atrás do `SimBridge`) com um jogo MONTADO À MÃO com as peças reais (terreno, pontos, `character`, `world`, `economy` e `interaction` de `data/`), NÃO o do `GameAppNode.start_default_game` (que ainda não liga a forja neste ramo); só `--headless`.
## O JOGO é montado aqui com as MESMAS peças do `GameModules.register` (terreno, pontos, `character`, `world`, `economy` e `interaction` reais, com os dados reais de `data/`), mais a ligação que a T5b1 fará no `app` e que ainda NÃO está neste ramo: o catálogo de receitas no `character` (`ForgeDataLoader`),
## os `forgeable_goods` nas definições da economia e a PORTA de entrega do item, que é o DUPLO `CraftRig.PortDouble` da T2b (o `ForgeDeliveryAdapter` também é da T5b1). Sem população de NPCs (como os testes vizinhos da coleta). O jogador nasce, abre a conta e fica a 2 m da `poi_workshop_a`, com metal vindo do mercado (`_give_metal`).
## Confere: as receitas (conhecida, travada com a dica, `held`, qualidade, falha sem número velho), a ORDEM das recusas do `start` (ator, receita desconhecida ou travada, longe da oficina, material, ocupado, inclusive contra a coleta), o fim (antes, longe vence a economia, no fim), as falhas da economia repassadas sem
## reescrever, o cancelamento (ao sair do alcance pelo relato de posição, com a posição GUARDADA, e o pedido idempotente), a ponte que PERGUNTA ao `world` e escolhe a estação mais perto, a ponte sem jogo ou sem módulos, as chaves de texto e que nenhum arquivo da ponte cita `request_forge_goods`.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1481
const WORKSHOP_POI: String = "poi_workshop_a"
const WOOD_POI: String = "poi_wood_a"
const SETTLEMENT: String = "test_settlement_a"
const METAL: String = "metal"
## A ferramenta que o nó de madeira pede (S6b: machado nível 1; o bem genérico `tool` já não coleta madeira).
const TOOL: String = "axe_stone"
const SWORD: String = "forge_sword"
const LIGHT: String = "forge_armor_light"
const HEAVY: String = "forge_armor_heavy"
const SWORD_ITEM: String = "item_sword"
## A espada (`forge_recipes.json`): 2 de metal e 18 minutos.
const SWORD_METAL: int = 2
const SWORD_MINUTES: int = 18
## Metal de sobra para qualquer receita (a pesada gasta 8).
const HEAVY_METAL: int = 8
const BESIDE_M: float = 2.0
const JUST_BEYOND_M: float = 0.5
const FAR_M: float = 80.0
const MAX_STEPS: int = 200
const UNKNOWN_ACTOR: int = 999999
const UNKNOWN_RECIPE: String = "forge_nothing"
const BRIDGE_FILES: Array[String] = ["res://src/bridge/bridge_player_crafting.gd", "res://src/bridge/bridge_player_crafting_replies.gd", "res://src/bridge/sim_bridge.gd"]

var _terrain: TerrainData
var _host: SimulationHostNode
var _bridge: SimBridge
var _port: CraftRig.PortDouble
var _actor_id: int = 0
var _workshop_position: Vector3


## Uma economia ROTEIRIZADA (sem estado): `peek_activity` devolve a atividade combinada (sem sessão por padrão) e `request_finish_craft` devolve a falha combinada e CONTA as chamadas. Prova que a ponte repassa a falha da economia SEM reescrever e que NÃO chama a economia quando a estação não se acha.
class ScriptedEconomy:
	extends EconomyModule

	var failure: Result = Result.success()
	var activity: ActivityReplies.ActivityQuery = ActivityReplies.ActivityQuery.new(Result.success())
	var finishes: int = 0

	func peek_activity(_owner_id: int) -> ActivityReplies.ActivityQuery:
		return activity

	func request_finish_craft(_owner_id: int) -> ActivityReplies.CraftResult:
		finishes += 1
		return ActivityReplies.CraftResult.new(failure)


## Uma economia que EMBRULHA a real: CONTA as leituras de atividade e os cancelamentos e delega os dois (a sessão é de verdade). Ligada em `_host.economy`, mede o custo do relato de posição PELO `SimBridge`.
class WrappedEconomy:
	extends EconomyModule

	var inner: EconomyModule
	var activity_peeks: int = 0
	var cancels: int = 0

	func peek_activity(owner_id: int) -> ActivityReplies.ActivityQuery:
		activity_peeks += 1
		return inner.peek_activity(owner_id)

	func request_cancel_activity(owner_id: int, carried_item_weight: int = 0) -> Result:
		cancels += 1
		return inner.request_cancel_activity(owner_id, carried_item_weight)


## Um `InteractionService` falso: a decisão do alcance é a que o teste mandar, SEM olhar a distância (prova que a ponte PERGUNTA ao `world` e usa a resposta dele). Os pontos são os reais (a ponte escolhe a estação entre eles).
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


func after_each() -> void:
	if _host == null:
		return
	if _host.runner != null:
		_host.runner.finish()
	_host.free()
	_host = null


## O jogo montado como o `GameModules.register` o monta (sem NPCs), mais a ligação da forja descrita no cabeçalho; com o jogador nascido, a conta aberta, a porta duplo ligada e a 2 m da oficina, SEM metal (`_give_metal` o dá).
func _open_game() -> void:
	var character_setup: CharacterSetup = CharacterSetup.from_dir(CharacterSetup.DEFAULT_DIR)
	assert_true(character_setup.result.ok, character_setup.result.message)
	var forge: ForgeDataLoader.LoadResult = ForgeDataLoader.load_dir(CharacterSetup.DEFAULT_DIR)
	assert_true(forge.result.ok, forge.result.message)
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(economy_setup.result.ok, economy_setup.result.message)
	var forgeable: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.load_dir(EconomySetup.DEFAULT_DIR, economy_setup.definitions.goods, economy_setup.definitions.kinds)
	assert_true(forgeable.result.ok, forgeable.result.message)
	economy_setup.definitions.forgeable_goods = forgeable.entries
	var loaded_points: PointOfInterestLoader.LoadResult = PointOfInterestLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(loaded_points.result.ok, loaded_points.result.message)
	var capacity: int = CharacterModule.NO_CAPACITY
	for kind: OwnerKindDef in economy_setup.definitions.kinds:
		if kind.id == ContractTemplateLoader.KIND_PLAYER:
			capacity = kind.weight_capacity
	_host = SimulationHostNode.new()
	_host.runner = SimulationRunner.new(SEED)
	_host.character = CharacterModule.new(_terrain, character_setup.skills, character_setup.items, capacity, null, null, forge.recipes, forge.tiers)
	assert_true(_host.runner.register_module(GameModules.CHARACTER_NAME, _host.character).ok)
	var world_module: WorldModule = WorldModule.new()
	assert_true(_host.runner.register_module(GameModules.WORLD_NAME, world_module).ok)
	_host.economy = EconomyModule.new(false, economy_setup.definitions, world_module)
	assert_true(_host.runner.register_module(GameModules.ECONOMY_NAME, _host.economy).ok)
	_port = CraftRig.PortDouble.new()
	_host.economy.set_forge_delivery_port(_port)
	_host.interaction = InteractionService.new(loaded_points.points, _host.runner.world.context)
	_host.runner.start_new_game()
	_bridge = SimBridge.new(_host, _terrain)
	var spawned: BridgeReplies.SpawnCharacterReply = _bridge.request_spawn_character()
	assert_true(spawned.result.ok, spawned.result.message)
	_actor_id = spawned.actor_id
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	_workshop_position = _point_position(WORKSHOP_POI)
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok, "O jogador começa junto à oficina.")


func _point_position(poi_id: String) -> Vector3:
	for point: PointOfInterest in _host.interaction.peek_points():
		if point.id == poi_id:
			return point.position
	assert_true(false, "O ponto %s existe nos dados reais." % poi_id)
	return Vector3.ZERO


## Relata pela PONTE (o relato cancela a sessão se sair do alcance) a posição a `offset` metros da oficina.
func _move(offset: Vector3) -> Result:
	return _bridge.request_report_position(_actor_id, _workshop_position + offset, 0.0)


func _move_far() -> Result:
	return _move(Vector3(-FAR_M, 0.0, 0.0))


## Muda só a posição GUARDADA no `character`, SEM passar pela ponte (o relato dela cancelaria a sessão): para provar o `start` e o `finish` sozinhos.
func _store_position(point: Vector3) -> void:
	assert_true(_host.character.report_position(_actor_id, point, 0.0).ok)


func _give_metal(amount: int) -> void:
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, METAL, amount).ok, "O metal vai do mercado para a mochila.")


func _give_tool() -> void:
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, TOOL, 1).ok, "A ferramenta vai do mercado para a mochila.")


func _start(recipe_id: String = SWORD) -> BridgePlayerCraftingReplies.StartCraftReply:
	return _bridge.request_start_craft(_actor_id, recipe_id)


## Parte a sessão que o teste espera que dê certo.
func _start_ok() -> BridgePlayerCraftingReplies.StartCraftReply:
	var started: BridgePlayerCraftingReplies.StartCraftReply = _start()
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


func _fake_reach(answer: Result) -> FakeReach:
	var fake: FakeReach = FakeReach.new(_host.interaction.peek_points(), null)
	fake.answer = answer
	return fake


func _activity() -> ActivityReplies.ActivityQuery:
	return _host.economy.peek_activity(_actor_id)


## Uma sessão `craft` ATIVA da receita dada, só para a economia roteirizada (os outros campos ficam nos valores iniciais).
func _craft_session(recipe_id: String) -> ActivityReplies.ActivityQuery:
	var session: ActivityReplies.ActivityQuery = ActivityReplies.ActivityQuery.new(Result.success())
	session.active = true
	session.kind = BridgePlayerCrafting.ACTIVITY_KIND
	session.target_id = recipe_id
	return session


func _codes(bridge: SimBridge, actor_id: int) -> Array[String]:
	return [bridge.request_start_craft(actor_id, SWORD).result.code, bridge.request_finish_craft(actor_id).result.code, bridge.request_cancel_craft(actor_id).code, bridge.peek_craft(actor_id).result.code, bridge.peek_recipes(actor_id).result.code]


func test_the_recipes_come_with_the_knowledge_the_hint_the_stock_and_the_quality() -> void:
	_open_game()
	var listed: BridgePlayerCraftingReplies.RecipesReply = _bridge.peek_recipes(_actor_id)
	assert_true(listed.result.ok, listed.result.message)
	var oracle: RecipeListQuery = _host.character.peek_recipes(_actor_id)
	assert_eq(listed.recipes.size(), 12, "Espada, armadura leve, armadura pesada, as duas receitas de bem do bronze (fundir e picareta), as duas do ferro (fundir e picareta), as duas do aço (fundir e picareta) e os três machados (bronze, ferro e aço), na ordem do arquivo.")
	for index: int in listed.recipes.size():
		var entry: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[index]
		var view: RecipeView = oracle.recipes[index]
		assert_eq([entry.recipe_id, entry.item_def_id, entry.good_id, entry.quantity, entry.duration_minutes, entry.station_kind, entry.known, entry.known_by, entry.quality_preview, entry.quality_tier_preview], [view.recipe_id, view.item_def_id, view.good_id, view.quantity, view.duration_minutes, view.station_kind, view.known, view.known_by, view.quality_preview, view.quality_tier_preview], "A linha %d é cópia do que o `character` diz." % index)
		assert_eq([entry.locked_hint.milestone_tier, entry.locked_hint.instructor_occupation_id, entry.locked_hint.instructor_price], [view.milestone_tier, view.instructor_occupation_id, view.instructor_price], "A dica %d é a do dado." % index)
		assert_eq(entry.held, 0, "Sem metal na mochila.")
	var sword: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[0]
	assert_eq([sword.recipe_id, sword.item_def_id, sword.good_id, sword.quantity, sword.duration_minutes, sword.station_kind], [SWORD, SWORD_ITEM, METAL, SWORD_METAL, SWORD_MINUTES, "workshop"])
	assert_eq([sword.known, sword.known_by, sword.quality_preview], [true, "milestone", 30], "A espada é conhecida desde o nível 0, com a qualidade base.")
	assert_false(sword.quality_tier_preview.is_empty(), "A qualidade vem com o nível dela.")
	var light: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[1]
	var heavy: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[2]
	assert_eq([light.recipe_id, light.known, light.known_by, light.locked_hint.milestone_tier, light.locked_hint.instructor_occupation_id, light.locked_hint.instructor_price], [LIGHT, false, "none", "professional", "artisan", 400], "A leve está travada: marco Profissional ou instrutor por 400.")
	assert_eq([heavy.recipe_id, heavy.known, heavy.known_by, heavy.locked_hint.milestone_tier, heavy.locked_hint.instructor_occupation_id, heavy.locked_hint.instructor_price], [HEAVY, false, "none", "master", "artisan", 1200], "A pesada está travada: marco Mestre ou instrutor por 1.200.")
	var smelt: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[3]
	var pickaxe: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[4]
	assert_eq([smelt.recipe_id, smelt.item_def_id, smelt.good_id, smelt.quantity, smelt.output_good_id, smelt.output_quantity, smelt.duration_minutes, smelt.station_kind, smelt.known, smelt.known_by], ["forge_smelt_bronze", "", "ore", 6, "metal", 3, 15, "workshop", true, "milestone"], "A fundição é receita de BEM: 6 de minério por 3 de metal, conhecida desde o nível 0 (marco do Aprendiz).")
	assert_eq([pickaxe.recipe_id, pickaxe.item_def_id, pickaxe.good_id, pickaxe.quantity, pickaxe.output_good_id, pickaxe.output_quantity, pickaxe.duration_minutes, pickaxe.station_kind, pickaxe.known, pickaxe.known_by], ["forge_pickaxe_bronze", "", "metal", 3, "pickaxe_bronze", 1, 20, "workshop", true, "milestone"], "A picareta é receita de BEM: 3 de metal por 1 picareta de bronze, conhecida desde o nível 0.")
	var smelt_iron: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[5]
	var pickaxe_iron: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[6]
	assert_eq([smelt_iron.recipe_id, smelt_iron.item_def_id, smelt_iron.good_id, smelt_iron.quantity, smelt_iron.output_good_id, smelt_iron.output_quantity, smelt_iron.duration_minutes, smelt_iron.station_kind, smelt_iron.known, smelt_iron.known_by, smelt_iron.locked_hint.milestone_tier, smelt_iron.locked_hint.instructor_occupation_id, smelt_iron.locked_hint.instructor_price], ["forge_smelt_iron", "", "iron_ore", 6, "iron_bar", 3, 20, "workshop", false, "none", "professional", "artisan", 300], "A fundição do ferro é receita de BEM travada no nível 0: 6 de minério de ferro por 3 de barra; marco Profissional ou instrutor por 300.")
	assert_eq([pickaxe_iron.recipe_id, pickaxe_iron.item_def_id, pickaxe_iron.good_id, pickaxe_iron.quantity, pickaxe_iron.output_good_id, pickaxe_iron.output_quantity, pickaxe_iron.duration_minutes, pickaxe_iron.station_kind, pickaxe_iron.known, pickaxe_iron.known_by, pickaxe_iron.locked_hint.milestone_tier, pickaxe_iron.locked_hint.instructor_occupation_id, pickaxe_iron.locked_hint.instructor_price], ["forge_pickaxe_iron", "", "iron_bar", 3, "pickaxe_iron", 1, 30, "workshop", false, "none", "professional", "artisan", 400], "A picareta de ferro é receita de BEM travada no nível 0: 3 de barra por 1 picareta de ferro; marco Profissional ou instrutor por 400.")
	var smelt_steel: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[7]
	var pickaxe_steel: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[8]
	assert_eq([smelt_steel.recipe_id, smelt_steel.item_def_id, smelt_steel.good_id, smelt_steel.quantity, smelt_steel.output_good_id, smelt_steel.output_quantity, smelt_steel.duration_minutes, smelt_steel.station_kind, smelt_steel.known, smelt_steel.known_by, smelt_steel.locked_hint.milestone_tier, smelt_steel.locked_hint.instructor_occupation_id, smelt_steel.locked_hint.instructor_price], ["forge_smelt_steel", "", "iron_bar", 3, "steel_bar", 2, 30, "workshop", false, "none", "professional", "artisan", 500], "A fundição do aço é receita de BEM travada no nível 0: 3 de barra de ferro por 2 de barra de aço; marco Profissional ou instrutor por 500.")
	assert_eq([pickaxe_steel.recipe_id, pickaxe_steel.item_def_id, pickaxe_steel.good_id, pickaxe_steel.quantity, pickaxe_steel.output_good_id, pickaxe_steel.output_quantity, pickaxe_steel.duration_minutes, pickaxe_steel.station_kind, pickaxe_steel.known, pickaxe_steel.known_by, pickaxe_steel.locked_hint.milestone_tier, pickaxe_steel.locked_hint.instructor_occupation_id, pickaxe_steel.locked_hint.instructor_price], ["forge_pickaxe_steel", "", "steel_bar", 3, "pickaxe_steel", 1, 40, "workshop", false, "none", "professional", "artisan", 600], "A picareta de aço é receita de BEM travada no nível 0: 3 de barra de aço por 1 picareta de aço; marco Profissional ou instrutor por 600.")
	var axe_bronze: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[9]
	var axe_iron: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[10]
	var axe_steel: BridgePlayerCraftingReplies.RecipeEntry = listed.recipes[11]
	assert_eq([axe_bronze.recipe_id, axe_bronze.item_def_id, axe_bronze.good_id, axe_bronze.quantity, axe_bronze.output_good_id, axe_bronze.output_quantity, axe_bronze.duration_minutes, axe_bronze.station_kind, axe_bronze.known, axe_bronze.known_by], ["forge_axe_bronze", "", "metal", 3, "axe_bronze", 1, 20, "workshop", true, "milestone"], "O machado de bronze é receita de BEM conhecida no nível 0 (marco Aprendiz, P59, como a picareta de bronze): 3 de metal por 1 machado de bronze.")
	assert_eq([axe_iron.recipe_id, axe_iron.item_def_id, axe_iron.good_id, axe_iron.quantity, axe_iron.output_good_id, axe_iron.output_quantity, axe_iron.duration_minutes, axe_iron.station_kind, axe_iron.known, axe_iron.known_by, axe_iron.locked_hint.milestone_tier, axe_iron.locked_hint.instructor_occupation_id, axe_iron.locked_hint.instructor_price], ["forge_axe_iron", "", "iron_bar", 3, "axe_iron", 1, 30, "workshop", false, "none", "professional", "artisan", 400], "O machado de ferro é receita de BEM travada no nível 0: 3 de barra de ferro por 1 machado de ferro; marco Profissional ou instrutor por 400.")
	assert_eq([axe_steel.recipe_id, axe_steel.item_def_id, axe_steel.good_id, axe_steel.quantity, axe_steel.output_good_id, axe_steel.output_quantity, axe_steel.duration_minutes, axe_steel.station_kind, axe_steel.known, axe_steel.known_by, axe_steel.locked_hint.milestone_tier, axe_steel.locked_hint.instructor_occupation_id, axe_steel.locked_hint.instructor_price], ["forge_axe_steel", "", "steel_bar", 3, "axe_steel", 1, 40, "workshop", false, "none", "professional", "artisan", 600], "O machado de aço é receita de BEM travada no nível 0: 3 de barra de aço por 1 machado de aço; marco Profissional ou instrutor por 600.")


func test_the_held_amount_is_read_now_and_never_remembered() -> void:
	_open_game()
	assert_eq(_bridge.peek_recipes(_actor_id).recipes[0].held, 0)
	_give_metal(5)
	var after_give: BridgePlayerCraftingReplies.RecipesReply = _bridge.peek_recipes(_actor_id)
	assert_eq([after_give.recipes[0].held, after_give.recipes[1].held, after_give.recipes[2].held], [5, 5, 5], "O metal da mochila vale para as três receitas.")
	var started: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	_advance_to(started.ends_minute)
	assert_true(_bridge.request_finish_craft(_actor_id).result.ok)
	assert_eq(_bridge.peek_recipes(_actor_id).recipes[0].held, 5 - SWORD_METAL, "Depois da conclusão o número é o novo, não o velho.")


func test_a_failed_read_comes_back_as_is_with_no_list() -> void:
	_open_game()
	var unknown: BridgePlayerCraftingReplies.RecipesReply = _bridge.peek_recipes(UNKNOWN_ACTOR)
	assert_eq([unknown.result.code, unknown.recipes.is_empty()], [CharacterModule.CODE_UNKNOWN_ACTOR, true], "Ator desconhecido: a falha do `character`, sem lista.")
	var spawned: BridgeReplies.SpawnCharacterReply = _bridge.request_spawn_character()
	assert_true(spawned.result.ok, spawned.result.message)
	var accountless: BridgePlayerCraftingReplies.RecipesReply = _bridge.peek_recipes(spawned.actor_id)
	assert_false(accountless.result.ok, "Sem conta aberta a economia não sabe o que ele tem.")
	assert_eq([accountless.result.code, accountless.recipes.is_empty()], [_bridge.peek_player_economy(spawned.actor_id).result.code, true], "A falha é a da economia, sem lista parcial e sem `held` inventado.")


func test_the_start_refusals_come_in_the_order_of_the_contract() -> void:
	_open_game()
	assert_eq(_bridge.request_start_craft(UNKNOWN_ACTOR, SWORD).result.code, CharacterModule.CODE_UNKNOWN_ACTOR, "1. O ator é um personagem.")
	assert_true(_move_far().ok, "O jogador está a 80 m da oficina.")
	assert_eq(_start(UNKNOWN_RECIPE).result.code, CharacterModule.CODE_RECIPE_UNKNOWN, "2. Receita que não existe: a do `character`, mesmo longe.")
	var locked: BridgePlayerCraftingReplies.StartCraftReply = _start(LIGHT)
	assert_eq([locked.result.code, locked.text_key], [CharacterModule.CODE_RECIPE_LOCKED, "craft.locked"], "2. Receita travada: a do `character`, mesmo longe.")
	var far: BridgePlayerCraftingReplies.StartCraftReply = _start()
	assert_eq([far.result.code, far.text_key], [InteractionService.CODE_TOO_FAR, "craft.too_far"], "3. Longe da oficina, sem o `world` perguntar pelo material: longe vence a economia.")
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok)
	var empty: BridgePlayerCraftingReplies.StartCraftReply = _start()
	assert_eq([empty.result.code, empty.text_key], [EconomyCodes.INSUFFICIENT_GOODS, "craft.no_material"], "4. Perto e sem metal: a economia recusa.")
	_give_metal(HEAVY_METAL)
	assert_eq(_start(LIGHT).result.code, CharacterModule.CODE_RECIPE_LOCKED, "Com metal de sobra a receita travada continua travada: a ponte não decide 'conhecida'.")
	assert_eq(_start(UNKNOWN_RECIPE).result.code, CharacterModule.CODE_RECIPE_UNKNOWN)
	assert_false(_bridge.peek_craft(_actor_id).active, "Nenhuma recusa muda nada.")
	assert_eq([_owned(METAL), _port.calls.size()], [HEAVY_METAL, 0], "Nem material gasto nem porta chamada.")


func test_a_start_beside_the_workshop_opens_the_session_and_spends_nothing_yet() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	var minute: int = _now()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	assert_eq([started.recipe_id, started.ends_minute, started.text_key], [SWORD, minute + SWORD_MINUTES, "craft.started"])
	var view: BridgePlayerCraftingReplies.CraftViewReply = _bridge.peek_craft(_actor_id)
	assert_true(view.result.ok, view.result.message)
	assert_eq([view.active, view.recipe_id, view.item_def_id, view.good_id, view.quantity, view.started_minute, view.ends_minute, view.remaining_minutes], [true, SWORD, SWORD_ITEM, METAL, SWORD_METAL, minute, minute + SWORD_MINUTES, SWORD_MINUTES])
	assert_eq([_owned(METAL), _port.calls.size()], [SWORD_METAL, 0], "O material só sai na conclusão.")
	_advance_to(minute + 5)
	assert_eq(_bridge.peek_craft(_actor_id).remaining_minutes, SWORD_MINUTES - 5, "O que falta até o fim anda com o relógio.")


func test_without_a_session_the_view_is_inactive_and_empty() -> void:
	_open_game()
	var view: BridgePlayerCraftingReplies.CraftViewReply = _bridge.peek_craft(_actor_id)
	assert_eq([view.result.ok, view.active, view.recipe_id, view.item_def_id, view.good_id, view.quantity, view.started_minute, view.ends_minute, view.remaining_minutes], [true, false, "", "", "", 0, 0, 0, 0])
	assert_eq(_bridge.peek_craft(UNKNOWN_ACTOR).result.code, CharacterModule.CODE_UNKNOWN_ACTOR)


func test_a_craft_session_is_not_a_gather_for_the_gather_view() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	_start_ok()
	var view: BridgePlayerGatheringReplies.GatherViewReply = _bridge.peek_gather(_actor_id)
	assert_true(view.result.ok, "A vista da coleta não dá erro com uma fabricação em curso: %s" % view.result.message)
	assert_false(view.active, "Uma sessão de fabricação não é coleta: a vista da coleta a lê como inativa.")
	assert_true(_bridge.peek_craft(_actor_id).active, "E a fabricação segue ativa na vista dela.")
	assert_eq(BridgePlayerGathering.ACTIVITY_KIND, ActivityBook.ACTIVITY_GATHER, "O tipo repetido na ponte é o da economia.")


func test_a_second_start_is_busy_against_a_craft_and_against_a_gather() -> void:
	_open_game()
	_give_metal(2 * SWORD_METAL)
	_give_tool()
	var first: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	var again: BridgePlayerCraftingReplies.StartCraftReply = _start()
	assert_eq([again.result.code, again.text_key], [EconomyCodes.ACTIVITY_BUSY, "craft.busy"], "Uma atividade por vez.")
	assert_eq(_bridge.peek_craft(_actor_id).ends_minute, first.ends_minute, "A primeira sessão continua.")
	var wood: Vector3 = _point_position(WOOD_POI) + Vector3(-BESIDE_M, 0.0, 0.0)
	_store_position(wood)
	assert_eq(_bridge.request_start_gather(_actor_id, WOOD_POI).result.code, EconomyCodes.ACTIVITY_BUSY, "A coleta não parte com a fabricação em curso.")
	assert_true(_bridge.request_cancel_craft(_actor_id).ok)
	assert_true(_bridge.request_start_gather(_actor_id, WOOD_POI).result.ok)
	assert_false(_bridge.peek_craft(_actor_id).active, "Uma coleta em curso não é fabricação.")
	_store_position(_workshop_position + Vector3(-BESIDE_M, 0.0, 0.0))
	assert_eq(_start().result.code, EconomyCodes.ACTIVITY_BUSY, "A fabricação não parte com a coleta em curso.")
	assert_true(_bridge.peek_gather(_actor_id).active, "A coleta segue.")


func test_finishing_before_the_end_is_refused_and_at_the_end_delivers_the_item() -> void:
	_open_game()
	_give_metal(5)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	var early: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_eq([early.result.code, early.text_key], [EconomyCodes.ACTIVITY_NOT_DONE, "craft.not_done"], "Antes do fim a economia recusa.")
	assert_true(_bridge.peek_craft(_actor_id).active, "A sessão continua.")
	_advance_to(started.ends_minute)
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.recipe_id, done.item_def_id, done.good_id, done.quantity, done.text_key], [SWORD, SWORD_ITEM, METAL, SWORD_METAL, "craft.finished"], "O item e o material que a economia concluiu.")
	assert_eq([_owned(METAL), _port.items.size(), _port.uses], [5 - SWORD_METAL, 1, 1], "O metal foi destruído uma vez e o item foi entregue uma vez, com a proficiência registrada.")
	assert_false(_bridge.peek_craft(_actor_id).active, "A sessão acabou.")
	assert_eq(_bridge.request_finish_craft(_actor_id).result.code, EconomyCodes.NO_ACTIVITY, "Um segundo pedido não faz nada.")
	assert_eq(_port.items.size(), 1)


func test_finishing_far_from_the_workshop_is_refused_before_the_economy_and_the_session_continues() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	_store_position(_workshop_position + Vector3(-FAR_M, 0.0, 0.0))
	var early: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_eq([early.result.code, early.text_key], [InteractionService.CODE_TOO_FAR, "craft.too_far"], "Longe e antes do fim: longe vence o relógio da economia.")
	_advance_to(started.ends_minute)
	assert_eq(_bridge.request_finish_craft(_actor_id).result.code, InteractionService.CODE_TOO_FAR, "Longe e no fim: nada é concluído longe da oficina.")
	assert_true(_bridge.peek_craft(_actor_id).active, "A sessão continua.")
	assert_eq([_owned(METAL), _port.calls.size()], [SWORD_METAL, 0], "Nada foi gasto nem entregue.")
	_store_position(_workshop_position + Vector3(-BESIDE_M, 0.0, 0.0))
	assert_true(_bridge.request_finish_craft(_actor_id).result.ok, "De volta ao alcance, conclui.")
	assert_eq([_owned(METAL), _port.items.size()], [0, 1])


func test_finishing_without_a_session_or_for_an_unknown_actor_is_refused() -> void:
	_open_game()
	var none: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_eq([none.result.code, none.text_key], [EconomyCodes.NO_ACTIVITY, "craft.failed"], "Sem sessão: a recusa da economia, sem medir alcance.")
	assert_eq(_bridge.request_finish_craft(UNKNOWN_ACTOR).result.code, CharacterModule.CODE_UNKNOWN_ACTOR)
	assert_true(_move_far().ok)
	assert_eq(_bridge.request_finish_craft(_actor_id).result.code, EconomyCodes.NO_ACTIVITY, "Longe e sem sessão: também a da economia.")
	_give_tool()
	_store_position(_point_position(WOOD_POI) + Vector3(-BESIDE_M, 0.0, 0.0))
	assert_true(_bridge.request_start_gather(_actor_id, WOOD_POI).result.ok)
	assert_eq(_bridge.request_finish_craft(_actor_id).result.code, EconomyCodes.NO_ACTIVITY, "Uma coleta em curso não é fabricação.")
	assert_true(_bridge.peek_gather(_actor_id).active, "E a coleta continua.")


func test_the_failures_of_the_economy_and_the_port_come_back_without_rewriting() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	_advance_to(started.ends_minute)
	_port.modes["can_deliver"] = CraftRig.MODE_FAIL
	var refused: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_eq([refused.result.code, refused.text_key], [CraftRig.REFUSED, "craft.too_heavy"], "A recusa da porta (que o `character` dá) volta como veio.")
	_port.modes.clear()
	_host.economy.set_forge_delivery_port(null)
	var unwired: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_eq([unwired.result.code, unwired.text_key], [EconomyCodes.NO_DELIVERY, "craft.failed"], "Sem porta ligada: `ECON_NO_DELIVERY`.")
	assert_true(_bridge.peek_craft(_actor_id).active, "Nas duas recusas a sessão fica.")
	assert_eq(_owned(METAL), SWORD_METAL)
	var failing: ScriptedEconomy = ScriptedEconomy.new()
	for pair: Array in [[EconomyCodes.FORGE_FAILED, "craft.forge_failed"], [EconomyCodes.INTEGRITY_FAULT, "craft.failed"]]:
		var code: String = pair[0]
		failing.failure = Result.failure(code, "falha combinada de %s" % code)
		var reply: BridgePlayerCraftingReplies.FinishCraftReply = BridgePlayerCrafting.finish(_host.character, failing, _host.interaction, _actor_id)
		assert_eq([reply.result.code, reply.result.message, reply.text_key], [code, failing.failure.message, pair[1]], "%s volta com o mesmo código e a mesma mensagem." % code)
		assert_true(reply.result == failing.failure, "É o mesmo resultado da economia, sem reescrever.")
	assert_eq(failing.finishes, 2, "Cada pedido chegou à economia uma vez.")


func test_moving_beyond_the_reach_of_the_workshop_cancels_the_session_and_nothing_is_spent() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	_start_ok()
	assert_true(_move(Vector3(InteractionService.INTERACT_REACH_M, 0.0, 0.0)).ok)
	assert_true(_bridge.peek_craft(_actor_id).active, "No limite do alcance a sessão continua.")
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok)
	assert_true(_bridge.peek_craft(_actor_id).active, "Perto, continua.")
	assert_true(_move(Vector3(InteractionService.INTERACT_REACH_M + JUST_BEYOND_M, 0.0, 0.0)).ok)
	assert_false(_bridge.peek_craft(_actor_id).active, "Logo depois do alcance a sessão já é cancelada.")
	assert_eq([_owned(METAL), _port.calls.size()], [SWORD_METAL, 0], "Cancelar não gasta material nem chama a porta.")
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok)
	var second: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	assert_true(_move_far().ok, "O relato em si segue aceito.")
	assert_false(_bridge.peek_craft(_actor_id).active, "Longe, a sessão é cancelada.")
	_advance_to(second.ends_minute)
	assert_eq(_bridge.request_finish_craft(_actor_id).result.code, EconomyCodes.NO_ACTIVITY, "Cancelada: nada a terminar.")
	assert_eq([_owned(METAL), _port.calls.size()], [SWORD_METAL, 0])


func test_a_refused_report_does_not_cancel_and_the_stored_position_is_the_one_measured() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	_start_ok()
	assert_false(_bridge.request_report_position(_actor_id, Vector3(INF, 0.0, 0.0), 0.0).ok, "Posição não finita é recusada.")
	assert_false(_bridge.request_report_position(_actor_id, Vector3(-1.0e6, 0.0, 0.0), 0.0).ok, "Posição fora do mapa é recusada.")
	assert_true(_bridge.peek_craft(_actor_id).active, "Relato recusado não cancela: a posição guardada segue perto.")
	assert_false(BridgePlayerCrafting.cancel_if_out_of_reach(_host.character, _host.economy, _host.interaction, _actor_id, _activity()), "Guardada perto: nada a cancelar.")
	_store_position(_workshop_position + Vector3(-FAR_M, 0.0, 0.0))
	assert_true(_bridge.peek_craft(_actor_id).active, "Sem passar pela ponte, a sessão segue.")
	assert_true(BridgePlayerCrafting.cancel_if_out_of_reach(_host.character, _host.economy, _host.interaction, _actor_id, _activity()), "Guardada longe: cancela e avisa.")
	assert_false(_bridge.peek_craft(_actor_id).active)
	assert_false(BridgePlayerCrafting.cancel_if_out_of_reach(_host.character, _host.economy, _host.interaction, _actor_id, _activity()), "Sem sessão: falso.")


func test_cancel_craft_spends_nothing_and_is_idempotent() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	assert_true(_bridge.request_cancel_craft(_actor_id).ok)
	assert_false(_bridge.peek_craft(_actor_id).active)
	assert_eq([_owned(METAL), _port.calls.size()], [SWORD_METAL, 0], "Cancelar não move bem nenhum.")
	assert_true(_bridge.request_cancel_craft(_actor_id).ok, "O segundo cancelar é sucesso sem efeito.")
	_advance_to(started.ends_minute)
	assert_eq(_bridge.request_finish_craft(_actor_id).result.code, EconomyCodes.NO_ACTIVITY, "Cancelada: nada a terminar, mesmo depois do fim.")
	assert_true(_move_far().ok)
	assert_true(_bridge.request_cancel_craft(_actor_id).ok, "Cancelar não precisa de alcance.")
	assert_eq(_bridge.request_cancel_craft(UNKNOWN_ACTOR).code, CharacterModule.CODE_UNKNOWN_ACTOR, "Só para um ator que o `character` conhece.")


func test_cancel_craft_leaves_a_gather_alone_and_cancels_only_the_craft() -> void:
	_open_game()
	_give_tool()
	_give_metal(SWORD_METAL)
	_store_position(_point_position(WOOD_POI) + Vector3(-BESIDE_M, 0.0, 0.0))
	assert_true(_bridge.request_start_gather(_actor_id, WOOD_POI).result.ok)
	assert_true(_bridge.request_cancel_craft(_actor_id).ok, "Com uma coleta em curso o cancelar da fabricação é sucesso sem efeito.")
	assert_true(_bridge.peek_gather(_actor_id).active, "A coleta em curso continua: quem a cancela é o `request_cancel_gather`.")
	assert_true(_bridge.request_cancel_gather(_actor_id).ok)
	assert_false(_bridge.peek_gather(_actor_id).active)
	_store_position(_workshop_position + Vector3(-BESIDE_M, 0.0, 0.0))
	_start_ok()
	assert_true(_bridge.request_cancel_craft(_actor_id).ok)
	assert_false(_bridge.peek_craft(_actor_id).active, "A sessão de fabricação é cancelada.")
	assert_eq([_owned(METAL), _port.calls.size()], [SWORD_METAL, 0], "E nada é gasto.")


func test_cancel_gather_leaves_a_craft_alone_and_cancels_only_the_gather() -> void:
	_open_game()
	_give_tool()
	_give_metal(SWORD_METAL)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	assert_true(_bridge.request_cancel_gather(_actor_id).ok, "Com uma fabricação em curso o cancelar da coleta é sucesso sem efeito.")
	assert_true(_bridge.peek_craft(_actor_id).active, "A fabricação em curso continua: quem a cancela é o `request_cancel_craft`.")
	_advance_to(started.ends_minute)
	assert_true(_bridge.request_finish_craft(_actor_id).result.ok, "E ela termina normalmente.")
	_store_position(_point_position(WOOD_POI) + Vector3(-BESIDE_M, 0.0, 0.0))
	assert_true(_bridge.request_start_gather(_actor_id, WOOD_POI).result.ok)
	assert_true(_bridge.request_cancel_gather(_actor_id).ok)
	assert_false(_bridge.peek_gather(_actor_id).active, "A coleta é cancelada.")


func test_the_position_report_reads_the_activity_once_and_only_when_it_is_accepted() -> void:
	_open_game()
	_give_metal(2 * SWORD_METAL)
	var real: EconomyModule = _host.economy
	var wrapped: WrappedEconomy = WrappedEconomy.new()
	wrapped.inner = real
	_host.economy = wrapped
	for report: int in 3:
		assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok)
	assert_eq([wrapped.activity_peeks, wrapped.cancels], [3, 0], "Sem atividade: UMA leitura por relato (o caminho quente) e nenhum comando.")
	_host.economy = real
	_start_ok()
	_host.economy = wrapped
	wrapped.activity_peeks = 0
	for report: int in 3:
		assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok)
	assert_eq([wrapped.activity_peeks, wrapped.cancels, real.peek_activity(_actor_id).active], [3, 0, true], "Com a sessão `craft` e perto: ainda UMA leitura por relato e nada cancelado.")
	wrapped.activity_peeks = 0
	assert_true(_move_far().ok)
	assert_eq([wrapped.activity_peeks, wrapped.cancels, real.peek_activity(_actor_id).active], [1, 1, false], "Relato aceito e longe: UMA leitura e UM cancelamento.")
	_host.economy = real
	_store_position(_workshop_position + Vector3(-BESIDE_M, 0.0, 0.0))
	_start_ok()
	_store_position(_workshop_position + Vector3(-FAR_M, 0.0, 0.0))
	_host.economy = wrapped
	wrapped.activity_peeks = 0
	wrapped.cancels = 0
	assert_false(_bridge.request_report_position(_actor_id, Vector3(INF, 0.0, 0.0), 0.0).ok, "Posição não finita é recusada.")
	assert_false(_bridge.request_report_position(_actor_id, Vector3(-1.0e6, 0.0, 0.0), 0.0).ok, "Posição fora do mapa é recusada.")
	assert_eq([wrapped.activity_peeks, wrapped.cancels, real.peek_activity(_actor_id).active], [0, 0, true], "Relato RECUSADO, com a posição guardada longe: nem lê a atividade nem cancela a sessão.")
	assert_true(_move_far().ok)
	assert_eq([wrapped.cancels, real.peek_activity(_actor_id).active], [1, false], "O relato ACEITO na mesma posição cancela: o cenário valia.")
	_host.economy = real


func test_finishing_in_a_world_without_a_workshop_fails_closed_and_the_session_stays() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _start_ok()
	_advance_to(started.ends_minute)
	var interaction: InteractionService = _host.interaction
	_host.interaction = InteractionService.new([PointOfInterest.new("test_wood", "wood_node", _workshop_position, "poi.test_wood")] as Array[PointOfInterest], null)
	var refused: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_eq([refused.result.code, refused.text_key], [BridgePlayerCrafting.CODE_NO_STATION, "craft.no_station"], "Sem ponto do tipo da estação a ponte NÃO deixa passar: falha fechada.")
	assert_eq([_owned(METAL), _port.calls.size()], [SWORD_METAL, 0], "A economia não concluiu: o material fica e a porta não foi chamada.")
	assert_true(_move_far().ok, "O relato segue aceito.")
	assert_true(_bridge.peek_craft(_actor_id).active, "O que não se consegue medir não cancela a sessão.")
	_host.interaction = interaction
	_store_position(_workshop_position + Vector3(-BESIDE_M, 0.0, 0.0))
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_true(done.result.ok, done.result.message)
	assert_eq([_owned(METAL), _port.items.size()], [0, 1], "Com o mundo de volta a mesma sessão conclui.")


func test_a_station_that_cannot_be_found_fails_closed_without_calling_the_economy() -> void:
	_open_game()
	var scripted: ScriptedEconomy = ScriptedEconomy.new()
	scripted.failure = Result.failure(EconomyCodes.ACTIVITY_NOT_DONE, "a economia (falsa) foi chamada")
	scripted.activity = _craft_session(UNKNOWN_RECIPE)
	var unknown: BridgePlayerCraftingReplies.FinishCraftReply = BridgePlayerCrafting.finish(_host.character, scripted, _host.interaction, _actor_id)
	assert_eq([unknown.result.code, unknown.text_key, scripted.finishes], [BridgePlayerCrafting.CODE_NO_STATION, "craft.no_station", 0], "Receita da sessão fora da lista do `character`: a estação não se acha, a ponte NÃO deixa passar e a economia não é chamada.")
	_store_position(_workshop_position + Vector3(-FAR_M, 0.0, 0.0))
	assert_false(BridgePlayerCrafting.cancel_if_out_of_reach(_host.character, scripted, _host.interaction, _actor_id, scripted.activity), "Receita que o ator não lista: nada a medir, nada cancela.")
	_store_position(_workshop_position + Vector3(-BESIDE_M, 0.0, 0.0))
	scripted.activity = _craft_session(SWORD)
	var no_workshop: InteractionService = InteractionService.new([PointOfInterest.new("test_wood", "wood_node", _workshop_position, "poi.test_wood")] as Array[PointOfInterest], null)
	var lost: BridgePlayerCraftingReplies.FinishCraftReply = BridgePlayerCrafting.finish(_host.character, scripted, no_workshop, _actor_id)
	assert_eq([lost.result.code, scripted.finishes], [BridgePlayerCrafting.CODE_NO_STATION, 0], "Mundo sem oficina: também falha fechada, sem chamar a economia.")
	var reached: BridgePlayerCraftingReplies.FinishCraftReply = BridgePlayerCrafting.finish(_host.character, scripted, _host.interaction, _actor_id)
	assert_eq([reached.result.code, scripted.finishes], [EconomyCodes.ACTIVITY_NOT_DONE, 1], "Com a receita conhecida e a oficina ao alcance a economia (falsa) é chamada: o cenário valia.")


func test_the_bridge_asks_the_world_for_the_reach_and_uses_its_answer() -> void:
	_open_game()
	_give_metal(SWORD_METAL)
	assert_true(_move_far().ok, "O jogador está a 80 m da oficina.")
	var generous: FakeReach = _fake_reach(Result.success())
	var started: BridgePlayerCraftingReplies.StartCraftReply = BridgePlayerCrafting.start(_host.character, _host.economy, generous, _actor_id, SWORD)
	assert_true(started.result.ok, "O `world` (falso) diz que está ao alcance: a ponte confia nele e não mede a distância para decidir.")
	assert_eq(generous.asked, 1, "Uma pergunta ao `world` no `start`.")
	assert_false(BridgePlayerCrafting.cancel_if_out_of_reach(_host.character, _host.economy, generous, _actor_id, _activity()), "O `world` (falso) diz que continua ao alcance: não cancela, mesmo longe.")
	assert_eq(generous.asked, 2, "E uma pergunta no relato.")
	var finished: BridgePlayerCraftingReplies.FinishCraftReply = BridgePlayerCrafting.finish(_host.character, _host.economy, generous, _actor_id)
	assert_eq(finished.result.code, EconomyCodes.ACTIVITY_NOT_DONE, "O alcance do `world` (falso) passou: quem recusa agora é a economia, pelo tempo.")
	assert_eq(generous.asked, 3, "E uma pergunta no `finish` com sessão.")
	var other_failure: FakeReach = _fake_reach(Result.failure(InteractionService.CODE_UNKNOWN_POI, "ponto desconhecido para o `world` (falso)"))
	assert_false(BridgePlayerCrafting.cancel_if_out_of_reach(_host.character, _host.economy, other_failure, _actor_id, _activity()), "Só a recusa de ALCANCE cancela: o que não se mede não muda nada.")
	assert_true(_bridge.peek_craft(_actor_id).active)
	var strict: FakeReach = _fake_reach(Result.failure(InteractionService.CODE_TOO_FAR, "alcance recusado pelo `world` (falso)"))
	assert_true(BridgePlayerCrafting.cancel_if_out_of_reach(_host.character, _host.economy, strict, _actor_id, _activity()), "O `world` (falso) recusa o alcance: a ponte cancela, mesmo com o jogador onde estiver.")
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok, "Agora o jogador está a 2 m da oficina.")
	var refused: BridgePlayerCraftingReplies.StartCraftReply = BridgePlayerCrafting.start(_host.character, _host.economy, strict, _actor_id, SWORD)
	assert_eq([refused.result.code, refused.text_key], [InteractionService.CODE_TOO_FAR, "craft.too_far"], "O `world` (falso) recusa: a ponte devolve a recusa dele, mesmo com o jogador a 2 m.")
	assert_false(_bridge.peek_craft(_actor_id).active, "Recusa não muda nada.")


func test_the_nearest_station_of_the_kind_is_the_one_the_bridge_asks_about() -> void:
	_open_game()
	_give_metal(2 * SWORD_METAL)
	var second_workshop: Vector3 = _workshop_position + Vector3(FAR_M, 0.0, 0.0)
	var points: Array[PointOfInterest] = _host.interaction.peek_points()
	points.append(PointOfInterest.new("test_workshop_b", "workshop", second_workshop, "poi.test_workshop_b"))
	var two: InteractionService = InteractionService.new(points, null)
	assert_true(BridgePlayerCrafting.start(_host.character, _host.economy, two, _actor_id, SWORD).result.ok, "Junto da primeira oficina da lista.")
	assert_true(_bridge.request_cancel_craft(_actor_id).ok)
	_store_position(second_workshop + Vector3(BESIDE_M, 0.0, 0.0))
	var near_second: BridgePlayerCraftingReplies.StartCraftReply = BridgePlayerCrafting.start(_host.character, _host.economy, two, _actor_id, SWORD)
	assert_true(near_second.result.ok, "Junto da segunda oficina a ponte pergunta por ela (a mais perto), não pela primeira da lista.")
	assert_false(BridgePlayerCrafting.cancel_if_out_of_reach(_host.character, _host.economy, two, _actor_id, _activity()), "E o relato também mede pela mais perto.")
	assert_true(_bridge.request_cancel_craft(_actor_id).ok)
	var without_workshop: InteractionService = InteractionService.new([PointOfInterest.new("test_wood", "wood_node", second_workshop, "poi.test_wood")] as Array[PointOfInterest], null)
	var lost: BridgePlayerCraftingReplies.StartCraftReply = BridgePlayerCrafting.start(_host.character, _host.economy, without_workshop, _actor_id, SWORD)
	assert_eq([lost.result.code, lost.text_key], [BridgePlayerCrafting.CODE_NO_STATION, "craft.no_station"], "Sem ponto do tipo da estação no mundo: não há onde fabricar.")
	assert_false(_bridge.peek_craft(_actor_id).active)


func test_without_a_game_or_without_modules_the_calls_fail_with_the_usual_codes() -> void:
	var idle_host: SimulationHostNode = SimulationHostNode.new()
	var idle_bridge: SimBridge = SimBridge.new(idle_host, null)
	assert_eq(_codes(idle_bridge, 1), [SimBridge.CODE_NO_GAME, SimBridge.CODE_NO_GAME, SimBridge.CODE_NO_GAME, SimBridge.CODE_NO_GAME, SimBridge.CODE_NO_GAME] as Array[String], "Sem jogo iniciado.")
	idle_host.free()
	var terrainless: SimulationHostNode = SimulationHostNode.new()
	terrainless.start_new_game(5)
	var terrainless_bridge: SimBridge = SimBridge.new(terrainless, null)
	assert_eq(_codes(terrainless_bridge, 1), [SimBridge.CODE_NO_CHARACTER, SimBridge.CODE_NO_CHARACTER, SimBridge.CODE_NO_CHARACTER, SimBridge.CODE_NO_CHARACTER, SimBridge.CODE_NO_CHARACTER] as Array[String], "Jogo sem terreno: sem personagem.")
	terrainless.runner.finish()
	terrainless.free()
	_open_game()
	_give_metal(SWORD_METAL)
	_start_ok()
	var economy: EconomyModule = _host.economy
	_host.economy = null
	assert_eq(_codes(_bridge, _actor_id), [SimBridge.CODE_NO_ECONOMY, SimBridge.CODE_NO_ECONOMY, SimBridge.CODE_NO_ECONOMY, SimBridge.CODE_NO_ECONOMY, SimBridge.CODE_NO_ECONOMY] as Array[String], "Há personagem, mas o jogo não tem economia.")
	assert_true(_move_far().ok, "Sem economia o relato de posição segue aceito.")
	_host.economy = economy
	var interaction: InteractionService = _host.interaction
	_host.interaction = null
	assert_eq([_bridge.request_start_craft(_actor_id, SWORD).result.code, _bridge.request_finish_craft(_actor_id).result.code], [SimBridge.CODE_NO_INTERACTION, SimBridge.CODE_NO_INTERACTION] as Array[String], "Sem pontos de interesse, partir e terminar falham.")
	assert_true(_bridge.request_cancel_craft(_actor_id).ok, "Cancelar não precisa de alcance.")
	assert_true(_bridge.peek_craft(_actor_id).result.ok and _bridge.peek_recipes(_actor_id).result.ok, "As consultas também não.")
	assert_true(_move(Vector3(-BESIDE_M, 0.0, 0.0)).ok, "Sem pontos de interesse o relato segue aceito.")
	_host.interaction = interaction


func test_the_activity_kind_is_the_one_of_the_economy() -> void:
	assert_eq(BridgePlayerCrafting.ACTIVITY_KIND, ActivityBook.ACTIVITY_CRAFT)


func test_every_refusal_has_its_text_key_and_the_others_fall_back() -> void:
	var keys: Dictionary[String, String] = {
		CharacterModule.CODE_RECIPE_LOCKED: "craft.locked",
		CharacterModule.CODE_TOO_HEAVY: "craft.too_heavy",
		EconomyCodes.INSUFFICIENT_GOODS: "craft.no_material",
		EconomyCodes.ACTIVITY_BUSY: "craft.busy",
		EconomyCodes.ACTIVITY_NOT_DONE: "craft.not_done",
		EconomyCodes.FORGE_FAILED: "craft.forge_failed",
		InteractionService.CODE_TOO_FAR: "craft.too_far",
		BridgePlayerCrafting.CODE_NO_STATION: "craft.no_station",
	}
	for code: String in keys:
		assert_eq(BridgePlayerCraftingReplies.failure_key(code), keys[code], "A chave de %s." % code)
		assert_eq(BridgePlayerCraftingReplies.StartCraftReply.new(Result.failure(code, "x")).text_key, keys[code])
		assert_eq(BridgePlayerCraftingReplies.FinishCraftReply.new(Result.failure(code, "x")).text_key, keys[code])
	for code: String in [EconomyCodes.NO_ACTIVITY, EconomyCodes.NO_DELIVERY, EconomyCodes.INTEGRITY_FAULT, CharacterModule.CODE_RECIPE_UNKNOWN, CharacterModule.CODE_UNKNOWN_ACTOR, "ALGUM_CODIGO_NOVO"]:
		assert_eq(BridgePlayerCraftingReplies.failure_key(code), BridgePlayerCraftingReplies.FALLBACK_KEY, "%s usa a chave de reserva." % code)
	assert_eq([BridgePlayerCraftingReplies.StartCraftReply.new(Result.success()).text_key, BridgePlayerCraftingReplies.FinishCraftReply.new(Result.success()).text_key], ["craft.started", "craft.finished"])


## O `request_forge_goods` é o passo interno do `finish` da economia (18.3 e 18.11): nenhum arquivo da ponte o chama. Lê o TEXTO-FONTE sem os comentários (que o citam para explicar a regra).
func test_the_bridge_never_calls_the_forge_goods_command() -> void:
	for path: String in BRIDGE_FILES:
		var code: PackedStringArray = PackedStringArray()
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			code.append(line.get_slice("#", 0))
		var text: String = "\n".join(code)
		assert_false(text.is_empty(), "%s foi lido." % path)
		assert_false(text.contains("request_forge_goods"), "%s não chama `request_forge_goods`." % path)
		assert_false(text.contains("forge_goods"), "%s não cita o comando de destruição do bem." % path)
