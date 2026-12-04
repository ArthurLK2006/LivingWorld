extends GutTest
## LW-147a: data/character/skills.json e character_params.json, lidos e validados pelo `SkillDefsLoader` (docs/fase-5/dados.md, seção 2). Os arquivos reais trazem as seis habilidades [HIP] (as quatro de partida, a `gathering`, da coleta, LW-160d1, e a `forging`, da forja, LW-148 T1); dado inválido falha apontando arquivo, item e campo, com tabelas montadas em memória (nada é gravado em disco).

const DATA_DIR: String = "res://data/character"
const COLUMNS: Array[String] = ["name_key", "max_level", "cost_base", "cost_step", "gain_base", "harder_bonus_pct", "easier_penalty_pct", "min_gain", "professional_level", "master_level"]


## Um valor DIFERENTE por coluna: se duas colunas se trocarem no carregador, a conferência pega.
func _skill(skill_id: String = "melee") -> Dictionary:
	return {"id": skill_id, "name_key": "skill.%s.name" % skill_id, "max_level": 90, "cost_base": 11, "cost_step": 3, "gain_base": 5, "harder_bonus_pct": 26, "easier_penalty_pct": 21, "min_gain": 2, "professional_level": 20, "master_level": 55}


func _params(level: int = 0) -> Dictionary:
	return {"id": "character", "starting_skill_level": level}


func _load(skills: Array[Dictionary], params: Array[Dictionary]) -> SkillDefsLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[SkillDefsLoader.SKILLS_TABLE] = skills
	tables[SkillDefsLoader.PARAMS_TABLE] = params
	return SkillDefsLoader.from_tables(tables, DATA_DIR)


func _expect_failure(label: String, loaded: SkillDefsLoader.LoadResult, fragments: Array[String]) -> void:
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, "CHARACTER_DATA_INVALID", label)
	assert_true(loaded.skills.is_empty(), "%s: falha não devolve habilidades." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


func test_the_real_files_load_the_six_skills() -> void:
	var loaded: SkillDefsLoader.LoadResult = SkillDefsLoader.load_dir()
	assert_true(loaded.result.ok, loaded.result.message)
	var ids: Array[String] = []
	for def: SkillDef in loaded.skills:
		ids.append(def.id)
		assert_eq(def.name_key, "skill.%s.name" % def.id)
		assert_eq([def.max_level, def.cost_base, def.cost_step, def.gain_base, def.harder_bonus_pct, def.easier_penalty_pct, def.min_gain, def.professional_level, def.master_level], [100, 10, 2, 4, 25, 20, 1, 25, 60], "%s: os valores de partida [HIP] (patamares em 25 e 60)." % def.id)
	var expected_ids: Array[String] = ["melee", "bow", "stealth", "trade", "gathering", "forging"]
	assert_eq(ids, expected_ids, "As seis habilidades (as quatro de partida, a `gathering`, da coleta, e a `forging`, da forja), na ordem do arquivo.")
	assert_eq(loaded.starting_level, 0, "O mesmo nível inicial para toda habilidade, o mais baixo.")


func test_each_column_goes_to_its_own_field_and_a_new_skill_needs_only_data() -> void:
	var loaded: SkillDefsLoader.LoadResult = _load([_skill("melee"), _skill("gathering")], [_params(7)])
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.skills.size(), 2, "Uma habilidade nova (a quinta) entra só por dado.")
	assert_eq(loaded.skills[0].to_record(), _skill("melee"), "Cada coluna vai para o seu campo.")
	assert_eq(loaded.skills[1].id, "gathering")
	assert_eq(loaded.starting_level, 7)


func test_the_rows_written_and_read_again_give_the_same_objects_every_time() -> void:
	var first: SkillDefsLoader.LoadResult = SkillDefsLoader.load_dir()
	var records: Array[Dictionary] = []
	for def: SkillDef in first.skills:
		records.append(def.to_record())
	var parsed: Variant = JSON.parse_string(JSON.stringify(records))  # Variant: fronteira com o JSON, tipada logo abaixo.
	var rows: Array[Dictionary] = []
	rows.assign(parsed)
	var again: SkillDefsLoader.LoadResult = _load(rows, [_params()])
	var second: SkillDefsLoader.LoadResult = SkillDefsLoader.load_dir()
	assert_true(again.result.ok, again.result.message)
	for index: int in first.skills.size():
		assert_eq(again.skills[index].to_record(), first.skills[index].to_record(), "Linha reescrita e relida dá o mesmo objeto.")
		assert_eq(second.skills[index].to_record(), first.skills[index].to_record(), "Ler duas vezes dá o mesmo resultado.")


