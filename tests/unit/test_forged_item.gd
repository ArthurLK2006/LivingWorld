extends GutTest
## LW-148 T3: a instância FORJADA do `character` (docs/modules/character.md, E10 e a nota de 01/12/2026): `request_create_forged_item` (cria UMA instância, qualidade pelo patamar lido antes, SEM registrar uso), `peek_can_create_forged_item` (só confere), `request_retract_forged_item` (desfaz a criação), `request_record_forging_use` (o uso, depois) e a prévia de qualidade. Dados REAIS de `data/character`; receita de outra qualidade vem de `ForgeRecipeLoader.from_tables` e a de dificuldade negativa, de um `LoadResult` montado à mão (o leitor da T1 não a deixaria passar). Contas à mão: a qualidade 30 mais o bônus 0, 25 e 55 dá 30, 55 e 85; a dificuldade 20 contra o nível 0 rende 24 pontos (4 × 600%), que pagam o nível 0 (10) e o 1 (12) e deixam o nível 2 com 2 pontos; a dificuldade 70 rende 74 (4 × 1850%), que pagam 10 + 12 + 14 + 16 + 18 = 70 e deixam o nível 5 com 4.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const FORGING: String = "forging"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const SWORD_RECIPE: String = "forge_sword"
const PROFESSIONAL: int = 25
const MASTER: int = 60
## O peso dos bens que a economia mantém, nos testes de capacidade.
const GOODS: int = 5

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
	_recipes = ForgeRecipeLoader.load_dir(DATA_DIR)
	_tiers = ForgeTierLoader.load_dir(DATA_DIR)
	assert_true(_skills.result.ok and _items.result.ok and _recipes.result.ok and _tiers.result.ok, "Os dados reais carregam.")
	_log.clear()
	_worlds.clear()
	_build()


func after_each() -> void:
	for world: World in _worlds:
		world.teardown()


## O módulo com os dados reais (ou os trocados), SEM registrar em mundo nenhum.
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


## Põe `forging` do ator no nível e nos pontos pedidos pelo caminho do save (exato); o resto do estado (as instâncias) fica como está.
func _set_forging(actor_id: int, level: int, points: int = 0) -> void:
	var save: Dictionary = _module.serialize()
	var characters: Dictionary = save["characters"]
	var entry: Dictionary = characters[str(actor_id)]
	entry["skills"] = {FORGING: {"level": level, "points": points}}
	var loaded: Result = _module.on_load(save)
	assert_true(loaded.ok, loaded.message)


## O registro do ator no `serialize` (o que o save e o hash enxergam).
func _entry(actor_id: int) -> Dictionary:
	var characters: Dictionary = _module.serialize()["characters"]
	var entry: Dictionary = characters[str(actor_id)]
	return entry


func _instances(actor_id: int) -> Array:
	var listed: Array = _entry(actor_id).get("items", [])
	return listed


func _instance_ids(actor_id: int) -> Array[int]:
	var ids: Array[int] = []
	for instance: Dictionary in _instances(actor_id):
		ids.append(instance["item_id"])
	return ids


func _instance(actor_id: int, item_id: int) -> Dictionary:
	for instance: Dictionary in _instances(actor_id):
		if instance["item_id"] == item_id:
			return instance
	assert_true(false, "A instância %d deveria existir." % item_id)
	return {}


func _def(def_id: String) -> ItemDef:
	for def: ItemDef in _items.items:
		if def.id == def_id:
			return def
	assert_true(false, "O item '%s' deveria constar dos dados." % def_id)
	return null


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


## `peek_can_create_forged_item` recusa com `code` e NÃO escreve: o estado, o hash do mundo e os eventos ficam iguais.
func _assert_peek_refused(actor_id: int, item_def_id: String, goods_weight: int, code: String, label: String) -> void:
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	assert_eq(_module.peek_can_create_forged_item(actor_id, item_def_id, goods_weight).code, code, label)
	assert_eq(_module.serialize(), before, label)
	assert_eq(_world.state_hash(), hash_before, label)
	assert_eq(_flush(), [] as Array[String], label)


