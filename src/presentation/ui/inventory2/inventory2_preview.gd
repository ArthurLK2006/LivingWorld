class_name Inventory2Preview
extends Control
## A área de prévia do protótipo: a imagem local da personagem (`art_samples/`, fora do git e do jogo exportado) ou, sem ela, uma silhueta desenhada em código. A prévia em 3D fica para depois.

const IMAGE_PATH: String = "res://art_samples/inventory2/preview.png"
const MIN_SIZE: Vector2 = Vector2(100.0, 200.0)
## Silhueta numa caixa de 100 x 200.
const SILHOUETTE_BOX: Vector2 = Vector2(100.0, 200.0)
const COLOR_FIGURE: Color = Color(0.16, 0.34, 0.39)
const COLOR_PEDESTAL: Color = Color(0.11, 0.22, 0.27)
const BODY: Array[Vector2] = [Vector2(36, 48), Vector2(64, 48), Vector2(80, 108), Vector2(68, 112), Vector2(62, 86), Vector2(64, 174), Vector2(53, 174), Vector2(50, 122), Vector2(47, 174), Vector2(36, 174), Vector2(38, 86), Vector2(32, 112), Vector2(20, 108)]
const PEDESTAL: Array[Vector2] = [Vector2(14, 176), Vector2(86, 176), Vector2(96, 186), Vector2(86, 196), Vector2(14, 196), Vector2(4, 186)]
const HEAD_CENTER: Vector2 = Vector2(50, 30)
const HEAD_RADIUS: float = 15.0

var _picture: TextureRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = MIN_SIZE


## Carrega a imagem em execução; falso (e a silhueta) se o arquivo não existe ou não abre.
func load_picture(path: String = IMAGE_PATH) -> bool:
	if _picture != null:
		remove_child(_picture)
		_picture.queue_free()
		_picture = null
	queue_redraw()
	var file_path: String = ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(file_path):
		return false
	var image: Image = Image.load_from_file(file_path)
	if image == null or image.is_empty():
		return false
	# Sem as bordas transparentes do render, a figura ocupa a área estreita da janela pequena.
	var used: Rect2i = image.get_used_rect()
	if used.has_area():
		image = image.get_region(used)
	_picture = TextureRect.new()
	_picture.name = "Inv2Picture"
	_picture.texture = ImageTexture.create_from_image(image)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picture)
	return true


func has_picture() -> bool:
	return _picture != null


func _draw() -> void:
	if has_picture():
		return
	var unit: float = minf(size.x / SILHOUETTE_BOX.x, size.y / SILHOUETTE_BOX.y)
	draw_set_transform((size - SILHOUETTE_BOX * unit) * 0.5, 0.0, Vector2(unit, unit))
	draw_colored_polygon(PackedVector2Array(PEDESTAL), COLOR_PEDESTAL)
	draw_colored_polygon(PackedVector2Array(BODY), COLOR_FIGURE)
	draw_circle(HEAD_CENTER, HEAD_RADIUS, COLOR_FIGURE)
