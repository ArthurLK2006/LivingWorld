extends GutTest
## LW-148 T3: o PONTO DE CARGA da fabricação (`ForgeDataLoader`): `forge_recipes.json` e `forge_tiers.json` vêm JUNTOS (os dois ou nenhum); um sem o outro, ou receita sem os três patamares, é `CHARACTER_DATA_INVALID` com a mensagem de arquivo, item e campo (o jogo não sobe); nenhum dos dois na pasta: o módulo segue sem fabricação. Os leitores da T1 não mudam; no caminho em memória (`from_tables`) a tabela ausente imita o arquivo ausente.

const DATA_DIR: String = "res://data/character"
const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
## Uma pasta que não tem nenhum dos dois arquivos.
const EMPTY_DIR: String = "res://tests/fixtures/world/terrain_ok"


func _recipe_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for recipe: ForgeRecipeDef in ForgeRecipeLoader.load_dir(DATA_DIR).recipes:
		rows.append(recipe.to_record())
	return rows


func _tier_rows(how_many: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for tier: ForgeTierDef in ForgeTierLoader.load_dir(DATA_DIR).tiers:
		if rows.size() < how_many:
			rows.append({"id": tier.id, "quality_bonus": tier.quality_bonus})
	return rows


## As tabelas em memória; a tabela fora do pedido fica AUSENTE (o arquivo que não existe).
func _tables(recipe_rows: Array[Dictionary], tier_rows: Array[Dictionary], with_recipes: bool, with_tiers: bool) -> Dictionary[String, Array]:
	var tables: Dictionary[String, Array] = {}
	if with_recipes:
		tables[ForgeRecipeLoader.RECIPES_TABLE] = recipe_rows
	if with_tiers:
		tables[ForgeTierLoader.TIERS_TABLE] = tier_rows
	return tables


func test_the_real_pair_loads() -> void:
	var loaded: ForgeDataLoader.LoadResult = ForgeDataLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq([loaded.recipes.recipes.size(), loaded.tiers.tiers.size()], [12, 3], "Doze receitas (as três de item e as nove de bem do piloto: bronze, ferro e aço, e os três machados) e três patamares.")


func test_no_file_in_the_folder_means_no_forging_and_no_error() -> void:
	var from_disk: ForgeDataLoader.LoadResult = ForgeDataLoader.load_dir(EMPTY_DIR)
	assert_true(from_disk.result.ok, from_disk.result.message)
	assert_eq([from_disk.recipes.recipes.size(), from_disk.tiers.tiers.size()], [0, 0], "Pasta sem os arquivos: listas vazias.")
	var from_memory: ForgeDataLoader.LoadResult = ForgeDataLoader.from_tables({} as Dictionary[String, Array], DATA_DIR)
	assert_true(from_memory.result.ok, from_memory.result.message)
	assert_eq([from_memory.recipes.recipes.size(), from_memory.tiers.tiers.size()], [0, 0])


func test_an_incomplete_pair_is_refused_naming_the_missing_file() -> void:
	var no_tiers: ForgeDataLoader.LoadResult = ForgeDataLoader.from_tables(_tables(_recipe_rows(), _tier_rows(3), true, false), DATA_DIR)
	assert_eq(no_tiers.result.code, CharacterModule.CODE_DATA_INVALID)
	assert_true(no_tiers.result.message.contains(ForgeTierLoader.TIERS_FILE) and no_tiers.result.message.contains("(arquivo)"), "Cita o arquivo e o item: %s" % no_tiers.result.message)
	var no_recipes: ForgeDataLoader.LoadResult = ForgeDataLoader.from_tables(_tables(_recipe_rows(), _tier_rows(3), false, true), DATA_DIR)
	assert_eq(no_recipes.result.code, CharacterModule.CODE_DATA_INVALID)
	assert_true(no_recipes.result.message.contains(ForgeRecipeLoader.RECIPES_FILE), no_recipes.result.message)
	assert_eq([no_recipes.recipes.result.code, no_recipes.tiers.result.code], [CharacterModule.CODE_DATA_INVALID, CharacterModule.CODE_DATA_INVALID], "As cargas da T1 carregam a mesma falha.")


func test_recipes_without_the_three_tiers_are_refused() -> void:
	var two_tiers: ForgeDataLoader.LoadResult = ForgeDataLoader.from_tables(_tables(_recipe_rows(), _tier_rows(2), true, true), DATA_DIR)
	assert_eq(two_tiers.result.code, CharacterModule.CODE_DATA_INVALID)
	assert_true(two_tiers.result.message.contains("master"), "Cita o patamar que falta: %s" % two_tiers.result.message)
	var none: ForgeDataLoader.LoadResult = ForgeDataLoader.from_tables(_tables(_recipe_rows(), _tier_rows(0), true, true), DATA_DIR)
	assert_eq(none.result.code, CharacterModule.CODE_DATA_INVALID, "Receitas com a tabela de patamares vazia.")


func test_a_failed_pair_makes_the_module_refuse_the_forging() -> void:
	var failed: ForgeDataLoader.LoadResult = ForgeDataLoader.from_tables(_tables(_recipe_rows(), _tier_rows(3), true, false), DATA_DIR)
	assert_false(failed.result.ok)
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	var module: CharacterModule = CharacterModule.new(terrain.terrain, SkillDefsLoader.load_dir(DATA_DIR), ItemDefsLoader.load_dir(DATA_DIR), CharacterModule.NO_CAPACITY, null, null, failed.recipes, failed.tiers)
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), IdGenerator.new()))
	assert_true(world.register_module("character", module).ok)
	world.setup()
	var spawned: SpawnResult = module.request_spawn()
	var refused: Result = module.peek_recipes(spawned.actor_id).result
	assert_eq(refused.code, CharacterModule.CODE_INVALID_VALUE)
	assert_true(refused.message.contains(ForgeTierLoader.TIERS_FILE), "O motivo da carga chega à recusa: %s" % refused.message)
	assert_eq(module.request_create_forged_item(spawned.actor_id, "item_sword").result.code, CharacterModule.CODE_INVALID_VALUE)
	world.teardown()
