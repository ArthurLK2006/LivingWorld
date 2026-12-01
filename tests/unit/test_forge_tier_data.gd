extends GutTest
## LW-148 T1 (docs/fase-5/dados.md, `forge_tiers.json`; docs/modules/economy.md, 18.11): os dados do bônus de qualidade por patamar da `forging` (`data/character/forge_tiers.json`) e o `ForgeTierLoader`. Valores esperados ESCRITOS À MÃO a partir do `dados.md` ([HIP], partida: 0, 25 e 55) e os ids são os patamares da habilidade (constantes de `SkillRule`).
## Dado inválido falha apontando arquivo, item e campo, com tabelas montadas em memória; só o arquivo presente e inválido usa pasta temporária. Que cada patamar mude a faixa de qualidade de TODA receita (a regra 7) é conferido em `test_forge_recipe_data.gd`, que cruza este arquivo com as receitas e com `quality_tiers.json`.

const DATA_DIR: String = "res://data/character"
const TIERS_FILE: String = "forge_tiers.json"
const INVALID_CODE: String = "CHARACTER_DATA_INVALID"
const APPRENTICE: String = SkillRule.TIER_APPRENTICE
const PROFESSIONAL: String = SkillRule.TIER_PROFESSIONAL
const MASTER: String = SkillRule.TIER_MASTER

var _temp_dirs: Array[DirAccess] = []


func after_each() -> void:
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


## As três linhas, do Aprendiz ao Mestre, com os bônus dados.
func _rows(apprentice: int, professional: int, master: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		{"id": APPRENTICE, "quality_bonus": apprentice},
		{"id": PROFESSIONAL, "quality_bonus": professional},
		{"id": MASTER, "quality_bonus": master},
	]
	return rows


func _load(records: Array[Dictionary]) -> ForgeTierLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[ForgeTierLoader.TIERS_TABLE] = records
	return ForgeTierLoader.from_tables(tables, DATA_DIR)


