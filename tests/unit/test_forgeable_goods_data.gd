extends GutTest
## LW-148 T2a (docs/modules/economy.md, 18.3 e 18.11; docs/fase-5/dados.md): os dados dos bens forjáveis (`data/economy/forgeable_goods.json`) e o `ForgeableGoodLoader`. A partida é ESCRITA À MÃO a partir do `dados.md`
## (`forge_metal__player`); as invariantes (ids únicos, referências existentes e a regra (2) do `dados.md`: o `good_id` de toda receita de `forge_recipes.json` está em `forgeable_goods.json` para o `player`) são CALCULADAS dos
## arquivos reais, lidos crus (sem passar pelo leitor). Dado inválido falha apontando arquivo, item e campo, com tabelas em memória; só o arquivo presente e inválido toca o disco (pasta temporária).

const DATA_DIR: String = "res://data/economy"
const FORGEABLE_FILE: String = "forgeable_goods.json"
const GOODS_PATH: String = "res://data/economy/goods.json"
const KINDS_PATH: String = "res://data/economy/owner_kinds.json"
const FORGEABLE_PATH: String = "res://data/economy/forgeable_goods.json"
## Os dados da T1 (receitas do jogador, já no `main`): a regra (2) roda sobre eles; sem o arquivo o teste FALHA.
const RECIPES_PATH: String = "res://data/character/forge_recipes.json"
const PLAYER: String = "player"

var _goods: Array[GoodDef] = []
var _kinds: Array[OwnerKindDef] = []
var _temp_dirs: Array[DirAccess] = []


func before_all() -> void:
	var setup: EconomySetup = EconomySetup.from_dir(DATA_DIR)
	_goods = setup.definitions.goods
	_kinds = setup.definitions.kinds


func after_each() -> void:
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


func _record() -> Dictionary:
	return {"id": "forge_metal__player", "good_id": "metal", "owner_kind_id": PLAYER}


func _load(records: Array[Dictionary]) -> ForgeableGoodLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[ForgeableGoodLoader.FORGEABLE_TABLE] = records
	return ForgeableGoodLoader.from_tables(tables, DATA_DIR, _goods, _kinds)


