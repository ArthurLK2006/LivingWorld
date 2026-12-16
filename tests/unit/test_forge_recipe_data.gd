extends GutTest
## LW-148 T1 (docs/fase-5/dados.md, `forge_recipes.json` e as regras de validação (1) a (10); docs/modules/economy.md, 18.11): os dados das receitas de fabricação do jogador (`data/character/forge_recipes.json`), o `ForgeRecipeLoader` e o ponto `poi_workshop_a`. Os valores da partida estão ESCRITOS À MÃO a partir do `dados.md` ([HIP]).
## As regras (1), (3) a (10) são CALCULADAS dos arquivos reais (`forge_recipes`, `forge_tiers`, `quality_tiers`, `items`, `goods`, `owner_kinds`, `pois` e `skills`), sem número mágico, por `_violations`, que roda também sobre linhas montadas em memória: receita, bônus de patamar e estação novos só por JSON passam, e cada regra pega a sua violação. Ficam de fora a regra (2) (`forgeable_goods.json`, T2) e a metade da (5) que olha
## `knowledge_types.json` (LW-160a). A posição da oficina é conferida pelas distâncias lidas dos arquivos. Dado inválido falha apontando arquivo, item e campo, com tabelas em memória; só o arquivo presente e inválido usa pasta temporária.
## S3a (contrato 18.14, R15; ligação pedra e bronze): a receita de BEM (`output_good_id` e `output_quantity`) não tem item nem qualidade; por isso as regras (1) um item por receita, (7) faixa de qualidade e (9) peso do item valem SÓ para receita de item, e a receita de bem tem as suas conferências (`_good_recipe_problems`: bens de entrada e de saída em `goods.json`, entrada em `forgeable_goods.json` para o jogador; a estação (5) e a dificuldade (8) seguem valendo para todas).
## A regra (6) deixou de ser "exatamente UMA receita do Aprendiz" (decisão do Maestro, 15/12, só neste ramo isolado): é a LISTA EXATA `APPRENTICE_RECIPES`; entrar ou sair uma receita do Aprendiz por engano falha.

const DATA_DIR: String = "res://data/character"
const ECONOMY_DIR: String = "res://data/economy"
const WORLD_DIR: String = "res://data/world"
const TEXT_FILE: String = "res://data/text/pt_br.json"
const RECIPES_FILE: String = "forge_recipes.json"
const INVALID_CODE: String = "CHARACTER_DATA_INVALID"
const PLAYER_OWNER_KIND: String = "player"
const FORGING_SKILL: String = "forging"
const WORKSHOP_KIND: String = "workshop"
const WORKSHOP_POI: String = "poi_workshop_a"
const MARKET_PLACE: String = "a_market_01"
## Limites da posição da oficina (T1): entre 8 e 30 m do mercado e a mais de 5 m de qualquer lugar e de qualquer decoração.
const WORKSHOP_MIN_FROM_MARKET_M: float = 8.0
const WORKSHOP_MAX_FROM_MARKET_M: float = 30.0
const WORKSHOP_MIN_CLEARANCE_M: float = 5.0
const CM_PER_M: float = 100.0
## Os patamares da habilidade, do mais baixo ao mais alto.
const SKILL_TIERS: Array[String] = [SkillRule.TIER_APPRENTICE, SkillRule.TIER_PROFESSIONAL, SkillRule.TIER_MASTER]
const STRING_COLUMNS: Array[String] = ["item_def_id", "good_id", "station_kind", "milestone_tier", "instructor_occupation_id"]
const INT_COLUMNS: Array[String] = ["quantity", "quality", "duration_minutes", "difficulty", "instructor_price"]
## A partida do `dados.md`, na ordem do arquivo: id, item, bem, quantidade, qualidade, estação, duração, dificuldade, marco, instrutor e preço do instrutor.
const START_ROWS: Array = [
	["forge_sword", "item_sword", "metal", 2, 30, "workshop", 18, 20, "apprentice", "", 0],
	["forge_armor_light", "item_armor_light", "metal", 4, 30, "workshop", 26, 45, "professional", "artisan", 400],
	["forge_armor_heavy", "item_armor_heavy", "metal", 8, 30, "workshop", 38, 70, "master", "artisan", 1200],
]
## As receitas de BEM do piloto (S3a; valores [HIP] do contrato 18.14, seção 4), na ordem do arquivo: id, bem de entrada, quantidade, bem de saída, quantidade de saída, estação, duração, dificuldade, marco, instrutor e preço do instrutor.
const GOOD_ROWS: Array = [
	["forge_smelt_bronze", "ore", 6, "metal", 3, "workshop", 15, 5, "apprentice", "", 0],
	["forge_pickaxe_bronze", "metal", 3, "pickaxe_bronze", 1, "workshop", 20, 15, "apprentice", "", 0],
	["forge_smelt_iron", "iron_ore", 6, "iron_bar", 3, "workshop", 20, 35, "professional", "artisan", 300],
	["forge_pickaxe_iron", "iron_bar", 3, "pickaxe_iron", 1, "workshop", 30, 50, "professional", "artisan", 400],
	["forge_smelt_steel", "iron_bar", 3, "steel_bar", 2, "workshop", 30, 55, "professional", "artisan", 500],
	["forge_pickaxe_steel", "steel_bar", 3, "pickaxe_steel", 1, "workshop", 40, 70, "professional", "artisan", 600],
	["forge_axe_bronze", "metal", 3, "axe_bronze", 1, "workshop", 20, 15, "apprentice", "", 0],
	["forge_axe_iron", "iron_bar", 3, "axe_iron", 1, "workshop", 30, 50, "professional", "artisan", 400],
	["forge_axe_steel", "steel_bar", 3, "axe_steel", 1, "workshop", 40, 70, "professional", "artisan", 600],
]
## A regra (6): as receitas do Aprendiz (as conhecidas no nível 0), em ordem alfabética. A lista é EXATA: uma a mais ou uma a menos quebra a regra. S6b (P59): o machado de bronze é do Aprendiz como a picareta de bronze, então o jogador nasce conhecendo 4 receitas.
const APPRENTICE_RECIPES: Array[String] = ["forge_axe_bronze", "forge_pickaxe_bronze", "forge_smelt_bronze", "forge_sword"]


