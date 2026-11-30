extends GutTest
## LW-149a: data/character/origins.json, lido e validado pelo `OriginDefsLoader` (docs/fase-5/dados.md, `origins.json`; docs/modules/character.md, E6). O arquivo real traz as 3 origens EXCLUSIVAMENTE narrativas (campo, cidade e estrada), cada uma com a posição do local REAL do `world` (montado como o `app` monta: `TerrainLoader` e `SettlementLoader` sobre data/world); dado inválido falha apontando arquivo, item e campo, com tabelas montadas em memória (nada é gravado em disco). O kit inicial (um só, igual nas três) é de `test_starting_kit.gd`.

const DATA_DIR: String = "res://data/character"
const WORLD_DIR: String = "res://data/world"
const ORIGIN_COLUMNS: Array[String] = ["name_key", "birthplace_kind", "start_place_id", "story_key"]
## Os seis campos de uma origem (em ordem alfabética): os ÚNICOS que existem e os únicos em que as três podem diferir; nenhum de kit, nível, item ou relação.
const ORIGIN_FIELDS: Array[String] = ["birthplace_kind", "id", "name_key", "start_place_id", "start_position", "story_key"]
## As seis chaves de texto (provisórias) das três origens: nome e história de cada uma.
const TEXT_KEYS: Array[String] = ["origin.origin_field.name", "origin.origin_field.story", "origin.origin_city.name", "origin.origin_city.story", "origin.origin_road.name", "origin.origin_road.story"]

var _places: Array[Place] = []


func before_all() -> void:
	var terrain_loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain_loaded.result.ok, terrain_loaded.result.message)
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, terrain_loaded.terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	_places = settlements.places


## Três locais de mentira com posições DIFERENTES (o y é a altura do terreno ali): se o carregador trocar as posições entre as origens, a conferência pega.
func _fake_places() -> Array[Place]:
	var places: Array[Place] = [
		Place.new("p_field", "town", Place.KIND_HOME, Vector3(10.0, 1.5, 20.0), 5),
		Place.new("p_city", "town", Place.KIND_MARKET, Vector3(30.0, 2.5, 40.0), 8),
		Place.new("p_road", "town", Place.KIND_REST, Vector3(50.0, 3.5, 60.0), 12),
	]
	return places


func _origin(origin_id: String = "origin_field", kind: String = "field", place_id: String = "p_field") -> Dictionary:
	return {"id": origin_id, "name_key": "origin.%s.name" % origin_id, "birthplace_kind": kind, "start_place_id": place_id, "story_key": "origin.%s.story" % origin_id}


func _three() -> Array[Dictionary]:
	return [_origin("origin_field", "field", "p_field"), _origin("origin_city", "city", "p_city"), _origin("origin_road", "road", "p_road")]


func _load(origins: Array[Dictionary]) -> OriginDefsLoader.LoadResult:
	return _load_in(origins, _fake_places())


func _load_in(origins: Array[Dictionary], places: Array[Place]) -> OriginDefsLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[OriginDefsLoader.ORIGINS_TABLE] = origins
	return OriginDefsLoader.from_tables(tables, DATA_DIR, places)


func _expect_failure(label: String, loaded: OriginDefsLoader.LoadResult, fragments: Array[String]) -> void:
	assert_false(loaded.result.ok, "%s: deveria falhar." % label)
	assert_eq(loaded.result.code, "CHARACTER_DATA_INVALID", label)
	assert_true(loaded.origins.is_empty(), "%s: falha não devolve origens." % label)
	for fragment: String in fragments:
		assert_string_contains(loaded.result.message, fragment, "%s: a mensagem deveria citar '%s'." % [label, fragment])


## Cada origem como [linha do arquivo, posição de partida]: dá para comparar leituras.
func _snapshot(loaded: OriginDefsLoader.LoadResult) -> Array:
	var rows: Array = []
	for origin: OriginDef in loaded.origins:
		rows.append([origin.to_record(), origin.start_position])
	return rows


func _real_place(place_id: String) -> Place:
	for place: Place in _places:
		if place.id == place_id:
			return place
	return null