func _expect_failure(label: String, records: Array[Dictionary], fragments: Array[String]) -> void:
	var loaded: ForgeTierLoader.LoadResult = _load(records)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, INVALID_CODE, label)
	assert_true(loaded.tiers.is_empty(), "%s: falha não devolve patamar." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


func _pairs(tiers: Array[ForgeTierDef]) -> Array:
	var pairs: Array = []
	for tier: ForgeTierDef in tiers:
		pairs.append([tier.id, tier.quality_bonus])
	return pairs


func _write_tiers_file(text: String) -> String:
	var dir: DirAccess = DirAccess.create_temp("lw148t1")
	_temp_dirs.append(dir)
	var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(TIERS_FILE), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return dir.get_current_dir()


func test_the_real_file_loads_the_three_tiers_with_the_values_of_the_data_doc() -> void:
	var loaded: ForgeTierLoader.LoadResult = ForgeTierLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(_pairs(loaded.tiers), [["apprentice", 0], ["professional", 25], ["master", 55]], "Partida: 0, 25 e 55, na ordem do arquivo.")
	assert_eq(_pairs(ForgeTierLoader.load_dir().tiers), _pairs(loaded.tiers), "Carregar duas vezes (a segunda pela pasta padrão) dá o mesmo.")


func test_the_tier_ids_are_the_skill_tiers_and_the_bonus_never_decreases() -> void:
	var tiers: Array[ForgeTierDef] = ForgeTierLoader.load_dir(DATA_DIR).tiers
	var tier_ids: Array[String] = []
	var bonus_by_tier: Dictionary[String, int] = {}
	for tier: ForgeTierDef in tiers:
		tier_ids.append(tier.id)
		bonus_by_tier[tier.id] = tier.quality_bonus
	var skill_ids: Array[String] = [APPRENTICE, PROFESSIONAL, MASTER]
	var sorted_ids: Array[String] = [APPRENTICE, PROFESSIONAL, MASTER]
	tier_ids.sort()
	sorted_ids.sort()
	assert_eq(tier_ids, sorted_ids, "Os patamares da forja são os da habilidade (conjuntos iguais, sem faltar nem repetir).")
	assert_eq(tiers.size(), skill_ids.size(), "Uma linha por patamar.")
	var previous_bonus: int = 0
	for tier_id: String in skill_ids:
		assert_true(bonus_by_tier[tier_id] >= previous_bonus, "O bônus de '%s' não decresce do Aprendiz ao Mestre." % tier_id)
		assert_between(bonus_by_tier[tier_id], 0, 99, "O bônus de '%s' vai de 0 a 99." % tier_id)
		previous_bonus = bonus_by_tier[tier_id]


func test_the_in_memory_path_builds_the_tiers_from_their_own_columns() -> void:
	var loaded: ForgeTierLoader.LoadResult = _load(_rows(3, 40, 90))
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(_pairs(loaded.tiers), [["apprentice", 3], ["professional", 40], ["master", 90]], "Cada coluna vai para o seu campo.")
	var shuffled: Array[Dictionary] = _rows(3, 40, 90)
	shuffled.reverse()
	var reordered: ForgeTierLoader.LoadResult = _load(shuffled)
	assert_true(reordered.result.ok, "A ordem das linhas no arquivo não importa para a regra: %s" % reordered.result.message)
	assert_eq(_pairs(reordered.tiers), [["master", 90], ["professional", 40], ["apprentice", 3]], "Os patamares saem na ordem do arquivo.")


func test_a_new_bonus_needs_only_data_and_both_ends_of_the_range_are_accepted() -> void:
	var sets: Array[Array] = [[0, 0, 0], [0, 99, 99], [5, 5, 5], [10, 20, 99], [30, 60, 90]]
	for bonuses: Array in sets:
		var first: int = bonuses[0]
		var second: int = bonuses[1]
		var third: int = bonuses[2]
		var loaded: ForgeTierLoader.LoadResult = _load(_rows(first, second, third))
		assert_true(loaded.result.ok, loaded.result.message)
		assert_eq(_pairs(loaded.tiers), [["apprentice", first], ["professional", second], ["master", third]], "Bônus novos e os extremos 0 e 99 valem; o igual não é decréscimo.")


func test_invalid_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "campo ausente", "row": 1, "erase": "quality_bonus", "expect": ["forge_tiers.json", "item 'professional'", "campo 'quality_bonus'", "obrigatório ausente"]},
		{"label": "tipo errado: texto", "row": 1, "set": {"quality_bonus": "25"}, "expect": ["item 'professional'", "campo 'quality_bonus'", "tipo inválido"]},
		{"label": "tipo errado: decimal", "row": 1, "set": {"quality_bonus": 25.5}, "expect": ["item 'professional'", "campo 'quality_bonus'", "tipo inválido"]},
		{"label": "campo desconhecido", "row": 0, "set": {"extra_column": 1}, "expect": ["item 'apprentice'", "campo 'extra_column'", "campo desconhecido"]},
		{"label": "id fora de snake_case", "row": 2, "set": {"id": "Master"}, "expect": ["item 'Master'", "campo 'id'", "snake_case"]},
		{"label": "bônus negativo", "row": 0, "set": {"quality_bonus": -1}, "expect": ["item 'apprentice'", "campo 'quality_bonus'", "abaixo do mínimo"]},
		{"label": "bônus acima de 99", "row": 2, "set": {"quality_bonus": 100}, "expect": ["item 'master'", "campo 'quality_bonus'", "acima do máximo"]},
		{"label": "patamar que não existe", "row": 2, "set": {"id": "legend"}, "expect": ["item 'legend'", "campo 'id'", "desconhecido", "item 'master'", "falta o patamar 'master'"]},
		{"label": "bônus do Mestre abaixo do Profissional", "row": 2, "set": {"quality_bonus": 20}, "expect": ["item 'master'", "campo 'quality_bonus'", "menor que o do patamar anterior (professional: 25)"]},
		{"label": "bônus do Profissional abaixo do Aprendiz", "row": 0, "set": {"quality_bonus": 30}, "expect": ["item 'professional'", "campo 'quality_bonus'", "menor que o do patamar anterior (apprentice: 30)"]},
	]
	for test_case: Dictionary in cases:
		var rows: Array[Dictionary] = _rows(0, 25, 55)
		var index: int = test_case["row"]
		if test_case.has("erase"):
			rows[index].erase(test_case["erase"])
		else:
			rows[index].merge(test_case["set"], true)
		var fragments: Array[String] = []
		fragments.assign(test_case["expect"])
		_expect_failure(test_case["label"], rows, fragments)


