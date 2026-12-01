class_name BuybackParamsLoader
extends RefCounted
## Lê e valida data/economy/buyback_params.json pelo módulo `data` (LW-148c C5-T1; docs/modules/economy.md, 18.5 e 18.12; docs/fase-5/dados.md): uma linha só, `id` = `buyback`, e `buyback_bp` `INT` de 1 a 10000 (sem zero: com 0 o "mínimo 1" ainda pagaria 1 moeda).
## O arquivo é OPCIONAL, como `forgeable_goods.json`: sem ele `params` é nulo e o resultado é sucesso (o jogo continua como hoje, sem venda); presente e inválido é falha com `ECON_DATA_INVALID`, arquivo, item e campo. O esquema do módulo `data` já recusa `id` fora de snake_case ou repetido, campo ausente ou desconhecido, tipo errado (decimal e texto) e valor fora da faixa;
## o que ele não vê é conferido aqui: uma linha só e o `id` certo. Nunca carrega recurso, executa nada do arquivo, lança erro nem escreve no log. O `EconomySetup` o chama (LW-148c C5-T4) e o `SaleEngine` o lê pelas definições. Moldes: `FlowParamsLoader` (uma linha) e `ForgeableGoodLoader` (arquivo opcional).

const PARAMS_TABLE: String = "buyback_params"
const PARAMS_FILE: String = "buyback_params.json"
## A faixa [HIP] de `buyback_bp`: de 1 (o zero saiu em 01/12/2026, C5-2) a 10000 (o valor inteiro do item).
const MIN_BUYBACK_BP: int = 1
const MAX_BUYBACK_BP: int = 10000


static func build_schemas() -> Array[DataSchema]:
	var params: DataSchema = DataSchema.new(PARAMS_TABLE, PARAMS_FILE)
	params.add_field("buyback_bp", DataSchema.FieldType.INT).set_range(MIN_BUYBACK_BP, MAX_BUYBACK_BP)
	var schemas: Array[DataSchema] = [params]
	return schemas


## Lê o arquivo de `base_dir`, valida e monta o parâmetro. Sem o arquivo na pasta `params` é nulo e o resultado é sucesso (sem venda): o arquivo é opcional.
static func load_dir(base_dir: String = GoodsLoader.DEFAULT_DIR) -> LoadResult:
	if not FileAccess.file_exists(base_dir.path_join(PARAMS_FILE)):
		return LoadResult.new(Result.success(), null)
	return _finish(DataLoader.load_all(base_dir, build_schemas()))


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Sem a tabela `params` é nulo e o resultado é sucesso, como sem o arquivo. `base_dir` só rotula o arquivo nas mensagens.
static func from_tables(tables: Dictionary[String, Array], base_dir: String) -> LoadResult:
	if not tables.has(PARAMS_TABLE):
		return LoadResult.new(Result.success(), null)
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	bundle.tables[PARAMS_TABLE] = tables[PARAMS_TABLE]
	bundle.file_paths[PARAMS_TABLE] = base_dir.path_join(PARAMS_FILE)
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle)


static func _finish(bundle: DataBundle) -> LoadResult:
	_check_row(bundle)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(EconomyCodes.DATA_INVALID, bundle.describe_issues()), null)
	return LoadResult.new(Result.success(), BuybackParams.new(bundle.tables[PARAMS_TABLE][0]))


## Uma linha só, com o `id` do contrato. Linha que não é objeto já tem o problema do esquema e é pulada aqui.
static func _check_row(bundle: DataBundle) -> void:
	if not bundle.tables.has(PARAMS_TABLE):
		return
	var file_path: String = bundle.file_paths[PARAMS_TABLE]
	var records: Array = bundle.tables[PARAMS_TABLE]
	if records.size() != 1:
		bundle.add_issue(file_path, "", "", "esperada exatamente 1 linha de parâmetros da recompra (id '%s'), encontradas %d" % [BuybackParams.ROW_ID, records.size()])
		return
	if typeof(records[0]) != TYPE_DICTIONARY:
		return
	var record: Dictionary = records[0]
	if str(record.get("id", "")) != BuybackParams.ROW_ID:
		bundle.add_issue(file_path, str(record.get("id", "")), "id", "o id da única linha deve ser '%s'" % BuybackParams.ROW_ID)


## Resultado do carregamento: `params` só vale se `result.ok`; nulo com sucesso = sem o arquivo (sem venda).
class LoadResult:
	extends RefCounted

	var result: Result
	var params: BuybackParams

	func _init(load_result: Result, loaded_params: BuybackParams) -> void:
		result = load_result
		params = loaded_params