## `request_create_forged_item` recusa com `code` ANTES de criar: nenhuma instância, nenhum ID gasto, nenhum uso, nenhum evento.
func _assert_create_refused(actor_id: int, item_def_id: String, code: String, label: String) -> void:
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	var refused: ForgedItemResult = _module.request_create_forged_item(actor_id, item_def_id)
	assert_eq([refused.result.code, refused.item_id], [code, IdGenerator.NO_ID], label)
	assert_eq(_module.serialize(), before, label)
	assert_eq(_world.state_hash(), hash_before, label)
	assert_eq(_flush(), [] as Array[String], label)


func test_create_makes_one_instance_without_origin_and_registers_no_use() -> void:
	var actor: int = _spawn()
	var created: ForgedItemResult = _module.request_create_forged_item(actor, SWORD)
	assert_true(created.result.ok, created.result.message)
	assert_eq([created.quality, created.quality_tier], [30, "common"])
	assert_eq(_instances(actor).size(), 1, "Exatamente uma instância.")
	var def: ItemDef = _def(SWORD)
	var instance: Dictionary = _instance(actor, created.item_id)
	assert_eq([instance["def_id"], instance["quality"], instance["durability"], instance["weight"], instance["origin_owner_id"]], [SWORD, 30, def.durability_max, def.weight, 0], "Definição, qualidade, durabilidade cheia, peso da definição e sem marca de origem.")
	assert_eq([_module.peek_skill(actor, FORGING).level, _module.peek_skill(actor, FORGING).points], [0, 0], "Criar NÃO registra uso de habilidade.")
	assert_false(_entry(actor).has("skills"), "Nenhuma linha de habilidade foi criada.")
	assert_eq(_flush(), [] as Array[String], "Nem SkillImproved nem RecipeLearned.")


func test_the_quality_follows_the_tier_by_hand() -> void:
	var actor: int = _spawn()
	var rows: Array[Dictionary] = [
		{"level": 0, "quality": 30, "tier": "common"}, {"level": PROFESSIONAL - 1, "quality": 30, "tier": "common"},
		{"level": PROFESSIONAL, "quality": 55, "tier": "well_made"}, {"level": MASTER - 1, "quality": 55, "tier": "well_made"},
		{"level": MASTER, "quality": 85, "tier": "excellent"}, {"level": 100, "quality": 85, "tier": "excellent"},
	]
	for row: Dictionary in rows:
		_set_forging(actor, row["level"])
		for item_id: String in [SWORD, LIGHT, HEAVY]:
			var created: ForgedItemResult = _module.request_create_forged_item(actor, item_id)
			assert_true(created.result.ok, created.result.message)
			assert_eq([created.quality, created.quality_tier], [row["quality"], row["tier"]], "Nível %d, %s." % [row["level"], item_id])
			assert_eq(_instance(actor, created.item_id)["quality"], row["quality"], "A instância guarda a qualidade.")


func test_the_quality_has_a_ceiling_of_100() -> void:
	_build(CharacterModule.NO_CAPACITY, null, _recipes_from([_row(SWORD_RECIPE, {"quality": 90})]))
	var actor: int = _spawn()
	assert_eq(_module.request_create_forged_item(actor, SWORD).quality, 90, "Aprendiz: 90 + 0.")
	_set_forging(actor, PROFESSIONAL)
	var capped: ForgedItemResult = _module.request_create_forged_item(actor, SWORD)
	assert_eq([capped.quality, capped.quality_tier], [100, "excellent"], "90 + 25 = 115, com teto 100.")
	_set_forging(actor, MASTER)
	assert_eq(_module.request_create_forged_item(actor, SWORD).quality, 100, "90 + 55 = 145, com teto 100.")
	assert_eq(_module.peek_recipes(actor).recipes[0].quality_preview, 100, "A prévia tem o mesmo teto.")


func test_the_tier_is_read_before_the_use() -> void:
	var actor: int = _spawn()
	_set_forging(actor, PROFESSIONAL - 1, 57)
	assert_eq(_module.request_create_forged_item(actor, SWORD).quality, 30, "Nível 24: ainda Aprendiz.")
	assert_true(_module.request_record_forging_use(actor, SWORD).ok)
	assert_eq(_module.peek_skill(actor, FORGING).level, PROFESSIONAL, "O uso (dificuldade 20 contra o nível 24 rende o piso de 1 ponto) subiu para o Profissional.")
	assert_eq(_module.request_create_forged_item(actor, SWORD).quality, 55, "Só a produção seguinte vale o patamar novo.")