func test_both_ends_of_every_range_are_accepted() -> void:
	var lowest: Dictionary = {"id": "low", "name_key": "k", "max_level": 2, "cost_base": 1, "cost_step": 0, "gain_base": 1, "harder_bonus_pct": 0, "easier_penalty_pct": 0, "min_gain": 1, "professional_level": 1, "master_level": 2}
	var highest: Dictionary = {"id": "high", "name_key": "k", "max_level": 1000, "cost_base": 1000000, "cost_step": 1000000, "gain_base": 1000000, "harder_bonus_pct": 10000, "easier_penalty_pct": 100, "min_gain": 1000000, "professional_level": 999, "master_level": 1000}
	var loaded: SkillDefsLoader.LoadResult = _load([lowest, highest], [_params(2)])
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.skills[0].to_record(), lowest, "Os mínimos valem (nível inicial 2 = o menor nível máximo, inclusive).")
	assert_eq(loaded.skills[1].to_record(), highest, "Os máximos valem.")


func test_a_missing_column_is_refused_for_each_column() -> void:
	for column: String in COLUMNS:
		var row: Dictionary = _skill()
		row.erase(column)
		_expect_failure("coluna ausente: %s" % column, _load([row], [_params()]), ["skills.json", "item 'melee'", "campo '%s'" % column, "obrigatório ausente"])


func test_invalid_skill_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "tipo errado: texto", "set": {"max_level": "100"}, "expect": ["campo 'max_level'", "tipo inválido"]},
		{"label": "tipo errado: decimal", "set": {"cost_base": 10.5}, "expect": ["campo 'cost_base'", "tipo inválido"]},
		{"label": "tipo errado: booleano", "set": {"min_gain": true}, "expect": ["campo 'min_gain'", "tipo inválido"]},
		{"label": "nome não é texto", "set": {"name_key": 5}, "expect": ["campo 'name_key'", "tipo inválido"]},
		{"label": "nível máximo zero", "set": {"max_level": 0}, "expect": ["campo 'max_level'", "abaixo do mínimo"]},
		{"label": "nível máximo acima de 1000", "set": {"max_level": 1001}, "expect": ["campo 'max_level'", "acima do máximo"]},
		{"label": "custo base zero", "set": {"cost_base": 0}, "expect": ["campo 'cost_base'", "abaixo do mínimo"]},
		{"label": "custo por nível negativo", "set": {"cost_step": -1}, "expect": ["campo 'cost_step'", "abaixo do mínimo"]},
		{"label": "ganho base zero", "set": {"gain_base": 0}, "expect": ["campo 'gain_base'", "abaixo do mínimo"]},
		{"label": "bônus negativo", "set": {"harder_bonus_pct": -1}, "expect": ["campo 'harder_bonus_pct'", "abaixo do mínimo"]},
		{"label": "penalidade acima de 100", "set": {"easier_penalty_pct": 101}, "expect": ["campo 'easier_penalty_pct'", "acima do máximo"]},
		{"label": "penalidade negativa", "set": {"easier_penalty_pct": -1}, "expect": ["campo 'easier_penalty_pct'", "abaixo do mínimo"]},
		{"label": "ganho mínimo zero", "set": {"min_gain": 0}, "expect": ["campo 'min_gain'", "abaixo do mínimo"]},
		{"label": "custo base acima de 1.000.000", "set": {"cost_base": 1000001}, "expect": ["campo 'cost_base'", "acima do máximo"]},
		{"label": "custo por nível acima de 1.000.000", "set": {"cost_step": 1000001}, "expect": ["campo 'cost_step'", "acima do máximo"]},
		{"label": "ganho base acima de 1.000.000", "set": {"gain_base": 1000001}, "expect": ["campo 'gain_base'", "acima do máximo"]},
		{"label": "ganho mínimo acima de 1.000.000", "set": {"min_gain": 1000001}, "expect": ["campo 'min_gain'", "acima do máximo"]},
		{"label": "bônus acima de 10.000", "set": {"harder_bonus_pct": 10001}, "expect": ["campo 'harder_bonus_pct'", "acima do máximo"]},
		{"label": "profissional zero", "set": {"professional_level": 0}, "expect": ["campo 'professional_level'", "abaixo do mínimo"]},
		{"label": "profissional acima do nível máximo", "set": {"professional_level": 91}, "expect": ["campo 'professional_level'", "acima do nível máximo"]},
		{"label": "mestre igual ao profissional", "set": {"master_level": 20}, "expect": ["campo 'master_level'", "maior que o Profissional"]},
		{"label": "mestre abaixo do profissional", "set": {"master_level": 19}, "expect": ["campo 'master_level'", "maior que o Profissional"]},
		{"label": "mestre acima do nível máximo", "set": {"master_level": 91}, "expect": ["campo 'master_level'", "acima do nível máximo"]},
		{"label": "chave de texto vazia", "set": {"name_key": "  "}, "expect": ["campo 'name_key'", "chave de texto vazia"]},
		{"label": "id fora de snake_case", "set": {"id": "Melee"}, "expect": ["campo 'id'", "id inválido"]},
		{"label": "campo desconhecido", "set": {"extra_column": 1}, "expect": ["campo 'extra_column'", "campo desconhecido"]},
	]
	for test_case: Dictionary in cases:
		var row: Dictionary = _skill()
		row.merge(test_case["set"], true)
		var fragments: Array[String] = ["skills.json", "item '%s'" % row["id"]]
		var specific: Array[String] = []
		specific.assign(test_case["expect"])
		fragments.append_array(specific)
		_expect_failure(test_case["label"], _load([row], [_params()]), fragments)
	_expect_failure("id repetido", _load([_skill("melee"), _skill("melee")], [_params()]), ["skills.json", "item 'melee'", "campo 'id'", "id duplicado"])
	_expect_failure("tabela vazia", _load([], [_params()]), ["skills.json", "esperada ao menos uma habilidade"])


