extends GutTest
## LW-148c C5-T1 (docs/modules/economy.md, 18.12 e "Testes previstos"; docs/modules/character.md, E11; docs/fase-5/dados.md): os DADOS e os VALIDADORES da venda do equipamento, SEM regra de jogo (o `item_value` e o `paid` são da C5-T2 e da C5-T3).
## (1) A coluna `value_bp` de `data/character/quality_tiers.json`, lida pelo `ItemDefsLoader`: inteiro de 1 a 100000 que NÃO decresce da faixa mais baixa à mais alta, com a faixa do Comum (a de menor qualidade, `common` nos dados) em 10000; valores decididos por Arthur em 01/12/2026: 10000, 20000 e 25000.
## (2) `data/economy/buyback_params.json`, lido pelo `BuybackParamsLoader`: UMA linha (`id` `buyback`) com `buyback_bp` inteiro de 1 a 10000 (vigente 5000); arquivo AUSENTE = sem venda e sem erro, como o dos bens forjáveis. INERTE: o `EconomySetup` ainda não liga o arquivo (C5-T4), então as definições são montadas à mão aqui.
## Valores esperados ESCRITOS À MÃO. Dado inválido falha apontando arquivo, item e campo, com tabelas montadas em memória; só o arquivo lido do disco usa pasta temporária. A guarda do jogo novo (mesmos bytes e hash de antes) é de `test_sale_hash_guard.gd`.

const CHARACTER_DIR: String = "res://data/character"
const ECONOMY_DIR: String = "res://data/economy"
const TIERS_FILE: String = "quality_tiers.json"
const BUYBACK_FILE: String = "buyback_params.json"
const CHARACTER_INVALID: String = "CHARACTER_DATA_INVALID"

var _temp_dirs: Array[DirAccess] = []


func after_each() -> void:
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


## Uma pasta temporária com os arquivos dados (nome -> texto); apagada no `after_each`.
func _write_dir(files: Dictionary[String, String]) -> String:
	var dir: DirAccess = DirAccess.create_temp("lw148ct1")
	_temp_dirs.append(dir)
	for file_name: String in files:
		var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(file_name), FileAccess.WRITE)
		file.store_string(files[file_name])
		file.close()
	return dir.get_current_dir()


func _read_rows(path: String) -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert_true(parsed is Array, "%s é uma lista JSON." % path)
	var rows: Array = []
	if parsed is Array:
		rows.assign(parsed)
	return rows


func _item() -> Dictionary:
	return {"id": "item_sword", "name_key": "item.item_sword.name", "slot": "weapon", "combat_def_id": "weapon_sword", "weight": 4, "base_value": 60, "durability_max": 100, "rarity": "common"}


func _tier(tier_id: String, min_quality: int, value_bp: Variant) -> Dictionary:
	return {"id": tier_id, "name_key": "quality_tier.%s.name" % tier_id, "min_quality": min_quality, "value_bp": value_bp}


## As três faixas de partida (Comum de 1, Bem-feito de 50 e Excelente de 80) com os `value_bp` dados.
func _tiers(common: Variant, well_made: Variant, excellent: Variant) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [_tier("common", 1, common), _tier("well_made", 50, well_made), _tier("excellent", 80, excellent)]
	return rows