func test_the_quality_tier_changes_at_the_exact_limits() -> void:
	var rows: Array[Dictionary] = [{"quality": 49, "tier": "common"}, {"quality": 50, "tier": "well_made"}, {"quality": 79, "tier": "well_made"}, {"quality": 80, "tier": "excellent"}]
	for row: Dictionary in rows:
		_build(CharacterModule.NO_CAPACITY, null, _recipes_from([_row(SWORD_RECIPE, {"quality": row["quality"]})]))
		var actor: int = _spawn()
		var preview: RecipeView = _module.peek_recipes(actor).recipes[0]
		var created: ForgedItemResult = _module.request_create_forged_item(actor, SWORD)
		assert_eq([created.quality, created.quality_tier], [row["quality"], row["tier"]], "Qualidade %d." % row["quality"])
		assert_eq([preview.quality_preview, preview.quality_tier_preview], [created.quality, created.quality_tier], "A prévia é a mesma conta da criação.")


func test_the_check_does_not_write_and_the_exact_weight_passes() -> void:
	var weight: int = _def(SWORD).weight
	_build(2 * weight + GOODS)
	var actor: int = _spawn()
	assert_true(_module.request_create_forged_item(actor, SWORD).result.ok, "Uma espada já carregada.")
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	assert_true(_module.peek_can_create_forged_item(actor, SWORD, GOODS).ok, "Instâncias, a nova e os bens no limite exato passam.")
	assert_eq(_module.peek_can_create_forged_item(actor, SWORD, GOODS + 1).code, CharacterModule.CODE_TOO_HEAVY, "Um a mais é recusado.")
	assert_eq(_module.serialize(), before, "Conferir não escreve.")
	assert_eq(_world.state_hash(), hash_before, "O hash do mundo fica igual.")
	assert_eq(_flush(), [] as Array[String])


func test_the_check_does_not_recheck_that_the_recipe_is_known() -> void:
	var actor: int = _spawn()
	assert_eq(_module.peek_craft_plan(actor, "forge_armor_heavy").result.code, CharacterModule.CODE_RECIPE_LOCKED, "No nível 0 a pesada ainda está bloqueada.")
	assert_true(_module.peek_can_create_forged_item(actor, HEAVY, 0).ok, "A porta NÃO reconfere 'conhecida': é a conferência do início da sessão, e a receita não se esquece.")
	var created: ForgedItemResult = _module.request_create_forged_item(actor, HEAVY)
	assert_true(created.result.ok, created.result.message)
	assert_eq(created.quality, 30, "Nível 0: Aprendiz, sem bônus.")


func test_the_check_refuses_without_writing() -> void:
	var actor: int = _spawn()
	_assert_peek_refused(999, SWORD, 0, CharacterModule.CODE_UNKNOWN_ACTOR, "ator desconhecido")
	_assert_peek_refused(actor, "item_nothing", 0, CharacterModule.CODE_RECIPE_UNKNOWN, "item sem receita")
	_assert_peek_refused(actor, SWORD, -1, CharacterModule.CODE_INVALID_VALUE, "peso dos bens negativo")
	_build(CharacterModule.NO_CAPACITY, _skills_without_forging())
	actor = _spawn()
	_assert_peek_refused(actor, SWORD, 0, CharacterModule.CODE_INVALID_VALUE, "habilidade forging ausente do catálogo")
	var negative: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.LoadResult.new(Result.success(), [ForgeRecipeDef.new(_row(SWORD_RECIPE, {"difficulty": -1}))] as Array[ForgeRecipeDef])
	_build(CharacterModule.NO_CAPACITY, null, negative)
	actor = _spawn()
	_assert_peek_refused(actor, SWORD, 0, CharacterModule.CODE_INVALID_VALUE, "dificuldade da receita negativa")
	var unready: CharacterModule = _module_with(CharacterModule.NO_CAPACITY, null, null)
	assert_eq(unready.peek_can_create_forged_item(1, SWORD, 0).code, CharacterModule.CODE_NOT_READY, "Módulo sem setup.")


