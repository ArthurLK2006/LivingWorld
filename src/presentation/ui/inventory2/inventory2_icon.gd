class_name Inventory2Icon
extends Control
## A figura de um item: a imagem de `assets/ui/itens/` (a oficial `<id>.png` quando houver, senão a `<id>_provisorio.png`) ou, sem imagem, uma forma própria desenhada em código. Os sinais da tela (cadeado, losango, selo, xis) são sempre desenhados. Quando o desenho existe em `Inventory2Glyphs` (o estilo B), ele vale antes da forma de código: o losango, o selo, o xis e a moeda passam a vir de lá em toda tela que os use (hoje só o inventário os usa). Cada forma é [cor HTML, números] numa caixa de 100 x 100: três números são um círculo (x, y, raio), senão um polígono.

const IMAGE_PATH: String = "res://assets/ui/itens/%s.png"
const PROVISIONAL_PATH: String = "res://assets/ui/itens/%s_provisorio.png"
const BOX: float = 100.0
const CIRCLE_VALUES: int = 3
const UNKNOWN: String = "unknown"
const LOCK: String = "lock"
## O losango da raridade (branco, tingido por `modulate`) e o selo de peça equipada.
const GEM: String = "gem"
const EQUIPPED: String = "equipped"
const CLOSE: String = "close"
## A moeda do rodapé: aro dourado, miolo mais claro e um botão no centro.
const COIN: String = "coin"
const SHAPES: Dictionary[String, Array] = {
	"item_sword": [["c9d6df", [76, 8, 92, 8, 92, 24, 44, 72, 28, 56]], ["c99a45", [18, 50, 50, 82, 43, 89, 11, 57]], ["6b4a2a", [24, 68, 32, 76, 18, 90, 10, 82]], ["c99a45", [13, 87, 7]]],
	"item_armor_light": [["9c6b3f", [30, 12, 42, 12, 50, 24, 58, 12, 70, 12, 82, 30, 70, 38, 70, 86, 30, 86, 30, 38, 18, 30]], ["5d3d24", [30, 64, 70, 64, 70, 74, 30, 74]], ["d8b15a", [50, 69, 6]]],
	"item_armor_heavy": [["9fb0bd", [24, 16, 40, 10, 50, 18, 60, 10, 76, 16, 90, 34, 76, 44, 72, 86, 50, 94, 28, 86, 24, 44, 10, 34]], ["d5dfe6", [47, 24, 53, 24, 53, 86, 47, 86]], ["6f8291", [20, 30, 11]], ["6f8291", [80, 30, 11]]],
	"grain": [["b8903a", [47, 38, 53, 38, 53, 94, 47, 94]], ["f0c85a", [50, 18, 10]], ["e6b948", [37, 32, 10]], ["e6b948", [63, 32, 10]], ["f0c85a", [37, 52, 10]], ["f0c85a", [63, 52, 10]]],
	"flour": [["b99a6c", [28, 32, 72, 32, 86, 90, 14, 90]], ["a4855a", [34, 14, 66, 14, 58, 32, 42, 32]], ["f4efe2", [50, 62, 16]]],
	"bread": [["c9873c", [10, 62, 14, 46, 28, 34, 50, 30, 72, 34, 86, 46, 90, 62, 88, 78, 12, 78]], ["f1c982", [28, 40, 36, 40, 29, 58, 21, 58]], ["f1c982", [49, 38, 57, 38, 50, 56, 42, 56]], ["f1c982", [70, 40, 78, 40, 71, 58, 63, 58]]],
	"wood": [["8b5a32", [12, 56, 70, 56, 70, 82, 12, 82]], ["d9a86c", [70, 69, 13]], ["a06a3c", [22, 28, 80, 28, 80, 54, 22, 54]], ["e6bb80", [80, 41, 13]]],
	"plank": [["c8955a", [10, 28, 82, 14, 90, 32, 18, 46]], ["b07f48", [10, 60, 82, 46, 90, 64, 18, 78]]],
	"ore": [["6d7681", [14, 78, 24, 46, 44, 26, 66, 34, 88, 56, 80, 82, 44, 90]], ["d98a4a", [36, 54, 48, 40, 56, 56, 44, 66]], ["e7a45e", [60, 62, 72, 52, 76, 68, 64, 74]]],
	"metal": [["8e9dac", [22, 42, 78, 42, 92, 74, 8, 74]], ["dbe6ee", [28, 42, 72, 42, 68, 52, 32, 52]]],
	"tool": [["9aa8b4", [24, 14, 80, 14, 80, 38, 24, 38]], ["8b5a32", [44, 38, 58, 38, 58, 92, 44, 92]]],
	"wool": [["e9e6dc", [34, 44, 19]], ["f6f4ee", [54, 34, 21]], ["e9e6dc", [71, 49, 19]], ["f6f4ee", [38, 66, 19]], ["e9e6dc", [60, 67, 21]]],
	"fabric": [["3d7fb5", [12, 38, 74, 28, 74, 68, 12, 78]], ["5a9fd4", [74, 48, 20]], ["2c618e", [74, 48, 8]]],
	LOCK: [["8d7650", [32, 46, 32, 28, 40, 16, 60, 16, 68, 28, 68, 46, 60, 46, 60, 30, 55, 25, 45, 25, 40, 30, 40, 46]], ["8d7650", [24, 46, 76, 46, 76, 86, 24, 86]], ["e9dab4", [50, 64, 7]]],
	GEM: [["ffffff", [50, 4, 96, 50, 50, 96, 4, 50]]],
	EQUIPPED: [["f4fbf8", [50, 50, 50]], ["2e7d73", [50, 50, 43]], ["ffffff", [28, 51, 36, 43, 45, 52, 64, 32, 72, 40, 45, 68]]],
	CLOSE: [["f6ecd2", [22, 8, 50, 36, 78, 8, 92, 22, 64, 50, 92, 78, 78, 92, 50, 64, 22, 92, 8, 78, 36, 50, 8, 22]]],
	COIN: [["9a610b", [50, 50, 46]], ["d8a53c", [50, 50, 34]], ["9a610b", [50, 50, 20]]],
	UNKNOWN: [["8d7650", [50, 50, 34]]],
}

