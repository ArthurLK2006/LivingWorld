class_name GatherPointerRow
extends PanelContainer
## Uma linha da seta da coleta: a seta (aponta o ponto), a figura do bem, o nome e a distância. Só desenha e guarda o que mostra; quem escolhe o alvo e conta a distância é o `GatherPointerModel`, e quem manda é a `GatherPointerView`.

const ARROW_PX: float = 26.0
const ICON_PX: float = 28.0
## A largura mínima da distância: o número muda sem empurrar a linha.
const DISTANCE_MIN_PX: float = 76.0
const GAP_PX: int = 8
const MARGIN_PX: int = 7
const FONT_PX: int = 18
const RADIUS_PX: int = 10
const BORDER_PX: int = 1
## A espessura (px) do contorno escuro da seta.
const ARROW_EDGE_PX: float = 1.5
const ALPHA_SHOWN: float = 1.0
const ALPHA_HIDDEN: float = 0.0
## A linha de um bem sem estoque fica mais apagada.
const DIMMED_ALPHA: float = 0.6
## Cores [HIP] da paleta do visual B (barra azul-petróleo, cobre, ouro e creme): a seta já nasce afinada com as telas novas.
const COLOR_BACK: Color = Color(0.082, 0.243, 0.251, 0.86)
const COLOR_EDGE: Color = Color("c47a3c")
const COLOR_ARROW: Color = Color("f6c767")
const COLOR_ARROW_EDGE: Color = Color("3a2410")
const COLOR_TEXT: Color = Color("f4ead2")
## A ponta da seta para cima (a frente), centrada na origem, na caixa de `ARROW_PX`.
const ARROW_SHAPE: Array[Vector2] = [Vector2(0.0, -10.0), Vector2(8.0, 8.0), Vector2(0.0, 3.0), Vector2(-8.0, 8.0)]

## O alvo que a linha mostra (nulo antes do primeiro `show_target`).
var target: GatherPointerModel.Target
var arrow: Arrow
var icon: Inventory2Icon
var name_label: Label
var distance_label: Label


## A seta desenhada em código: uma ponta de seta que gira em volta do centro, `angle` radianos no sentido horário (0 aponta para cima).
class Arrow:
	extends Control

	var angle: float = 0.0: set = set_angle

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(GatherPointerRow.ARROW_PX, GatherPointerRow.ARROW_PX)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func set_angle(value: float) -> void:
		if is_equal_approx(angle, value):
			return
		angle = value
		queue_redraw()

	func _draw() -> void:
		var corners: PackedVector2Array = PackedVector2Array(GatherPointerRow.ARROW_SHAPE)
		draw_set_transform(size * 0.5, angle, Vector2.ONE)
		draw_colored_polygon(corners, GatherPointerRow.COLOR_ARROW)
		corners.append(corners[0])
		draw_polyline(corners, GatherPointerRow.COLOR_ARROW_EDGE, GatherPointerRow.ARROW_EDGE_PX, true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = COLOR_BACK
	back.border_color = COLOR_EDGE
	back.set_border_width_all(BORDER_PX)
	back.set_corner_radius_all(RADIUS_PX)
	back.set_content_margin_all(MARGIN_PX)
	add_theme_stylebox_override(&"panel", back)
	var line: HBoxContainer = HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", GAP_PX)
	add_child(line)
	arrow = Arrow.new()
	arrow.name = "PointerArrow"
	line.add_child(arrow)
	icon = Inventory2Icon.new()
	icon.name = "PointerIcon"
	icon.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(icon)
	name_label = _label(line, "PointerName", COLOR_TEXT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	distance_label = _label(line, "PointerDistance", COLOR_ARROW)
	distance_label.custom_minimum_size.x = DISTANCE_MIN_PX
	distance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## Passa a mostrar o alvo: a figura do bem, o nome (já com o aviso de sem estoque, se for o caso) e a linha apagada sem estoque.
func show_target(next: GatherPointerModel.Target, display_name: String) -> void:
	target = next
	if icon.icon_id != next.good_id:
		icon.icon_id = next.good_id
	name_label.text = display_name
	modulate.a = ALPHA_SHOWN if next.has_stock else DIMMED_ALPHA


## O que muda a cada quadro: o giro da seta, o texto da distância e, chegando ao ponto (`is_here`), a seta some (o espaço dela fica).
func show_state(angle: float, distance_text: String, is_here: bool) -> void:
	arrow.angle = angle
	arrow.self_modulate.a = ALPHA_HIDDEN if is_here else ALPHA_SHOWN
	distance_label.text = distance_text


func _label(parent: Node, label_name: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_font_size_override(&"font_size", FONT_PX)
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)
	return label