## O que as regras cruzam com as receitas: bônus por patamar, faixas de qualidade, pesos dos itens e dos bens, saldo inicial do jogador, tipos de ponto de interesse e nível máximo da habilidade.
class RulesContext:
	extends RefCounted

	var bonus_by_tier: Dictionary[String, int] = {}
	var quality_tiers: Array[ItemDef.QualityTier] = []
	var item_weights: Dictionary[String, int] = {}
	var good_weights: Dictionary[String, int] = {}
	var player_balance: int = 0
	var poi_kinds: Array[String] = []
	var skill_max_level: int = 0
	var player_forgeable: Array[String] = []


var _recipes: Array[ForgeRecipeDef] = []
var _context: RulesContext
var _temp_dirs: Array[DirAccess] = []


func before_all() -> void:
	var loaded: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_recipes = loaded.recipes
	_context = _real_context()


func after_each() -> void:
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


# ---------------------------------------------------------------- ajudantes

func _real_context() -> RulesContext:
	var context: RulesContext = RulesContext.new()
	var tiers: ForgeTierLoader.LoadResult = ForgeTierLoader.load_dir(DATA_DIR)
	assert_true(tiers.result.ok, tiers.result.message)
	for tier: ForgeTierDef in tiers.tiers:
		context.bonus_by_tier[tier.id] = tier.quality_bonus
	var items: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir(DATA_DIR)
	assert_true(items.result.ok, items.result.message)
	context.quality_tiers = items.tiers
	for item: ItemDef in items.items:
		context.item_weights[item.id] = item.weight
	var economy: GoodsLoader.LoadResult = GoodsLoader.load_dir(ECONOMY_DIR)
	assert_true(economy.result.ok, economy.result.message)
	for good: GoodDef in economy.goods:
		context.good_weights[good.id] = good.weight
	for kind: OwnerKindDef in economy.kinds:
		if kind.id == PLAYER_OWNER_KIND:
			context.player_balance = kind.initial_balance
	for forgeable: Dictionary in _json_rows(ECONOMY_DIR.path_join("forgeable_goods.json")):
		if str(forgeable["owner_kind_id"]) == PLAYER_OWNER_KIND:
			context.player_forgeable.append(str(forgeable["good_id"]))
	for point: Dictionary in _json_rows(WORLD_DIR.path_join("pois.json")):
		var point_kind: String = str(point["kind"])
		if not context.poi_kinds.has(point_kind):
			context.poi_kinds.append(point_kind)
	var skills: SkillDefsLoader.LoadResult = SkillDefsLoader.load_dir(DATA_DIR)
	assert_true(skills.result.ok, skills.result.message)
	for skill: SkillDef in skills.skills:
		if skill.id == FORGING_SKILL:
			context.skill_max_level = skill.max_level
	return context


## As linhas de um arquivo JSON (uma lista de objetos); outra forma dá lista vazia.
func _json_rows(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))  # Variant: fronteira com o JSON, tipada logo abaixo.
	if typeof(parsed) == TYPE_ARRAY:
		for entry: Variant in parsed:
			if typeof(entry) == TYPE_DICTIONARY:
				rows.append(entry)
	return rows


func _row_with_id(rows: Array[Dictionary], row_id: String) -> Dictionary:
	for row: Dictionary in rows:
		if str(row.get("id", "")) == row_id:
			return row
	return {}


func _distance_m(from_row: Dictionary, to_row: Dictionary) -> float:
	return Vector2(float(from_row["x_cm"]) - float(to_row["x_cm"]), float(from_row["z_cm"]) - float(to_row["z_cm"])).length() / CM_PER_M


func _real_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for recipe: ForgeRecipeDef in _recipes:
		rows.append(recipe.to_record())
	return rows