var icon_id: String = UNKNOWN: set = set_icon

var _image: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_image = _load_image(icon_id)


func set_icon(value: String) -> void:
	icon_id = value
	_image = _load_image(value)
	queue_redraw()


## O arquivo da imagem de um id, ou vazio se não houver (a forma desenhada assume).
static func image_path(id: String) -> String:
	for pattern: String in [IMAGE_PATH, PROVISIONAL_PATH]:
		var path: String = pattern % id
		if ResourceLoader.exists(path):
			return path
	return ""


func has_image() -> bool:
	return _image != null


## Os vértices de uma forma, na caixa de 100 x 100.
static func points_of(numbers: Array) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(0, numbers.size() - 1, 2):
		points.append(Vector2(float(numbers[i]), float(numbers[i + 1])))
	return points


static func _load_image(id: String) -> Texture2D:
	var path: String = image_path(id)
	return null if path.is_empty() else load(path) as Texture2D


## O desenho vetorial do id (`Inventory2Glyphs`), se houver; vem depois da imagem de arquivo e antes das formas de código. Falso se não há desenho para o id (e a forma de código assume).
func _draw_glyph() -> bool:
	if not Inventory2Glyphs.has(icon_id):
		return false
	var box: Vector2 = Inventory2Glyphs.box_of(icon_id)
	var fitted: float = minf(size.x / box.x, size.y / box.y)
	if fitted <= 0.0:
		return true
	var drawn: Vector2 = box * fitted
	var texture: Texture2D = Inventory2Glyphs.texture(icon_id, maxf(drawn.x, drawn.y))
	if texture == null:
		return false
	draw_texture_rect(texture, Rect2((size - drawn) * 0.5, drawn), false)
	return true


## O desenho vetorial que a figura mostra agora, para a prévia sem janela redesenhar: vazio quando mostra uma imagem de arquivo ou uma forma de código. Cada item: o SVG e o retângulo dele, em px do próprio controle.
func preview_svgs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _image != null or not Inventory2Glyphs.has(icon_id):
		return out
	var box: Vector2 = Inventory2Glyphs.box_of(icon_id)
	var fitted: float = minf(size.x / box.x, size.y / box.y)
	if fitted > 0.0:
		var drawn: Vector2 = box * fitted
		out.append({"svg": Inventory2Glyphs.svg(icon_id), "rect": Rect2((size - drawn) * 0.5, drawn)})
	return out


func _draw() -> void:
	if _image != null:
		var drawn: Vector2 = _image.get_size() * minf(size.x / _image.get_width(), size.y / _image.get_height())
		draw_texture_rect(_image, Rect2((size - drawn) * 0.5, drawn), false)
		return
	if _draw_glyph():
		return
	var side: float = minf(size.x, size.y)
	var unit: float = side / BOX
	draw_set_transform((size - Vector2(side, side)) * 0.5, 0.0, Vector2(unit, unit))
	for shape: Array in SHAPES.get(icon_id, SHAPES[UNKNOWN]):
		var color: Color = Color(str(shape[0]))
		var numbers: Array = shape[1]
		if numbers.size() == CIRCLE_VALUES:
			draw_circle(Vector2(float(numbers[0]), float(numbers[1])), float(numbers[2]), color)
		else:
			draw_colored_polygon(points_of(numbers), color)