func test_create_refuses_before_creating_anything() -> void:
	var actor: int = _spawn()
	_assert_create_refused(999, SWORD, CharacterModule.CODE_UNKNOWN_ACTOR, "ator desconhecido")
	_assert_create_refused(actor, "item_nothing", CharacterModule.CODE_RECIPE_UNKNOWN, "item sem receita")
	assert_eq(_module.request_create_item(actor, SWORD, 50).item_id, actor + 1, "As recusas não gastaram ID.")
	_build(_def(SWORD).weight - 1)
	actor = _spawn()
	_assert_create_refused(actor, SWORD, CharacterModule.CODE_TOO_HEAVY, "a instância não cabe")
	_build(CharacterModule.NO_CAPACITY, _skills_without_forging())
	actor = _spawn()
	_assert_create_refused(actor, SWORD, CharacterModule.CODE_INVALID_VALUE, "sem `forging` não há patamar para ler")
	var unready: CharacterModule = _module_with(CharacterModule.NO_CAPACITY, null, null)
	assert_eq(unready.request_create_forged_item(1, SWORD).result.code, CharacterModule.CODE_NOT_READY, "Módulo sem setup.")


func test_retract_removes_only_the_requested_instance_and_ids_are_never_reused() -> void:
	var actor: int = _spawn()
	var before: Dictionary = _module.serialize()
	var first: int = _module.request_create_forged_item(actor, SWORD).item_id
	var second: int = _module.request_create_forged_item(actor, LIGHT).item_id
	assert_true(_module.request_retract_forged_item(actor, second).ok)
	assert_eq(_instance_ids(actor), [first] as Array[int], "Só a pedida sumiu.")
	var third: int = _module.request_create_forged_item(actor, LIGHT).item_id
	assert_eq(third, second + 1, "O ID da desfeita não volta ao contador.")
	assert_true(_module.request_retract_forged_item(actor, third).ok)
	assert_true(_module.request_retract_forged_item(actor, first).ok)
	assert_eq(_module.serialize(), before, "Criar e desfazer deixa o estado do personagem como antes.")


func test_retract_refuses_missing_foreign_and_equipped_without_changing_anything() -> void:
	var actor: int = _spawn()
	var other: int = _spawn()
	var mine: int = _module.request_create_forged_item(actor, SWORD).item_id
	var theirs: int = _module.request_create_forged_item(other, SWORD).item_id
	assert_true(_module.request_equip(actor, mine).ok)
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	assert_eq(_module.request_retract_forged_item(actor, mine).code, CharacterModule.CODE_ITEM_IN_USE, "Equipada.")
	assert_eq(_module.request_retract_forged_item(actor, 999).code, CharacterModule.CODE_ITEM_NOT_HERE, "Inexistente.")
	assert_eq(_module.request_retract_forged_item(actor, theirs).code, CharacterModule.CODE_ITEM_NOT_HERE, "De outro ator.")
	assert_eq(_module.request_retract_forged_item(404, mine).code, CharacterModule.CODE_UNKNOWN_ACTOR)
	assert_eq(_module.serialize(), before, "Recusar não muda nada.")
	assert_eq(_world.state_hash(), hash_before)
	assert_true(_module.request_unequip(actor, "weapon").ok)
	assert_true(_module.request_retract_forged_item(actor, mine).ok, "Desequipada, pode ser desfeita.")
	assert_eq(_instance_ids(other), [theirs] as Array[int], "A do outro ator segue lá.")


func test_record_use_registers_one_use_with_the_recipe_difficulty() -> void:
	var actor: int = _spawn()
	assert_true(_module.request_record_forging_use(actor, SWORD).ok)
	var sword_skill: SkillQuery = _module.peek_skill(actor, FORGING)
	assert_eq([sword_skill.level, sword_skill.points], [2, 2], "Dificuldade 20 contra o nível 0: 24 pontos; 10 e 12 pagam os níveis 0 e 1.")
	assert_eq(_flush(), ["SkillImproved:forging:0>2"] as Array[String], "UM uso, UM evento.")
	var heavy_actor: int = _spawn()
	assert_true(_module.request_record_forging_use(heavy_actor, HEAVY).ok)
	var heavy_skill: SkillQuery = _module.peek_skill(heavy_actor, FORGING)
	assert_eq([heavy_skill.level, heavy_skill.points], [5, 4], "Dificuldade 70: 74 pontos, 70 pagam os cinco primeiros níveis e sobram 4.")


