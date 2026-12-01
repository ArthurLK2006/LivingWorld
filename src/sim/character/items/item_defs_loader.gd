class_name ItemDefsLoader
extends RefCounted
## Lê e valida data/character/items.json e data/character/quality_tiers.json pelo módulo `data` (LW-148, parte 1; docs/modules/character.md, E2; docs/fase-5/dados.md, seção 2). Item: `id` (`item_<nome>`), `name_key`, `slot` (`weapon` ou `armor`), `combat_def_id`, `weight`, `base_value`, `durability_max` e `rarity` (`common` ou `rare`). Faixa de qualidade: `id`, `name_key`, `min_quality` (1 a 100) e `value_bp` (1 a 100000; contrato 5, C5-T1: o multiplicador do valor da peça, 10000 = o `base_value` sem ajuste). O que o esquema não vê é conferido aqui: ao menos um item e uma faixa, o prefixo do id, textos não vazios, slot e raridade dentro do conjunto, as faixas SEM buraco nem sobreposição (a primeira começa em 1, as demais crescem; cada uma vale até a anterior à seguinte e a última, até 100) e o `value_bp` que NÃO decresce da faixa mais baixa à mais alta, com a do Comum (a de menor qualidade, `common` nos dados) em 10000. Falha com `CHARACTER_DATA_INVALID`, arquivo, item e campo.
## Nunca executa nada do arquivo. NÃO confere `combat_def_id` (os arquivos `weapons.json` e `armors.json` nascem no contrato 2) nem exige os ids exatos das três faixas: um item novo (machado, arco) entra só por dado. INERTE até a parte 2 (estado, comandos e save); mesmo padrão do `SkillDefsLoader`.

const ITEMS_TABLE: String = "items"
const TIERS_TABLE: String = "quality_tiers"
const DEFAULT_DIR: String = "res://data/character"
const ITEMS_FILE: String = "items.json"
const TIERS_FILE: String = "quality_tiers.json"
const CODE_INVALID: String = "CHARACTER_DATA_INVALID"
## O id do item é `item_<nome>` (dados.md): é o `def_id` da instância.
const ID_PREFIX: String = "item_"
## Faixa de segurança [HIP] (não é limite de design): longe do teto exato do save.
const MAX_NUMBER: int = 1000000
const SLOTS: Array[String] = [ItemDef.SLOT_WEAPON, ItemDef.SLOT_ARMOR]
const RARITIES: Array[String] = [ItemDef.RARITY_COMMON, ItemDef.RARITY_RARE]
## O `value_bp` vai de 1 a 100000 [HIP] (contrato 5, C5-T1): o piso 1 deixa a conta do valor dar ao menos 1 moeda e o teto de segurança (10 vezes o `base_value`) fica longe de estourar o inteiro; 10000 = o `base_value` sem ajuste.
const MIN_VALUE_BP: int = 1
const MAX_VALUE_BP: int = 100000
## O `value_bp` do Comum: o `base_value` é o valor do Comum. Vale para a faixa de menor qualidade (a primeira) e para a de id `common`.
const COMMON_VALUE_BP: int = 10000
const COMMON_TIER_ID: String = "common"


static func build_schemas() -> Array[DataSchema]:
	var items: DataSchema = DataSchema.new(ITEMS_TABLE, ITEMS_FILE)
	items.add_field("name_key", DataSchema.FieldType.STRING)
	items.add_field("slot", DataSchema.FieldType.STRING)
	items.add_field("combat_def_id", DataSchema.FieldType.STRING)
	items.add_field("weight", DataSchema.FieldType.INT).set_range(0, MAX_NUMBER)
	items.add_field("base_value", DataSchema.FieldType.INT).set_range(1, MAX_NUMBER)
	items.add_field("durability_max", DataSchema.FieldType.INT).set_range(1, MAX_NUMBER)
	items.add_field("rarity", DataSchema.FieldType.STRING)
	var tiers: DataSchema = DataSchema.new(TIERS_TABLE, TIERS_FILE)
	tiers.add_field("name_key", DataSchema.FieldType.STRING)
	tiers.add_field("min_quality", DataSchema.FieldType.INT).set_range(ItemRule.QUALITY_MIN, ItemRule.QUALITY_MAX)
	tiers.add_field("value_bp", DataSchema.FieldType.INT).set_range(MIN_VALUE_BP, MAX_VALUE_BP)
	var schemas: Array[DataSchema] = [items, tiers]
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
	_check_items(bundle)
	_check_tiers(bundle)
	_check_values(bundle)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(CODE_INVALID, bundle.describe_issues()), [], [])
	var items: Array[ItemDef] = []
	for record: Dictionary in bundle.tables[ITEMS_TABLE]:
		items.append(ItemDef.new(record))
	var tiers: Array[ItemDef.QualityTier] = []
	for record: Dictionary in bundle.tables[TIERS_TABLE]:
		tiers.append(ItemDef.QualityTier.new(record))
	return LoadResult.new(Result.success(), items, tiers)


