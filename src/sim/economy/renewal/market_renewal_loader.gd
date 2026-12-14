class_name MarketRenewalLoader
extends RefCounted
## Lê `market_renewal.json` (uma regra por povoado que renova) e `market_restock.json` (um piso de estoque por povoado e bem). Os dois são OPCIONAIS: sem o primeiro não há regra nenhuma; piso de povoado sem regra é erro.

const RENEWAL_TABLE: String = "market_renewal"
const RENEWAL_FILE: String = "market_renewal.json"
const RESTOCK_TABLE: String = "market_restock"
const RESTOCK_FILE: String = "market_restock.json"
const MAX_VALUE: int = 1000000000


static func build_schemas() -> Array[DataSchema]:
	var renewal: DataSchema = DataSchema.new(RENEWAL_TABLE, RENEWAL_FILE)
	renewal.add_field("settlement_id", DataSchema.FieldType.STRING)
	renewal.add_field("cash_cap", DataSchema.FieldType.INT).set_range(0, MAX_VALUE)
	renewal.add_field("period_days", DataSchema.FieldType.INT).set_range(1, 365)
	renewal.add_field("item_drop_bp", DataSchema.FieldType.INT, false).set_range(0, PriceMath.BASIS)
	renewal.add_field("item_floor_bp", DataSchema.FieldType.INT, false).set_range(0, PriceMath.BASIS)
	renewal.add_field("item_recovery_per_day", DataSchema.FieldType.INT, false).set_range(0, MAX_VALUE)
	var restock: DataSchema = DataSchema.new(RESTOCK_TABLE, RESTOCK_FILE)
	restock.add_field("settlement_id", DataSchema.FieldType.STRING)
	restock.add_field("good_id", DataSchema.FieldType.STRING)
	restock.add_field("floor", DataSchema.FieldType.INT).set_range(1, MAX_VALUE)
	return [renewal, restock]


static func load_dir(base_dir: String = GoodsLoader.DEFAULT_DIR) -> LoadResult:
	var present: Array[DataSchema] = []
	for schema: DataSchema in build_schemas():
		if FileAccess.file_exists(base_dir.path_join(schema.file_name)):
			present.append(schema)
	if present.is_empty():
		return LoadResult.new(Result.success(), MarketRenewal.new())
	return _finish(DataLoader.load_all(base_dir, present))


static func from_tables(tables: Dictionary[String, Array], base_dir: String) -> LoadResult:
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	for schema: DataSchema in schemas:
		if tables.has(schema.table_id):
			bundle.tables[schema.table_id] = tables[schema.table_id]
			bundle.file_paths[schema.table_id] = base_dir.path_join(schema.file_name)
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle)


static func _finish(bundle: DataBundle) -> LoadResult:
	if bundle.is_valid():
		_check_rows(bundle)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(EconomyCodes.DATA_INVALID, bundle.describe_issues()), MarketRenewal.new())
	var rules: Array[MarketRenewal.Rule] = []
	for record: Dictionary in bundle.tables.get(RENEWAL_TABLE, []):
		rules.append(MarketRenewal.Rule.new(str(record["settlement_id"]), record["cash_cap"], record["period_days"], record.get("item_drop_bp", 0), record.get("item_floor_bp", 0), record.get("item_recovery_per_day", 0)))
	var restocks: Array[MarketRenewal.Restock] = []
	for record: Dictionary in bundle.tables.get(RESTOCK_TABLE, []):
		restocks.append(MarketRenewal.Restock.new(str(record["settlement_id"]), str(record["good_id"]), record["floor"]))
	return LoadResult.new(Result.success(), MarketRenewal.new(rules, restocks))


## Os nomes apontam para o que existe (AGENTS 12.6): o povoado tem mercado e o bem reposto é negociado nele; senão a regra carregaria calada e nunca agiria.
static func check_references(renewal: MarketRenewal, targets: Array[MarketTargetDef]) -> Result:
	var settlements: Dictionary[String, bool] = {}
	var traded: Dictionary[String, bool] = {}
	for target: MarketTargetDef in targets:
		settlements[target.settlement_id] = true
		traded["%s/%s" % [target.settlement_id, target.good_id]] = true
	for settlement_id: String in renewal.settlement_ids():
		if not settlements.has(settlement_id):
			return Result.failure(EconomyCodes.DATA_INVALID, "%s: o povoado '%s' não tem mercado." % [RENEWAL_FILE, settlement_id])
		for restock: MarketRenewal.Restock in renewal.restocks_of(settlement_id):
			if not traded.has("%s/%s" % [settlement_id, restock.good_id]):
				return Result.failure(EconomyCodes.DATA_INVALID, "%s: o mercado de '%s' não negocia '%s'." % [RESTOCK_FILE, settlement_id, restock.good_id])
	return Result.success()


## Um povoado, uma regra; um povoado e um bem, um piso; e piso só em povoado com regra.
static func _check_rows(bundle: DataBundle) -> void:
	var settlements: Dictionary[String, bool] = {}
	for record: Dictionary in bundle.tables.get(RENEWAL_TABLE, []):
		var settlement_id: String = str(record["settlement_id"])
		if settlement_id.strip_edges().is_empty() or settlements.has(settlement_id):
			bundle.add_issue(bundle.file_paths[RENEWAL_TABLE], str(record["id"]), "settlement_id", "povoado em branco ou repetido ('%s'); esperada uma regra por povoado" % settlement_id)
		settlements[settlement_id] = true
	var seen: Dictionary[String, bool] = {}
	for record: Dictionary in bundle.tables.get(RESTOCK_TABLE, []):
		var settlement_id: String = str(record["settlement_id"])
		var key: String = "%s/%s" % [settlement_id, str(record["good_id"])]
		if not settlements.has(settlement_id):
			bundle.add_issue(bundle.file_paths[RESTOCK_TABLE], str(record["id"]), "settlement_id", "o povoado '%s' não tem regra em %s" % [settlement_id, RENEWAL_FILE])
		if str(record["good_id"]).strip_edges().is_empty() or seen.has(key):
			bundle.add_issue(bundle.file_paths[RESTOCK_TABLE], str(record["id"]), "good_id", "bem em branco ou repetido no povoado ('%s')" % key)
		seen[key] = true


class LoadResult:
	extends RefCounted

	var result: Result
	var renewal: MarketRenewal

	func _init(load_result: Result, loaded_renewal: MarketRenewal) -> void:
		result = load_result
		renewal = loaded_renewal
