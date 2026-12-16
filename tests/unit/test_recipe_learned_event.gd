extends GutTest
## LW-148 T3: o evento `RecipeLearned` (docs/events.md; docs/modules/character.md, E10): UMA vez por ator e receita, por INSTRUTOR (`request_learn_recipe`) ou por MARCO (o patamar de `forging` sobe e atinge o `milestone_tier`, dentro do `request_use_skill`, DEPOIS do `SkillImproved`); nunca para a receita conhecida desde o início (a espada) nem para uma recusa. O registro guarda um texto por evento, na ordem em que o barramento os entregou. Contas à mão: no nível 24 o custo do próximo é 58 pontos (10 + 2 × 24) e no 59 é 128; um uso de dificuldade 0 rende o piso de 1 ponto, então 57 e 127 pontos faltam exatamente 1.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const FORGING: String = "forging"
const SWORD: String = "forge_sword"
const LIGHT: String = "forge_armor_light"
const HEAVY: String = "forge_armor_heavy"
const PROFESSIONAL: int = 25
const MASTER: int = 60

var _skills: SkillDefsLoader.LoadResult
var _items: ItemDefsLoader.LoadResult
var _recipes: ForgeRecipeLoader.LoadResult
var _tiers: ForgeTierLoader.LoadResult
var _module: CharacterModule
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
	_build(true)


func after_each() -> void:
	for world: World in _worlds:
		world.teardown()


## Monta o módulo num mundo e num barramento próprios; `with_forge` falso é o módulo de antes da fabricação.
func _build(with_forge: bool) -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	if with_forge:
		_module = CharacterModule.new(terrain.terrain, _skills, _items, CharacterModule.NO_CAPACITY, null, null, _recipes, _tiers)
	else:
		_module = CharacterModule.new(terrain.terrain, _skills, _items)
	var clock: SimClock = SimClock.new()
	_bus = EventBus.new(clock)
	var world: World = World.new(SimContext.new(clock, _bus, WorldRng.new(3), IdGenerator.new()))
	assert_true(world.register_module("character", _module).ok)
	world.setup()
	_worlds.append(world)
	_bus.subscribe("RecipeLearned", _on_recipe_learned)
	_bus.subscribe("SkillImproved", _on_skill_improved)


func _on_recipe_learned(event: SimEvent) -> void:
	var learned: RecipeLearned = event as RecipeLearned
	_log.append("RecipeLearned:%d:%s:%s" % [learned.actor_id, learned.recipe_id, learned.source])


func _on_skill_improved(event: SimEvent) -> void:
	var improved: SkillImproved = event as SkillImproved
	_log.append("SkillImproved:%s:%d>%d" % [improved.skill_id, improved.previous_level, improved.level])


## Entrega os eventos e devolve o que chegou desde a última chamada, na ordem.
func _flush() -> Array[String]:
	_bus.dispatch()
	var arrived: Array[String] = _log.duplicate()
	_log.clear()
	return arrived


