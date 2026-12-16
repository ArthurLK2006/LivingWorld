extends GutTest
## LW-148 T3: as receitas CONHECIDAS do `character` (docs/modules/character.md, E10): o MARCO (derivado do patamar de `forging`, nos limites exatos 24 e 25, 59 e 60), o INSTRUTOR (`request_learn_recipe`, gravado e salvo), `peek_recipes`, `peek_craft_plan` e o catálogo de receitas. Usa os DADOS REAIS de `data/character` (três receitas, três patamares) e, onde precisa de outra receita, uma montada em memória por `ForgeRecipeLoader.from_tables`. O evento `RecipeLearned` está em `test_recipe_learned_event.gd`; a guarda do jogo novo, em `test_forging_hash_guard.gd`.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const FORGING: String = "forging"
const SWORD: String = "forge_sword"
const LIGHT: String = "forge_armor_light"
const HEAVY: String = "forge_armor_heavy"
## S3a (ligação pedra e bronze): as duas receitas de BEM do Aprendiz, depois das três de item no arquivo.
const SMELT: String = "forge_smelt_bronze"
const PICKAXE: String = "forge_pickaxe_bronze"
## S5b (ligação do ferro): as duas receitas de BEM do ferro, depois das do bronze no arquivo; o marco delas é o Profissional (instrutor artesão por 300 e 400).
const SMELT_IRON: String = "forge_smelt_iron"
const PICKAXE_IRON: String = "forge_pickaxe_iron"
## S6 (ligação do aço): as duas receitas de BEM do aço, depois das do ferro no arquivo; o marco delas também é o Profissional (instrutor artesão por 500 e 600).
const SMELT_STEEL: String = "forge_smelt_steel"
const PICKAXE_STEEL: String = "forge_pickaxe_steel"
## S6b (os machados): as três receitas de BEM dos machados, depois das do aço no arquivo; a de bronze é do Aprendiz, como a picareta de bronze (P59: o jogador nasce conhecendo 4 receitas), e as de ferro e de aço do Profissional (instrutor artesão por 400 e 600).
const AXE_BRONZE: String = "forge_axe_bronze"
const AXE_IRON: String = "forge_axe_iron"
const AXE_STEEL: String = "forge_axe_steel"
## Os níveis dos patamares de `skills.json` (conferidos no primeiro teste).
const PROFESSIONAL: int = 25
const MASTER: int = 60
const SAVED_POSITION: Array = [1.0, 2.0, 3.0]
const SAVED_YAW: float = 0.5

var _skills: SkillDefsLoader.LoadResult
var _items: ItemDefsLoader.LoadResult
var _recipes: ForgeRecipeLoader.LoadResult
var _tiers: ForgeTierLoader.LoadResult
var _module: CharacterModule
var _worlds: Array[World] = []


## O módulo com uma porta dos fundos só para o teste de `validate()`: grava a lista de aprendidas direto no estado (o `request_learn_recipe` nunca deixaria uma lista ruim).
class PokableCharacter:
	extends CharacterModule

	func _init(terrain: TerrainData, skills: SkillDefsLoader.LoadResult, items: ItemDefsLoader.LoadResult, recipes: ForgeRecipeLoader.LoadResult, tiers: ForgeTierLoader.LoadResult) -> void:
		super(terrain, skills, items, CharacterModule.NO_CAPACITY, null, null, recipes, tiers)

	func poke_learned(actor_id: int, ids: Array[String]) -> void:
		_characters[actor_id].learned_recipes = ids


func before_each() -> void:
	_skills = SkillDefsLoader.load_dir(DATA_DIR)
	_items = ItemDefsLoader.load_dir(DATA_DIR)
	_recipes = ForgeRecipeLoader.load_dir(DATA_DIR)
	_tiers = ForgeTierLoader.load_dir(DATA_DIR)
	assert_true(_skills.result.ok, _skills.result.message)
	assert_true(_items.result.ok, _items.result.message)
	assert_true(_recipes.result.ok, _recipes.result.message)
	assert_true(_tiers.result.ok, _tiers.result.message)
	_worlds.clear()
	_build()


func after_each() -> void:
	for world: World in _worlds:
		world.teardown()


func _terrain() -> TerrainData:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.terrain


