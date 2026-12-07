extends GutTest
## P44: as texturas versionadas dos personagens são o que a ferramenta grava (`process_quaternius.encode_texture`: WebP sem perdas no
## esforço máximo). Confere nas duas texturas de olho (256 px, rápidas); as outras 22 saem do mesmo caminho. Sem os pacotes originais.

const Tool = preload("res://tools/assets/process_quaternius.gd")
const EYES: PackedStringArray = ["res://assets/characters/quaternius/base/textures/T_Eye_Brown.webp",
	"res://assets/characters/quaternius/base/textures/T_Eye_Normal.webp"]


func _settings() -> Array:
	return [ProjectSettings.get_setting(Tool.WEBP_METHOD_KEY), ProjectSettings.get_setting(Tool.WEBP_FACTOR_KEY)]


func test_versioned_eye_textures_are_exactly_what_the_tool_writes() -> void:
	for path: String in EYES:
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var img: Image = Image.new()
		assert_eq(img.load_webp_from_buffer(bytes), OK, path)
		assert_eq(Tool.encode_texture(img), bytes, path + ": a ferramenta grava o arquivo versionado")
		assert_gt(img.save_webp_to_buffer(false, 1.0).size(), bytes.size(), path + ": o padrão do Godot daria um arquivo maior (controle)")


func test_encoding_is_lossless_and_leaves_the_project_settings_as_they_were() -> void:
	var original: Array = _settings()
	ProjectSettings.set_setting(Tool.WEBP_METHOD_KEY, 1)  # valores marcadores: nem o padrão nem os da ferramenta
	ProjectSettings.set_setting(Tool.WEBP_FACTOR_KEY, 10.0)
	var img: Image = Image.create_empty(5, 3, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.4, 0.6, 0.5))
	img.set_pixel(1, 2, Color(0.9, 0.1, 0.3, 1.0))
	var back: Image = Image.new()
	assert_eq(back.load_webp_from_buffer(Tool.encode_texture(img)), OK)
	assert_eq(back.get_format(), img.get_format(), "mesmo formato, com transparência parcial")
	assert_eq(back.get_data(), img.get_data(), "mesmos pixels")
	assert_eq(_settings(), [1, 10.0], "o ajuste do compressor vale só durante a gravação")
	ProjectSettings.set_setting(Tool.WEBP_METHOD_KEY, original[0])
	ProjectSettings.set_setting(Tool.WEBP_FACTOR_KEY, original[1])


func test_an_empty_image_gives_no_bytes() -> void:
	assert_eq(Tool.encode_texture(null), PackedByteArray(), "sem imagem")
	assert_eq(Tool.encode_texture(Image.new()), PackedByteArray(), "imagem vazia")
