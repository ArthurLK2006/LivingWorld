extends GutTest
## E5-1 (S5a do piloto de materiais e ferramentas; plano de progressão, seção 8): o PONTO do primeiro nó de minério de ferro (`poi_iron_c`, em `data/world/pois.json`); o nó e o minério vêm na fatia seguinte. Confere o que o arquivo real precisa garantir sozinho: o ponto existe, é de coleta de minério (`ore_node`, o `kind` que a interação já trata como coleta), fica dentro do mapa, tem frase no catálogo de textos (a chave segue o nome do ponto) e NÃO encosta em lugar nenhum dos assentamentos (o ponto fica a 49 m do lugar mais perto; o teste exige 40 m, para que um ajuste de posição não o enfie numa vila).

const WORLD_DIR: String = "res://data/world"
const PLACES_FILE: String = "res://data/world/places.json"
const TEXT_FILE: String = "res://data/text/pt_br.json"
const IRON_POI: String = "poi_iron_c"
const GATHER_KIND: String = "ore_node"
const TEXT_KEY: String = "poi.poi_iron_c"
const MIN_DISTANCE_FROM_PLACES_M: float = 40.0
const CM_PER_M: float = 100.0

var _terrain: TerrainData
var _point: PointOfInterest


func before_all() -> void:
	var terrain_loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain_loaded.result.ok, terrain_loaded.result.message)
	_terrain = terrain_loaded.terrain
	var points_loaded: PointOfInterestLoader.LoadResult = PointOfInterestLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(points_loaded.result.ok, points_loaded.result.message)
	for point: PointOfInterest in points_loaded.points:
		if point.id == IRON_POI:
			_point = point


func test_the_iron_point_is_an_ore_gather_point_with_the_name_based_text_key() -> void:
	assert_not_null(_point, "O ponto '%s' existe em pois.json." % IRON_POI)
	if _point == null:
		return
	assert_eq(_point.kind, GATHER_KIND, "É ponto de coleta de minério.")
	assert_eq(_point.text_key, TEXT_KEY, "A chave de texto segue o nome do ponto.")


func test_the_iron_point_is_inside_the_map() -> void:
	assert_not_null(_point)
	if _point == null:
		return
	assert_true(_terrain.peek_height(_point.position.x, _point.position.z).result.ok, "O ponto está dentro do mapa.")


func test_the_iron_point_text_exists_and_is_not_empty() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEXT_FILE))
	assert_eq(typeof(parsed), TYPE_DICTIONARY)
	var texts: Dictionary = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	assert_true(texts.has(TEXT_KEY), "A chave '%s' existe em pt_br.json." % TEXT_KEY)
	assert_false(str(texts.get(TEXT_KEY, "")).strip_edges().is_empty(), "O texto do ponto não é vazio.")


func test_the_iron_point_keeps_at_least_forty_meters_from_every_place() -> void:
	assert_not_null(_point)
	if _point == null:
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLACES_FILE))
	assert_eq(typeof(parsed), TYPE_ARRAY)
	var places: Array = parsed if typeof(parsed) == TYPE_ARRAY else []
	assert_false(places.is_empty(), "O arquivo de lugares tem lugares.")
	var here: Vector2 = Vector2(_point.position.x, _point.position.z)
	for entry: Variant in places:
		var place: Dictionary = entry if typeof(entry) == TYPE_DICTIONARY else {}
		var there: Vector2 = Vector2(float(place.get("x_cm", 0)) / CM_PER_M, float(place.get("z_cm", 0)) / CM_PER_M)
		assert_gte(here.distance_to(there), MIN_DISTANCE_FROM_PLACES_M, "O ponto fica longe do lugar '%s'." % str(place.get("id", "?")))