## Registra o módulo num mundo próprio (já em `setup`) e passa a usá-lo; o `after_each` desmonta.
func _register(module: CharacterModule) -> void:
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), IdGenerator.new()))
	assert_true(world.register_module("character", module).ok)
	world.setup()
	_worlds.append(world)
	_module = module


## Monta o módulo: sem argumentos, com os dados reais; `with_forge` falso é o módulo de antes da fabricação.
func _build(recipes: ForgeRecipeLoader.LoadResult = null, with_forge: bool = true, tiers: ForgeTierLoader.LoadResult = null) -> void:
	if with_forge:
		_register(CharacterModule.new(_terrain(), _skills, _items, CharacterModule.NO_CAPACITY, null, null, recipes if recipes != null else _recipes, tiers if tiers != null else _tiers))
	else:
		_register(CharacterModule.new(_terrain(), _skills, _items))


func _spawn() -> int:
	var spawned: SpawnResult = _module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


## Põe `forging` do ator no nível e nos pontos pedidos pelo caminho do save (exato, sem depender de quantos usos custaria); o resto do estado fica como está.
func _set_forging(actor_id: int, level: int, points: int = 0) -> void:
	var save: Dictionary = _module.serialize()
	var characters: Dictionary = save["characters"]
	var entry: Dictionary = characters[str(actor_id)]
	entry["skills"] = {FORGING: {"level": level, "points": points}}
	var loaded: Result = _module.on_load(save)
	assert_true(loaded.ok, loaded.message)


func _known_ids(actor_id: int) -> Array[String]:
	var listed: RecipeListQuery = _module.peek_recipes(actor_id)
	assert_true(listed.result.ok, listed.result.message)
	var ids: Array[String] = []
	for view: RecipeView in listed.recipes:
		if view.known:
			ids.append(view.recipe_id)
	return ids


func _view(actor_id: int, recipe_id: String) -> RecipeView:
	for view: RecipeView in _module.peek_recipes(actor_id).recipes:
		if view.recipe_id == recipe_id:
			return view
	assert_true(false, "A receita '%s' deveria constar de peek_recipes." % recipe_id)
	return null


## A linha de `forge_recipes.json` da receita, com colunas trocadas.
func _row(recipe_id: String, changes: Dictionary) -> Dictionary:
	for recipe: ForgeRecipeDef in _recipes.recipes:
		if recipe.id == recipe_id:
			var record: Dictionary = recipe.to_record()
			record.merge(changes, true)
			return record
	assert_true(false, "A receita '%s' deveria constar dos dados." % recipe_id)
	return {}


