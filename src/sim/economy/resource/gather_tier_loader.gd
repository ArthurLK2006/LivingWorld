class_name GatherTierLoader
extends RefCounted
## Lê e valida data/economy/gather_tiers.json pelo módulo `data` (LW-160b1; docs/modules/economy.md, 18.10; docs/fase-5/dados.md): os patamares de rendimento da coleta (`id` e `yield_bp`, em pontos-base: 10000 = 100%). O arquivo é OPCIONAL, como `contract_limits.json`: sem ele a lista é vazia (sucesso); presente e
## inválido é falha com `ECON_DATA_INVALID`, arquivo, item e campo. O esquema do módulo `data` já recusa `id` repetido ou fora de snake_case, campo ausente ou desconhecido, tipo errado e `yield_bp` fora da faixa; os ids certos (os patamares da habilidade) são conferidos pelo teste de dados, porque a economia não importa
## o `character`. Nunca carrega recurso, executa nada do arquivo, lança erro nem escreve no log.

const TIERS_TABLE: String = "gather_tiers"
const TIERS_FILE: String = "gather_tiers.json"
## Teto de segurança [HIP] do rendimento (não é limite de design): 100 vezes o rendimento base (10000 pontos-base = 100%).
const MAX_YIELD_BP: int = 1000000


static func build_schemas() -> Array[DataSchema]:
	var tiers: DataSchema = DataSchema.new(TIERS_TABLE, TIERS_FILE)
	tiers.add_field("yield_bp", DataSchema.FieldType.INT).set_range(1, MAX_YIELD_BP)
	var schemas: Array[DataSchema] = [tiers]
	return schemas


## Lê o arquivo de `base_dir`, valida e monta os patamares, na ordem do arquivo. Sem o arquivo na pasta a lista é vazia (sucesso): o arquivo é opcional.
static func load_dir(base_dir: String = GoodsLoader.DEFAULT_DIR) -> LoadResult:
	if not FileAccess.file_exists(base_dir.path_join(TIERS_FILE)):
		return LoadResult.new(Result.success(), [] as Array[GatherTierDef])
	return _finish(DataLoader.load_all(base_dir, build_schemas()))


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Sem a tabela a lista é vazia, como sem o arquivo. `base_dir` só rotula o arquivo nas mensagens.
static func from_tables(tables: Dictionary[String, Array], base_dir: String) -> LoadResult:
	if not tables.has(TIERS_TABLE):
		return LoadResult.new(Result.success(), [] as Array[GatherTierDef])
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	bundle.tables[TIERS_TABLE] = tables[TIERS_TABLE]
	bundle.file_paths[TIERS_TABLE] = base_dir.path_join(TIERS_FILE)
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle)


static func _finish(bundle: DataBundle) -> LoadResult:
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(EconomyCodes.DATA_INVALID, bundle.describe_issues()), [] as Array[GatherTierDef])
	var tiers: Array[GatherTierDef] = []
	for record: Dictionary in bundle.tables.get(TIERS_TABLE, []):
		tiers.append(GatherTierDef.new(str(record["id"]), record["yield_bp"]))
	return LoadResult.new(Result.success(), tiers)


## Resultado do carregamento: `tiers` (na ordem do arquivo) só vale se `result.ok`.
class LoadResult:
	extends RefCounted

	var result: Result
	var tiers: Array[GatherTierDef]

	func _init(load_result: Result, loaded_tiers: Array[GatherTierDef]) -> void:
		result = load_result
		tiers = loaded_tiers
