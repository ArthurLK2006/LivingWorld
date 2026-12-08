extends GutTest
## Todo arquivo de `assets/ui` tem origem e licença no manifesto da interface, com o tamanho e o SHA-256 atuais. Os `.import` e `.uid` são gerados pelo Godot e ficam fora.

const ASSETS: String = "res://assets/ui"
const MANIFEST: String = "res://docs/uxui/MANIFESTO_LICENCAS_UI.md"
const ROW_START: String = "| `assets/ui/"
const GENERATED: Array[String] = ["import", "uid"]
const FONT_EXTENSIONS: Array[String] = ["ttf", "otf", "woff", "woff2"]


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
	var families: Dictionary = {"IMFeENsc28P": "OFL-IMFellEnglishSC.txt", "EBGaramond": "OFL-EBGaramond.txt"}
	var checked: int = 0
	for path: String in _files(ASSETS):
		if not FONT_EXTENSIONS.has(path.get_extension().to_lower()):
			continue
		checked += 1
		var family: String = path.get_file().get_basename().get_slice("-", 0)
		assert_true(families.has(family), "letra sem licença conhecida: " + path.get_file())
		assert_true(FileAccess.file_exists(path.get_base_dir().path_join(families.get(family, "?"))), "falta o texto da licença de " + path.get_file())
	assert_gt(checked, 0, "há letras para conferir")


func _rows() -> Dictionary:
	var out: Dictionary = {}
	for line: String in FileAccess.get_file_as_string(MANIFEST).split("\n"):
		if line.begins_with(ROW_START):
			out[line.get_slice("`", 1)] = line
	return out


func _files(dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if not GENERATED.has(file.get_extension()):
			out.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(sub)))
	return out
