class_name SkillDefsLoader
extends RefCounted
## Lê e valida data/character/skills.json e data/character/character_params.json pelo módulo `data` (LW-147a; docs/modules/character.md, E6 e E7; docs/fase-5/dados.md, seção 2). Habilidade: `id`, `name_key` e nove colunas inteiras (nível máximo, custo, ganho e patamares). Parâmetros: UMA linha, `id` = `character`, com `starting_skill_level`. O que o esquema não vê é conferido aqui: ao menos uma habilidade, chave de texto não vazia, patamares dentro do nível máximo (`professional_level` até `max_level`; `master_level` maior que ele e até `max_level`) e nível inicial até o menor `max_level`. Falha com `CHARACTER_DATA_INVALID`, arquivo, item e campo.
## Nunca executa nada do arquivo. Não exige os ids exatos dos quatro de partida: uma habilidade nova (`gathering`, forja) entra só por dado. INERTE até a LW-147b (estado, comando e save); mesmo padrão do `GoodsLoader`.

const SKILLS_TABLE: String = "skills"
const PARAMS_TABLE: String = "character_params"
const DEFAULT_DIR: String = "res://data/character"
const SKILLS_FILE: String = "skills.json"
const PARAMS_FILE: String = "character_params.json"
## O `id` da única linha de `character_params.json`.
const PARAMS_ROW_ID: String = "character"
const CODE_INVALID: String = "CHARACTER_DATA_INVALID"
## Faixas de segurança [HIP] (não são limite de design): longe do teto exato do save; `MAX_LEVEL` também mantém curto o laço de subir níveis da `SkillRule`.
const MAX_LEVEL: int = 1000
const MAX_POINTS: int = 1000000
const MAX_BONUS_PCT: int = 10000


static func build_schemas() -> Array[DataSchema]:
	var skills: DataSchema = DataSchema.new(SKILLS_TABLE, SKILLS_FILE)
	skills.add_field("name_key", DataSchema.FieldType.STRING)
	skills.add_field("max_level", DataSchema.FieldType.INT).set_range(1, MAX_LEVEL)
	skills.add_field("cost_base", DataSchema.FieldType.INT).set_range(1, MAX_POINTS)
	skills.add_field("cost_step", DataSchema.FieldType.INT).set_range(0, MAX_POINTS)
	skills.add_field("gain_base", DataSchema.FieldType.INT).set_range(1, MAX_POINTS)
	skills.add_field("min_gain", DataSchema.FieldType.INT).set_range(1, MAX_POINTS)
	skills.add_field("harder_bonus_pct", DataSchema.FieldType.INT).set_range(0, MAX_BONUS_PCT)
	skills.add_field("easier_penalty_pct", DataSchema.FieldType.INT).set_range(0, SkillRule.PERCENT_BASE)
	skills.add_field("professional_level", DataSchema.FieldType.INT).set_range(1, MAX_LEVEL)
	skills.add_field("master_level", DataSchema.FieldType.INT).set_range(1, MAX_LEVEL)
	var params: DataSchema = DataSchema.new(PARAMS_TABLE, PARAMS_FILE)
	params.add_field("starting_skill_level", DataSchema.FieldType.INT).set_range(0, MAX_LEVEL)
	var schemas: Array[DataSchema] = [skills, params]
	return schemas


static func load_dir(base_dir: String = DEFAULT_DIR) -> LoadResult:
	return _finish(DataLoader.load_all(base_dir, build_schemas()))


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Tabela que falta vira "arquivo não encontrado", como na leitura do disco.
static func from_tables(tables: Dictionary[String, Array], base_dir: String) -> LoadResult:
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	for schema: DataSchema in schemas:
		var file_path: String = base_dir.path_join(schema.file_name)
		if tables.has(schema.table_id):
			bundle.tables[schema.table_id] = tables[schema.table_id]
			bundle.file_paths[schema.table_id] = file_path
		else:
			bundle.add_issue(file_path, "", "", "arquivo não encontrado")
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle)


static func _finish(bundle: DataBundle) -> LoadResult:
	_check_skills(bundle)
	_check_params(bundle)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(CODE_INVALID, bundle.describe_issues()), [], 0)
	var skills: Array[SkillDef] = []
	for record: Dictionary in bundle.tables[SKILLS_TABLE]:
		skills.append(SkillDef.new(record))
	var params: Dictionary = bundle.tables[PARAMS_TABLE][0]
	return LoadResult.new(Result.success(), skills, int(params["starting_skill_level"]))


