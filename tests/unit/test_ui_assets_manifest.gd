extends GutTest
## Todo arquivo de `assets/ui` tem origem e licença no manifesto da interface, com o tamanho e o SHA-256 atuais. Ficam fora só os `.import` e `.uid` (gerados pelo Godot) e o `.DS_Store` (lixo do Finder, ignorado pelo Git); um arquivo OCULTO (nome que começa com ponto) vale como qualquer outro.

const ASSETS: String = "res://assets/ui"
const MANIFEST: String = "res://docs/uxui/MANIFESTO_LICENCAS_UI.md"
const ROW_START: String = "| `assets/ui/"
const GENERATED: Array[String] = ["import", "uid"]
const OS_LITTER: Array[String] = [".DS_Store"]
const FONT_EXTENSIONS: Array[String] = ["ttf", "otf", "woff", "woff2"]
## A pasta de prova da listagem: o que se cria nela e o que a listagem tem de devolver (em ordem), sem o prefixo da pasta.
const PROBE_FILES: Array[String] = ["visible.png", ".hidden.png", "texture.webp.import", "script.gd.uid", ".DS_Store", "sub/.deep.webp", ".dir/inside.png"]
const PROBE_LISTED: Array[String] = [".dir/inside.png", ".hidden.png", "sub/.deep.webp", "visible.png"]

var _probe: DirAccess


func after_each() -> void:
	if _probe != null:
		_remove_tree(_probe.get_current_dir())
		_probe = null


func test_every_ui_asset_is_registered_with_its_current_size_and_hash() -> void:
	var rows: Dictionary = _rows()
	var files: PackedStringArray = _files(ASSETS)
	assert_gt(files.size(), 0, "há arquivos de interface para conferir")
	for path: String in files:
		var relative: String = path.trim_prefix("res://")
		var row: String = rows.get(relative, "")
		assert_ne(row, "", "sem registro no manifesto: " + relative)
		var size: int = FileAccess.open(path, FileAccess.READ).get_length()
		assert_true(row.contains("| %d |" % size), "tamanho diferente do registrado: " + relative)
		assert_true(row.contains(FileAccess.get_sha256(path)), "SHA-256 diferente do registrado: " + relative)
		assert_ne(row.get_slice("|", 4).strip_edges(), "", "sem licença ou origem no manifesto: " + relative)


func test_the_manifest_has_no_row_for_a_file_that_is_gone() -> void:
	var rows: Dictionary = _rows()
	assert_gt(rows.size(), 0, "o manifesto tem linhas de tabela")
	for relative: String in rows:
		assert_true(FileAccess.file_exists("res://" + relative), "registrado e ausente: " + relative)


func test_every_font_has_its_license_text_beside_it() -> void:
	var families: Dictionary = {"IMFeENsc28P": "OFL-IMFellEnglishSC.txt", "EBGaramond": "OFL-EBGaramond.txt", "Lora": "OFL-Lora.txt", "Figtree": "OFL-Figtree.txt"}
	var checked: int = 0
	for path: String in _files(ASSETS):
		if not FONT_EXTENSIONS.has(path.get_extension().to_lower()):
			continue
		checked += 1
		var family: String = path.get_file().get_basename().get_slice("-", 0)
		assert_true(families.has(family), "letra sem licença conhecida: " + path.get_file())
		assert_true(FileAccess.file_exists(path.get_base_dir().path_join(families.get(family, "?"))), "falta o texto da licença de " + path.get_file())
	assert_gt(checked, 0, "há letras para conferir")


func test_the_listing_sees_hidden_files_and_skips_only_what_godot_and_the_finder_make() -> void:
	_probe = DirAccess.create_temp("lw_ui_manifest_probe")
	assert_not_null(_probe, "a pasta temporária da prova nasce")
	if _probe == null:
		return
	var dir: String = _probe.get_current_dir()
	for relative: String in PROBE_FILES:
		DirAccess.make_dir_recursive_absolute(dir.path_join(relative).get_base_dir())
		var created: FileAccess = FileAccess.open(dir.path_join(relative), FileAccess.WRITE)
		assert_not_null(created, "a prova cria " + relative)
		if created != null:
			created.store_string("x")
			created.close()
	var listed: Array[String] = []
	for path: String in _files(dir):
		listed.append(path.trim_prefix(dir + "/"))
	listed.sort()
	assert_eq(listed, PROBE_LISTED, "entram os arquivos comuns e os OCULTOS (também em subpasta e em pasta oculta); ficam fora o `.import`, o `.uid` e o `.DS_Store`")


func _rows() -> Dictionary:
	var out: Dictionary = {}
	for line: String in FileAccess.get_file_as_string(MANIFEST).split("\n"):
		if line.begins_with(ROW_START):
			out[line.get_slice("`", 1)] = line
	return out


## Os arquivos de `dir` e das subpastas, ocultos inclusos (`get_files_at` os esconde), menos o que o Godot e o Finder geram.
func _files(dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var access: DirAccess = DirAccess.open(dir)
	if access == null:
		return out
	access.include_hidden = true
	for file: String in access.get_files():
		if not OS_LITTER.has(file) and not GENERATED.has(file.get_extension()):
			out.append(dir.path_join(file))
	for sub: String in access.get_directories():
		out.append_array(_files(dir.path_join(sub)))
	return out


## Apaga `dir` por inteiro, ocultos inclusos.
func _remove_tree(dir: String) -> void:
	var access: DirAccess = DirAccess.open(dir)
	if access == null:
		return
	access.include_hidden = true
	for file: String in access.get_files():
		DirAccess.remove_absolute(dir.path_join(file))
	for sub: String in access.get_directories():
		_remove_tree(dir.path_join(sub))
	DirAccess.remove_absolute(dir)