func _recipes_from(rows: Array[Dictionary]) -> Array[ForgeRecipeDef]:
	var recipes: Array[ForgeRecipeDef] = []
	for row: Dictionary in rows:
		recipes.append(ForgeRecipeDef.new(row))
	return recipes


## Uma receita válida e de valores todos diferentes entre si (cada coluna vai para o seu campo), com marco E instrutor.
func _record() -> Dictionary:
	return {"id": "forge_test", "item_def_id": "item_test", "good_id": "good_test", "quantity": 2, "quality": 31, "station_kind": "station_test", "duration_minutes": 11, "difficulty": 12, "milestone_tier": "professional", "instructor_occupation_id": "occupation_test", "instructor_price": 250}


func _load(records: Array[Dictionary]) -> ForgeRecipeLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[ForgeRecipeLoader.RECIPES_TABLE] = records
	return ForgeRecipeLoader.from_tables(tables, DATA_DIR)


func _expect_failure(label: String, records: Array[Dictionary], fragments: Array[String]) -> void:
	var loaded: ForgeRecipeLoader.LoadResult = _load(records)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, INVALID_CODE, label)
	assert_true(loaded.recipes.is_empty(), "%s: falha não devolve receita." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


func _values_of(recipe: ForgeRecipeDef) -> Array:
	return [recipe.id, recipe.item_def_id, recipe.good_id, recipe.quantity, recipe.quality, recipe.station_kind, recipe.duration_minutes, recipe.difficulty, recipe.milestone_tier, recipe.instructor_occupation_id, recipe.instructor_price]


## As colunas de uma receita de BEM (sem item nem qualidade), na ordem de `GOOD_ROWS`.
func _good_values_of(recipe: ForgeRecipeDef) -> Array:
	return [recipe.id, recipe.good_id, recipe.quantity, recipe.output_good_id, recipe.output_quantity, recipe.station_kind, recipe.duration_minutes, recipe.difficulty, recipe.milestone_tier, recipe.instructor_occupation_id, recipe.instructor_price]


## As conferências próprias da receita de BEM (a de item não passa por aqui): o bem de entrada e o de saída existem em `goods.json` e a entrada consta de `forgeable_goods.json` para o jogador (senão a sessão nunca poderia destruí-la). Devolve os problemas (vazio = nenhum). A estação (5) e a dificuldade (8) são conferidas por `_violations`, para todas as receitas.
func _good_recipe_problems(recipe: ForgeRecipeDef, context: RulesContext) -> Array[String]:
	var problems: Array[String] = []
	if not context.good_weights.has(recipe.good_id):
		problems.append("%s: o bem de entrada '%s' não existe em goods.json" % [recipe.id, recipe.good_id])
	if not context.good_weights.has(recipe.output_good_id):
		problems.append("%s: o bem de saída '%s' não existe em goods.json" % [recipe.id, recipe.output_good_id])
	if not context.player_forgeable.has(recipe.good_id):
		problems.append("%s: o bem de entrada '%s' não está em forgeable_goods.json para o jogador" % [recipe.id, recipe.good_id])
	return problems


func _sorted_rules(violations: Dictionary[int, Array]) -> Array:
	var rules: Array = violations.keys()
	rules.sort()
	return rules


func _assert_no_violation(violations: Dictionary[int, Array], label: String) -> void:
	assert_true(violations.is_empty(), "%s (regra -> receitas): %s" % [label, str(violations)])


func _flag(found: Dictionary[int, Array], rule: int, recipe_id: String) -> void:
	if not found.has(rule):
		found[rule] = []
	found[rule].append(recipe_id)


## Cada regra de validação do `dados.md` (numeradas), calculada sobre as receitas e o contexto. Devolve regra -> ids das receitas que a quebram (só as quebradas); vazio = nenhuma regra quebrada. Id de item ou de bem que não existe NÃO quebra a (9): isso é do `check_content_ids` (o teste das regras reais confere que existem).
func _violations(recipes: Array[ForgeRecipeDef], context: RulesContext) -> Dictionary[int, Array]:
	var found: Dictionary[int, Array] = {}
	var seen_items: Dictionary[String, bool] = {}
	var apprentice_ids: Array[String] = []
	for recipe: ForgeRecipeDef in recipes:
		var is_item_recipe: bool = not recipe.produces_good()  # a receita de bem não tem item nem qualidade: (1), (7) e (9) só valem para a de item
		if is_item_recipe and seen_items.has(recipe.item_def_id):
			_flag(found, 1, recipe.id)  # (1) uma receita por item
		if is_item_recipe:
			seen_items[recipe.item_def_id] = true
		var has_instructor: bool = not recipe.instructor_occupation_id.is_empty()
		if recipe.milestone_tier.is_empty() and not has_instructor:
			_flag(found, 3, recipe.id)  # (3) marco ou instrutor
		var known_tier: bool = recipe.milestone_tier.is_empty() or SKILL_TIERS.has(recipe.milestone_tier)
		if (recipe.instructor_price > 0) != has_instructor or not known_tier:
			_flag(found, 4, recipe.id)  # (4) preço só com instrutor; marco só nos patamares
		if not context.poi_kinds.has(recipe.station_kind):
			_flag(found, 5, recipe.id)  # (5, primeira metade) a estação é um `kind` de pois.json
		if recipe.milestone_tier == SkillRule.TIER_APPRENTICE:
			apprentice_ids.append(recipe.id)
		if is_item_recipe and not _every_tier_changes_the_band(recipe, context):
			_flag(found, 7, recipe.id)  # (7) cada patamar muda a faixa de qualidade
		if recipe.duration_minutes < 1 or recipe.difficulty < 0 or recipe.difficulty > context.skill_max_level:
			_flag(found, 8, recipe.id)  # (8) duração de 1 ou mais; dificuldade de 0 ao nível máximo
		if is_item_recipe and not _weight_is_covered(recipe, context):
			_flag(found, 9, recipe.id)  # (9) o peso da instância cabe no peso do bem destruído
		if has_instructor and recipe.instructor_price <= context.player_balance:
			_flag(found, 10, recipe.id)  # (10) o instrutor custa mais que o saldo inicial do jogador
	apprentice_ids.sort()
	if apprentice_ids != APPRENTICE_RECIPES:  # (6) a LISTA EXATA das receitas do Aprendiz
		var offenders: Array = []
		for entered: String in apprentice_ids:
			if not APPRENTICE_RECIPES.has(entered):
				offenders.append(entered)  # entrou uma por engano
		for left: String in APPRENTICE_RECIPES:
			if not apprentice_ids.has(left):
				offenders.append(left)  # saiu uma por engano
		found[6] = offenders
	return found


## A faixa de `quality` somada ao bônus de CADA patamar (teto 100) difere da faixa do patamar anterior.
func _every_tier_changes_the_band(recipe: ForgeRecipeDef, context: RulesContext) -> bool:
	var previous_band: String = ""
	for tier: String in SKILL_TIERS:
		var quality: int = mini(ItemRule.QUALITY_MAX, recipe.quality + int(context.bonus_by_tier.get(tier, 0)))
		var band: String = ItemRule.tier_of_quality(context.quality_tiers, quality)
		if band == previous_band:
			return false
		previous_band = band
	return true


func _weight_is_covered(recipe: ForgeRecipeDef, context: RulesContext) -> bool:
	if not context.item_weights.has(recipe.item_def_id) or not context.good_weights.has(recipe.good_id):
		return true
	return context.item_weights[recipe.item_def_id] <= recipe.quantity * context.good_weights[recipe.good_id]


# ---------------------------------------------------------------- dados reais

func test_the_real_file_loads_the_item_recipes_and_the_good_recipes_with_their_values() -> void:
	var loaded: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var values: Array = []
	var good_values: Array = []
	for recipe: ForgeRecipeDef in loaded.recipes:
		if recipe.produces_good():
			good_values.append(_good_values_of(recipe))
		else:
			values.append(_values_of(recipe))
	assert_eq(values, START_ROWS, "Partida: espada, armadura leve e armadura pesada, na ordem do arquivo (qualidade base 30, instrutor 400 e 1.200).")
	assert_eq(good_values, GOOD_ROWS, "Piloto (S3a, S5b, S6 e S6b): fundir o minério em barra e fabricar a picareta, de bronze (Aprendiz, sem instrutor), de ferro (Profissional, instrutor artesão por 300 e 400) e de aço (fundir 3 de barra de ferro em 2 de aço e forjar a picareta; Profissional, instrutor artesão por 500 e 600), e forjar o machado de bronze (Aprendiz, 3 de metal), de ferro (3 de barra, instrutor por 400) e de aço (3 de barra de aço, instrutor por 600), na ordem do arquivo (sem item nem qualidade).")
	var again: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir()
	assert_eq(again.recipes.size(), loaded.recipes.size(), "Carregar duas vezes (a segunda pela pasta padrão) dá o mesmo.")


func test_the_real_data_follows_every_rule_of_the_data_doc() -> void:
	assert_false(_recipes.is_empty(), "Há receitas para conferir.")
	assert_false(_context.quality_tiers.is_empty() or _context.poi_kinds.is_empty(), "As faixas de qualidade e os pontos de interesse foram lidos.")
	assert_eq(_context.bonus_by_tier.size(), SKILL_TIERS.size(), "Os três bônus de patamar foram lidos.")
	assert_gt(_context.skill_max_level, 0, "A habilidade `forging` existe em skills.json.")
	assert_gt(_context.player_balance, 0, "O saldo inicial do jogador foi lido de owner_kinds.json.")
	for recipe: ForgeRecipeDef in _recipes:
		if recipe.produces_good():
			assert_eq(_good_recipe_problems(recipe, _context), [] as Array[String], "%s: a receita de bem confere com goods.json e forgeable_goods.json." % recipe.id)
		else:
			assert_true(_context.item_weights.has(recipe.item_def_id), "%s: o item '%s' existe em items.json (a regra 9 não pode passar no vazio)." % [recipe.id, recipe.item_def_id])
		assert_true(_context.good_weights.has(recipe.good_id), "%s: o bem '%s' existe em goods.json." % [recipe.id, recipe.good_id])
	_assert_no_violation(_violations(_recipes, _context), "Nenhuma regra (1), (3) a (10) quebrada nos arquivos reais")


func test_the_real_stations_and_the_apprentice_recipes_come_from_the_files() -> void:
	var apprentice_recipes: Array[String] = []
	for recipe: ForgeRecipeDef in _recipes:
		assert_true(_context.poi_kinds.has(recipe.station_kind), "%s: a estação '%s' é um `kind` de pois.json." % [recipe.id, recipe.station_kind])
		if recipe.milestone_tier == SkillRule.TIER_APPRENTICE:
			apprentice_recipes.append(recipe.id)
	apprentice_recipes.sort()
	assert_eq(apprentice_recipes, APPRENTICE_RECIPES, "A lista EXATA das receitas do Aprendiz: as conhecidas no nível 0 (a espada, as duas do bronze e o machado de bronze, P59).")
	for recipe: ForgeRecipeDef in _recipes:
		if not recipe.instructor_occupation_id.is_empty():
			assert_gt(recipe.instructor_price, _context.player_balance, "%s: o instrutor custa mais que o saldo inicial do jogador." % recipe.id)


# ---------------------------------------------------------------- as regras sobre linhas em memória

func test_each_rule_catches_its_own_violation() -> void:
	var cases: Array[Dictionary] = [
		{"label": "(1) dois itens iguais", "row": 1, "set": {"item_def_id": "item_sword"}, "rules": [1]},
		{"label": "(3) sem marco nem instrutor", "row": 1, "set": {"milestone_tier": "", "instructor_occupation_id": "", "instructor_price": 0}, "rules": [3]},
		{"label": "(4) preço sem instrutor", "row": 0, "set": {"instructor_price": 5}, "rules": [4]},
		{"label": "(4) instrutor sem preço", "row": 1, "set": {"instructor_price": 0}, "rules": [4, 10]},
		{"label": "(4) marco que não é patamar", "row": 2, "set": {"milestone_tier": "legend"}, "rules": [4]},
		{"label": "(5) estação que não é `kind` de pois.json", "row": 0, "set": {"station_kind": "ghost_station"}, "rules": [5]},
		{"label": "(6) uma receita do Aprendiz a mais que a lista", "row": 1, "set": {"milestone_tier": "apprentice"}, "rules": [6]},
		{"label": "(6) uma receita do Aprendiz a menos que a lista", "row": 0, "set": {"milestone_tier": "professional"}, "rules": [6]},
		{"label": "(7) o teto 100 apaga a diferença entre patamares", "row": 0, "set": {"quality": 90}, "rules": [7]},
		{"label": "(8) duração zero", "row": 0, "set": {"duration_minutes": 0}, "rules": [8]},
		{"label": "(8) dificuldade negativa", "row": 0, "set": {"difficulty": -1}, "rules": [8]},
		{"label": "(8) dificuldade acima do nível máximo da habilidade", "row": 0, "set": {"difficulty": _context.skill_max_level + 1}, "rules": [8]},
		{"label": "(9) peso do item acima do peso do bem destruído", "row": 2, "set": {"quantity": 1}, "rules": [9]},
		{"label": "(10) preço igual ao saldo inicial do jogador", "row": 1, "set": {"instructor_price": _context.player_balance}, "rules": [10]},
	]
	for test_case: Dictionary in cases:
		var rows: Array[Dictionary] = _real_rows()
		var index: int = test_case["row"]
		rows[index].merge(test_case["set"], true)
		var violations: Dictionary[int, Array] = _violations(_recipes_from(rows), _context)
		assert_eq(_sorted_rules(violations), test_case["rules"], "%s: só as regras esperadas." % test_case["label"])
		for rule: int in test_case["rules"]:
			if rule != 6 and violations.has(rule):
				assert_true(violations[rule].has(rows[index]["id"]), "%s: aponta a receita '%s'." % [test_case["label"], rows[index]["id"]])


func test_the_good_recipe_checks_catch_their_own_violation() -> void:
	var cases: Array[Dictionary] = [
		{"label": "bem de entrada que não existe", "id": "forge_smelt_bronze", "set": {"good_id": "ghost_good"}, "expect": ["o bem de entrada 'ghost_good' não existe em goods.json", "não está em forgeable_goods.json para o jogador"]},
		{"label": "bem de saída que não existe", "id": "forge_smelt_bronze", "set": {"output_good_id": "ghost_good"}, "expect": ["o bem de saída 'ghost_good' não existe em goods.json"]},
		{"label": "entrada que o jogador não forja", "id": "forge_pickaxe_bronze", "set": {"good_id": "wood"}, "expect": ["o bem de entrada 'wood' não está em forgeable_goods.json para o jogador"]},
	]
	for test_case: Dictionary in cases:
		var rows: Array[Dictionary] = _real_rows()
		var row: Dictionary = _row_with_id(rows, test_case["id"])
		assert_false(row.is_empty(), "%s: a receita '%s' existe no arquivo real." % [test_case["label"], test_case["id"]])
		row.merge(test_case["set"], true)
		var text: String = "\n".join(_good_recipe_problems(ForgeRecipeDef.new(row), _context))
		for fragment: String in test_case["expect"]:
			assert_string_contains(text, fragment, "%s: o problema deveria citar '%s'." % [test_case["label"], fragment])


func test_rule_7_follows_the_tier_bonus_and_the_quality_bands_of_the_files() -> void:
	var context: RulesContext = _real_context()
	context.bonus_by_tier[SkillRule.TIER_PROFESSIONAL] = 5
	var violations: Dictionary[int, Array] = _violations(_recipes, context)
	assert_eq(_sorted_rules(violations), [7], "Um bônus pequeno demais deixa o patamar na mesma faixa.")
	assert_eq(violations[7], ["forge_sword", "forge_armor_light", "forge_armor_heavy"], "O bônus vale para TODO patamar: toda receita quebra a regra.")
	var coarse: RulesContext = _real_context()
	var only_common: Array[ItemDef.QualityTier] = []
	only_common.append(coarse.quality_tiers[0])
	coarse.quality_tiers = only_common
	assert_eq(_sorted_rules(_violations(_recipes, coarse)), [7], "Com uma só faixa de qualidade nenhum patamar muda a faixa.")


func test_a_new_recipe_a_new_tier_bonus_and_a_new_station_need_only_data() -> void:
	var rows: Array[Dictionary] = _real_rows()
	rows.append({"id": "forge_dagger", "item_def_id": "item_dagger", "good_id": "metal", "quantity": 2, "quality": 20, "station_kind": "smithy", "duration_minutes": 15, "difficulty": 10, "milestone_tier": "", "instructor_occupation_id": "artisan", "instructor_price": 150})
	var loaded: ForgeRecipeLoader.LoadResult = _load(rows)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.recipes.size(), START_ROWS.size() + GOOD_ROWS.size() + 1, "Uma receita a mais (além das de item e de bem do arquivo) entra só por dado.")
	var tier_tables: Dictionary[String, Array] = {}
	var tier_rows: Array[Dictionary] = [
		{"id": SkillRule.TIER_APPRENTICE, "quality_bonus": 0},
		{"id": SkillRule.TIER_PROFESSIONAL, "quality_bonus": 30},
		{"id": SkillRule.TIER_MASTER, "quality_bonus": 60},
	]
	tier_tables[ForgeTierLoader.TIERS_TABLE] = tier_rows
	var tiers: ForgeTierLoader.LoadResult = ForgeTierLoader.from_tables(tier_tables, DATA_DIR)
	assert_true(tiers.result.ok, tiers.result.message)
	var context: RulesContext = _real_context()
	context.bonus_by_tier.clear()
	for tier: ForgeTierDef in tiers.tiers:
		context.bonus_by_tier[tier.id] = tier.quality_bonus
	context.item_weights["item_dagger"] = 2
	context.poi_kinds.append("smithy")
	_assert_no_violation(_violations(loaded.recipes, context), "Receita, bônus de patamar e estação novos passam em todas as regras só com dados")
	context.poi_kinds.erase("smithy")
	assert_eq(_sorted_rules(_violations(loaded.recipes, context)), [5], "Sem a estação nova em pois.json a regra (5) pega só a receita nova.")