## O que o esquema não vê nas habilidades: ao menos uma, chave de texto não vazia e patamares dentro do nível máximo.
static func _check_skills(bundle: DataBundle) -> void:
	if not bundle.tables.has(SKILLS_TABLE):
		return
	var file_path: String = bundle.file_paths[SKILLS_TABLE]
	var records: Array = bundle.tables[SKILLS_TABLE]
	if records.is_empty():
		bundle.add_issue(file_path, "", "", "esperada ao menos uma habilidade, encontradas 0")
	for record: Dictionary in records:
		var item: String = str(record.get("id", ""))
		if typeof(record.get("name_key")) == TYPE_STRING and str(record["name_key"]).strip_edges().is_empty():
			bundle.add_issue(file_path, item, "name_key", "chave de texto vazia; esperado o nome de uma chave de data/text")
		_check_tiers(bundle, file_path, item, record)


## `professional_level` até `max_level`; `master_level` maior que ele e até `max_level`. Só confere se os três já passaram pelo esquema como inteiros.
static func _check_tiers(bundle: DataBundle, file_path: String, item: String, record: Dictionary) -> void:
	for field: String in ["max_level", "professional_level", "master_level"]:
		if typeof(record.get(field)) != TYPE_INT:
			return
	var max_level: int = record["max_level"]
	var professional: int = record["professional_level"]
	var master: int = record["master_level"]
	if professional > max_level:
		bundle.add_issue(file_path, item, "professional_level", "patamar Profissional (%d) acima do nível máximo (%d)" % [professional, max_level])
	if master <= professional:
		bundle.add_issue(file_path, item, "master_level", "o patamar Mestre (%d) precisa ser maior que o Profissional (%d)" % [master, professional])
	if master > max_level:
		bundle.add_issue(file_path, item, "master_level", "patamar Mestre (%d) acima do nível máximo (%d)" % [master, max_level])


## Uma linha só, com o `id` do contrato, e o nível inicial até o menor `max_level` das habilidades.
static func _check_params(bundle: DataBundle) -> void:
	if not bundle.tables.has(PARAMS_TABLE):
		return
	var file_path: String = bundle.file_paths[PARAMS_TABLE]
	var records: Array = bundle.tables[PARAMS_TABLE]
	if records.size() != 1:
		bundle.add_issue(file_path, "", "", "esperada exatamente 1 linha de parâmetros do personagem (id '%s'), encontradas %d" % [PARAMS_ROW_ID, records.size()])
		return
	var record: Dictionary = records[0]
	var item: String = str(record.get("id", ""))
	if item != PARAMS_ROW_ID:
		bundle.add_issue(file_path, item, "id", "o id da única linha deve ser '%s'" % PARAMS_ROW_ID)
	var lowest: int = _lowest_max_level(bundle)
	if typeof(record.get("starting_skill_level")) == TYPE_INT and lowest > 0 and int(record["starting_skill_level"]) > lowest:
		bundle.add_issue(file_path, item, "starting_skill_level", "nível inicial %d acima do menor nível máximo das habilidades (%d)" % [record["starting_skill_level"], lowest])


## O menor `max_level` entre as habilidades que o esquema aceitou (0 se nenhuma).
static func _lowest_max_level(bundle: DataBundle) -> int:
	var lowest: int = 0
	for record: Dictionary in bundle.tables.get(SKILLS_TABLE, []):
		if typeof(record.get("max_level")) == TYPE_INT and (lowest == 0 or int(record["max_level"]) < lowest):
			lowest = int(record["max_level"])
	return lowest


## Resultado do carregamento: `skills` (na ordem do arquivo) e `starting_level` só valem se `result.ok` (mesmo padrão dos outros carregadores).
class LoadResult:
	extends RefCounted

	var result: Result
	var skills: Array[SkillDef]
	var starting_level: int

	func _init(load_result: Result, loaded_skills: Array[SkillDef], loaded_starting_level: int) -> void:
		result = load_result
		skills = loaded_skills
		starting_level = loaded_starting_level