## As faixas de partida (10000, 20000 e 25000) sem a coluna `value_bp` na faixa dada.
func _without_value_bp(tier_id: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = _tiers(10000, 20000, 25000)
	for row: Dictionary in rows:
		if row["id"] == tier_id:
			row.erase("value_bp")
	return rows


func _load_tiers(tiers: Array[Dictionary]) -> ItemDefsLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[ItemDefsLoader.ITEMS_TABLE] = [_item()]
	tables[ItemDefsLoader.TIERS_TABLE] = tiers
	return ItemDefsLoader.from_tables(tables, CHARACTER_DIR)


func _expect_tier_failure(label: String, tiers: Array[Dictionary], fragments: Array[String]) -> void:
	var loaded: ItemDefsLoader.LoadResult = _load_tiers(tiers)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, CHARACTER_INVALID, label)
	assert_true(loaded.items.is_empty() and loaded.tiers.is_empty(), "%s: falha não devolve itens nem faixas." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


## O par (id, `value_bp`) de cada faixa, na ordem do arquivo.
func _value_rows(tiers: Array[ItemDef.QualityTier]) -> Array:
	var rows: Array = []
	for tier: ItemDef.QualityTier in tiers:
		rows.append([tier.id, tier.value_bp])
	return rows


func _buyback_rows(value: Variant) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [{"id": "buyback", "buyback_bp": value}]
	return rows


func _load_buyback(records: Array[Dictionary]) -> BuybackParamsLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[BuybackParamsLoader.PARAMS_TABLE] = records
	return BuybackParamsLoader.from_tables(tables, ECONOMY_DIR)


func _expect_buyback_failure(label: String, records: Array[Dictionary], fragments: Array[String]) -> void:
	var loaded: BuybackParamsLoader.LoadResult = _load_buyback(records)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID, label)
	assert_null(loaded.params, "%s: falha não devolve parâmetro." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


# ---- value_bp das faixas de qualidade (character) ----

func test_the_real_tiers_carry_the_decided_value_bp_and_the_lowest_is_common_at_10000() -> void:
	var loaded: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir(CHARACTER_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var rows: Array = []
	for tier: ItemDef.QualityTier in loaded.tiers:
		rows.append([tier.id, tier.min_quality, tier.value_bp])
	assert_eq(rows, [["common", 1, 10000], ["well_made", 50, 20000], ["excellent", 80, 25000]] as Array, "Comum 10000, Bem-feito 20000 e Excelente 25000 (Arthur, 01/12/2026), nas faixas que começam em 1, 50 e 80.")
	assert_eq(loaded.tiers[0].id, "common", "A faixa de menor qualidade (a que começa em 1) é a `common`.")
	assert_eq(loaded.tiers[0].value_bp, 10000, "O Comum vale 10000: o base_value é o valor do Comum.")
	for index: int in range(1, loaded.tiers.size()):
		assert_true(loaded.tiers[index].value_bp > loaded.tiers[index - 1].value_bp, "A faixa '%s' vale mais que a anterior (Excelente > Bem-feito > Comum)." % loaded.tiers[index].id)
	assert_eq(_value_rows(ItemDefsLoader.load_dir().tiers), _value_rows(loaded.tiers), "Carregar duas vezes (a segunda pela pasta padrão) dá o mesmo.")


## A conta da 18.12 sobre os dados REAIS (a venda em si é da C5-T2 e da C5-T3): `item_value` = max(1, floor(base_value x value_bp / 10000)) e `paid` = max(1, floor(item_value x buyback_bp / 10000)). Em todo par item x faixa os dois são 1 ou mais e, em cada item, o Excelente paga mais que o Bem-feito, que paga mais que o Comum.
func test_every_item_and_tier_is_worth_and_pays_at_least_1_and_a_better_tier_pays_more() -> void:
	var loaded: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir(CHARACTER_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var buyback: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir(ECONOMY_DIR)
	assert_true(buyback.result.ok, buyback.result.message)
	assert_eq(loaded.items.size(), 3, "Os três equipamentos do jogo (espada, armadura leve e pesada).")
	var paid_by_item: Dictionary = {}
	for item: ItemDef in loaded.items:
		var paid: Array[int] = []
		for tier: ItemDef.QualityTier in loaded.tiers:
			var value: int = maxi(1, IntMath.floor_div(item.base_value * tier.value_bp, 10000))
			var payment: int = maxi(1, IntMath.floor_div(value * buyback.params.buyback_bp, 10000))
			assert_true(value >= 1 and payment >= 1, "%s na faixa %s vale %d e paga %d" % [item.id, tier.id, value, payment])
			paid.append(payment)
		assert_true(paid[2] > paid[1] and paid[1] > paid[0], "%s: Excelente > Bem-feito > Comum no pago, veio %s" % [item.id, str(paid)])
		paid_by_item[item.id] = paid
	assert_eq(paid_by_item, {"item_sword": [50, 100, 125], "item_armor_light": [35, 70, 87], "item_armor_heavy": [70, 140, 175]}, "O que o mercado paga com os valores de Arthur e a recompra vigente (5000), por conta à mão.")


func test_each_value_goes_to_its_own_field_and_the_extremes_are_accepted() -> void:
	var sets: Array[Array] = [[10000, 15000, 30000], [10000, 10000, 10000], [10000, 100000, 100000], [10000, 10001, 99999]]
	for values: Array in sets:
		var loaded: ItemDefsLoader.LoadResult = _load_tiers(_tiers(values[0], values[1], values[2]))
		assert_true(loaded.result.ok, loaded.result.message)
		assert_eq(_value_rows(loaded.tiers), [["common", values[0]], ["well_made", values[1]], ["excellent", values[2]]] as Array, "Cada coluna vai para o seu campo; o igual não é decréscimo e o teto 100000 vale.")
	var other_ids: ItemDefsLoader.LoadResult = _load_tiers([_tier("low", 1, 10000), _tier("high", 50, 40000)])
	assert_true(other_ids.result.ok, "Faixas de outros ids entram só por dado (o leitor não exige os ids): %s" % other_ids.result.message)
	assert_eq(_value_rows(other_ids.tiers), [["low", 10000], ["high", 40000]] as Array, "Ids novos, valores novos.")


func test_invalid_value_bp_is_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "coluna ausente no Bem-feito", "tiers": _without_value_bp("well_made"), "item": "well_made", "expect": ["campo 'value_bp'", "obrigatório ausente"]},
		{"label": "coluna ausente no Comum", "tiers": _without_value_bp("common"), "item": "common", "expect": ["campo 'value_bp'", "obrigatório ausente"]},
		{"label": "zero", "tiers": _tiers(10000, 0, 25000), "item": "well_made", "expect": ["campo 'value_bp'", "valor 0 abaixo do mínimo 1"]},
		{"label": "negativo", "tiers": _tiers(10000, -1, 25000), "item": "well_made", "expect": ["campo 'value_bp'", "valor -1 abaixo do mínimo 1"]},
		{"label": "tipo errado: decimal", "tiers": _tiers(10000, 20000.5, 25000), "item": "well_made", "expect": ["campo 'value_bp'", "tipo inválido"]},
		{"label": "tipo errado: texto", "tiers": _tiers(10000, "20000", 25000), "item": "well_made", "expect": ["campo 'value_bp'", "tipo inválido"]},
		{"label": "acima do teto de segurança", "tiers": _tiers(10000, 20000, 100001), "item": "excellent", "expect": ["campo 'value_bp'", "valor 100001 acima do máximo 100000"]},
		{"label": "DECRESCENTE: o Excelente abaixo do Bem-feito", "tiers": _tiers(10000, 20000, 15000), "item": "excellent", "expect": ["campo 'value_bp'", "menor que o da faixa anterior (well_made: 20000)", "encontrado 15000"]},
		{"label": "DECRESCENTE: o Bem-feito abaixo do Comum", "tiers": _tiers(10000, 9000, 25000), "item": "well_made", "expect": ["campo 'value_bp'", "menor que o da faixa anterior (common: 10000)", "encontrado 9000"]},
		{"label": "o Comum abaixo de 10000", "tiers": _tiers(9999, 20000, 25000), "item": "common", "expect": ["campo 'value_bp'", "deve valer exatamente 10000", "encontrado 9999"]},
		{"label": "o Comum acima de 10000", "tiers": _tiers(10001, 20000, 25000), "item": "common", "expect": ["campo 'value_bp'", "deve valer exatamente 10000", "encontrado 10001"]},
		{"label": "a faixa de MENOR qualidade vale 10000 mesmo com outro id", "tiers": [_tier("low", 1, 5000), _tier("high", 50, 20000)], "item": "low", "expect": ["campo 'value_bp'", "deve valer exatamente 10000", "encontrado 5000"]},
		{"label": "a faixa de id `common` vale 10000 mesmo fora da primeira posição", "tiers": [_tier("low", 1, 10000), _tier("common", 50, 12000)], "item": "common", "expect": ["campo 'value_bp'", "deve valer exatamente 10000", "encontrado 12000"]},
	]
	for test_case: Dictionary in cases:
		var tiers: Array[Dictionary] = []
		tiers.assign(test_case["tiers"])
		var fragments: Array[String] = [TIERS_FILE, "item '%s'" % test_case["item"]]
		var specific: Array[String] = []
		specific.assign(test_case["expect"])
		fragments.append_array(specific)
		_expect_tier_failure(test_case["label"], tiers, fragments)


func test_changing_only_the_json_changes_the_values_and_a_bad_file_is_refused_from_disk() -> void:
	var items_text: String = FileAccess.get_file_as_string(CHARACTER_DIR.path_join(ItemDefsLoader.ITEMS_FILE))
	var files: Dictionary[String, String] = {}
	files[ItemDefsLoader.ITEMS_FILE] = items_text
	files[TIERS_FILE] = JSON.stringify(_tiers(10000, 12345, 54321))
	var changed: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir(_write_dir(files))
	assert_true(changed.result.ok, changed.result.message)
	assert_eq(_value_rows(changed.tiers), [["common", 10000], ["well_made", 12345], ["excellent", 54321]] as Array, "Mudar o valor só no JSON muda o valor lido, sem tocar o código.")
	var bad_files: Dictionary[String, String] = {}
	bad_files[ItemDefsLoader.ITEMS_FILE] = items_text
	bad_files[TIERS_FILE] = JSON.stringify(_tiers(10000, 20000, 15000))
	var bad: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir(_write_dir(bad_files))
	assert_false(bad.result.ok, "A regra do conjunto vale também para o arquivo lido do disco.")
	assert_eq(bad.result.code, CHARACTER_INVALID)
	assert_string_contains(bad.result.message, TIERS_FILE)
	assert_string_contains(bad.result.message, "menor que o da faixa anterior")


# ---- buyback_params.json (economy) ----

func test_the_real_buyback_file_is_one_row_of_5000_and_loads() -> void:
	var rows: Array = _read_rows(ECONOMY_DIR.path_join(BUYBACK_FILE))
	assert_eq(rows.size(), 1, "O arquivo real tem UMA linha.")
	assert_eq(str(rows[0]["id"]), "buyback", "O id da linha é `buyback`.")
	assert_eq(int(rows[0]["buyback_bp"]), 5000, "O buyback_bp vigente é 5000 (o mercado paga a metade; a proposta de 6000 não está em vigor).")
	var loaded: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir(ECONOMY_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.params.buyback_bp, 5000)
	assert_eq(loaded.params.to_record(), {"id": "buyback", "buyback_bp": 5000}, "A linha reescrita dá o mesmo objeto.")
	assert_eq(BuybackParamsLoader.load_dir().params.to_record(), loaded.params.to_record(), "Carregar duas vezes (a segunda pela pasta padrão) dá o mesmo.")


func test_buyback_bp_reads_its_own_column_and_accepts_both_ends_of_the_range() -> void:
	var values: Array[int] = [1, 2500, 5000, 7000, 9999, 10000]
	for value: int in values:
		var loaded: BuybackParamsLoader.LoadResult = _load_buyback(_buyback_rows(value))
		assert_true(loaded.result.ok, loaded.result.message)
		assert_eq(loaded.params.buyback_bp, value, "O valor %d vai para o campo `buyback_bp` (os extremos 1 e 10000 valem)." % value)
		assert_eq(loaded.params.to_record(), {"id": "buyback", "buyback_bp": value}, "A linha reescrita dá o mesmo objeto.")


func test_invalid_buyback_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "zero (sem zero: com 0 o mínimo 1 ainda pagaria 1 moeda)", "rows": _buyback_rows(0), "expect": ["item 'buyback'", "campo 'buyback_bp'", "valor 0 abaixo do mínimo 1"]},
		{"label": "negativo", "rows": _buyback_rows(-1), "expect": ["item 'buyback'", "campo 'buyback_bp'", "valor -1 abaixo do mínimo 1"]},
		{"label": "acima de 10000", "rows": _buyback_rows(10001), "expect": ["item 'buyback'", "campo 'buyback_bp'", "valor 10001 acima do máximo 10000"]},
		{"label": "tipo errado: decimal", "rows": _buyback_rows(5000.5), "expect": ["item 'buyback'", "campo 'buyback_bp'", "tipo inválido"]},
		{"label": "tipo errado: texto", "rows": _buyback_rows("5000"), "expect": ["item 'buyback'", "campo 'buyback_bp'", "tipo inválido"]},
	]
	for test_case: Dictionary in cases:
		var rows: Array[Dictionary] = []
		rows.assign(test_case["rows"])
		var fragments: Array[String] = [BUYBACK_FILE]
		var specific: Array[String] = []
		specific.assign(test_case["expect"])
		fragments.append_array(specific)
		_expect_buyback_failure(test_case["label"], rows, fragments)
	var without_column: Array[Dictionary] = _buyback_rows(5000)
	without_column[0].erase("buyback_bp")
	_expect_buyback_failure("coluna ausente", without_column, [BUYBACK_FILE, "item 'buyback'", "campo 'buyback_bp'", "obrigatório ausente"])
	var wrong_id: Array[Dictionary] = _buyback_rows(5000)
	wrong_id[0]["id"] = "buyback_defaults"
	_expect_buyback_failure("id errado", wrong_id, [BUYBACK_FILE, "item 'buyback_defaults'", "campo 'id'", "o id da única linha deve ser 'buyback'"])
	var extra_column: Array[Dictionary] = _buyback_rows(5000)
	extra_column[0]["spread_bp"] = 100
	_expect_buyback_failure("campo desconhecido", extra_column, [BUYBACK_FILE, "item 'buyback'", "campo 'spread_bp'", "campo desconhecido"])