# ---------------------------------------------------------------- o carregador

func test_each_column_goes_to_its_own_field() -> void:
	var loaded: ForgeRecipeLoader.LoadResult = _load([_record()])
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.recipes[0].to_record(), _record(), "Cada coluna vai para o seu campo.")
	assert_eq(_values_of(loaded.recipes[0]), ["forge_test", "item_test", "good_test", 2, 31, "station_test", 11, 12, "professional", "occupation_test", 250])


func test_both_ends_of_every_range_are_accepted() -> void:
	var ends: Array[Dictionary] = [
		{"quantity": 1}, {"quantity": ForgeRecipeLoader.MAX_NUMBER},
		{"quality": 1}, {"quality": 100},
		{"duration_minutes": 1}, {"duration_minutes": ForgeRecipeLoader.MAX_NUMBER},
		{"difficulty": 0}, {"difficulty": 100},
		{"instructor_price": 1}, {"instructor_price": ForgeRecipeLoader.MAX_NUMBER},
		{"milestone_tier": "apprentice"}, {"milestone_tier": "master"},
		{"milestone_tier": ""},
		{"instructor_occupation_id": "", "instructor_price": 0},
	]
	for end: Dictionary in ends:
		var row: Dictionary = _record()
		row.merge(end, true)
		var records: Array[Dictionary] = [row]
		var loaded: ForgeRecipeLoader.LoadResult = _load(records)
		assert_true(loaded.result.ok, "Extremo %s: %s" % [str(end), loaded.result.message])
		if loaded.result.ok:
			assert_eq(loaded.recipes[0].to_record(), row, "Extremo %s: a linha volta igual." % str(end))