func _expect_failure(label: String, records: Array[Dictionary], fragments: Array[String]) -> void:
	var loaded: ForgeableGoodLoader.LoadResult = _load(records)
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, EconomyCodes.DATA_INVALID, label)
	assert_true(loaded.entries.is_empty(), "%s: falha não devolve linha." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


func _triples(entries: Array[ForgeableGoodDef]) -> Array:
	var triples: Array = []
	for entry: ForgeableGoodDef in entries:
		triples.append([entry.id, entry.good_id, entry.owner_kind_id])
	return triples


func _read_rows(path: String) -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert_true(parsed is Array, "%s deveria ser uma lista." % path)
	var rows: Array = []
	if parsed is Array:
		rows = parsed
	return rows


func _ids_of(rows: Array) -> Array[String]:
	var ids: Array[String] = []
	for row: Dictionary in rows:
		ids.append(str(row["id"]))
	return ids


## A regra (2) do `dados.md`, SEM número fixo: os `good_id` das receitas que NÃO estão em `forgeable_goods` para `kind_id`, na ordem das receitas (sem repetir).
func _unforgeable_recipe_goods(recipes: Array, entries: Array, kind_id: String) -> Array[String]:
	var forgeable: Array[String] = []
	for entry: Dictionary in entries:
		if str(entry["owner_kind_id"]) == kind_id:
			forgeable.append(str(entry["good_id"]))
	var missing: Array[String] = []
	for recipe: Dictionary in recipes:
		var good_id: String = str(recipe["good_id"])
		if not forgeable.has(good_id) and not missing.has(good_id):
			missing.append(good_id)
	return missing


func test_the_real_file_loads_the_starting_row_of_the_data_doc() -> void:
	assert_false(_goods.is_empty(), "Os bens reais carregaram.")
	assert_false(_kinds.is_empty(), "Os tipos de dono reais carregaram.")
	var loaded: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.load_dir(DATA_DIR, _goods, _kinds)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(_triples(loaded.entries), [["forge_metal__player", "metal", "player"], ["forge_ore__player", "ore", "player"], ["forge_iron_ore__player", "iron_ore", "player"], ["forge_iron_bar__player", "iron_bar", "player"], ["forge_steel_bar__player", "steel_bar", "player"]], "Partida: o metal e o minério (a fundição do bronze), o minério e a barra de ferro (S5b) e a barra de aço (S6), só para o jogador.")
	assert_eq(_triples(ForgeableGoodLoader.load_dir(DATA_DIR, _goods, _kinds).entries), _triples(loaded.entries), "Carregar duas vezes dá o mesmo.")


func test_the_real_rows_have_unique_ids_and_cite_goods_and_kinds_that_exist() -> void:
	var rows: Array = _read_rows(FORGEABLE_PATH)
	var ids: Array[String] = _ids_of(rows)
	var good_ids: Array[String] = _ids_of(_read_rows(GOODS_PATH))
	var kind_ids: Array[String] = _ids_of(_read_rows(KINDS_PATH))
	assert_false(rows.is_empty(), "A partida tem ao menos uma linha.")
	for row: Dictionary in rows:
		var item: String = str(row["id"])
		assert_eq(ids.count(item), 1, "%s: id único." % item)
		assert_true(good_ids.has(str(row["good_id"])), "%s: o bem '%s' existe em goods.json." % [item, row["good_id"]])
		assert_true(kind_ids.has(str(row["owner_kind_id"])), "%s: o tipo '%s' existe em owner_kinds.json." % [item, row["owner_kind_id"]])
		assert_eq(item, "forge_%s__%s" % [row["good_id"], row["owner_kind_id"]], "%s: o id é forge_<bem>__<tipo de dono>." % item)
	assert_true(ids.has("forge_metal__player"), "A linha da partida existe.")


## A regra (2) do `dados.md` nos arquivos reais (`forge_recipes.json` é da T1 e já está no `main`; a lógica da regra também é provada abaixo com tabelas sintéticas).
func test_every_real_recipe_good_is_forgeable_by_the_player() -> void:
	assert_true(FileAccess.file_exists(RECIPES_PATH), "Os dados da T1 existem: %s" % RECIPES_PATH)
	if not FileAccess.file_exists(RECIPES_PATH):
		return
	var recipes: Array = _read_rows(RECIPES_PATH)
	assert_false(recipes.is_empty(), "Há receitas nos dados reais.")
	assert_eq(_unforgeable_recipe_goods(recipes, _read_rows(FORGEABLE_PATH), PLAYER), [] as Array[String], "O good_id de TODA receita está em forgeable_goods.json para o player.")


func test_the_recipe_rule_catches_a_good_that_is_missing_for_the_player() -> void:
	var recipes: Array = [{"id": "r_a", "good_id": "metal"}, {"id": "r_b", "good_id": "wood"}, {"id": "r_c", "good_id": "wood"}]
	var real: Array = _read_rows(FORGEABLE_PATH)
	assert_eq(_unforgeable_recipe_goods(recipes, real, PLAYER), ["wood"] as Array[String], "A receita de madeira não tem linha: a regra aponta o bem uma vez só.")
	var other_kind: Array = real.duplicate()
	other_kind.append({"id": "forge_wood__npc", "good_id": "wood", "owner_kind_id": "npc"})
	assert_eq(_unforgeable_recipe_goods(recipes, other_kind, PLAYER), ["wood"] as Array[String], "Uma linha de OUTRO tipo de dono não vale para o player.")
	var fixed: Array = real.duplicate()
	fixed.append({"id": "forge_wood__player", "good_id": "wood", "owner_kind_id": PLAYER})
	assert_eq(_unforgeable_recipe_goods(recipes, fixed, PLAYER), [] as Array[String], "Com a linha do player a regra passa.")
	assert_eq(_unforgeable_recipe_goods(recipes, [] as Array, PLAYER), ["metal", "wood"] as Array[String], "Sem nenhuma linha, todo bem de receita falha.")


func test_a_new_row_only_by_json_loads_without_any_code_change() -> void:
	var extra: Dictionary = {"id": "forge_wood__player", "good_id": "wood", "owner_kind_id": PLAYER}
	var other_kind: Dictionary = {"id": "forge_metal__npc", "good_id": "metal", "owner_kind_id": "npc"}
	var loaded: ForgeableGoodLoader.LoadResult = _load([_record(), extra, other_kind])
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(_triples(loaded.entries), [["forge_metal__player", "metal", "player"], ["forge_wood__player", "wood", "player"], ["forge_metal__npc", "metal", "npc"]], "Entra na ordem do arquivo, sem mudar código.")


func test_invalid_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "campo ausente: owner_kind_id", "erase": "owner_kind_id", "expect": [FORGEABLE_FILE, "item 'forge_metal__player'", "campo 'owner_kind_id'", "obrigatório ausente"]},
		{"label": "campo ausente: good_id", "erase": "good_id", "expect": [FORGEABLE_FILE, "item 'forge_metal__player'", "campo 'good_id'", "obrigatório ausente"]},
		{"label": "tipo errado: good_id", "set": {"good_id": 5}, "expect": ["item 'forge_metal__player'", "campo 'good_id'", "tipo inválido"]},
		{"label": "tipo errado: owner_kind_id", "set": {"owner_kind_id": ["player"]}, "expect": ["item 'forge_metal__player'", "campo 'owner_kind_id'", "tipo inválido"]},
		{"label": "campo desconhecido", "set": {"extra_column": 1}, "expect": ["item 'forge_metal__player'", "campo 'extra_column'", "campo desconhecido"]},
		{"label": "id fora de snake_case", "set": {"id": "Forge_Metal"}, "expect": ["item 'Forge_Metal'", "campo 'id'", "snake_case"]},
		{"label": "bem que não existe", "set": {"id": "forge_ghost_good__player", "good_id": "ghost_good"}, "expect": [FORGEABLE_FILE, "item 'forge_ghost_good__player'", "campo 'good_id'", "ghost_good"]},
		{"label": "tipo de dono que não existe", "set": {"id": "forge_metal__ghost_kind", "owner_kind_id": "ghost_kind"}, "expect": [FORGEABLE_FILE, "item 'forge_metal__ghost_kind'", "campo 'owner_kind_id'", "ghost_kind"]},
		{"label": "id que não bate com o par", "set": {"id": "forge_metal__npc"}, "expect": [FORGEABLE_FILE, "item 'forge_metal__npc'", "campo 'id'", "forge_metal__player"]},
	]
	for test_case: Dictionary in cases:
		var row: Dictionary = _record()
		if test_case.has("erase"):
			row.erase(test_case["erase"])
		else:
			row.merge(test_case["set"], true)
		var records: Array[Dictionary] = [row]
		var fragments: Array[String] = []
		fragments.assign(test_case["expect"])
		_expect_failure(test_case["label"], records, fragments)
	var twice: Array[Dictionary] = [_record(), _record()]
	_expect_failure("id repetido (par repetido)", twice, [FORGEABLE_FILE, "item 'forge_metal__player'", "campo 'id'", "id duplicado"])


