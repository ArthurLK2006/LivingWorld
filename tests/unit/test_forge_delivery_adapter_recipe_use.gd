extends GutTest
## E3-1 / S2b (contrato 18.14, R17; docs/modules/app.md, A7): os DOIS métodos novos do `ForgeDeliveryAdapter`, do caminho "saída em bem", chamando SEM regra de jogo os comandos públicos do `character` REAL: `can_record_recipe_use` (só confere, repassa o `peek_can_record_recipe_use` como veio) e `record_recipe_use` (UM uso de `forging` com a dificuldade da receita, pelo `request_record_recipe_use`). `tests/unit/test_forge_delivery_adapter.gd` cobre os quatro do item e não muda: este arquivo é o par dele para os dois novos.
## Prova: UM comando do `character` por chamada, com o `owner_id` como `actor_id` (o espião); a conferência não escreve; as recusas voltam sem reescrever; sem personagem os dois falham limpo (`FORGE_ADAPTER_NO_CHARACTER`); resposta nula do `character` vira falha (`FORGE_ADAPTER_NO_ANSWER`), nunca nulo; a porta base recusa os dois. As receitas de bem vêm de `ForgeRecipeLoader.from_tables`, somadas às três reais (os dados reais não mudam).

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const FORGING: String = "forging"
const SWORD_RECIPE: String = "forge_sword"
const INGOT: String = "forge_ingot"
const OWNER_UNKNOWN: int = 987654
## O peso dos bens DEPOIS da conclusão nos testes de conferência, e a capacidade de carga do módulo (o `weight_capacity` do tipo `player`).
const GOODS: int = 5
const CAPACITY: int = 60
## O que a dificuldade 20 rende contra o nível 0 (as contas à mão de `test_forge_goods_recipe_use.gd`): 24 pontos pagam os níveis 0 e 1 (10 + 12) e deixam o nível 2 com 2 pontos.
const AFTER_ONE_USE: Array[int] = [2, 2]

var _skills: SkillDefsLoader.LoadResult
var _items: ItemDefsLoader.LoadResult
var _tiers: ForgeTierLoader.LoadResult
var _recipes: ForgeRecipeLoader.LoadResult
var _spy: SpyCharacter
var _adapter: ForgeDeliveryAdapter
var _world: World


## O `character` REAL que ANOTA cada comando chamado de FORA (o nome, o `actor_id` e os outros argumentos) e delega ao comando de verdade: prova que cada método do adaptador chama UM comando, uma vez, com o `owner_id` como `actor_id`. Uma chamada de DENTRO do próprio `character` (o `request_record_recipe_use` chama o `request_use_skill`) não conta: só vale a mais externa.
class SpyCharacter:
	extends CharacterModule

	var calls: Array = []
	var _depth: int = 0

	func _init(terrain: TerrainData, skills: SkillDefsLoader.LoadResult, items: ItemDefsLoader.LoadResult, capacity: int, recipes: ForgeRecipeLoader.LoadResult, tiers: ForgeTierLoader.LoadResult) -> void:
		super(terrain, skills, items, capacity, null, null, recipes, tiers)

	func _note(entry: Array) -> void:
		if _depth == 0:
			calls.append(entry)
		_depth += 1

	func peek_can_record_recipe_use(actor_id: int, recipe_id: String, goods_weight_after: int) -> Result:
		_note(["peek_can_record_recipe_use", actor_id, recipe_id, goods_weight_after])
		var answer: Result = super(actor_id, recipe_id, goods_weight_after)
		_depth -= 1
		return answer

	func request_record_recipe_use(actor_id: int, recipe_id: String) -> Result:
		_note(["request_record_recipe_use", actor_id, recipe_id])
		var answer: Result = super(actor_id, recipe_id)
		_depth -= 1
		return answer

	func request_use_skill(actor_id: int, skill_id: String, difficulty: int) -> SkillUseResult:
		_note(["request_use_skill", actor_id, skill_id, difficulty])
		var answer: SkillUseResult = super(actor_id, skill_id, difficulty)
		_depth -= 1
		return answer


## O `character` com os dois comandos novos devolvendo NULO (um erro de execução dentro dele devolveria isso).
class SilentCharacter:
	extends CharacterModule

	func _init() -> void:
		super(null)

	func peek_can_record_recipe_use(_actor_id: int, _recipe_id: String, _goods_weight_after: int) -> Result:
		return null

	func request_record_recipe_use(_actor_id: int, _recipe_id: String) -> Result:
		return null