func test_invalid_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "campo desconhecido", "set": {"extra_column": 1}, "expect": ["forge_recipes.json", "item 'forge_test'", "campo 'extra_column'", "campo desconhecido"]},
		{"label": "id fora de snake_case", "set": {"id": "Forge_Test"}, "expect": ["item 'Forge_Test'", "campo 'id'", "snake_case"]},
		{"label": "id sem o prefixo forge_", "set": {"id": "sword"}, "expect": ["item 'sword'", "campo 'id'", "forge_"]},
		{"label": "id só com o prefixo", "set": {"id": "forge_"}, "expect": ["item 'forge_'", "campo 'id'", "forge_<item>"]},
		{"label": "quantidade zero", "set": {"quantity": 0}, "expect": ["item 'forge_test'", "campo 'quantity'", "abaixo do mínimo"]},
		{"label": "qualidade zero", "set": {"quality": 0}, "expect": ["item 'forge_test'", "campo 'quality'", "abaixo do mínimo"]},
		{"label": "qualidade acima de 100", "set": {"quality": 101}, "expect": ["item 'forge_test'", "campo 'quality'", "acima do máximo"]},
		{"label": "duração zero", "set": {"duration_minutes": 0}, "expect": ["item 'forge_test'", "campo 'duration_minutes'", "abaixo do mínimo"]},
		{"label": "dificuldade negativa", "set": {"difficulty": -1}, "expect": ["item 'forge_test'", "campo 'difficulty'", "abaixo do mínimo"]},
		{"label": "dificuldade acima de 100", "set": {"difficulty": 101}, "expect": ["item 'forge_test'", "campo 'difficulty'", "acima do máximo"]},
		{"label": "preço negativo", "set": {"instructor_price": -1}, "expect": ["item 'forge_test'", "campo 'instructor_price'", "abaixo do mínimo"]},
		{"label": "preço acima do teto", "set": {"instructor_price": ForgeRecipeLoader.MAX_NUMBER + 1}, "expect": ["item 'forge_test'", "campo 'instructor_price'", "acima do máximo"]},
		{"label": "item vazio", "set": {"item_def_id": ""}, "expect": ["item 'forge_test'", "campo 'item_def_id'", "vazio"]},
		{"label": "bem vazio", "set": {"good_id": ""}, "expect": ["item 'forge_test'", "campo 'good_id'", "vazio"]},
		{"label": "estação vazia", "set": {"station_kind": ""}, "expect": ["item 'forge_test'", "campo 'station_kind'", "vazio"]},
		{"label": "marco que não é patamar", "set": {"milestone_tier": "legend"}, "expect": ["item 'forge_test'", "campo 'milestone_tier'", "legend"]},
		{"label": "sem marco nem instrutor", "set": {"milestone_tier": "", "instructor_occupation_id": "", "instructor_price": 0}, "expect": ["item 'forge_test'", "campo 'milestone_tier'", "nunca seria aprendida"]},
		{"label": "preço sem instrutor", "set": {"instructor_occupation_id": "", "instructor_price": 50}, "expect": ["item 'forge_test'", "campo 'instructor_price'", "sem instrutor"]},
		{"label": "instrutor sem preço", "set": {"instructor_price": 0}, "expect": ["item 'forge_test'", "campo 'instructor_price'", "maior que 0"]},
	]
	for test_case: Dictionary in cases:
		var row: Dictionary = _record()
		row.merge(test_case["set"], true)
		var records: Array[Dictionary] = [row]
		var fragments: Array[String] = []
		fragments.assign(test_case["expect"])
		_expect_failure(test_case["label"], records, fragments)
	for column: String in STRING_COLUMNS + INT_COLUMNS:
		var absent: Dictionary = _record()
		absent.erase(column)
		var absent_records: Array[Dictionary] = [absent]
		_expect_failure("coluna '%s' ausente" % column, absent_records, ["forge_recipes.json", "item 'forge_test'", "campo '%s'" % column, "obrigatório ausente"])
		var wrong: Dictionary = _record()
		var wrong_value: Variant = "texto"
		if STRING_COLUMNS.has(column):
			wrong_value = 5
		wrong[column] = wrong_value
		var wrong_records: Array[Dictionary] = [wrong]
		_expect_failure("coluna '%s' com tipo errado" % column, wrong_records, ["item 'forge_test'", "campo '%s'" % column, "tipo inválido"])
	var twice: Array[Dictionary] = [_record(), _record()]
	_expect_failure("id repetido", twice, ["forge_recipes.json", "item 'forge_test'", "campo 'id'", "id duplicado"])