func test_a_missing_file_is_an_empty_list_and_a_present_invalid_file_fails() -> void:
	var missing: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.load_dir("res://data/economy_missing", _goods, _kinds)
	assert_true(missing.result.ok, "O arquivo é opcional: pasta sem ele dá lista vazia e sucesso.")
	assert_true(missing.entries.is_empty())
	var no_tables: Dictionary[String, Array] = {}
	var without_table: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.from_tables(no_tables, DATA_DIR, _goods, _kinds)
	assert_true(without_table.result.ok and without_table.entries.is_empty(), "Sem a tabela em memória: lista vazia.")
	var dir: DirAccess = DirAccess.create_temp("lw148t2a")
	_temp_dirs.append(dir)
	var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(FORGEABLE_FILE), FileAccess.WRITE)
	file.store_string("[{\"id\": \"forge_metal__player\", \"good_id\": \"ghost_good\", \"owner_kind_id\": \"player\"}]")
	file.close()
	var invalid: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.load_dir(dir.get_current_dir(), _goods, _kinds)
	assert_false(invalid.result.ok, "Arquivo presente e inválido falha: não vira lista vazia.")
	assert_eq(invalid.result.code, EconomyCodes.DATA_INVALID)
	assert_string_contains(invalid.result.message, FORGEABLE_FILE)
	assert_string_contains(invalid.result.message, "campo 'good_id'")
