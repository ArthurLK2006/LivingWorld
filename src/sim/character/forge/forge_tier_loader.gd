class_name ForgeTierLoader
extends RefCounted
## Lê e valida data/character/forge_tiers.json pelo módulo `data` (LW-148 T1, contrato 4; docs/fase-5/dados.md; docs/modules/economy.md, 18.11): o bônus de qualidade de cada patamar da `forging` (`id` e `quality_bonus`, de 0 a 99). O arquivo é OPCIONAL, como `gather_tiers.json`: sem ele a lista é vazia (sucesso); presente e inválido é falha com
## `CHARACTER_DATA_INVALID`, arquivo, item e campo. O esquema do módulo `data` já recusa `id` repetido ou fora de snake_case, campo ausente ou desconhecido, tipo errado e bônus fora da faixa. Aqui entram as regras do conjunto (dados.md): os TRÊS patamares da habilidade, sem faltar nem repetir (um id fora deles também falha), e o bônus que NÃO decresce do Aprendiz ao Mestre.
## Que cada patamar mude a faixa de qualidade de toda receita depende de `forge_recipes.json` e de `quality_tiers.json`: é do teste de dados. Nunca carrega recurso, executa nada do arquivo, lança erro nem escreve no log. INERTE até a T3 (a ligação ao `CharacterModule`): hoje só os testes o usam.

const TIERS_TABLE: String = "forge_tiers"
const DEFAULT_DIR: String = "res://data/character"
const TIERS_FILE: String = "forge_tiers.json"
const CODE_INVALID: String = "CHARACTER_DATA_INVALID"
## Os três patamares da habilidade, do mais baixo ao mais alto: a ordem em que o bônus não decresce.
const TIER_ORDER: Array[String] = [SkillRule.TIER_APPRENTICE, SkillRule.TIER_PROFESSIONAL, SkillRule.TIER_MASTER]
## Teto do bônus: a qualidade vai de 1 a 100, então um bônus de 99 já leva a mais baixa ao teto.
const MAX_QUALITY_BONUS: int = ItemRule.QUALITY_MAX - ItemRule.QUALITY_MIN


static func build_schemas() -> Array[DataSchema]:
	var tiers: DataSchema = DataSchema.new(TIERS_TABLE, TIERS_FILE)
	tiers.add_field("quality_bonus", DataSchema.FieldType.INT).set_range(0, MAX_QUALITY_BONUS)
	var schemas: Array[DataSchema] = [tiers]
	return schemas


## Lê o arquivo de `base_dir`, valida e monta os patamares, na ordem do arquivo. Sem o arquivo na pasta a lista é vazia (sucesso): o arquivo é opcional.
static func load_dir(base_dir: String = DEFAULT_DIR) -> LoadResult:
	if not FileAccess.file_exists(base_dir.path_join(TIERS_FILE)):
		return LoadResult.new(Result.success(), [] as Array[ForgeTierDef])
	return _finish(DataLoader.load_all(base_dir, build_schemas()))


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Sem a tabela a lista é vazia, como sem o arquivo. `base_dir` só rotula o arquivo nas mensagens.
static func from_tables(tables: Dictionary[String, Array], base_dir: String) -> LoadResult:
	if not tables.has(TIERS_TABLE):
		return LoadResult.new(Result.success(), [] as Array[ForgeTierDef])
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	bundle.tables[TIERS_TABLE] = tables[TIERS_TABLE]
	bundle.file_paths[TIERS_TABLE] = base_dir.path_join(TIERS_FILE)
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle)


static func _finish(bundle: DataBundle) -> LoadResult:
	_check_set(bundle)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(CODE_INVALID, bundle.describe_issues()), [] as Array[ForgeTierDef])
	var tiers: Array[ForgeTierDef] = []
	for record: Dictionary in bundle.tables.get(TIERS_TABLE, []):
		tiers.append(ForgeTierDef.new(str(record["id"]), int(record["quality_bonus"])))
	return LoadResult.new(Result.success(), tiers)


## O conjunto: só os três patamares (id fora deles falha), nenhum faltando e o bônus sem queda de um patamar para o seguinte. O `id` repetido o esquema já apontou.
static func _check_set(bundle: DataBundle) -> void:
	if not bundle.tables.has(TIERS_TABLE):
		return
	var file_path: String = bundle.file_paths[TIERS_TABLE]
	var present: Dictionary[String, bool] = {}
	var bonus_by_tier: Dictionary[String, int] = {}
	for record: Dictionary in bundle.tables[TIERS_TABLE]:
		if typeof(record.get("id")) != TYPE_STRING:
			continue
		var tier: String = record["id"]
		if not TIER_ORDER.has(tier):
			bundle.add_issue(file_path, tier, "id", "patamar '%s' desconhecido; esperado um destes: %s" % [tier, ", ".join(TIER_ORDER)])
			continue
		present[tier] = true
		if typeof(record.get("quality_bonus")) == TYPE_INT:
			bonus_by_tier[tier] = record["quality_bonus"]
	var previous: String = ""
	for tier: String in TIER_ORDER:
		if not present.has(tier):
			bundle.add_issue(file_path, tier, "id", "falta o patamar '%s'; o arquivo traz os três (%s), sem faltar nem repetir" % [tier, ", ".join(TIER_ORDER)])
			continue
		if not bonus_by_tier.has(tier):
			continue  # tipo errado: o esquema já apontou
		if not previous.is_empty() and bonus_by_tier[tier] < bonus_by_tier[previous]:
			bundle.add_issue(file_path, tier, "quality_bonus", "o bônus não pode ser menor que o do patamar anterior (%s: %d); encontrado %d" % [previous, bonus_by_tier[previous], bonus_by_tier[tier]])
		previous = tier


## Resultado do carregamento: `tiers` (na ordem do arquivo) só vale se `result.ok`.
class LoadResult:
	extends RefCounted

	var result: Result
	var tiers: Array[ForgeTierDef]

	func _init(load_result: Result, loaded_tiers: Array[ForgeTierDef]) -> void:
		result = load_result
		tiers = loaded_tiers