## Os campos (variáveis do script) do objeto, em ordem alfabética.
func _script_fields(object: Object) -> Array[String]:
	var fields: Array[String] = []
	for property: Dictionary in object.get_property_list():
		if (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			fields.append(str(property["name"]))
	fields.sort()
	return fields


func test_the_real_file_loads_the_three_origins_in_order_with_the_real_place_positions() -> void:
	var loaded: OriginDefsLoader.LoadResult = OriginDefsLoader.load_dir(DATA_DIR, _places)
	assert_true(loaded.result.ok, loaded.result.message)
	var rows: Array = []
	for origin: OriginDef in loaded.origins:
		rows.append([origin.id, origin.name_key, origin.birthplace_kind, origin.start_place_id, origin.story_key])
	var expected: Array = [
		["origin_field", "origin.origin_field.name", "field", "a_home_01", "origin.origin_field.story"],
		["origin_city", "origin.origin_city.name", "city", "b_market_01", "origin.origin_city.story"],
		["origin_road", "origin.origin_road.name", "road", "b_rest_01", "origin.origin_road.story"],
	]
	assert_eq(rows, expected, "As três origens de dados.md, na ordem do arquivo (a da estrada é provisória: b_rest_01).")
	# x e z escritos à mão a partir de data/world/places.json (x_cm/100 e z_cm/100): a_home_01, b_market_01 e b_rest_01.
	var expected_ground: Array[Vector2] = [Vector2(285.0, 542.0), Vector2(807.0, 653.0), Vector2(821.0, 653.0)]
	for index: int in mini(loaded.origins.size(), expected_ground.size()):
		var started: OriginDef = loaded.origins[index]
		var place: Place = _real_place(started.start_place_id)
		assert_not_null(place, "O local '%s' existe no world." % started.start_place_id)
		if place != null:
			assert_eq(started.start_position, place.position, "%s: a posição de partida é a do Place real (com a altura do terreno)." % started.id)
		assert_eq(Vector2(started.start_position.x, started.start_position.z), expected_ground[index], "%s: x e z batem com o places.json." % started.id)


func test_the_three_origins_differ_only_in_the_narrative_fields_and_the_start_position() -> void:
	var loaded: OriginDefsLoader.LoadResult = OriginDefsLoader.load_dir(DATA_DIR, _places)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.origins.size(), 3)
	if loaded.origins.size() != 3:
		return
	for origin: OriginDef in loaded.origins:
		assert_eq(_script_fields(origin), ORIGIN_FIELDS, "Uma origem só tem estes seis campos: nada de kit, nível, item nem relação inicial.")
		var columns: Array = origin.to_record().keys()
		columns.sort()
		assert_eq(columns, ["birthplace_kind", "id", "name_key", "start_place_id", "story_key"] as Array, "A linha do arquivo tem só as cinco colunas.")
	for field: String in ORIGIN_FIELDS:
		var seen: Dictionary = {}
		for origin: OriginDef in loaded.origins:
			seen[origin.get(field)] = true
		assert_eq(seen.size(), 3, "O campo '%s' é DIFERENTE nas três origens." % field)


func test_the_rows_written_and_read_again_give_the_same_objects_every_time() -> void:
	var first: Array = _snapshot(OriginDefsLoader.load_dir(DATA_DIR, _places))
	assert_eq(first.size(), 3)
	var written: Array[Dictionary] = []
	for pair: Array in first:
		written.append(pair[0])
	var parsed: Variant = JSON.parse_string(JSON.stringify(written))  # Variant: fronteira com o JSON, tipada logo abaixo.
	var rows: Array[Dictionary] = []
	rows.assign(parsed)
	var again: OriginDefsLoader.LoadResult = _load_in(rows, _places_of_the_real_origins())
	assert_true(again.result.ok, again.result.message)
	assert_eq(_snapshot(again), first, "Linhas reescritas e relidas dão as mesmas origens, com as mesmas posições.")
	assert_eq(_snapshot(OriginDefsLoader.load_dir(DATA_DIR, _places)), first, "Ler duas vezes dá o mesmo resultado.")