func test_invalid_parameters_are_refused_pointing_at_file_item_and_field() -> void:
	var short: Dictionary = _skill("short")
	short.merge({"max_level": 10, "professional_level": 3, "master_level": 7}, true)
	var skills: Array[Dictionary] = [_skill("melee"), short]
	_expect_failure("nível inicial acima do menor máximo", _load(skills, [_params(11)]), ["character_params.json", "item 'character'", "campo 'starting_skill_level'", "acima do menor nível máximo"])
	assert_true(_load(skills, [_params(10)]).result.ok, "O menor nível máximo é o limite, inclusive.")
	var missing: Dictionary = _params()
	missing.erase("starting_skill_level")
	_expect_failure("nível inicial ausente", _load([_skill()], [missing]), ["character_params.json", "item 'character'", "campo 'starting_skill_level'", "obrigatório ausente"])
	_expect_failure("nível inicial negativo", _load([_skill()], [_params(-1)]), ["campo 'starting_skill_level'", "abaixo do mínimo"])
	_expect_failure("id diferente de character", _load([_skill()], [{"id": "other", "starting_skill_level": 0}]), ["character_params.json", "item 'other'", "campo 'id'", "'character'"])
	_expect_failure("duas linhas", _load([_skill()], [_params(), _params()]), ["character_params.json", "esperada exatamente 1 linha", "encontradas 2"])
	_expect_failure("nenhuma linha", _load([_skill()], []), ["esperada exatamente 1 linha", "encontradas 0"])


func test_missing_files_fail_naming_the_file() -> void:
	_expect_failure("pasta sem os arquivos", SkillDefsLoader.load_dir("res://data/character_missing"), ["skills.json", "character_params.json", "arquivo não encontrado"])
	var tables: Dictionary[String, Array] = {}
	tables[SkillDefsLoader.SKILLS_TABLE] = [_skill()]
	_expect_failure("sem os parâmetros", SkillDefsLoader.from_tables(tables, DATA_DIR), ["character_params.json", "arquivo não encontrado"])