func test_a_missing_file_is_an_empty_list_and_a_present_invalid_file_fails() -> void:
	var missing: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir("res://data/character_missing")
	assert_true(missing.result.ok, "O arquivo é opcional: pasta sem ele dá lista vazia e sucesso.")
	assert_true(missing.recipes.is_empty())
	var no_tables: Dictionary[String, Array] = {}
	var without_table: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.from_tables(no_tables, DATA_DIR)
	assert_true(without_table.result.ok and without_table.recipes.is_empty(), "Sem a tabela em memória: lista vazia.")
	var valid: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir(_write_recipes_file(_record()))
	assert_true(valid.result.ok, valid.result.message)
	assert_eq(valid.recipes[0].to_record(), _record(), "O mesmo arquivo lido do disco dá a mesma receita.")
	var stranded: Dictionary = _record()
	stranded.merge({"milestone_tier": "", "instructor_occupation_id": "", "instructor_price": 0}, true)
	var invalid: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.load_dir(_write_recipes_file(stranded))
	assert_false(invalid.result.ok, "Arquivo presente e inválido falha: não vira lista vazia (a regra de uma linha vale no disco).")
	assert_eq(invalid.result.code, INVALID_CODE)
	assert_string_contains(invalid.result.message, RECIPES_FILE)
	assert_string_contains(invalid.result.message, "campo 'milestone_tier'")


