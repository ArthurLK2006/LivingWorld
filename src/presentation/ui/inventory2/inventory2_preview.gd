class_name Inventory2Preview
extends Control
## A prévia da personagem: uma imagem PARADA e provisória de `assets/ui/personagem/` (com ou sem a espada na mão) ou, sem o arquivo, uma silhueta desenhada em código. A imagem não muda com a armadura. A prévia em 3D fica para depois.

const ARMED_PATH: String = "res://assets/ui/personagem/guerreira_com_espada_provisorio.png"
const UNARMED_PATH: String = "res://assets/ui/personagem/guerreira_sem_espada_provisorio.png"
const MIN_SIZE: Vector2 = Vector2(100.0, 200.0)
## Silhueta numa caixa de 100 x 200.
const SILHOUETTE_BOX: Vector2 = Vector2(100.0, 200.0)
const COLOR_FIGURE: Color = Inventory2Theme.COLOR_BORDER
const COLOR_PEDESTAL: Color = Inventory2Theme.COLOR_BACK
const BODY: Array[Vector2] = [Vector2(36, 48), Vector2(64, 48), Vector2(80, 108), Vector2(68, 112), Vector2(62, 86), Vector2(64, 174), Vector2(53, 174), Vector2(50, 122), Vector2(47, 174), Vector2(36, 174), Vector2(38, 86), Vector2(32, 112), Vector2(20, 108)]
const PEDESTAL: Array[Vector2] = [Vector2(14, 176), Vector2(86, 176), Vector2(96, 186), Vector2(86, 196), Vector2(14, 196), Vector2(4, 186)]
const HEAD_CENTER: Vector2 = Vector2(50, 30)
const HEAD_RADIUS: float = 15.0

var _picture: TextureRect
var _path: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = MIN_SIZE


## A personagem com ou sem a arma na mão; falso (e a silhueta) se a imagem não existe.
func show_weapon(armed: bool) -> bool:
	var path: String = ARMED_PATH if armed else UNARMED_PATH
	return true if path == _path and has_picture() else load_picture(path)


## Carrega a imagem pedida; falso (e a silhueta) se o arquivo não existe ou não abre.
func load_picture(path: String = UNARMED_PATH) -> bool:
	if _picture != null:
		remove_child(_picture)
		_picture.queue_free()
		_picture = null
	_path = path
	queue_redraw()
	var texture: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if texture == null:
		return false
	_picture = TextureRect.new()
	_picture.name = "Inv2Picture"
	_picture.texture = texture
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picture)
	return true


func has_picture() -> bool:
	return _picture != null


## O arquivo mostrado (ou pedido, se faltou).
func picture_path() -> String:
	return _path


func _draw() -> void:
	if has_picture():
		return
	var unit: float = minf(size.x / SILHOUETTE_BOX.x, size.y / SILHOUETTE_BOX.y)
	draw_set_transform((size - SILHOUETTE_BOX * unit) * 0.5, 0.0, Vector2(unit, unit))
	draw_colored_polygon(PackedVector2Array(PEDESTAL), COLOR_PEDESTAL)
	draw_colored_polygon(PackedVector2Array(BODY), COLOR_FIGURE)
	draw_circle(HEAD_CENTER, HEAD_RADIUS, COLOR_FIGURE)