func _only_recipes(entries: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for entry: String in entries:
		if entry.begins_with("RecipeLearned"):
			found.append(entry)
	return found


func _spawn() -> int:
	var spawned: SpawnResult = _module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


## Põe a habilidade do ator no nível e nos pontos pedidos pelo caminho do save (exato); o resto do estado fica como está.
func _set_skill(actor_id: int, skill_id: String, level: int, points: int) -> void:
	var save: Dictionary = _module.serialize()
	var characters: Dictionary = save["characters"]
	var entry: Dictionary = characters[str(actor_id)]
	entry["skills"] = {skill_id: {"level": level, "points": points}}
	var loaded: Result = _module.on_load(save)
	assert_true(loaded.ok, loaded.message)


func test_the_instructor_publishes_once_and_a_refusal_publishes_nothing() -> void:
	var actor: int = _spawn()
	assert_false(_module.request_learn_recipe(actor, SWORD).ok)
	assert_false(_module.request_learn_recipe(actor, "forge_nothing").ok)
	assert_eq(_flush(), [] as Array[String], "Recusa não publica.")
	assert_true(_module.request_learn_recipe(actor, LIGHT).ok)
	assert_false(_module.request_learn_recipe(actor, LIGHT).ok)
	assert_eq(_flush(), ["RecipeLearned:%d:%s:instructor" % [actor, LIGHT]] as Array[String], "Uma vez só, com a origem instrutor.")


func test_the_milestone_publishes_after_skill_improved_when_the_tier_rises() -> void:
	var actor: int = _spawn()
	_set_skill(actor, FORGING, PROFESSIONAL - 1, 57)
	assert_eq(_flush(), [] as Array[String], "Carregar o nível não publica.")
	var used: SkillUseResult = _module.request_use_skill(actor, FORGING, 0)
	assert_true(used.leveled_up, "O ponto que faltava sobe do 24 para o 25.")
	assert_eq(_flush(), ["SkillImproved:forging:24>25", "RecipeLearned:%d:%s:milestone" % [actor, LIGHT], "RecipeLearned:%d:forge_smelt_iron:milestone" % actor, "RecipeLearned:%d:forge_pickaxe_iron:milestone" % actor, "RecipeLearned:%d:forge_smelt_steel:milestone" % actor, "RecipeLearned:%d:forge_pickaxe_steel:milestone" % actor, "RecipeLearned:%d:forge_axe_iron:milestone" % actor, "RecipeLearned:%d:forge_axe_steel:milestone" % actor] as Array[String], "O SkillImproved primeiro, depois as receitas, na ordem do arquivo.")
	for _index: int in range(5):
		assert_true(_module.request_use_skill(actor, FORGING, 45).result.ok)
	assert_eq(_only_recipes(_flush()), [] as Array[String], "Mais usos no mesmo patamar não anunciam de novo.")
	_set_skill(actor, FORGING, MASTER - 1, 127)
	assert_true(_module.request_use_skill(actor, FORGING, 0).leveled_up)
	assert_eq(_flush(), ["SkillImproved:forging:59>60", "RecipeLearned:%d:%s:milestone" % [actor, HEAVY]] as Array[String], "O Mestre abre a pesada.")


func test_the_initial_recipe_never_publishes() -> void:
	var actor: int = _spawn()
	for _index: int in range(4):
		assert_true(_module.request_record_forging_use(actor, "item_sword").ok)
	var arrived: Array[String] = _flush()
	assert_gt(arrived.size(), 0, "Os usos subiram o nível (o teste exercitou a subida dentro do Aprendiz).")
	assert_eq(_only_recipes(arrived), [] as Array[String], "A espada vale desde o nível 0: nunca é anunciada.")


func test_the_instructor_first_then_the_milestone_stays_silent_for_that_recipe() -> void:
	var actor: int = _spawn()
	assert_true(_module.request_learn_recipe(actor, LIGHT).ok)
	_flush()
	_set_skill(actor, FORGING, PROFESSIONAL - 1, 57)
	assert_true(_module.request_use_skill(actor, FORGING, 0).leveled_up)
	assert_eq(_flush(), ["SkillImproved:forging:24>25", "RecipeLearned:%d:forge_smelt_iron:milestone" % actor, "RecipeLearned:%d:forge_pickaxe_iron:milestone" % actor, "RecipeLearned:%d:forge_smelt_steel:milestone" % actor, "RecipeLearned:%d:forge_pickaxe_steel:milestone" % actor, "RecipeLearned:%d:forge_axe_iron:milestone" % actor, "RecipeLearned:%d:forge_axe_steel:milestone" % actor] as Array[String], "A leve já foi anunciada pelo instrutor: uma vez por receita (as de ferro, que ninguém ensinou, são anunciadas).")
	_set_skill(actor, FORGING, MASTER - 1, 127)
	assert_true(_module.request_use_skill(actor, FORGING, 0).leveled_up)
	assert_eq(_only_recipes(_flush()), ["RecipeLearned:%d:%s:milestone" % [actor, HEAVY]] as Array[String], "A pesada, que ninguém ensinou, é anunciada.")


func test_a_recipe_known_by_the_milestone_cannot_be_taught_and_stays_silent() -> void:
	var actor: int = _spawn()
	_set_skill(actor, FORGING, PROFESSIONAL, 0)
	assert_eq(_module.request_learn_recipe(actor, LIGHT).code, CharacterModule.CODE_RECIPE_KNOWN)
	assert_eq(_flush(), [] as Array[String])


func test_other_skills_and_a_module_without_recipes_do_not_publish() -> void:
	var actor: int = _spawn()
	_set_skill(actor, "melee", PROFESSIONAL - 1, 57)
	assert_true(_module.request_use_skill(actor, "melee", 0).leveled_up)
	assert_eq(_flush(), ["SkillImproved:melee:24>25"] as Array[String], "Só `forging` abre receitas.")
	_build(false)
	var other: int = _spawn()
	_set_skill(other, FORGING, PROFESSIONAL - 1, 57)
	assert_true(_module.request_use_skill(other, FORGING, 0).leveled_up)
	assert_eq(_flush(), ["SkillImproved:forging:24>25"] as Array[String], "Sem catálogo de receitas não há o que anunciar.")