func test_only_one_buyback_row_is_accepted() -> void:
	var two_rows: Array[Dictionary] = _buyback_rows(5000)
	two_rows.append({"id": "buyback_other", "buyback_bp": 4000})
	_expect_buyback_failure("duas linhas", two_rows, [BUYBACK_FILE, "esperada exatamente 1 linha", "encontradas 2"])
	var repeated: Array[Dictionary] = _buyback_rows(5000)
	repeated.append({"id": "buyback", "buyback_bp": 4000})
	_expect_buyback_failure("a mesma linha duas vezes", repeated, [BUYBACK_FILE, "item 'buyback'", "campo 'id'", "id duplicado", "encontradas 2"])
	var none: Array[Dictionary] = []
	_expect_buyback_failure("nenhuma linha", none, [BUYBACK_FILE, "esperada exatamente 1 linha", "encontradas 0"])


func test_a_missing_buyback_file_means_no_sale_and_no_error_but_a_bad_present_file_fails() -> void:
	var missing: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir("res://data/economy_missing")
	assert_true(missing.result.ok, "O arquivo é opcional: pasta sem ele é sucesso (sem venda), não erro.")
	assert_null(missing.params, "Sem o arquivo não há parâmetro: nulo = sem venda.")
	var no_tables: Dictionary[String, Array] = {}
	var without_table: BuybackParamsLoader.LoadResult = BuybackParamsLoader.from_tables(no_tables, ECONOMY_DIR)
	assert_true(without_table.result.ok, "Sem a tabela em memória: o mesmo, sucesso.")
	assert_null(without_table.params)
	assert_null(EconomyDefinitions.new().buyback_params, "As definições novas nascem sem venda.")
	var bad_files: Dictionary[String, String] = {}
	bad_files[BUYBACK_FILE] = JSON.stringify(_buyback_rows(0))
	var bad: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir(_write_dir(bad_files))
	assert_false(bad.result.ok, "Arquivo presente e inválido falha: não vira 'sem venda'.")
	assert_eq(bad.result.code, EconomyCodes.DATA_INVALID)
	assert_null(bad.params)
	assert_string_contains(bad.result.message, BUYBACK_FILE)
	assert_string_contains(bad.result.message, "campo 'buyback_bp'")


func test_changing_only_the_json_changes_the_buyback_value_and_the_definitions_hold_it() -> void:
	var files: Dictionary[String, String] = {}
	files[BUYBACK_FILE] = JSON.stringify(_buyback_rows(7000))
	var loaded: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir(_write_dir(files))
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.params.buyback_bp, 7000, "Mudar o valor só no JSON muda o valor lido, sem tocar o código.")
	var definitions: EconomyDefinitions = EconomyDefinitions.new()
	definitions.buyback_params = loaded.params
	assert_eq(definitions.buyback_params.buyback_bp, 7000, "O campo novo das definições guarda o que foi lido.")