## O que o esquema não vê nos itens: ao menos um, prefixo do id, textos não vazios e slot e raridade dentro do conjunto.
static func _check_items(bundle: DataBundle) -> void:
	if not bundle.tables.has(ITEMS_TABLE):
		return
	var file_path: String = bundle.file_paths[ITEMS_TABLE]
	var records: Array = bundle.tables[ITEMS_TABLE]
	if records.is_empty():
		bundle.add_issue(file_path, "", "", "esperado ao menos um item, encontrados 0")
	for record: Dictionary in records:
		var item: String = str(record.get("id", ""))
		if typeof(record.get("id")) == TYPE_STRING and (not item.begins_with(ID_PREFIX) or item.length() == ID_PREFIX.length()):
			bundle.add_issue(file_path, item, "id", "id de item deve ser '%s<nome>'" % ID_PREFIX)
		_check_text(bundle, file_path, item, record, "name_key", "chave de texto vazia; esperado o nome de uma chave de data/text")
		_check_text(bundle, file_path, item, record, "combat_def_id", "id de combate vazio; esperado o id de uma linha de weapons.json ou armors.json")
		_check_choice(bundle, file_path, item, record, "slot", SLOTS)
		_check_choice(bundle, file_path, item, record, "rarity", RARITIES)


## As faixas: ao menos uma, texto não vazio e SEM buraco nem sobreposição. Cada faixa vale da `min_quality` dela até a anterior à da seguinte (a última, até 100): então não há buraco se a primeira é 1 e não há sobreposição nem desordem se cada `min_quality` passa da anterior.
static func _check_tiers(bundle: DataBundle) -> void:
	if not bundle.tables.has(TIERS_TABLE):
		return
	var file_path: String = bundle.file_paths[TIERS_TABLE]
	var records: Array = bundle.tables[TIERS_TABLE]
	if records.is_empty():
		bundle.add_issue(file_path, "", "", "esperada ao menos uma faixa de qualidade, encontradas 0")
		return
	var previous: int = 0  # a `min_quality` da faixa anterior (o esquema só aceita de 1 a 100, então 0 = ainda não houve)
	for index: int in records.size():
		var record: Dictionary = records[index]
		var item: String = str(record.get("id", ""))
		_check_text(bundle, file_path, item, record, "name_key", "chave de texto vazia; esperado o nome de uma chave de data/text")
		if typeof(record.get("min_quality")) != TYPE_INT:
			continue  # tipo errado: o esquema já apontou
		var current: int = record["min_quality"]
		if index == 0 and current != ItemRule.QUALITY_MIN:
			bundle.add_issue(file_path, item, "min_quality", "a primeira faixa deve começar em %d, senão a qualidade %d fica sem faixa (buraco); encontrado %d" % [ItemRule.QUALITY_MIN, ItemRule.QUALITY_MIN, current])
		elif index > 0 and current <= previous:
			bundle.add_issue(file_path, item, "min_quality", "as faixas devem crescer sem sobreposição: min_quality %d não passa do da faixa anterior (%d)" % [current, previous])
		previous = current


## O `value_bp` das faixas (contrato 5, C5-T1; docs/modules/economy.md, 18.12), além da faixa de 1 a 100000 que o esquema já confere: a faixa do Comum (a de menor qualidade, a primeira, e a de id `common`) vale exatamente 10000 (o `base_value` é o valor do Comum) e o valor NÃO decresce de uma faixa à seguinte (qualidade melhor nunca vale menos; igual vale). Só confere o que o esquema já aceitou como inteiro: coluna ausente ou de tipo errado já tem o problema do esquema.
static func _check_values(bundle: DataBundle) -> void:
	if not bundle.tables.has(TIERS_TABLE):
		return
	var file_path: String = bundle.file_paths[TIERS_TABLE]
	var records: Array = bundle.tables[TIERS_TABLE]
	var has_previous: bool = false
	var previous_id: String = ""
	var previous_value: int = 0
	for index: int in records.size():
		var record: Dictionary = records[index]
		if typeof(record.get("value_bp")) != TYPE_INT:
			continue
		var item: String = str(record.get("id", ""))
		var value: int = record["value_bp"]
		if (index == 0 or item == COMMON_TIER_ID) and value != COMMON_VALUE_BP:
			bundle.add_issue(file_path, item, "value_bp", "a faixa do Comum ('%s', a de menor qualidade ou a de id '%s') deve valer exatamente %d (o base_value é o valor do Comum); encontrado %d" % [item, COMMON_TIER_ID, COMMON_VALUE_BP, value])
		if has_previous and value < previous_value:
			bundle.add_issue(file_path, item, "value_bp", "o value_bp não pode ser menor que o da faixa anterior (%s: %d), pois qualidade melhor nunca vale menos; encontrado %d" % [previous_id, previous_value, value])
		has_previous = true
		previous_id = item
		previous_value = value


## Texto não vazio: só confere se o esquema já aceitou o campo como texto.
static func _check_text(bundle: DataBundle, file_path: String, item: String, record: Dictionary, field: String, message: String) -> void:
	if typeof(record.get(field)) == TYPE_STRING and str(record[field]).strip_edges().is_empty():
		bundle.add_issue(file_path, item, field, message)


## O texto do campo precisa estar no conjunto permitido: só confere se o esquema já aceitou o campo como texto.
static func _check_choice(bundle: DataBundle, file_path: String, item: String, record: Dictionary, field: String, allowed: Array[String]) -> void:
	if typeof(record.get(field)) == TYPE_STRING and not allowed.has(str(record[field])):
		bundle.add_issue(file_path, item, field, "valor '%s' inválido; esperado um destes: %s" % [str(record[field]), ", ".join(allowed)])


## Resultado do carregamento: `items` e `tiers` (na ordem do arquivo) só valem se `result.ok` (mesmo padrão dos outros carregadores).
class LoadResult:
	extends RefCounted

	var result: Result
	var items: Array[ItemDef]
	var tiers: Array[ItemDef.QualityTier]

	func _init(load_result: Result, loaded_items: Array[ItemDef], loaded_tiers: Array[ItemDef.QualityTier]) -> void:
		result = load_result
		items = loaded_items
		tiers = loaded_tiers