func test_record_use_publishes_the_improvement_and_the_recipe_it_opens() -> void:
	var actor: int = _spawn()
	_set_forging(actor, PROFESSIONAL - 1, 57)
	_flush()
	assert_true(_module.request_record_forging_use(actor, SWORD).ok)
	assert_eq(_flush(), ["SkillImproved:forging:24>25", "RecipeLearned:%d:forge_armor_light:milestone" % actor, "RecipeLearned:%d:forge_smelt_iron:milestone" % actor, "RecipeLearned:%d:forge_pickaxe_iron:milestone" % actor, "RecipeLearned:%d:forge_smelt_steel:milestone" % actor, "RecipeLearned:%d:forge_pickaxe_steel:milestone" % actor, "RecipeLearned:%d:forge_axe_iron:milestone" % actor, "RecipeLearned:%d:forge_axe_steel:milestone" % actor] as Array[String])
	assert_false(_entry(actor).has("learned_recipes"), "O marco é derivado do nível: abrir a receita por um uso real não grava nada em learned_recipes.")
	assert_eq(_module.peek_recipes(actor).recipes[1].known_by, "milestone", "A leve (a segunda do arquivo) vale pelo patamar.")


func test_record_use_refuses_without_changing_anything() -> void:
	var actor: int = _spawn()
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	assert_eq(_module.request_record_forging_use(actor, "item_nothing").code, CharacterModule.CODE_RECIPE_UNKNOWN)
	assert_eq(_module.request_record_forging_use(999, SWORD).code, CharacterModule.CODE_UNKNOWN_ACTOR)
	assert_eq(_module.serialize(), before)
	assert_eq(_world.state_hash(), hash_before)
	assert_eq(_flush(), [] as Array[String])


func test_one_hundred_equal_requests_give_equal_results() -> void:
	var actor: int = _spawn()
	var first: RecipeView = _module.peek_recipes(actor).recipes[0]
	for _index: int in range(100):
		var created: ForgedItemResult = _module.request_create_forged_item(actor, SWORD)
		assert_eq([created.quality, created.quality_tier], [first.quality_preview, first.quality_tier_preview], "Sem sorteio: o mesmo pedido dá o mesmo resultado.")
		var view: RecipeView = _module.peek_recipes(actor).recipes[0]
		assert_eq([view.quality_preview, view.known_by], [first.quality_preview, first.known_by])
	assert_eq(_instances(actor).size(), 100, "Cem pedidos, cem instâncias.")


func test_the_craft_plan_counts_only_the_instances_part_of_the_capacity() -> void:
	var weight: int = _def(SWORD).weight
	_build(2 * weight)
	var actor: int = _spawn()
	assert_true(_module.peek_craft_plan(actor, SWORD_RECIPE).result.ok, "Vazio: cabe.")
	assert_true(_module.request_create_forged_item(actor, SWORD).result.ok)
	assert_true(_module.peek_craft_plan(actor, SWORD_RECIPE).result.ok, "Uma instância e a nova: o limite exato passa.")
	assert_true(_module.request_create_forged_item(actor, SWORD).result.ok)
	assert_eq(_module.peek_craft_plan(actor, SWORD_RECIPE).result.code, CharacterModule.CODE_TOO_HEAVY, "Um a mais, não.")


func test_retract_accepts_only_the_newest_instance_of_the_actor() -> void:
	var actor: int = _spawn()
	var old: int = _module.request_create_item(actor, SWORD, 50).item_id
	var forged: int = _module.request_create_forged_item(actor, LIGHT).item_id
	var before: Dictionary = _module.serialize()
	var hash_before: String = _world.state_hash()
	assert_eq(_module.request_retract_forged_item(actor, old).code, CharacterModule.CODE_ITEM_NOT_NEWEST, "A antiga (a do kit) não é a mais nova, mesmo sendo do ator e não equipada.")
	assert_eq(_module.serialize(), before, "Recusar não muda nada: a antiga fica.")
	assert_eq(_world.state_hash(), hash_before)
	assert_true(_module.request_equip(actor, old).ok)
	var equipped_before: Dictionary = _module.serialize()
	assert_eq(_module.request_retract_forged_item(actor, old).code, CharacterModule.CODE_ITEM_NOT_NEWEST, "Equipada ou não, a antiga não é a mais nova: a conferência da mais nova vem ANTES da de equipada (NOT_NEWEST, e não IN_USE).")
	assert_eq(_module.serialize(), equipped_before, "Recusar a equipada também não muda nada.")
	assert_true(_module.request_retract_forged_item(actor, forged).ok, "A mais nova sai.")
	assert_eq(_instance_ids(actor), [old] as Array[int], "A antiga continua lá.")