## Só os três locais de partida reais (os mesmos objetos do world), na ordem do arquivo.
func _places_of_the_real_origins() -> Array[Place]:
	var places: Array[Place] = []
	for place_id: String in ["a_home_01", "b_market_01", "b_rest_01"]:
		places.append(_real_place(place_id))
	return places


func test_each_column_goes_to_its_own_field_and_one_origin_is_enough() -> void:
	var loaded: OriginDefsLoader.LoadResult = _load(_three())
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.origins.size(), 3)
	var expected_positions: Array[Vector3] = [Vector3(10.0, 1.5, 20.0), Vector3(30.0, 2.5, 40.0), Vector3(50.0, 3.5, 60.0)]
	var expected_rows: Array[Dictionary] = _three()
	for index: int in mini(loaded.origins.size(), 3):
		assert_eq(loaded.origins[index].to_record(), expected_rows[index], "Cada coluna vai para o seu campo.")
		assert_eq(loaded.origins[index].start_position, expected_positions[index], "Cada origem recebe a posição do SEU local.")
	var single: OriginDefsLoader.LoadResult = _load([_origin("origin_road", "road", "p_road")])
	assert_true(single.result.ok, single.result.message)
	assert_eq(single.origins.size(), 1, "A tabela precisa de ao menos 1 linha: uma só vale.")
	assert_eq(single.origins[0].start_position, Vector3(50.0, 3.5, 60.0))


func test_a_missing_column_is_refused_for_each_column() -> void:
	for column: String in ORIGIN_COLUMNS:
		var row: Dictionary = _origin()
		row.erase(column)
		_expect_failure("coluna ausente: %s" % column, _load([row]), ["origins.json", "item 'origin_field'", "campo '%s'" % column, "obrigatório ausente"])


