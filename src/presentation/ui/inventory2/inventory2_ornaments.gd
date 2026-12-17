class_name Inventory2Ornaments
extends RefCounted
## Os enfeites da maquete R3 que o tema não desenha: o filete com losango sob os títulos, as cantoneiras das páginas, a fita da lombada, o tracejado das casas "em breve", a sombra sob a personagem e o pontilhado entre rótulo e valor. Só desenham: nada aqui recebe mouse nem foco.

## Medidas [HIP] (px).
const DIVIDER_HEIGHT_PX: float = 10.0
## O filete ocupa esta parte da largura, com o vão do losango no meio.
const DIVIDER_SPAN: float = 0.88
const DIVIDER_GAP_PX: float = 30.0
const DIAMOND_PX: float = 5.0
const CORNER_INSET_PX: float = 6.0
const CORNER_WIDTH_PX: float = 1.2
const CURVE_STEPS: int = 8
const RIBBON_WIDTH_PX: float = 10.0
const RIBBON_DROP_PX: float = 26.0
## A altura, na fita, do bico do entalhe.
const RIBBON_NOTCH: float = 0.72
const DASH_PX: float = 4.0
const DOT_PX: float = 2.0
const DOT_STEP_PX: float = 4.0
## Quanto o pontilhado fica acima do pé da linha.
const DOT_LIFT_PX: float = 4.0
const SHADOW_STEPS: int = 24


## O filete duplo com o losango no meio, no lugar da linha simples sob o título da página.
class Divider:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(0.0, Inventory2Ornaments.DIVIDER_HEIGHT_PX)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var span: float = size.x * Inventory2Ornaments.DIVIDER_SPAN
		var start: float = (size.x - span) * 0.5
		var middle: Vector2 = Vector2(size.x * 0.5, floorf(size.y * 0.5) + 0.5)
		var half_gap: float = Inventory2Ornaments.DIVIDER_GAP_PX * 0.5
		for lift: float in [-1.5, 1.5]:
			draw_line(Vector2(start, middle.y + lift), Vector2(middle.x - half_gap, middle.y + lift), Inventory2Theme.COLOR_ORNAMENT, 1.0)
			draw_line(Vector2(middle.x + half_gap, middle.y + lift), Vector2(start + span, middle.y + lift), Inventory2Theme.COLOR_ORNAMENT, 1.0)
		var d: float = Inventory2Ornaments.DIAMOND_PX
		draw_colored_polygon(PackedVector2Array([middle + Vector2(0.0, -d), middle + Vector2(d, 0.0), middle + Vector2(0.0, d), middle + Vector2(-d, 0.0)]), Inventory2Theme.COLOR_ACCENT)


## O pontilhado entre o rótulo e o valor de uma linha da ficha.
class Leader:
	extends Control

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y: float = size.y - Inventory2Ornaments.DOT_LIFT_PX
		var x: float = 0.0
		while x + Inventory2Ornaments.DOT_PX <= size.x:
			draw_rect(Rect2(x, y, Inventory2Ornaments.DOT_PX, 1.0), Inventory2Theme.COLOR_ORNAMENT)
			x += Inventory2Ornaments.DOT_STEP_PX


