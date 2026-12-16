extends GutTest
## E3-1 / S2a (contrato 18.14, R16 e R17, a parte do `character`): a receita de BEM no plano (`peek_craft_plan`), na vista (`peek_recipes`) e no registro do uso da perícia POR RECEITA (`peek_can_record_recipe_use`, que só confere, e `request_record_recipe_use`, que registra UM uso de `forging` com a dificuldade da receita, como o uso por item). As receitas de bem vêm de `ForgeRecipeLoader.from_tables`, somadas às três reais (os dados reais não mudam nesta tarefa). Contas à mão, as mesmas de `test_forged_item.gd`: a dificuldade 20 contra o nível 0 rende 24 pontos, que pagam o nível 0 (10) e o 1 (12) e deixam o nível 2 com 2 pontos; a 70 rende 74, que pagam 10 + 12 + 14 + 16 + 18 = 70 e deixam o nível 5 com 4.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const FORGING: String = "forging"
const SWORD: String = "item_sword"
const SWORD_RECIPE: String = "forge_sword"
## As duas receitas de BEM de teste: a do Aprendiz (conhecida no nível 0, dificuldade 20 como a espada) e a do Profissional (abre no nível 25, dificuldade 70 como a armadura pesada).
const INGOT: String = "forge_ingot"
const ALLOY: String = "forge_alloy"
const INGOT_DIFFICULTY: int = 20
const PROFESSIONAL: int = 25
## O peso dos bens do dono DEPOIS da conclusão (já com a saída), nos testes de capacidade, e um peso enorme para o módulo sem capacidade configurada.
const GOODS: int = 5
const UNLIMITED_GOODS: int = 1000000

var _skills: SkillDefsLoader.LoadResult
var _items: ItemDefsLoader.LoadResult
var _recipes: ForgeRecipeLoader.LoadResult
var _tiers: ForgeTierLoader.LoadResult
var _module: CharacterModule
var _world: World
var _bus: EventBus
var _worlds: Array[World] = []
var _log: Array[String] = []


func before_each() -> void:
	_skills = SkillDefsLoader.load_dir(DATA_DIR)
	_items = ItemDefsLoader.load_dir(DATA_DIR)
	_tiers = ForgeTierLoader.load_dir(DATA_DIR)
	assert_true(_skills.result.ok and _items.result.ok and _tiers.result.ok, "Os dados reais carregam.")
	_recipes = _recipes_with_goods()
	_log.clear()
	_worlds.clear()
	_build()


func after_each() -> void:
	for world: World in _worlds:
		world.teardown()


# ---------------------------------------------------------------- ajudantes

## As duas receitas de bem, como linhas (sem `item_def_id` nem `quality`).
func _goods_rows() -> Array[Dictionary]:
	return [
		{"id": INGOT, "good_id": "ore", "quantity": 2, "output_good_id": "metal", "output_quantity": 1, "station_kind": "workshop", "duration_minutes": 9, "difficulty": INGOT_DIFFICULTY, "milestone_tier": "apprentice", "instructor_occupation_id": "", "instructor_price": 0},
		{"id": ALLOY, "good_id": "metal", "quantity": 3, "output_good_id": "steel", "output_quantity": 2, "station_kind": "workshop", "duration_minutes": 14, "difficulty": 70, "milestone_tier": "professional", "instructor_occupation_id": "artisan", "instructor_price": 400},
	]


