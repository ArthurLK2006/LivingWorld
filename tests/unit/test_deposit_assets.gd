extends GutTest
## Regra dos ativos das jazidas, equivalente à de assets/ui e de assets/characters. A tabela de apresentação (data/presentation/deposit_models.json) só aponta para pontos que existem
## em data/world/pois.json e para arquivos que existem; todo arquivo de assets/world/jazidas está nela com o tamanho e o SHA-256 atuais; a malha respeita o teto de triângulos e
## bate com o registrado; o `.glb.import` versionado liga a pós-importação da cor de vértice; o diretório respeita o teto de tamanho. E a leitura da tabela: o que aceita e o que recusa.

const POIS_PATH: String = "res://data/world/pois.json"
const ASSETS_DIR: String = "res://assets/world/jazidas"
const POST_IMPORT: String = "import_script/path=\"res://tools/visual/lwae/lw_post_import.gd\""
const MAX_DIR_BYTES: int = 20 * 1024 * 1024
const GENERATED: Array[String] = ["import", "uid"]
const OS_LITTER: Array[String] = [".DS_Store"]


func _table() -> DepositTable.LoadResult:
	var loaded: DepositTable.LoadResult = DepositTable.from_file()
	assert_true(loaded.result.ok, "a tabela real carrega: " + loaded.result.message)
	return loaded


func test_every_row_points_at_a_real_poi_and_a_real_file() -> void:
	var loaded: DepositTable.LoadResult = _table()
	assert_gt(loaded.deposits.size(), 0, "a tabela tem jazidas")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(POIS_PATH))  # Variant: fronteira com JSON
	assert_true(parsed is Array, "pois.json é uma lista")
	var poi_ids: Array[String] = []
	for row: Variant in (parsed as Array):
		poi_ids.append(str((row as Dictionary).get("id", "")))
	for deposit: DepositTable.Deposit in loaded.deposits:
		assert_true(poi_ids.has(deposit.poi_id), "o ponto não existe em pois.json: " + deposit.poi_id)
		assert_true(loaded.models.has(deposit.model_id), "modelo sem registro: " + deposit.model_id)
	for model: DepositTable.Model in loaded.models.values():
		assert_true(FileAccess.file_exists(model.path), "arquivo ausente: " + model.path)


func test_every_file_is_registered_with_its_current_size_and_hash() -> void:
	var loaded: DepositTable.LoadResult = _table()
	var registered: Array[String] = []
	for model: DepositTable.Model in loaded.models.values():
		registered.append(model.path)
		assert_eq(FileAccess.open(model.path, FileAccess.READ).get_length(), model.bytes, "tamanho diferente do registrado: " + model.path)
		assert_eq(FileAccess.get_sha256(model.path), model.sha256, "SHA-256 diferente do registrado: " + model.path)
	var files: PackedStringArray = _files(ASSETS_DIR)
	assert_gt(files.size(), 0, "há arquivos de jazida para conferir")
	for path: String in files:
		if not GENERATED.has(path.get_extension()):
			assert_true(registered.has(path), "arquivo sem registro na tabela: " + path)


func test_the_mesh_respects_the_triangle_ceiling_and_matches_the_registered_count() -> void:
	for model: DepositTable.Model in _table().models.values():
		var instance: Node = (load(model.path) as PackedScene).instantiate()
		var triangles: int = 0
		for node: Node in instance.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (node as MeshInstance3D).mesh
			for surface: int in mesh.get_surface_count():
				triangles += IntMath.floor_div(mesh.surface_get_array_index_len(surface), 3)
		instance.free()
		assert_between(triangles, 1, DepositTable.MAX_TRIANGLES, "triângulos de " + model.id)
		assert_eq(triangles, model.triangles, "triângulos diferentes do registrado: " + model.id)


func test_the_versioned_import_turns_on_the_vertex_colors_and_the_directory_is_small() -> void:
	for model: DepositTable.Model in _table().models.values():
		assert_true(FileAccess.get_file_as_string(model.path + ".import").contains(POST_IMPORT), "o .import não liga a pós-importação da cor de vértice: " + model.path)
	var total: int = 0
	for path: String in _files(ASSETS_DIR):
		total += FileAccess.open(path, FileAccess.READ).get_length()
	assert_between(total, 1, MAX_DIR_BYTES, "tamanho do diretório de jazidas, em bytes")


func test_the_reader_accepts_the_good_table() -> void:
	var loaded: DepositTable.LoadResult = DepositTable.parse(JSON.stringify(_good()), "teste")
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.deposits.size(), 1)
	assert_eq(loaded.models["m"].triangles, 10)


func test_the_reader_refuses_a_bad_table_with_the_reason_and_leaves_no_rows() -> void:
	var cases: Dictionary[String, Dictionary] = {}
	for text: String in ["", "[]"]:
		assert_false(DepositTable.parse(text, "teste").result.ok, "texto recusado: " + text)
	var data: Dictionary = _good()
	data["version"] = 2
	cases["'version' deve ser"] = data
	data = _good()
	data["extra"] = 1
	cases["campo desconhecido 'extra'"] = data
	data = _good()
	data["models"][0]["triangles"] = DepositTable.MAX_TRIANGLES + 1
	cases["passa do teto"] = data
	data = _good()
	data["models"][0]["bytes"] = 1.5
	cases["inteiro positivo"] = data
	data = _good()
	data["models"][0]["path"] = "res://assets/outra/m.glb"
	cases["'path' deve ficar em"] = data
	data = _good()
	data["deposits"][0]["model"] = "inexistente"
	cases["não está em 'models'"] = data
	data = _good()
	data["deposits"].append({"poi_id": "p", "model": "m"})
	cases["repetido"] = data
	for expected: String in cases:
		var loaded: DepositTable.LoadResult = DepositTable.parse(JSON.stringify(cases[expected]), "teste")
		assert_false(loaded.result.ok, "recusada: " + expected)
		assert_true(loaded.result.message.contains(expected), "o motivo cita '%s': %s" % [expected, loaded.result.message])
		assert_eq(loaded.result.code, DepositTable.CODE_INVALID)
		assert_true(loaded.models.is_empty() and loaded.deposits.is_empty(), "falha não deixa linhas")


## Uma tabela mínima e certa, para os testes de leitura estragarem uma coisa de cada vez.
func _good() -> Dictionary:
	return {
		"version": 1,
		"models": [{"id": "m", "path": ASSETS_DIR + "/m.glb", "bytes": 1, "sha256": "a".repeat(DepositTable.SHA256_LENGTH), "triangles": 10}],
		"deposits": [{"poi_id": "p", "model": "m"}],
	}


## Os arquivos de `dir` e das subpastas, ocultos inclusos, menos o lixo do Finder.
func _files(dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var access: DirAccess = DirAccess.open(dir)
	if access == null:
		return out
	access.include_hidden = true
	for file: String in access.get_files():
		if not OS_LITTER.has(file):
			out.append(dir.path_join(file))
	for sub: String in access.get_directories():
		out.append_array(_files(dir.path_join(sub)))
	return out