## As quatro cantoneiras de uma página, por dentro da borda. Ligado ao sinal `draw` da página.
static func page_corners(page: Control) -> void:
	var inset: float = CORNER_INSET_PX
	for flip: Vector2 in [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
		var origin: Vector2 = Vector2(inset if flip.x > 0.0 else page.size.x - inset, inset if flip.y > 0.0 else page.size.y - inset)
		for stroke: PackedVector2Array in _corner_strokes():
			var points: PackedVector2Array = PackedVector2Array()
			for point: Vector2 in stroke:
				points.append(origin + point * flip)
			page.draw_polyline(points, Inventory2Theme.COLOR_ORNAMENT, CORNER_WIDTH_PX, true)


## Os cantos de cobre de uma página (estilo B): o cobre passa um pouco da beirada. Ligado ao sinal `draw` da página. São quatro vezes o MESMO glifo pequeno (`corner`), espelhado: uma textura só, qualquer que seja o tamanho da página (rasterizar a página inteira custaria dezenas de MB a cada tamanho novo da janela).
static func brackets(page: Control) -> void:
	var box: Vector2 = Inventory2Glyphs.box_of("corner")
	var texture: Texture2D = Inventory2Glyphs.texture("corner", maxf(box.x, box.y))
	if texture == null:
		return
	var out: float = Inventory2Glyphs.BRACKET_OUT_PX
	for flip: Vector2 in [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
		var origin: Vector2 = Vector2(-out if flip.x > 0.0 else page.size.x + out, -out if flip.y > 0.0 else page.size.y + out)
		page.draw_set_transform(origin, 0.0, flip)
		page.draw_texture_rect(texture, Rect2(Vector2.ZERO, box), false)
	page.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## O desenho dos cantos de cobre de uma página, para a prévia sem janela redesenhar (ver `Inventory2Icon.preview_svgs`).
static func brackets_svgs(page: Control) -> Array[Dictionary]:
	var pad: float = Inventory2Glyphs.BRACKET_PAD_PX
	return [{"svg": Inventory2Glyphs.backdrop_svg("brackets", page.size), "rect": Rect2(Vector2(-pad, -pad), page.size + Vector2(pad, pad) * 2.0)}]


## A fita pendurada no pé da lombada, com o entalhe embaixo. Ligado ao sinal `draw` da lombada.
static func ribbon(spine: Control) -> void:
	var left: float = (spine.size.x - RIBBON_WIDTH_PX) * 0.5
	var right: float = left + RIBBON_WIDTH_PX
	var top: float = spine.size.y - 2.0
	var bottom: float = top + RIBBON_DROP_PX
	var notch: float = top + RIBBON_DROP_PX * RIBBON_NOTCH
	spine.draw_colored_polygon(PackedVector2Array([Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2((left + right) * 0.5, notch), Vector2(left, bottom)]), Inventory2Theme.COLOR_ACTION)


## O tracejado de uma casa sem uso nesta versão (botão desligado). Ligado ao sinal `draw` da casa.
static func unavailable_outline(plate: Button) -> void:
	if not plate.disabled:
		return
	var radius: float = float(Inventory2Theme.PANEL_RADIUS_PX)
	var from: Vector2 = Vector2(0.5, 0.5)
	var to: Vector2 = plate.size - from
	var color: Color = Inventory2Theme.COLOR_BORDER
	plate.draw_dashed_line(Vector2(from.x + radius, from.y), Vector2(to.x - radius, from.y), color, 1.0, DASH_PX)
	plate.draw_dashed_line(Vector2(to.x, from.y + radius), Vector2(to.x, to.y - radius), color, 1.0, DASH_PX)
	plate.draw_dashed_line(Vector2(to.x - radius, to.y), Vector2(from.x + radius, to.y), color, 1.0, DASH_PX)
	plate.draw_dashed_line(Vector2(from.x, to.y - radius), Vector2(from.x, from.y + radius), color, 1.0, DASH_PX)
	# Os cantos: um traço curto no meio de cada curva.
	var corners: Array[Vector2] = [Vector2(to.x - radius, from.y + radius), Vector2(to.x - radius, to.y - radius), Vector2(from.x + radius, to.y - radius), Vector2(from.x + radius, from.y + radius)]
	for index: int in corners.size():
		var start: float = -PI * 0.5 + PI * 0.5 * float(index)
		plate.draw_arc(corners[index], radius, start + PI * 0.12, start + PI * 0.38, CURVE_STEPS, color, 1.0, true)


## A sombra no chão: uma elipse centrada em `feet` (px do próprio controle), com meia largura e meia altura em `half`.
static func ground_shadow(canvas: Control, feet: Vector2, half: Vector2, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in SHADOW_STEPS:
		var angle: float = TAU * float(step) / float(SHADOW_STEPS)
		points.append(feet + Vector2(cos(angle), sin(angle)) * half)
	canvas.draw_colored_polygon(points, color)


## Os dois traços da cantoneira do canto de cima à esquerda, em px a partir do canto (a curva é uma Bézier de um ponto de controle).
static func _corner_strokes() -> Array[PackedVector2Array]:
	var outer: PackedVector2Array = PackedVector2Array([Vector2(2.0, 24.0)])
	outer.append_array(_curve(Vector2(2.0, 8.0), Vector2(2.0, 2.0), Vector2(8.0, 2.0)))
	outer.append(Vector2(24.0, 2.0))
	var inner: PackedVector2Array = PackedVector2Array([Vector2(6.0, 17.0)])
	inner.append_array(_curve(Vector2(6.0, 10.0), Vector2(6.0, 6.0), Vector2(10.0, 6.0)))
	inner.append(Vector2(17.0, 6.0))
	return [outer, inner]


static func _curve(from: Vector2, control: Vector2, to: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in CURVE_STEPS + 1:
		var t: float = float(step) / float(CURVE_STEPS)
		points.append(from.lerp(control, t).lerp(control.lerp(to, t), t))
	return points