func before_each() -> void:
	_skills = SkillDefsLoader.load_dir(DATA_DIR)
	_items = ItemDefsLoader.load_dir(DATA_DIR)
	_tiers = ForgeTierLoader.load_dir(DATA_DIR)
	assert_true(_skills.result.ok and _items.result.ok and _tiers.result.ok, "Os dados reais carregam.")
	_recipes = _recipes_with_goods()
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	_spy = SpyCharacter.new(terrain.terrain, _skills, _items, CAPACITY, _recipes, _tiers)
	var clock: SimClock = SimClock.new()
	var bus: EventBus = EventBus.new(clock)
	_world = World.new(SimContext.new(clock, bus, WorldRng.new(3), IdGenerator.new()))
	assert_true(_world.register_module("character", _spy).ok)
	_world.setup()
	_adapter = ForgeDeliveryAdapter.new(_spy)


func after_each() -> void:
	_world.teardown()


## As três receitas reais (de item) mais UMA de bem (minério em metal, dificuldade 20), nesta ordem.
func _recipes_with_goods() -> ForgeRecipeLoader.LoadResult:
	var real: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir(DATA_DIR)
	assert_true(real.result.ok, real.result.message)
	var rows: Array[Dictionary] = []
	for recipe: ForgeRecipeDef in real.recipes:
		rows.append(recipe.to_record())
	rows.append({"id": INGOT, "good_id": "ore", "quantity": 2, "output_good_id": "metal", "output_quantity": 1, "station_kind": "workshop", "duration_minutes": 9, "difficulty": 20, "milestone_tier": "apprentice", "instructor_occupation_id": "", "instructor_price": 0})
	var tables: Dictionary[String, Array] = {}
	tables[ForgeRecipeLoader.RECIPES_TABLE] = rows
	var loaded: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.from_tables(tables, DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded


func _spawn() -> int:
	var spawned: SpawnResult = _spy.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	_spy.calls.clear()
	return spawned.actor_id


func _level_and_points(actor_id: int) -> Array[int]:
	var skill: SkillQuery = _spy.peek_skill(actor_id, FORGING)
	return [skill.level, skill.points]


## `[nível, pontos]` de `forging` depois de `uses` usos da receita de bem (a conta da `SkillRule`, a mesma do jogo).
func _expected_after(uses: int) -> Array[int]:
	var forging: SkillDef = null
	for def: SkillDef in _skills.skills:
		if def.id == FORGING:
			forging = def
	var level: int = 0
	var points: int = 0
	for _use: int in uses:
		var outcome: SkillRule.Outcome = SkillRule.apply_use(forging, level, points, 20)
		level = outcome.level
		points = outcome.points
	return [level, points]


func test_the_check_delegates_one_command_with_the_owner_as_actor_and_does_not_write() -> void:
	var actor: int = _spawn()
	var before: Dictionary = _spy.serialize()
	var hash_before: String = _world.state_hash()
	var checked: Result = _adapter.can_record_recipe_use(actor, INGOT, GOODS)
	assert_true(checked.ok, checked.message)
	assert_eq(_spy.calls, [["peek_can_record_recipe_use", actor, INGOT, GOODS]], "UM comando do `character`, com o dono como ator e os argumentos como vieram.")
	assert_eq(_spy.serialize(), before, "Conferir não escreve.")
	assert_eq(_world.state_hash(), hash_before, "O hash do mundo fica igual.")
	assert_eq(_level_and_points(actor), [0, 0] as Array[int], "Nenhum uso foi registrado.")
	assert_true(_adapter.can_record_recipe_use(actor, INGOT, CAPACITY).ok, "O limite exato da capacidade passa.")


func test_the_check_passes_the_refusals_of_the_character_as_they_came() -> void:
	var actor: int = _spawn()
	var before: Dictionary = _spy.serialize()
	var cases: Array = [
		["ator desconhecido", OWNER_UNKNOWN, INGOT, GOODS, CharacterModule.CODE_UNKNOWN_ACTOR],
		["receita desconhecida", actor, "forge_nothing", GOODS, CharacterModule.CODE_RECIPE_UNKNOWN],
		["receita de item", actor, SWORD_RECIPE, GOODS, CharacterModule.CODE_RECIPE_NO_GOOD_OUTPUT],
		["peso dos bens acima da capacidade", actor, INGOT, CAPACITY + 1, CharacterModule.CODE_TOO_HEAVY],
	]
	for entry: Array in cases:
		var direct: Result = _spy.peek_can_record_recipe_use(entry[1], entry[2], entry[3])
		var through: Result = _adapter.can_record_recipe_use(entry[1], entry[2], entry[3])
		assert_eq(through.code, entry[4], str(entry[0]))
		assert_eq([through.ok, through.code, through.message], [direct.ok, direct.code, direct.message], "A mesma recusa, sem reescrever: %s" % str(entry[0]))
	assert_eq(_spy.serialize(), before, "Nenhuma recusa escreveu.")


func test_record_recipe_use_delegates_one_command_and_registers_one_use() -> void:
	var actor: int = _spawn()
	var recorded: Result = _adapter.record_recipe_use(actor, INGOT)
	assert_true(recorded.ok, recorded.message)
	assert_eq(_spy.calls, [["request_record_recipe_use", actor, INGOT]], "UM comando do `character`; o `request_use_skill` de dentro dele não conta.")
	assert_eq(_level_and_points(actor), AFTER_ONE_USE, "UM uso de `forging` com a dificuldade da receita (20).")
	assert_eq(_level_and_points(actor), _expected_after(1), "É a conta da `SkillRule`.")
	assert_true(_adapter.record_recipe_use(actor, INGOT).ok, "Outro uso.")
	assert_eq(_level_and_points(actor), _expected_after(2), "DOIS usos: a conta continua certa.")


func test_record_recipe_use_passes_the_refusals_and_registers_nothing() -> void:
	var actor: int = _spawn()
	var before: Dictionary = _spy.serialize()
	var cases: Array = [
		["ator desconhecido", OWNER_UNKNOWN, INGOT, CharacterModule.CODE_UNKNOWN_ACTOR],
		["receita desconhecida", actor, "forge_nothing", CharacterModule.CODE_RECIPE_UNKNOWN],
		["receita de item", actor, SWORD_RECIPE, CharacterModule.CODE_RECIPE_NO_GOOD_OUTPUT],
	]
	for entry: Array in cases:
		var direct: Result = _spy.request_record_recipe_use(entry[1], entry[2])
		var through: Result = _adapter.record_recipe_use(entry[1], entry[2])
		assert_eq(through.code, entry[3], str(entry[0]))
		assert_eq([through.ok, through.code, through.message], [direct.ok, direct.code, direct.message], "A mesma recusa, sem reescrever: %s" % str(entry[0]))
	assert_eq(_spy.serialize(), before, "Nenhuma recusa escreveu.")
	assert_eq(_level_and_points(actor), [0, 0] as Array[int], "Nenhum uso foi registrado.")


func test_without_a_character_both_methods_fail_clean() -> void:
	var empty: ForgeDeliveryAdapter = ForgeDeliveryAdapter.new(null)
	var checked: Result = empty.can_record_recipe_use(1, INGOT, GOODS)
	assert_false(checked.ok)
	assert_eq(checked.code, ForgeDeliveryAdapter.CODE_NO_CHARACTER, "Sem personagem o `can_record_recipe_use` falha limpo.")
	var recorded: Result = empty.record_recipe_use(1, INGOT)
	assert_false(recorded.ok)
	assert_eq(recorded.code, ForgeDeliveryAdapter.CODE_NO_CHARACTER, "E o `record_recipe_use` também.")


func test_a_null_answer_of_the_character_is_a_failure_never_null() -> void:
	var silent: ForgeDeliveryAdapter = ForgeDeliveryAdapter.new(SilentCharacter.new())
	var checked: Result = silent.can_record_recipe_use(1, INGOT, GOODS)
	assert_not_null(checked, "Nunca nulo.")
	assert_eq(checked.code, ForgeDeliveryAdapter.CODE_NO_ANSWER, "Resposta nula do `character` vira falha na conferência.")
	var recorded: Result = silent.record_recipe_use(1, INGOT)
	assert_not_null(recorded, "Nunca nulo.")
	assert_eq(recorded.code, ForgeDeliveryAdapter.CODE_NO_ANSWER, "E no registro do uso.")


func test_the_base_port_refuses_both_methods() -> void:
	var base: ForgeDeliveryPort = ForgeDeliveryPort.new()
	assert_eq(base.can_record_recipe_use(1, INGOT, GOODS).code, EconomyCodes.NO_DELIVERY, "A porta base não confere nada.")
	assert_eq(base.record_recipe_use(1, INGOT).code, EconomyCodes.NO_DELIVERY, "Nem registra o uso.")
