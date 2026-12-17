class_name Inventory2Brand
extends Control
## A marca do jogo no alto à esquerda: as montanhas sobre o nome. Provisória, desenhada em código a partir da imagem de Arthur, até ele mandar a marca definitiva (`docs/uxui/DIRECAO_VISUAL_B.md`). O nome é um rótulo comum (o texto vem da tela) e a marca cresce com ele.

## Medidas [HIP] (px).
const MIN_WIDTH_PX: float = 96.0
const HEIGHT_PX: float = 42.0
const SIDE_PX: float = 4.0
const MOUNTAINS_WIDTH_PX: float = 46.0
const NAME_TOP_PX: float = 8.0

var name_label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	name_label = Inventory2Nodes.label(self, "Inv2BrandName", Inventory2ThemeB.BRAND)
	name_label.position = Vector2(SIDE_PX, NAME_TOP_PX)
	name_label.minimum_size_changed.connect(_fit_name)
	name_label.minimum_size_changed.connect(update_minimum_size)


func _get_minimum_size() -> Vector2:
	return Vector2(maxf(MIN_WIDTH_PX, name_label.get_combined_minimum_size().x + SIDE_PX * 2.0), HEIGHT_PX)


func _fit_name() -> void:
	name_label.size = name_label.get_combined_minimum_size()
	queue_redraw()


## Onde ficam as montanhas: acima do começo do nome.
func mountains_rect() -> Rect2:
	var box: Vector2 = Inventory2Glyphs.box_of("brand")
	return Rect2(Vector2(SIDE_PX + 2.0, 0.0), Vector2(MOUNTAINS_WIDTH_PX, MOUNTAINS_WIDTH_PX * box.y / box.x))


func _draw() -> void:
	var rect: Rect2 = mountains_rect()
	var texture: Texture2D = Inventory2Glyphs.texture("brand", rect.size.x)
	if texture != null:
		draw_texture_rect(texture, rect, false)


## O desenho de agora, para a prévia sem janela redesenhar (ver `Inventory2Icon.preview_svgs`).
func preview_svgs() -> Array[Dictionary]:
	return [{"svg": Inventory2Glyphs.svg("brand"), "rect": mountains_rect()}]
