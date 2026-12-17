class_name Inventory2Backdrop
extends MarginContainer
## Um painel de fundo vetorial que se estica ao tamanho que a tela der: a faixa-título ("banner") e a placa de madeira com as folhas ("plaque"), desenhados por `Inventory2Glyphs.backdrop_svg`. O que vai por cima (o título, o ícone) é filho dele e entra pela margem. Só desenha: não recebe mouse nem foco.

## O tipo do fundo (ver `Inventory2Glyphs.backdrop_svg`).
var kind: String = ""


func _init(backdrop_kind: String = "") -> void:
	kind = backdrop_kind
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## As folgas (px) entre o fundo e o que vai por cima.
func set_margins(left: int, top: int, right: int, bottom: int) -> void:
	add_theme_constant_override(&"margin_left", left)
	add_theme_constant_override(&"margin_top", top)
	add_theme_constant_override(&"margin_right", right)
	add_theme_constant_override(&"margin_bottom", bottom)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var texture: Texture2D = Inventory2Glyphs.backdrop_texture(kind, size)
	if texture != null:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)


## O desenho de agora, para a prévia sem janela redesenhar (ver `Inventory2Icon.preview_svgs`).
func preview_svgs() -> Array[Dictionary]:
	var source: String = Inventory2Glyphs.backdrop_svg(kind, size)
	var out: Array[Dictionary] = []
	if not source.is_empty():
		out.append({"svg": source, "rect": Rect2(Vector2.ZERO, size)})
	return out