func test_missing_or_repeated_tiers_are_refused() -> void:
	var without_master: Array[Dictionary] = _rows(0, 25, 55)
	without_master.pop_back()
	_expect_failure("patamar faltando", without_master, ["forge_tiers.json", "item 'master'", "campo 'id'", "falta o patamar 'master'"])
	var repeated: Array[Dictionary] = _rows(0, 25, 55)
	repeated.append({"id": APPRENTICE, "quality_bonus": 30})
	_expect_failure("patamar repetido", repeated, ["forge_tiers.json", "item 'apprentice'", "campo 'id'", "id duplicado"])
	var nothing: Array[Dictionary] = []
	_expect_failure("arquivo sem nenhum patamar", nothing, ["falta o patamar 'apprentice'", "falta o patamar 'professional'", "falta o patamar 'master'"])


func test_a_missing_file_is_an_empty_list_and_a_present_invalid_file_fails() -> void:
	var missing: ForgeTierLoader.LoadResult = ForgeTierLoader.load_dir("res://data/character_missing")
	assert_true(missing.result.ok, "O arquivo é opcional: pasta sem ele dá lista vazia e sucesso.")
	assert_true(missing.tiers.is_empty())
	var no_tables: Dictionary[String, Array] = {}
	var without_table: ForgeTierLoader.LoadResult = ForgeTierLoader.from_tables(no_tables, DATA_DIR)
	assert_true(without_table.result.ok and without_table.tiers.is_empty(), "Sem a tabela em memória: lista vazia.")
	var valid: ForgeTierLoader.LoadResult = ForgeTierLoader.load_dir(_write_tiers_file(JSON.stringify(_rows(0, 25, 55))))
	assert_true(valid.result.ok, valid.result.message)
	assert_eq(_pairs(valid.tiers), [["apprentice", 0], ["professional", 25], ["master", 55]], "O mesmo arquivo lido do disco dá os mesmos patamares.")
	var out_of_range: ForgeTierLoader.LoadResult = ForgeTierLoader.load_dir(_write_tiers_file(JSON.stringify(_rows(0, 25, 100))))
	assert_false(out_of_range.result.ok, "Arquivo presente e inválido falha: não vira lista vazia.")
	assert_eq(out_of_range.result.code, INVALID_CODE)
	assert_string_contains(out_of_range.result.message, TIERS_FILE)
	assert_string_contains(out_of_range.result.message, "campo 'quality_bonus'")
	var decreasing: ForgeTierLoader.LoadResult = ForgeTierLoader.load_dir(_write_tiers_file(JSON.stringify(_rows(30, 20, 55))))
	assert_false(decreasing.result.ok, "A regra do conjunto vale também para o arquivo lido do disco.")
	assert_string_contains(decreasing.result.message, "menor que o do patamar anterior")


func test_the_content_checker_and_the_loaders_know_the_tiers_of_the_skill_rule() -> void:
	var checker: GDScript = load("res://tools/check_content_ids.gd")
	var expected: Array = [SkillRule.TIER_APPRENTICE, SkillRule.TIER_PROFESSIONAL, SkillRule.TIER_MASTER]
	assert_eq(Array(checker.get_script_constant_map()["SKILL_TIERS"]), expected, "O verificador de ids de conteúdo cita os mesmos patamares da regra da habilidade, na mesma ordem.")
	assert_eq(Array(ForgeTierLoader.TIER_ORDER), expected, "O leitor dos patamares da forja usa os mesmos patamares da regra da habilidade.")
	assert_eq(Array(ForgeRecipeLoader.MILESTONE_TIERS), expected, "O leitor das receitas usa os mesmos patamares da regra da habilidade.")