func _recipes_from(rows: Array[Dictionary]) -> ForgeRecipeLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[ForgeRecipeLoader.RECIPES_TABLE] = rows
	var loaded: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.from_tables(tables, DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded


func test_the_tier_levels_of_these_tests_come_from_the_data() -> void:
	var levels: Array[int] = []
	for def: SkillDef in _skills.skills:
		if def.id == FORGING:
			levels = [def.professional_level, def.master_level]
	assert_eq(levels, [PROFESSIONAL, MASTER] as Array[int], "Os limites 24/25 e 59/60 vêm de skills.json: Profissional no 25 e Mestre no 60.")


func test_level_zero_knows_only_the_apprentice_recipes() -> void:
	var actor: int = _spawn()
	var untouched: Dictionary = _module.serialize()
	var listed: RecipeListQuery = _module.peek_recipes(actor)
	assert_true(listed.result.ok, listed.result.message)
	var ids: Array[String] = []
	for view: RecipeView in listed.recipes:
		ids.append(view.recipe_id)
	assert_eq(ids, [SWORD, LIGHT, HEAVY, SMELT, PICKAXE, SMELT_IRON, PICKAXE_IRON, SMELT_STEEL, PICKAXE_STEEL, AXE_BRONZE, AXE_IRON, AXE_STEEL] as Array[String], "Na ordem do arquivo: as três de item e as nove de bem (bronze, ferro e aço, e os três machados).")
	assert_eq(_known_ids(actor), [SWORD, SMELT, PICKAXE, AXE_BRONZE] as Array[String], "No nível 0 a lista EXATA do Aprendiz: a espada, as duas do bronze e o machado de bronze (P59: 4 receitas; as armaduras e as de ferro e aço seguem travadas).")
	var sword: RecipeView = _view(actor, SWORD)
	assert_eq([sword.item_def_id, sword.good_id, sword.quantity, sword.duration_minutes, sword.station_kind], ["item_sword", "metal", 2, 18, "workshop"])
	assert_eq([sword.known, sword.known_by, sword.milestone_tier, sword.instructor_occupation_id, sword.instructor_price], [true, "milestone", "apprentice", "", 0])
	assert_eq([sword.quality_preview, sword.quality_tier_preview], [30, "common"])
	var light: RecipeView = _view(actor, LIGHT)
	assert_eq([light.known, light.known_by, light.milestone_tier, light.instructor_occupation_id, light.instructor_price], [false, "none", "professional", "artisan", 400])
	var heavy: RecipeView = _view(actor, HEAVY)
	assert_eq([heavy.known, heavy.known_by, heavy.milestone_tier, heavy.instructor_occupation_id, heavy.instructor_price], [false, "none", "master", "artisan", 1200])
	var smelt: RecipeView = _view(actor, SMELT)
	assert_eq([smelt.item_def_id, smelt.good_id, smelt.quantity, smelt.output_good_id, smelt.output_quantity, smelt.duration_minutes, smelt.station_kind], ["", "ore", 6, "metal", 3, 15, "workshop"], "A fundição é receita de bem: 6 de minério por 3 de metal.")
	assert_eq([smelt.known, smelt.known_by, smelt.milestone_tier, smelt.instructor_occupation_id, smelt.instructor_price], [true, "milestone", "apprentice", "", 0])
	var pickaxe: RecipeView = _view(actor, PICKAXE)
	assert_eq([pickaxe.item_def_id, pickaxe.good_id, pickaxe.quantity, pickaxe.output_good_id, pickaxe.output_quantity, pickaxe.duration_minutes, pickaxe.station_kind], ["", "metal", 3, "pickaxe_bronze", 1, 20, "workshop"], "A picareta é receita de bem: 3 de metal por 1 picareta de bronze.")
	assert_eq([pickaxe.known, pickaxe.known_by, pickaxe.milestone_tier, pickaxe.instructor_occupation_id, pickaxe.instructor_price], [true, "milestone", "apprentice", "", 0])
	var smelt_iron: RecipeView = _view(actor, SMELT_IRON)
	assert_eq([smelt_iron.item_def_id, smelt_iron.good_id, smelt_iron.quantity, smelt_iron.output_good_id, smelt_iron.output_quantity, smelt_iron.duration_minutes, smelt_iron.station_kind], ["", "iron_ore", 6, "iron_bar", 3, 20, "workshop"], "A fundição do ferro é receita de bem: 6 de minério de ferro por 3 de barra.")
	assert_eq([smelt_iron.known, smelt_iron.known_by, smelt_iron.milestone_tier, smelt_iron.instructor_occupation_id, smelt_iron.instructor_price], [false, "none", "professional", "artisan", 300], "Travada no nível 0: marco Profissional ou instrutor por 300.")
	var pickaxe_iron: RecipeView = _view(actor, PICKAXE_IRON)
	assert_eq([pickaxe_iron.item_def_id, pickaxe_iron.good_id, pickaxe_iron.quantity, pickaxe_iron.output_good_id, pickaxe_iron.output_quantity, pickaxe_iron.duration_minutes, pickaxe_iron.station_kind], ["", "iron_bar", 3, "pickaxe_iron", 1, 30, "workshop"], "A picareta de ferro é receita de bem: 3 de barra de ferro por 1 picareta.")
	assert_eq([pickaxe_iron.known, pickaxe_iron.known_by, pickaxe_iron.milestone_tier, pickaxe_iron.instructor_occupation_id, pickaxe_iron.instructor_price], [false, "none", "professional", "artisan", 400], "Travada no nível 0: marco Profissional ou instrutor por 400.")
	var smelt_steel: RecipeView = _view(actor, SMELT_STEEL)
	assert_eq([smelt_steel.item_def_id, smelt_steel.good_id, smelt_steel.quantity, smelt_steel.output_good_id, smelt_steel.output_quantity, smelt_steel.duration_minutes, smelt_steel.station_kind], ["", "iron_bar", 3, "steel_bar", 2, 30, "workshop"], "A fundição do aço é receita de bem: 3 de barra de ferro por 2 de barra de aço.")
	assert_eq([smelt_steel.known, smelt_steel.known_by, smelt_steel.milestone_tier, smelt_steel.instructor_occupation_id, smelt_steel.instructor_price], [false, "none", "professional", "artisan", 500], "Travada no nível 0: marco Profissional ou instrutor por 500.")
	var pickaxe_steel: RecipeView = _view(actor, PICKAXE_STEEL)
	assert_eq([pickaxe_steel.item_def_id, pickaxe_steel.good_id, pickaxe_steel.quantity, pickaxe_steel.output_good_id, pickaxe_steel.output_quantity, pickaxe_steel.duration_minutes, pickaxe_steel.station_kind], ["", "steel_bar", 3, "pickaxe_steel", 1, 40, "workshop"], "A picareta de aço é receita de bem: 3 de barra de aço por 1 picareta.")
	assert_eq([pickaxe_steel.known, pickaxe_steel.known_by, pickaxe_steel.milestone_tier, pickaxe_steel.instructor_occupation_id, pickaxe_steel.instructor_price], [false, "none", "professional", "artisan", 600], "Travada no nível 0: marco Profissional ou instrutor por 600.")
	var axe_bronze: RecipeView = _view(actor, AXE_BRONZE)
	assert_eq([axe_bronze.item_def_id, axe_bronze.good_id, axe_bronze.quantity, axe_bronze.output_good_id, axe_bronze.output_quantity, axe_bronze.duration_minutes, axe_bronze.station_kind], ["", "metal", 3, "axe_bronze", 1, 20, "workshop"], "O machado de bronze é receita de bem: 3 de metal por 1 machado.")
	assert_eq([axe_bronze.known, axe_bronze.known_by, axe_bronze.milestone_tier, axe_bronze.instructor_occupation_id, axe_bronze.instructor_price], [true, "milestone", "apprentice", "", 0], "Conhecida no nível 0, pelo marco Aprendiz (P59), como a picareta de bronze.")
	var axe_iron: RecipeView = _view(actor, AXE_IRON)
	assert_eq([axe_iron.item_def_id, axe_iron.good_id, axe_iron.quantity, axe_iron.output_good_id, axe_iron.output_quantity, axe_iron.duration_minutes, axe_iron.station_kind], ["", "iron_bar", 3, "axe_iron", 1, 30, "workshop"], "O machado de ferro é receita de bem: 3 de barra de ferro por 1 machado.")
	assert_eq([axe_iron.known, axe_iron.known_by, axe_iron.milestone_tier, axe_iron.instructor_occupation_id, axe_iron.instructor_price], [false, "none", "professional", "artisan", 400], "Travada no nível 0: marco Profissional ou instrutor por 400.")
	var axe_steel: RecipeView = _view(actor, AXE_STEEL)
	assert_eq([axe_steel.item_def_id, axe_steel.good_id, axe_steel.quantity, axe_steel.output_good_id, axe_steel.output_quantity, axe_steel.duration_minutes, axe_steel.station_kind], ["", "steel_bar", 3, "axe_steel", 1, 40, "workshop"], "O machado de aço é receita de bem: 3 de barra de aço por 1 machado.")
	assert_eq([axe_steel.known, axe_steel.known_by, axe_steel.milestone_tier, axe_steel.instructor_occupation_id, axe_steel.instructor_price], [false, "none", "professional", "artisan", 600], "Travada no nível 0: marco Profissional ou instrutor por 600.")
	assert_eq(_module.serialize(), untouched, "Consultar não deixa rastro.")
	assert_eq(_module.peek_recipes(999).result.code, CharacterModule.CODE_UNKNOWN_ACTOR)


func test_the_milestone_opens_at_the_exact_levels() -> void:
	var actor: int = _spawn()
	var rows: Array[Dictionary] = [
		{"level": PROFESSIONAL - 1, "known": [SWORD, SMELT, PICKAXE, AXE_BRONZE]}, {"level": PROFESSIONAL, "known": [SWORD, LIGHT, SMELT, PICKAXE, SMELT_IRON, PICKAXE_IRON, SMELT_STEEL, PICKAXE_STEEL, AXE_BRONZE, AXE_IRON, AXE_STEEL]},
		{"level": MASTER - 1, "known": [SWORD, LIGHT, SMELT, PICKAXE, SMELT_IRON, PICKAXE_IRON, SMELT_STEEL, PICKAXE_STEEL, AXE_BRONZE, AXE_IRON, AXE_STEEL]}, {"level": MASTER, "known": [SWORD, LIGHT, HEAVY, SMELT, PICKAXE, SMELT_IRON, PICKAXE_IRON, SMELT_STEEL, PICKAXE_STEEL, AXE_BRONZE, AXE_IRON, AXE_STEEL]},
	]
	for row: Dictionary in rows:
		_set_forging(actor, row["level"])
		var expected: Array[String] = []
		expected.assign(row["known"])
		assert_eq(_known_ids(actor), expected, "Nível %d." % row["level"])


func test_the_craft_plan_follows_what_is_known() -> void:
	var actor: int = _spawn()
	var plan: CraftPlanQuery = _module.peek_craft_plan(actor, SWORD)
	assert_true(plan.result.ok, plan.result.message)
	assert_eq([plan.item_def_id, plan.good_id, plan.quantity, plan.duration_minutes, plan.station_kind, plan.difficulty], ["item_sword", "metal", 2, 18, "workshop", 20])
	var locked: CraftPlanQuery = _module.peek_craft_plan(actor, LIGHT)
	assert_eq(locked.result.code, CharacterModule.CODE_RECIPE_LOCKED)
	assert_eq([locked.item_def_id, locked.quantity], ["", 0], "Sem plano os campos ficam vazios.")
	assert_eq(_module.peek_craft_plan(actor, "forge_nothing").result.code, CharacterModule.CODE_RECIPE_UNKNOWN)
	assert_eq(_module.peek_craft_plan(999, SWORD).result.code, CharacterModule.CODE_UNKNOWN_ACTOR)
	_set_forging(actor, PROFESSIONAL)
	var light: CraftPlanQuery = _module.peek_craft_plan(actor, LIGHT)
	assert_true(light.result.ok, light.result.message)
	assert_eq([light.item_def_id, light.quantity, light.duration_minutes, light.difficulty], ["item_armor_light", 4, 26, 45])
	assert_eq(_module.peek_craft_plan(actor, HEAVY).result.code, CharacterModule.CODE_RECIPE_LOCKED, "A pesada espera o Mestre.")
	_set_forging(actor, MASTER)
	var heavy: CraftPlanQuery = _module.peek_craft_plan(actor, HEAVY)
	assert_true(heavy.result.ok, heavy.result.message)
	assert_eq([heavy.item_def_id, heavy.quantity, heavy.duration_minutes, heavy.difficulty], ["item_armor_heavy", 8, 38, 70])


func test_an_empty_milestone_is_never_known_by_level() -> void:
	_build(_recipes_from([_row(SWORD, {"milestone_tier": "", "instructor_occupation_id": "artisan", "instructor_price": 400})]))
	var actor: int = _spawn()
	_set_forging(actor, 100)
	assert_eq(_known_ids(actor), [] as Array[String], "Marco vazio nunca vale, nem no teto.")
	assert_eq(_module.peek_craft_plan(actor, SWORD).result.code, CharacterModule.CODE_RECIPE_LOCKED)
	assert_true(_module.request_learn_recipe(actor, SWORD).ok)
	assert_eq(_view(actor, SWORD).known_by, "instructor")


func test_the_instructor_teaches_once_and_refuses_the_rest() -> void:
	var actor: int = _spawn()
	var untouched: Dictionary = _module.serialize()
	assert_eq(_module.request_learn_recipe(actor, SWORD).code, CharacterModule.CODE_RECIPE_NOT_TEACHABLE, "A espada não tem instrutor.")
	assert_eq(_module.request_learn_recipe(actor, "forge_nothing").code, CharacterModule.CODE_RECIPE_UNKNOWN)
	assert_eq(_module.request_learn_recipe(999, LIGHT).code, CharacterModule.CODE_UNKNOWN_ACTOR)
	assert_eq(_module.serialize(), untouched, "Uma recusa não altera o estado.")
	assert_true(_module.request_learn_recipe(actor, LIGHT).ok)
	assert_eq(_view(actor, LIGHT).known_by, "instructor")
	assert_true(_module.peek_craft_plan(actor, LIGHT).result.ok, "Ensinada, a receita abre o plano mesmo no nível 0.")
	assert_eq(_module.peek_skill(actor, FORGING).level, 0, "O instrutor não mexe na habilidade.")
	var taught: Dictionary = _module.serialize()
	assert_eq(_module.request_learn_recipe(actor, LIGHT).code, CharacterModule.CODE_RECIPE_KNOWN, "Não se cobra duas vezes.")
	assert_eq(_module.serialize(), taught)
	_set_forging(actor, MASTER)
	assert_eq(_module.request_learn_recipe(actor, HEAVY).code, CharacterModule.CODE_RECIPE_KNOWN, "A conhecida por marco também não se compra.")
	assert_eq([_view(actor, LIGHT).known_by, _view(actor, HEAVY).known_by], ["instructor", "milestone"], "Vale o primeiro motivo.")


func test_the_learned_recipes_survive_a_save_in_ascending_order() -> void:
	var actor: int = _spawn()
	assert_true(_module.request_learn_recipe(actor, LIGHT).ok)
	assert_true(_module.request_learn_recipe(actor, HEAVY).ok)
	var saved: Dictionary = _module.serialize()
	var characters: Dictionary = saved["characters"]
	var entry: Dictionary = characters[str(actor)]
	assert_eq(entry["learned_recipes"], [HEAVY, LIGHT], "Em ordem crescente de id, não na do ensino (a leve veio primeiro).")
	_build()
	var loaded: Result = _module.on_load(saved)
	assert_true(loaded.ok, loaded.message)
	assert_eq(_known_ids(actor), [SWORD, LIGHT, HEAVY, SMELT, PICKAXE, AXE_BRONZE] as Array[String])
	assert_eq([_view(actor, LIGHT).known_by, _view(actor, HEAVY).known_by], ["instructor", "instructor"])
	assert_eq(_module.serialize(), saved, "Ida e volta sem perda.")
	assert_eq(_module.validate(), [] as Array[String])


func test_another_actor_does_not_know_what_one_learned() -> void:
	var first: int = _spawn()
	var second: int = _spawn()
	assert_true(_module.request_learn_recipe(first, LIGHT).ok)
	assert_eq(_known_ids(first), [SWORD, LIGHT, SMELT, PICKAXE, AXE_BRONZE] as Array[String])
	assert_eq(_known_ids(second), [SWORD, SMELT, PICKAXE, AXE_BRONZE] as Array[String])
	assert_eq(_module.peek_craft_plan(second, LIGHT).result.code, CharacterModule.CODE_RECIPE_LOCKED)
	_set_forging(first, MASTER)
	assert_eq(_known_ids(second), [SWORD, SMELT, PICKAXE, AXE_BRONZE] as Array[String], "O nível de um não abre receita do outro.")


func test_a_bad_learned_list_is_refused_with_the_state_kept() -> void:
	var actor: int = _spawn()
	assert_true(_module.request_learn_recipe(actor, LIGHT).ok)
	var kept: Dictionary = _module.serialize()
	var rows: Array[Dictionary] = [
		{"value": LIGHT, "cite": "learned_recipes"}, {"value": [5], "cite": "learned_recipes"}, {"value": [""], "cite": "learned_recipes"},
		{"value": [null], "cite": "learned_recipes"}, {"value": ["forge_nothing"], "cite": "forge_nothing"},
		{"value": [SWORD], "cite": SWORD}, {"value": [LIGHT, LIGHT], "cite": "repetida"},
	]
	for row: Dictionary in rows:
		var save: Dictionary = {"characters": {str(actor): {"position": SAVED_POSITION, "yaw": SAVED_YAW, "learned_recipes": row["value"]}}}
		var loaded: Result = _module.on_load(save)
		assert_eq(loaded.code, CharacterModule.CODE_INVALID_SAVE, "Lista %s." % str(row["value"]))
		assert_true(loaded.message.contains(str(row["cite"])), "A mensagem cita '%s': %s" % [row["cite"], loaded.message])
		assert_eq(_module.serialize(), kept, "Uma carga recusada deixa o estado como estava.")
	_build(null, false)
	var without_catalog: Result = _module.on_load({"characters": {"1": {"position": SAVED_POSITION, "yaw": SAVED_YAW, "learned_recipes": [LIGHT]}}})
	assert_eq(without_catalog.code, CharacterModule.CODE_INVALID_SAVE, "Sem catálogo de receitas não há como conferir a lista.")


func test_validate_flags_unknown_repeated_and_unteachable_recipes() -> void:
	var pokable: PokableCharacter = PokableCharacter.new(_terrain(), _skills, _items, _recipes, _tiers)
	_register(pokable)
	var actor: int = _spawn()
	pokable.poke_learned(actor, [LIGHT] as Array[String])
	assert_eq(pokable.validate(), [] as Array[String], "Uma ensinada de verdade passa.")
	pokable.poke_learned(actor, ["forge_nothing", SWORD, LIGHT, LIGHT] as Array[String])
	var problems: Array[String] = pokable.validate()
	assert_eq(problems.size(), 3, str(problems))
	assert_true(problems[0].contains("forge_nothing") and problems[1].contains(SWORD) and problems[2].contains("repetida"), str(problems))


func test_reached_between_opens_only_the_new_milestones() -> void:
	var ids: Callable = func(tier_before: String, tier_after: String) -> Array[String]:
		var found: Array[String] = []
		for recipe: ForgeRecipeDef in ForgeRule.reached_between(_recipes.recipes, tier_before, tier_after):
			found.append(recipe.id)
		return found
	assert_eq(ids.call("apprentice", "professional"), [LIGHT, SMELT_IRON, PICKAXE_IRON, SMELT_STEEL, PICKAXE_STEEL, AXE_IRON, AXE_STEEL] as Array[String], "O Profissional abre a armadura leve, as duas receitas do ferro (S5b), as duas do aço (S6) e os machados de ferro e de aço (S6b).")
	assert_eq(ids.call("professional", "master"), [HEAVY] as Array[String])
	assert_eq(ids.call("apprentice", "master"), [LIGHT, HEAVY, SMELT_IRON, PICKAXE_IRON, SMELT_STEEL, PICKAXE_STEEL, AXE_IRON, AXE_STEEL] as Array[String], "Subir dois patamares abre a leve, a pesada, as duas do ferro, as duas do aço e os machados de ferro e de aço; a espada, as do bronze e o machado de bronze (Aprendiz) nunca.")
	assert_eq(ids.call("professional", "professional"), [] as Array[String])
	assert_eq(ids.call("apprentice", "apprentice"), [] as Array[String])


func test_an_unusable_recipe_catalog_refuses_with_the_reason() -> void:
	var twin_rows: Array[Dictionary] = [_row(SWORD, {}), _row(SWORD, {"id": "forge_sword_twin"})]
	var no_item_rows: Array[Dictionary] = [_row(SWORD, {"item_def_id": "item_unknown"})]
	var broken: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.LoadResult.new(Result.failure("CHARACTER_DATA_INVALID", "linha torta"), [] as Array[ForgeRecipeDef])
	var no_tiers: ForgeTierLoader.LoadResult = ForgeTierLoader.load_dir(TERRAIN_DIR)
	var cases: Array[Dictionary] = [
		{"recipes": null, "with_forge": false, "tiers": null, "cite": "catálogo de receitas"},
		{"recipes": _recipes_from(no_item_rows), "with_forge": true, "tiers": null, "cite": "item_unknown"},
		{"recipes": _recipes_from(twin_rows), "with_forge": true, "tiers": null, "cite": "forge_sword_twin"},
		{"recipes": null, "with_forge": true, "tiers": no_tiers, "cite": "patamar"},
		{"recipes": broken, "with_forge": true, "tiers": null, "cite": "linha torta"},
	]
	for row: Dictionary in cases:
		_build(row["recipes"], row["with_forge"], row["tiers"])
		var actor: int = _spawn()
		var refused: Result = _module.peek_recipes(actor).result
		assert_eq(refused.code, CharacterModule.CODE_INVALID_VALUE, str(row))
		assert_true(refused.message.contains(str(row["cite"])), "A mensagem cita '%s': %s" % [row["cite"], refused.message])
		assert_eq(_module.request_learn_recipe(actor, LIGHT).code, CharacterModule.CODE_INVALID_VALUE, "Os comandos recusam pelo mesmo motivo.")


func test_a_catalog_without_recipes_serves_and_has_nothing_to_make() -> void:
	_build(ForgeRecipeLoader.load_dir(TERRAIN_DIR))
	var actor: int = _spawn()
	var listed: RecipeListQuery = _module.peek_recipes(actor)
	assert_true(listed.result.ok, listed.result.message)
	assert_eq(listed.recipes.size(), 0, "Os arquivos ausentes viram lista vazia, sem erro.")
	assert_eq(_module.request_create_forged_item(actor, "item_sword").result.code, CharacterModule.CODE_RECIPE_UNKNOWN)