func _write_recipes_file(row: Dictionary) -> String:
	var dir: DirAccess = DirAccess.create_temp("lw148t1")
	_temp_dirs.append(dir)
	var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(RECIPES_FILE), FileAccess.WRITE)
	file.store_string(JSON.stringify([row]))
	file.close()
	return dir.get_current_dir()


# ---------------------------------------------------------------- o ponto da oficina

func test_the_workshop_point_exists_with_its_kind_and_text_inside_the_map() -> void:
	var terrain_loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain_loaded.result.ok, terrain_loaded.result.message)
	var points: PointOfInterestLoader.LoadResult = PointOfInterestLoader.load_dir(WORLD_DIR, terrain_loaded.terrain)
	assert_true(points.result.ok, "Todo ponto de pois.json está dentro do mapa: %s" % points.result.message)
	var workshop: PointOfInterest = null
	for point: PointOfInterest in points.points:
		if point.id == WORKSHOP_POI:
			workshop = point
	assert_not_null(workshop, "O ponto '%s' existe em pois.json." % WORKSHOP_POI)
	if workshop == null:
		return
	assert_eq(workshop.kind, WORKSHOP_KIND, "A oficina é do tipo `workshop`.")
	assert_eq(workshop.text_key, "poi.%s" % WORKSHOP_POI)
	var texts: Dictionary = {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEXT_FILE))  # Variant: fronteira com o JSON, tipada logo abaixo.
	if typeof(parsed) == TYPE_DICTIONARY:
		texts = parsed
	assert_false(str(texts.get(workshop.text_key, "")).strip_edges().is_empty(), "A chave '%s' tem texto em pt_br.json." % workshop.text_key)


