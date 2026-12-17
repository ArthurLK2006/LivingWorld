class_name Inventory2Bar
extends Control
## Uma barra horizontal desenhada em código: o enchimento até o limite e, passando dele, o excesso em outra cor, com uma marca no limite. Serve ao peso da mochila (`show_load`) e à qualidade da peça (`show_ratio`, sem limite). Só desenha o que recebe: não lê a simulação.

## A marca do limite: a largura e quanto ela passa da barra, em cima e embaixo.
const TICK_PX: float = 2.0
const TICK_EXTRA_PX: float = 3.0
## Sem limite (a barra de proporção) a marca não existe.
const NO_TICK: float = -1.0
## Acima desta fração do limite, o enchimento passa de normal a aviso [HIP].
const NEAR_LIMIT: float = 0.8

## A cor da trilha (a parte vazia): quem põe a barra sobre um fundo igual a ela escolhe outra, senão a parte vazia some.
var track_color: Color = Inventory2Theme.COLOR_BACK
## As cores do peso: com folga, perto do limite e no excesso. Cada tela escolhe as do seu estilo.
var normal_color: Color = Inventory2Theme.COLOR_ACCENT
var near_color: Color = Inventory2Theme.COLOR_AMBER
var over_color: Color = Inventory2Theme.COLOR_WARN
## Com as pontas redondas (meia altura), como as barras do estilo B.
var is_rounded: bool = false
## (fim do enchimento, fim do excesso, posição da marca), cada um de 0 a 1 da largura.
var _fractions: Vector3 = Vector3(0.0, 0.0, NO_TICK)
var _fill: Color = Inventory2Theme.COLOR_ACCENT


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Uma proporção simples (0 a 1) na cor dada, sem limite nem marca.
func show_ratio(ratio: float, color: Color) -> void:
	_fractions = fractions(ratio, 0.0)
	_fill = color
	queue_redraw()


## O peso contra a capacidade: enchimento até a capacidade, o excesso depois dela e a marca nela. Sem capacidade conhecida (<= 0) a barra fica vazia, na cor normal e sem marca: não há limite para ela mostrar.
func show_load(weight: float, capacity: float) -> void:
	if capacity <= 0.0:
		show_ratio(0.0, normal_color)
		return
	_fractions = fractions(weight, capacity)
	_fill = normal_color if weight <= capacity * NEAR_LIMIT else near_color
	queue_redraw()


## Um trecho da barra, com as pontas redondas se `is_rounded`; trecho sem largura não desenha.
func _paint(rect: Rect2, color: Color) -> void:
	if rect.size.x <= 0.0:
		return
	if not is_rounded:
		draw_rect(rect, color)
		return
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(ceili(size.y * 0.5))
	draw_style_box(box, rect)


## O que a barra mostra agora, só para conferir: a cor do enchimento e as frações (ver `fractions`).
func fill_color() -> Color:
	return _fill


func current_fractions() -> Vector3:
	return _fractions


## As frações da largura: (fim do enchimento, fim do excesso, posição da marca). Sem limite (`limit` <= 0), `value` já é a proporção e não há marca. Com limite, a escala é o maior entre o valor e o limite, para o excesso caber na barra.
static func fractions(value: float, limit: float) -> Vector3:
	var amount: float = maxf(value, 0.0)
	if limit <= 0.0:
		return Vector3(minf(amount, 1.0), 0.0, NO_TICK)
	var span: float = maxf(amount, limit)
	return Vector3(minf(amount, limit) / span, amount / span, limit / span)


func _draw() -> void:
	_paint(Rect2(Vector2.ZERO, size), track_color)
	_paint(Rect2(0.0, 0.0, size.x * _fractions.x, size.y), _fill)
	if _fractions.y > _fractions.x:
		_paint(Rect2(size.x * _fractions.x, 0.0, size.x * (_fractions.y - _fractions.x), size.y), over_color)
	if _fractions.z >= 0.0:
		var middle: float = clampf(size.x * _fractions.z, TICK_PX * 0.5, size.x - TICK_PX * 0.5)
		draw_rect(Rect2(middle - TICK_PX * 0.5, -TICK_EXTRA_PX, TICK_PX, size.y + TICK_EXTRA_PX * 2.0), Inventory2Theme.COLOR_TEXT)
