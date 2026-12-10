extends GutTest
## P44: a ferramenta grava as texturas dos personagens em WebP sem perdas no esforço máximo (`process_quaternius.encode_texture`) e os
## arquivos versionados são sem perdas e bem menores que o padrão do Godot. Nas duas texturas de olho (256 px, rápidas). Compara
## codificações feitas NESTA máquina, porque os bytes do WebP podem variar entre sistemas; do arquivo versionado cobra o formato sem
## perdas e o tamanho. Sem os pacotes originais.

const Tool = preload("res://tools/assets/process_quaternius.gd")
const EYES: PackedStringArray = ["res://assets/characters/quaternius/base/textures/T_Eye_Brown.webp",
	"res://assets/characters/quaternius/base/textures/T_Eye_Normal.webp"]

var _original: Array = []


func before_each() -> void:
	_original = _settings()


func after_each() -> void:
	_use(_original[0], _original[1])


func _settings() -> Array:
	return [ProjectSettings.get_setting(Tool.WEBP_METHOD_KEY), ProjectSettings.get_setting(Tool.WEBP_FACTOR_KEY)]


func _use(method: int, factor: float) -> void:
	ProjectSettings.set_setting(Tool.WEBP_METHOD_KEY, method)
	ProjectSettings.set_setting(Tool.WEBP_FACTOR_KEY, factor)


func test_the_tool_uses_the_maximum_effort_and_the_versioned_files_are_lossless() -> void:
	assert_eq([Tool.WEBP_METHOD, Tool.WEBP_FACTOR], [6, 100.0], "método 6, fator 100")
	for path: String in EYES:
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		assert_eq(bytes.slice(12, 16).get_string_from_ascii(), "VP8L", path + ": sem perdas")
		var img: Image = Image.new()
		assert_eq(img.load_webp_from_buffer(bytes), OK, path)
		var written: PackedByteArray = Tool.encode_texture(img)
		var default_size: int = img.save_webp_to_buffer(false, 1.0).size()
		_use(6, 100.0)
		assert_eq(written, img.save_webp_to_buffer(false, 1.0), path + ": a ferramenta grava no método 6, fator 100")
		_use(_original[0], _original[1])
		assert_lt(float(bytes.size()), default_size * 0.95, path + ": o versionado é bem menor que o padrão do Godot (controle)")
		assert_lt(float(bytes.size()), written.size() * 1.01, path + ": e do tamanho que a ferramenta grava")


func test_encoding_is_lossless_and_leaves_the_project_settings_as_they_were() -> void:
	_use(1, 10.0)  # valores marcadores: nem o padrão nem os da ferramenta
	var img: Image = Image.create_empty(5, 3, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.4, 0.6, 0.5))
	img.set_pixel(1, 2, Color(0.9, 0.1, 0.3, 1.0))
	var back: Image = Image.new()
	assert_eq(back.load_webp_from_buffer(Tool.encode_texture(img)), OK)
	assert_eq(back.get_format(), img.get_format(), "mesmo formato, com transparência parcial")
	assert_eq(back.get_data(), img.get_data(), "mesmos pixels")
	assert_eq(_settings(), [1, 10.0], "o ajuste do compressor vale só durante a gravação")


func test_an_empty_image_gives_no_bytes() -> void:
	assert_eq(Tool.encode_texture(null), PackedByteArray(), "sem imagem")
	assert_eq(Tool.encode_texture(Image.new()), PackedByteArray(), "imagem vazia")