func test_the_workshop_is_near_the_market_but_out_of_reach_of_it_and_free_of_places_and_decorations() -> void:
	var pois: Array[Dictionary] = _json_rows(WORLD_DIR.path_join("pois.json"))
	var places: Array[Dictionary] = _json_rows(WORLD_DIR.path_join("places.json"))
	var workshop: Dictionary = _row_with_id(pois, WORKSHOP_POI)
	var market: Dictionary = _row_with_id(places, MARKET_PLACE)
	assert_false(workshop.is_empty() or market.is_empty(), "A oficina e o mercado existem nos arquivos.")
	if workshop.is_empty() or market.is_empty():
		return
	var from_market_m: float = _distance_m(workshop, market)
	assert_between(from_market_m, WORKSHOP_MIN_FROM_MARKET_M, WORKSHOP_MAX_FROM_MARKET_M, "A oficina fica a %s m do mercado." % str(from_market_m))
	assert_gt(from_market_m, 2.0 * InteractionService.INTERACT_REACH_M, "Nenhuma posição alcança o mercado e a oficina ao mesmo tempo (dois alcances de interação).")
	var nearest_place_m: float = INF
	for place: Dictionary in places:
		nearest_place_m = minf(nearest_place_m, _distance_m(workshop, place))
	assert_gt(nearest_place_m, WORKSHOP_MIN_CLEARANCE_M, "A oficina fica a mais de %s m de qualquer lugar (o mais próximo: %s m)." % [str(WORKSHOP_MIN_CLEARANCE_M), str(nearest_place_m)])
	var decorations: Array[Dictionary] = _json_rows(WORLD_DIR.path_join("decorations.json"))
	assert_false(decorations.is_empty(), "Há decorações para conferir.")
	var nearest_decoration_m: float = INF
	for decoration: Dictionary in decorations:
		nearest_decoration_m = minf(nearest_decoration_m, _distance_m(workshop, decoration))
	assert_gt(nearest_decoration_m, WORKSHOP_MIN_CLEARANCE_M, "A oficina fica a mais de %s m de qualquer decoração (a mais próxima: %s m)." % [str(WORKSHOP_MIN_CLEARANCE_M), str(nearest_decoration_m)])
	for other: Dictionary in pois:
		if str(other["id"]) != WORKSHOP_POI:
			assert_gt(_distance_m(workshop, other), 2.0 * InteractionService.INTERACT_REACH_M, "Nenhuma posição alcança a oficina e o ponto '%s' ao mesmo tempo." % str(other["id"]))