## As três receitas reais (de item) mais as de bem, nesta ordem.
func _recipes_with_goods() -> ForgeRecipeLoader.LoadResult:
	var real: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir(DATA_DIR)
	assert_true(real.result.ok, real.result.message)
	var rows: Array[Dictionary] = []
	for recipe: ForgeRecipeDef in real.recipes:
		rows.append(recipe.to_record())
	rows.append_array(_goods_rows())
	var tables: Dictionary[String, Array] = {}
	tables[ForgeRecipeLoader.RECIPES_TABLE] = rows
	var loaded: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.from_tables(tables, DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded


## O módulo com os dados reais e as receitas pedidas, SEM registrar em mundo nenhum.
func _module_with(capacity: int, skills: SkillDefsLoader.LoadResult, recipes: ForgeRecipeLoader.LoadResult) -> CharacterModule:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	return CharacterModule.new(terrain.terrain, skills if skills != null else _skills, _items, capacity, null, null, recipes if recipes != null else _recipes, _tiers)


## Monta o módulo num mundo e num barramento próprios (desmontados no `after_each`) e passa a usá-lo.
func _build(capacity: int = CharacterModule.NO_CAPACITY, skills: SkillDefsLoader.LoadResult = null, recipes: ForgeRecipeLoader.LoadResult = null) -> void:
	_module = _module_with(capacity, skills, recipes)
	var clock: SimClock = SimClock.new()
	_bus = EventBus.new(clock)
	_world = World.new(SimContext.new(clock, _bus, WorldRng.new(3), IdGenerator.new()))
	assert_true(_world.register_module("character", _module).ok)
	_world.setup()
	_worlds.append(_world)
	_bus.subscribe("RecipeLearned", _on_recipe_learned)
	_bus.subscribe("SkillImproved", _on_skill_improved)


func _on_recipe_learned(event: SimEvent) -> void:
	var learned: RecipeLearned = event as RecipeLearned
	_log.append("RecipeLearned:%d:%s:%s" % [learned.actor_id, learned.recipe_id, learned.source])


func _on_skill_improved(event: SimEvent) -> void:
	var improved: SkillImproved = event as SkillImproved
	_log.append("SkillImproved:%s:%d>%d" % [improved.skill_id, improved.previous_level, improved.level])


func _flush() -> Array[String]:
	_bus.dispatch()
	var arrived: Array[String] = _log.duplicate()
	_log.clear()
	return arrived


func _spawn() -> int:
	var spawned: SpawnResult = _module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


## Põe `forging` do ator no nível e nos pontos pedidos pelo caminho do save (exato).
func _set_forging(actor_id: int, level: int, points: int = 0) -> void:
	var save: Dictionary = _module.serialize()
	var characters: Dictionary = save["characters"]
	var entry: Dictionary = characters[str(actor_id)]
	entry["skills"] = {FORGING: {"level": level, "points": points}}
	var loaded: Result = _module.on_load(save)
	assert_true(loaded.ok, loaded.message)


func _entry(actor_id: int) -> Dictionary:
	var characters: Dictionary = _module.serialize()["characters"]
	var entry: Dictionary = characters[str(actor_id)]
	return entry


func _level_and_points(actor_id: int) -> Array[int]:
	var skill: SkillQuery = _module.peek_skill(actor_id, FORGING)
	return [skill.level, skill.points]


func _view(actor_id: int, recipe_id: String) -> RecipeView:
	for view: RecipeView in _module.peek_recipes(actor_id).recipes:
		if view.recipe_id == recipe_id:
			return view
	assert_true(false, "A receita '%s' deveria constar de peek_recipes." % recipe_id)
	return null


func _skills_without_forging() -> SkillDefsLoader.LoadResult:
	var rows: Array[Dictionary] = []
	for def: SkillDef in _skills.skills:
		if def.id != FORGING:
			rows.append(def.to_record())
	var tables: Dictionary[String, Array] = {}
	tables[SkillDefsLoader.SKILLS_TABLE] = rows
	tables[SkillDefsLoader.PARAMS_TABLE] = [{"id": "character", "starting_skill_level": _skills.starting_level}]
	var loaded: SkillDefsLoader.LoadResult = SkillDefsLoader.from_tables(tables, DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded


## O peso da definição do item nos dados reais.
func _weight_of(def_id: String) -> int:
	for def: ItemDef in _items.items:
		if def.id == def_id:
			return def.weight
	assert_true(false, "O item '%s' deveria constar dos dados." % def_id)
	return 0


## As receitas com a de bem de dificuldade NEGATIVA, montadas à mão (o leitor não a deixaria passar): a conferência e o registro têm de recusar.
func _negative_difficulty_recipes() -> ForgeRecipeLoader.LoadResult:
	var negative_row: Dictionary = _goods_rows()[0]
	negative_row["difficulty"] = -1
	return ForgeRecipeLoader.LoadResult.new(Result.success(), [ForgeRecipeDef.new(negative_row)] as Array[ForgeRecipeDef])


## `peek_can_record_recipe_use` recusa com `code` e NÃO escreve: o estado, o hash do mundo e os eventos ficam iguais.
func _assert_check_refused(actor_id: int, recipe_id: String, goods_weight: int, code: String, label: String) -> void:
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	assert_eq(_module.peek_can_record_recipe_use(actor_id, recipe_id, goods_weight).code, code, label)
	assert_eq(_module.serialize(), before, label)
	assert_eq(_world.state_hash(), hash_before, label)
	assert_eq(_flush(), [] as Array[String], label)


## `request_record_recipe_use` recusa com `code` e NÃO muda nada: nenhum uso, nenhum evento, o hash igual.
func _assert_record_refused(actor_id: int, recipe_id: String, code: String, label: String) -> void:
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	assert_eq(_module.request_record_recipe_use(actor_id, recipe_id).code, code, label)
	assert_eq(_module.serialize(), before, label)
	assert_eq(_world.state_hash(), hash_before, label)
	assert_eq(_flush(), [] as Array[String], label)


# ---------------------------------------------------------------- plano e vista

func test_the_plan_and_the_view_carry_the_goods_output() -> void:
	var actor: int = _spawn()
	var plan: CraftPlanQuery = _module.peek_craft_plan(actor, INGOT)
	assert_true(plan.result.ok, plan.result.message)
	assert_eq([plan.item_def_id, plan.good_id, plan.quantity, plan.output_good_id, plan.output_quantity, plan.duration_minutes, plan.station_kind, plan.difficulty], ["", "ore", 2, "metal", 1, 9, "workshop", INGOT_DIFFICULTY], "O plano da receita de bem: entrada, saída em bem e sem item.")
	var view: RecipeView = _view(actor, INGOT)
	assert_eq([view.item_def_id, view.good_id, view.quantity, view.output_good_id, view.output_quantity, view.duration_minutes, view.station_kind], ["", "ore", 2, "metal", 1, 9, "workshop"], "A vista da receita de bem traz a saída em bem.")
	assert_eq([view.known, view.known_by], [true, "milestone"], "A de marco Aprendiz vale desde o nível 0.")
	assert_eq([view.quality_preview, view.quality_tier_preview], [0, ""], "Receita de bem não cria instância: sem qualidade nem faixa.")
	var sword_plan: CraftPlanQuery = _module.peek_craft_plan(actor, SWORD_RECIPE)
	assert_true(sword_plan.result.ok, sword_plan.result.message)
	assert_eq([sword_plan.item_def_id, sword_plan.output_good_id, sword_plan.output_quantity], [SWORD, "", 0], "O plano da receita de item segue sem saída em bem.")
	var sword_view: RecipeView = _view(actor, SWORD_RECIPE)
	assert_eq([sword_view.item_def_id, sword_view.output_good_id, sword_view.output_quantity, sword_view.quality_preview], [SWORD, "", 0, 30], "A vista da receita de item segue como era (qualidade base 30, sem bônus no nível 0).")


func test_the_goods_plan_follows_what_is_known_and_ignores_the_instance_capacity() -> void:
	var actor: int = _spawn()
	assert_eq(_module.peek_craft_plan(actor, ALLOY).result.code, CharacterModule.CODE_RECIPE_LOCKED, "A do Profissional espera o nível 25.")
	_set_forging(actor, PROFESSIONAL)
	assert_true(_module.peek_craft_plan(actor, ALLOY).result.ok, "No nível 25 ela abre.")
	_build(0)
	var small: int = _spawn()
	assert_eq(_module.peek_craft_plan(small, SWORD_RECIPE).result.code, CharacterModule.CODE_TOO_HEAVY, "Controle: com capacidade zero a espada não cabe.")
	assert_true(_module.peek_craft_plan(small, INGOT).result.ok, "A receita de bem não cria instância: nada a caber entre as do ator (o peso do bem é da economia).")


# ---------------------------------------------------------------- conferir o uso por receita

func test_the_check_accepts_a_goods_recipe_and_does_not_write() -> void:
	var actor: int = _spawn()
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	assert_true(_module.peek_can_record_recipe_use(actor, INGOT, 0).ok, "A receita de bem conhecida passa.")
	assert_true(_module.peek_can_record_recipe_use(actor, ALLOY, 0).ok, "A porta NÃO reconfere 'conhecida' (é a conferência do início da sessão): a do Profissional passa no nível 0.")
	assert_eq(_module.serialize(), before, "Conferir não escreve.")
	assert_eq(_world.state_hash(), hash_before, "O hash do mundo fica igual.")
	assert_eq(_level_and_points(actor), [0, 0] as Array[int], "Nenhum uso foi registrado.")
	assert_eq(_flush(), [] as Array[String], "Nenhum evento.")


func test_the_check_refuses_without_writing() -> void:
	var actor: int = _spawn()
	_assert_check_refused(999, INGOT, 0, CharacterModule.CODE_UNKNOWN_ACTOR, "ator desconhecido")
	_assert_check_refused(actor, "forge_nothing", 0, CharacterModule.CODE_RECIPE_UNKNOWN, "receita inexistente")
	_assert_check_refused(actor, SWORD, 0, CharacterModule.CODE_RECIPE_UNKNOWN, "o id de um item não é id de receita")
	_assert_check_refused(actor, SWORD_RECIPE, 0, CharacterModule.CODE_RECIPE_NO_GOOD_OUTPUT, "receita de item")
	_build(CharacterModule.NO_CAPACITY, _skills_without_forging())
	actor = _spawn()
	_assert_check_refused(actor, INGOT, 0, CharacterModule.CODE_INVALID_VALUE, "habilidade forging ausente do catálogo")
	_build(CharacterModule.NO_CAPACITY, null, _negative_difficulty_recipes())
	actor = _spawn()
	_assert_check_refused(actor, INGOT, 0, CharacterModule.CODE_INVALID_VALUE, "dificuldade da receita negativa")
	var unready: CharacterModule = _module_with(CharacterModule.NO_CAPACITY, null, null)
	assert_eq(unready.peek_can_record_recipe_use(1, INGOT, 0).code, CharacterModule.CODE_NOT_READY, "Módulo sem setup.")


func test_the_check_counts_the_instances_and_the_goods_after_the_conclusion_against_the_capacity() -> void:
	var weight: int = _weight_of(SWORD)
	_build(weight + GOODS)
	var actor: int = _spawn()
	assert_true(_module.peek_can_record_recipe_use(actor, INGOT, weight + GOODS).ok, "Sem instâncias, os bens no limite exato da capacidade passam.")
	_assert_check_refused(actor, INGOT, weight + GOODS + 1, CharacterModule.CODE_TOO_HEAVY, "sem instâncias, um a mais que a capacidade")
	assert_true(_module.request_create_forged_item(actor, SWORD).result.ok, "Uma espada na mochila.")
	_flush()
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	assert_true(_module.peek_can_record_recipe_use(actor, INGOT, GOODS).ok, "A espada e os bens no limite exato passam.")
	assert_true(_module.peek_can_record_recipe_use(actor, INGOT, 0).ok, "Sem bens há folga.")
	var heavy: Result = _module.peek_can_record_recipe_use(actor, INGOT, GOODS + 1)
	assert_eq(heavy.code, CharacterModule.CODE_TOO_HEAVY, "Um a mais é recusado, com o mesmo código do item.")
	assert_string_contains(heavy.message, INGOT, "A mensagem cita a receita.")
	assert_string_contains(heavy.message, "a capacidade é %d" % (weight + GOODS), "A mensagem cita a capacidade.")
	assert_eq(_module.serialize(), before, "Conferir não escreve.")
	assert_eq(_world.state_hash(), hash_before, "O hash do mundo fica igual.")
	assert_eq(_flush(), [] as Array[String], "Nenhum evento.")
	_assert_check_refused(actor, INGOT, GOODS + 1, CharacterModule.CODE_TOO_HEAVY, "instâncias na mochila e um a mais")
	assert_true(_module.request_record_recipe_use(actor, INGOT).ok, "O registro NÃO confere peso: quem confere é o `peek` (a economia o chama antes de destruir a entrada).")
	assert_eq(_level_and_points(actor), [2, 2] as Array[int], "O uso foi registrado, com a dificuldade da receita.")


func test_without_a_configured_capacity_everything_fits_and_a_negative_goods_weight_is_invalid() -> void:
	var actor: int = _spawn()
	assert_true(_module.peek_can_record_recipe_use(actor, INGOT, UNLIMITED_GOODS).ok, "Sem capacidade configurada sempre cabe.")
	_assert_check_refused(actor, INGOT, -1, CharacterModule.CODE_INVALID_VALUE, "peso dos bens negativo, sem capacidade configurada")
	_build(GOODS)
	actor = _spawn()
	_assert_check_refused(actor, INGOT, -1, CharacterModule.CODE_INVALID_VALUE, "peso dos bens negativo, com capacidade")
	assert_true(_module.peek_can_record_recipe_use(actor, INGOT, GOODS).ok, "Com capacidade, o limite exato passa.")


# ---------------------------------------------------------------- registrar o uso por receita

func test_record_raises_forging_by_the_recipe_difficulty_like_the_use_by_item() -> void:
	var by_recipe: int = _spawn()
	assert_true(_module.request_record_recipe_use(by_recipe, INGOT).ok)
	assert_eq(_level_and_points(by_recipe), [2, 2] as Array[int], "Dificuldade 20 contra o nível 0: 24 pontos; 10 e 12 pagam os níveis 0 e 1.")
	assert_eq(_flush(), ["SkillImproved:forging:0>2"] as Array[String], "UM uso, UM evento.")
	var by_item: int = _spawn()
	assert_true(_module.request_record_forging_use(by_item, SWORD).ok)
	assert_eq(_level_and_points(by_item), _level_and_points(by_recipe), "Igual ao uso por item da mesma dificuldade.")
	_flush()
	var hard: int = _spawn()
	assert_true(_module.request_record_recipe_use(hard, ALLOY).ok, "Registrar não reconfere 'conhecida'.")
	assert_eq(_level_and_points(hard), [5, 4] as Array[int], "Dificuldade 70: 74 pontos, 70 pagam os cinco primeiros níveis e sobram 4.")
	assert_eq(_flush(), ["SkillImproved:forging:0>5"] as Array[String])


func test_record_publishes_the_improvement_and_the_recipes_it_opens() -> void:
	var actor: int = _spawn()
	_set_forging(actor, PROFESSIONAL - 1, 57)
	_flush()
	assert_true(_module.request_record_recipe_use(actor, INGOT).ok)
	assert_eq(_flush(), ["SkillImproved:forging:24>25", "RecipeLearned:%d:forge_armor_light:milestone" % actor, "RecipeLearned:%d:forge_smelt_iron:milestone" % actor, "RecipeLearned:%d:forge_pickaxe_iron:milestone" % actor, "RecipeLearned:%d:forge_smelt_steel:milestone" % actor, "RecipeLearned:%d:forge_pickaxe_steel:milestone" % actor, "RecipeLearned:%d:forge_axe_iron:milestone" % actor, "RecipeLearned:%d:forge_axe_steel:milestone" % actor, "RecipeLearned:%d:forge_alloy:milestone" % actor] as Array[String], "O uso sobe o nível e abre, pelo marco, as receitas do Profissional: a de item, as reais de bem (ferro, aço e os dois machados, na ordem do arquivo) e a de bem de teste.")
	assert_false(_entry(actor).has("learned_recipes"), "O marco é derivado do nível: nada é gravado em learned_recipes.")
	assert_true(_view(actor, ALLOY).known, "A receita de bem do Profissional vale pelo patamar.")


func test_record_refuses_without_changing_anything() -> void:
	var actor: int = _spawn()
	_assert_record_refused(999, INGOT, CharacterModule.CODE_UNKNOWN_ACTOR, "ator desconhecido")
	_assert_record_refused(actor, "forge_nothing", CharacterModule.CODE_RECIPE_UNKNOWN, "receita inexistente")
	_assert_record_refused(actor, SWORD, CharacterModule.CODE_RECIPE_UNKNOWN, "o id de um item não é id de receita")
	_assert_record_refused(actor, SWORD_RECIPE, CharacterModule.CODE_RECIPE_NO_GOOD_OUTPUT, "receita de item")
	assert_eq(_level_and_points(actor), [0, 0] as Array[int], "Nenhuma recusa registrou uso.")
	var unready: CharacterModule = _module_with(CharacterModule.NO_CAPACITY, null, null)
	assert_eq(unready.request_record_recipe_use(1, INGOT).code, CharacterModule.CODE_NOT_READY, "Módulo sem setup.")


func test_the_use_by_item_does_not_accept_a_goods_recipe() -> void:
	var actor: int = _spawn()
	assert_eq(_module.request_record_forging_use(actor, "metal").code, CharacterModule.CODE_RECIPE_UNKNOWN, "O bem de saída não é um item: o uso por item não o acha.")
	assert_eq(_module.request_record_forging_use(actor, INGOT).code, CharacterModule.CODE_RECIPE_UNKNOWN, "O id da receita de bem não é um item: o uso por item segue só para item.")
	assert_eq(_module.peek_can_create_forged_item(actor, "metal", 0).code, CharacterModule.CODE_RECIPE_UNKNOWN, "A porta de item não vê a receita de bem.")
	assert_eq(_level_and_points(actor), [0, 0] as Array[int])


func test_record_refuses_without_changing_anything_without_forging_or_with_a_negative_difficulty() -> void:
	_build(CharacterModule.NO_CAPACITY, _skills_without_forging())
	var actor: int = _spawn()
	_assert_record_refused(actor, INGOT, CharacterModule.CODE_INVALID_VALUE, "habilidade forging ausente do catálogo")
	_build(CharacterModule.NO_CAPACITY, null, _negative_difficulty_recipes())
	actor = _spawn()
	_assert_record_refused(actor, INGOT, CharacterModule.CODE_INVALID_VALUE, "dificuldade da receita negativa")
	assert_eq(_level_and_points(actor), [0, 0] as Array[int], "Nenhuma recusa registrou uso.")


func test_a_goods_recipe_taught_by_the_instructor_is_known_by_the_instructor_and_survives_the_save() -> void:
	var actor: int = _spawn()
	assert_eq(_view(actor, ALLOY).known_by, "none", "No nível 0 a do Profissional ainda é desconhecida.")
	assert_eq(_module.peek_craft_plan(actor, ALLOY).result.code, CharacterModule.CODE_RECIPE_LOCKED)
	_flush()
	var taught: Result = _module.request_learn_recipe(actor, ALLOY)
	assert_true(taught.ok, taught.message)
	assert_eq(_flush(), ["RecipeLearned:%d:forge_alloy:instructor" % actor] as Array[String], "O instrutor ensina e publica `RecipeLearned` com a fonte instrutor.")
	var view: RecipeView = _view(actor, ALLOY)
	assert_eq([view.known, view.known_by], [true, "instructor"], "Ensinada, a receita de bem é conhecida pelo instrutor.")
	assert_true(_module.peek_craft_plan(actor, ALLOY).result.ok, "Ensinada, ela abre o plano mesmo no nível 0.")
	assert_eq(_level_and_points(actor), [0, 0] as Array[int], "Aprender não registra uso de habilidade.")
	assert_eq(_module.request_learn_recipe(actor, ALLOY).code, CharacterModule.CODE_RECIPE_KNOWN, "O instrutor não ensina de novo.")
	assert_eq(_module.request_learn_recipe(actor, INGOT).code, CharacterModule.CODE_RECIPE_NOT_TEACHABLE, "A receita de bem sem instrutor não se ensina.")
	var saved: Dictionary = _module.serialize()
	assert_eq(_entry(actor).get("learned_recipes"), ["forge_alloy"], "A receita de bem fica em learned_recipes.")
	_build()
	var loaded: Result = _module.on_load(saved)
	assert_true(loaded.ok, loaded.message)
	assert_eq(_view(actor, ALLOY).known_by, "instructor", "Ida e volta do save: a receita de bem segue aprendida pelo instrutor.")
	assert_true(_module.peek_craft_plan(actor, ALLOY).result.ok, "E segue abrindo o plano.")
	assert_eq(_module.serialize(), saved, "O save volta igual.")