func test_invalid_rows_are_refused_pointing_at_file_item_and_field() -> void:
	var cases: Array[Dictionary] = [
		{"label": "tipo errado: número no nome", "set": {"name_key": 5}, "expect": ["campo 'name_key'", "tipo inválido"]},
		{"label": "tipo errado: número no tipo de nascimento", "set": {"birthplace_kind": 1}, "expect": ["campo 'birthplace_kind'", "tipo inválido"]},
		{"label": "tipo errado: booleano no local", "set": {"start_place_id": true}, "expect": ["campo 'start_place_id'", "tipo inválido"]},
		{"label": "tipo errado: decimal na história", "set": {"story_key": 7.5}, "expect": ["campo 'story_key'", "tipo inválido"]},
		{"label": "tipo de nascimento fora do vocabulário", "set": {"birthplace_kind": "sea"}, "expect": ["campo 'birthplace_kind'", "valor 'sea' inválido", "field, city, road"]},
		{"label": "tipo de nascimento vazio", "set": {"birthplace_kind": ""}, "expect": ["campo 'birthplace_kind'", "valor '' inválido"]},
		{"label": "tipo de nascimento com outra caixa", "set": {"birthplace_kind": "Field"}, "expect": ["campo 'birthplace_kind'", "valor 'Field' inválido"]},
		{"label": "local de partida que não existe", "set": {"start_place_id": "ghost_place"}, "expect": ["campo 'start_place_id'", "o local 'ghost_place' não existe"]},
		{"label": "local de partida vazio", "set": {"start_place_id": ""}, "expect": ["campo 'start_place_id'", "o local '' não existe"]},
		{"label": "local de partida com outra caixa", "set": {"start_place_id": "P_FIELD"}, "expect": ["campo 'start_place_id'", "o local 'P_FIELD' não existe"]},
		{"label": "chave de nome vazia", "set": {"name_key": "  "}, "expect": ["campo 'name_key'", "chave de texto vazia"]},
		{"label": "chave de história vazia", "set": {"story_key": ""}, "expect": ["campo 'story_key'", "chave de texto vazia"]},
		{"label": "id sem o prefixo origin_", "set": {"id": "field"}, "expect": ["campo 'id'", "origin_<nome>"]},
		{"label": "id só com o prefixo", "set": {"id": "origin_"}, "expect": ["campo 'id'", "origin_<nome>"]},
		{"label": "id com o prefixo só no meio", "set": {"id": "my_origin_field"}, "expect": ["campo 'id'", "origin_<nome>"]},
		{"label": "id fora de snake_case", "set": {"id": "Origin_field"}, "expect": ["campo 'id'", "id inválido"]},
		{"label": "campo desconhecido", "set": {"extra_column": 1}, "expect": ["campo 'extra_column'", "campo desconhecido"]},
		{"label": "a origem não tem bônus", "set": {"bonus": 5}, "expect": ["campo 'bonus'", "campo desconhecido"]},
		{"label": "a origem não tem nível de habilidade", "set": {"starting_skill_level": 1}, "expect": ["campo 'starting_skill_level'", "campo desconhecido"]},
		{"label": "a origem não tem item", "set": {"item_def_id": "item_sword"}, "expect": ["campo 'item_def_id'", "campo desconhecido"]},
		{"label": "a origem não tem relação inicial", "set": {"relation_id": "friend"}, "expect": ["campo 'relation_id'", "campo desconhecido"]},
	]
	for test_case: Dictionary in cases:
		var row: Dictionary = _origin()
		row.merge(test_case["set"], true)
		var fragments: Array[String] = ["origins.json", "item '%s'" % row["id"]]
		var specific: Array[String] = []
		specific.assign(test_case["expect"])
		fragments.append_array(specific)
		_expect_failure(test_case["label"], _load([row]), fragments)
	_expect_failure("id repetido", _load([_origin("origin_field", "field", "p_field"), _origin("origin_field", "city", "p_city")]), ["origins.json", "item 'origin_field'", "campo 'id'", "id duplicado"])
	_expect_failure("tipo de nascimento repetido", _load([_origin("origin_field", "field", "p_field"), _origin("origin_city", "field", "p_city")]), ["origins.json", "item 'origin_city'", "campo 'birthplace_kind'", "repetido", "origem 'origin_field'"])
	_expect_failure("tipo repetido entre linhas que não são vizinhas", _load([_origin("origin_field", "field", "p_field"), _origin("origin_city", "city", "p_city"), _origin("origin_road", "field", "p_road")]), ["item 'origin_road'", "campo 'birthplace_kind'", "repetido", "origem 'origin_field'"])
	_expect_failure("tabela de origens vazia", _load([]), ["origins.json", "esperada ao menos uma origem"])
	_expect_failure("nenhum local no world", _load_in(_three(), [] as Array[Place]), ["origins.json", "campo 'start_place_id'", "o local 'p_field' não existe"])


func test_missing_files_fail_naming_the_file() -> void:
	_expect_failure("pasta sem o arquivo", OriginDefsLoader.load_dir("res://data/character_missing", _fake_places()), ["origins.json", "arquivo não encontrado"])
	var no_tables: Dictionary[String, Array] = {}
	_expect_failure("sem a tabela", OriginDefsLoader.from_tables(no_tables, DATA_DIR, _fake_places()), ["origins.json", "arquivo não encontrado"])


func test_the_six_text_keys_exist_as_non_empty_text_and_the_origins_point_to_them() -> void:
	var texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts.result.ok, texts.result.message)
	for key: String in TEXT_KEYS:
		assert_true(texts.texts.has_key(key), "Falta a chave '%s' em data/text/pt_br.json." % key)
		assert_false(texts.texts.get_text(key).strip_edges().is_empty(), "A chave '%s' tem de ter texto." % key)
	var loaded: OriginDefsLoader.LoadResult = OriginDefsLoader.load_dir(DATA_DIR, _places)
	assert_true(loaded.result.ok, loaded.result.message)
	var pointed: Array[String] = []
	for origin: OriginDef in loaded.origins:
		pointed.append(origin.name_key)
		pointed.append(origin.story_key)
	pointed.sort()
	var expected: Array[String] = []
	expected.assign(TEXT_KEYS)
	expected.sort()
	assert_eq(pointed, expected, "As origens apontam para as seis chaves, e só para elas.")
