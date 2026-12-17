class_name ActivityIndicator
extends Control
## O indicador discreto de uma atividade no mundo (coleta, fabricação), preso a um ponto dele: a barra com o × de parar numa cápsula, um aviso curto e os "+N" que sobem e somem. Só desenha o que lhe mandam e não lê a simulação. O tempo anda por `tick` (a tela dona chama). O comportamento é o do I1 de 11/12; a pintura é a opção 1 que Arthur escolheu em 15/12/2026 para o visual B (cápsula verde-azulada, trilho escuro, dourado e cobre).

signal stop_pressed

## A altura do indicador sobre o ponto (m): acima da cabeça, sem cobrir o recurso.
const HEIGHT_M: float = 2.2
const BAR_SIZE: Vector2 = Vector2(104.0, 10.0)
const STOP_SIZE_PX: float = 22.0
const GAP_PX: float = 6.0
const MESSAGE_SECONDS: float = 3.5
const GAIN_SECONDS: float = 1.8
const GAIN_RISE_PX: float = 46.0
## O ícone do "+N"; a medalha creme que o cerca soma `MEDAL_MARGIN_PX` de cada lado.
const GAIN_ICON_PX: float = 26.0
const MEDAL_MARGIN_PX: int = 4
## A folga até a beirada da tela quando o ponto está fora do quadro.
const EDGE_PX: float = 80.0
## Onde o indicador fica (fração da tela) sem câmera ou com o ponto atrás dela.
const FALLBACK_AT: Vector2 = Vector2(0.5, 0.62)
const OUTLINE_PX: int = 6
## O filete de 1 px da cápsula, do aviso, do trilho e do ×; o aro de 2 px da medalha.
const RIM_PX: int = 1
const MEDAL_RING_PX: int = 2
## A sombra curta embaixo: a cápsula, o aviso e a medalha se destacam do mundo sem pesar.
const SHADOW_PX: int = 3
const SHADOW_OFFSET: Vector2 = Vector2(0.0, 2.0)
## As cores do visual B, com os nomes e os valores de `Inventory2ThemeB` (PR #393). Quando as duas telas estiverem no `main`, as duas listas viram uma só (decisão do Maestro).
## O verde-azulado da barra de cima (`COLOR_NAV`) a 92 % de opacidade: a cápsula e o aviso deixam o mundo passar de leve.
const COLOR_NAV_CAPSULE: Color = Color("153e40eb")
const COLOR_NAV_EDGE: Color = Color("2f7068")
const COLOR_NAV_TEXT: Color = Color("f4ead2")
const COLOR_GOLD: Color = Color("f6c767")
const COLOR_GOLD_EDGE: Color = Color("c98b2c")
const COLOR_COPPER: Color = Color("c47a3c")
const COLOR_COPPER_LIGHT: Color = Color("eaa868")
const COLOR_COPPER_DARK: Color = Color("6e3d1c")
const COLOR_BANNER_TEXT: Color = Color("fff8e6")
const COLOR_PAGE: Color = Color("fdf0dc")
const COLOR_FRAME_EDGE: Color = Color("0d2a2c")
## Só deste indicador, da prancha da opção 1: o trilho escuro da barra com o filete preto dele, a letra do "+N" e a sombra.
const COLOR_TRACK: Color = Color("0b2426")
const COLOR_TRACK_EDGE: Color = Color(0.0, 0.0, 0.0, 0.4)
const COLOR_GAIN_TEXT: Color = Color("fff0cc")
const COLOR_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.45)
## Raio grande o bastante para cápsula, aviso, × e medalha virarem arredondados por inteiro.
const CAPSULE_RADIUS_PX: int = 64
## O respiro da cápsula: nas pontas e, com o × (círculo concêntrico com a ponta), mais justo à direita.
const PLATE_PAD_X_PX: float = 8.0
const PLATE_PAD_Y_PX: float = 2.0
const PLATE_PAD_STOP_PX: float = 2.0
const ROW_NAME: String = "ActivityRow"
const CELLS_NAME: String = "ActivityCells"
const BAR_NAME: String = "ActivityBar"
const STOP_NAME: String = "ActivityStop"
const COUNT_NAME: String = "ActivityCount"
const MESSAGE_NAME: String = "ActivityMessage"
const GAIN_NAME: String = "ActivityGain"
const MEDAL_NAME: String = "ActivityGainMedal"
const GAIN_ICON_NAME: String = "ActivityGainIcon"
const GAIN_TEXT_NAME: String = "ActivityGainText"
const STOP_MARK: String = "×"

var _camera: Camera3D
var _point: Vector3 = Vector3.ZERO
var _has_point: bool = false
var _row: PanelContainer
var _plate: StyleBoxFlat
var _bar: ProgressBar
var _count: Label
var _stop: Button
var _message: Label
var _message_left_s: float = 0.0
var _gains: Array[Control] = []
var _gain_ages_s: Array[float] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row = Inventory2Nodes.add(self, PanelContainer.new(), ROW_NAME) as PanelContainer
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = _lift(_box(COLOR_NAV_CAPSULE, COLOR_NAV_EDGE))
	_plate.content_margin_left = PLATE_PAD_X_PX
	_plate.content_margin_right = PLATE_PAD_STOP_PX
	_plate.content_margin_top = PLATE_PAD_Y_PX
	_plate.content_margin_bottom = PLATE_PAD_Y_PX
	_row.add_theme_stylebox_override(&"panel", _plate)
	var cells: HBoxContainer = Inventory2Nodes.add(_row, HBoxContainer.new(), CELLS_NAME) as HBoxContainer
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cells.add_theme_constant_override(&"separation", int(GAP_PX))
	_bar = Inventory2Nodes.add(cells, ProgressBar.new(), BAR_NAME) as ProgressBar
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.custom_minimum_size = BAR_SIZE
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_theme_stylebox_override(&"background", _box(COLOR_TRACK, COLOR_TRACK_EDGE))
	_bar.add_theme_stylebox_override(&"fill", _box(COLOR_GOLD, COLOR_GOLD_EDGE))
	_count = Inventory2Nodes.label(cells, COUNT_NAME, Inventory2Theme.SMALL)
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.add_theme_color_override(&"font_color", COLOR_NAV_TEXT)
	_count.visible = false
	_stop = Inventory2Nodes.add(cells, Button.new(), STOP_NAME) as Button
	_stop.text = STOP_MARK
	_stop.focus_mode = Control.FOCUS_NONE
	_stop.button_mask = MOUSE_BUTTON_MASK_LEFT
	_stop.custom_minimum_size = Vector2(STOP_SIZE_PX, STOP_SIZE_PX)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		var round_box: StyleBoxFlat = _box(COLOR_COPPER_LIGHT if state == &"hover" else COLOR_COPPER, COLOR_COPPER_DARK)
		_stop.add_theme_stylebox_override(state, round_box)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		_stop.add_theme_color_override(color_name, COLOR_BANNER_TEXT)
	_stop.pressed.connect(func() -> void: stop_pressed.emit())
	_message = Inventory2Nodes.label(self, MESSAGE_NAME, Inventory2Theme.SMALL)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.add_theme_color_override(&"font_color", COLOR_NAV_TEXT)
	var pill: StyleBoxFlat = _lift(_box(COLOR_NAV_CAPSULE, COLOR_COPPER))
	pill.content_margin_left = Inventory2Theme.MARGIN_PX + Inventory2Theme.TIGHT_PX
	pill.content_margin_right = Inventory2Theme.MARGIN_PX + Inventory2Theme.TIGHT_PX
	pill.content_margin_top = Inventory2Theme.TIGHT_PX
	pill.content_margin_bottom = Inventory2Theme.TIGHT_PX
	_message.add_theme_stylebox_override(&"normal", pill)
	_row.visible = false
	_message.visible = false


## A câmera que diz onde o ponto aparece na tela.
func follow(camera: Camera3D) -> void:
	_camera = camera


## O ponto do mundo (o pé do recurso ou da forja).
func anchor(point: Vector3) -> void:
	_point = point
	_has_point = true
	_place()


## A barra (0 a 1), com o × só quando dá para parar por ele. Sem o ×, a cápsula ganha o respiro das pontas também à direita.
func show_progress(fraction: float, can_stop: bool = true) -> void:
	_bar.value = fraction
	_stop.visible = can_stop
	var right_pad: float = PLATE_PAD_STOP_PX if can_stop else PLATE_PAD_X_PX
	# Trocar a margem avisa o contêiner: só quando ela de fato muda.
	if not is_equal_approx(_plate.content_margin_right, right_pad):
		_plate.content_margin_right = right_pad
	_row.visible = true
	_place()


func hide_progress() -> void:
	_row.visible = false
	_count.visible = false


## Um texto curto ao lado da barra (o quanto a atividade já cumpriu); vazio, não aparece. Não é recompensa recebida: essa é o `gain`.
func set_count(text: String) -> void:
	_count.text = text
	_count.visible = not text.is_empty()
	_place()


## Um aviso curto sobre a barra; com `seconds` 0 ele fica até `hide_message`.
func show_message(text: String, seconds: float = MESSAGE_SECONDS) -> void:
	_message.text = text
	_message.visible = true
	_message_left_s = seconds
	_message.reset_size()
	_place()


func hide_message() -> void:
	_message.visible = false
	_message_left_s = 0.0


## Um "+N" que sobe do ponto e some: o que o jogador acabou de receber. O ícone do bem vai numa medalha creme com aro de cobre.
func gain(text: String, icon_id: String) -> void:
	var line: HBoxContainer = Inventory2Nodes.add(self, HBoxContainer.new(), GAIN_NAME) as HBoxContainer
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not icon_id.is_empty():
		var medal: PanelContainer = Inventory2Nodes.add(line, PanelContainer.new(), MEDAL_NAME) as PanelContainer
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		medal.add_theme_stylebox_override(&"panel", _medal_box())
		Inventory2Nodes.icon(medal, GAIN_ICON_NAME, icon_id, GAIN_ICON_PX).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Inventory2Nodes.label(line, GAIN_TEXT_NAME, Inventory2Theme.VALUE)
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", Inventory2Theme.FONT_HEADING)
	_outline(label)
	line.reset_size()
	_gains.append(line)
	_gain_ages_s.append(0.0)
	_place()


## O aviso que fica até `hide_message` está na tela.
func is_message_pinned() -> bool:
	return _message.visible and _message_left_s <= 0.0


## Os "+N" ainda na tela.
func gain_count() -> int:
	return _gains.size()


func tick(delta_seconds: float) -> void:
	if _message.visible and _message_left_s > 0.0:
		_message_left_s -= delta_seconds
		if _message_left_s <= 0.0:
			_message.visible = false
	for index: int in range(_gains.size() - 1, -1, -1):
		_gain_ages_s[index] += delta_seconds
		if _gain_ages_s[index] >= GAIN_SECONDS:
			_gains[index].queue_free()
			_gains.remove_at(index)
			_gain_ages_s.remove_at(index)
	_place()


## Onde o ponto aparece na tela, sem sair do quadro.
func screen_position() -> Vector2:
	var area: Vector2 = get_viewport_rect().size if is_inside_tree() else size
	var spot: Vector2 = area * FALLBACK_AT
	if _has_point and _camera != null and _camera.is_inside_tree():
		var above: Vector3 = _point + Vector3(0.0, HEIGHT_M, 0.0)
		if not _camera.is_position_behind(above):
			spot = _camera.unproject_position(above)
	var edge: Vector2 = Vector2(EDGE_PX, EDGE_PX).min(area * 0.5)
	return spot.clamp(edge, area - edge)


func _place() -> void:
	var at: Vector2 = screen_position()
	var bar_size: Vector2 = _row.get_combined_minimum_size()
	_row.size = bar_size
	_row.position = (at - bar_size * 0.5).round()
	var message_size: Vector2 = _message.get_combined_minimum_size()
	_message.position = Vector2(at.x - message_size.x * 0.5, at.y - bar_size.y * 0.5 - message_size.y - GAP_PX).round()
	for index: int in _gains.size():
		var line: Control = _gains[index]
		var age: float = _gain_ages_s[index] / GAIN_SECONDS
		var line_size: Vector2 = line.get_combined_minimum_size()
		line.position = Vector2(at.x - line_size.x * 0.5, at.y - line_size.y - GAIN_RISE_PX * age).round()
		# Some só no fim da subida.
		line.modulate.a = clampf((1.0 - age) * 2.5, 0.0, 1.0)


## Letra creme com contorno verde-escuro: lê-se sobre qualquer fundo do mundo.
static func _outline(label: Label) -> void:
	label.add_theme_color_override(&"font_color", COLOR_GAIN_TEXT)
	label.add_theme_color_override(&"font_outline_color", COLOR_FRAME_EDGE)
	label.add_theme_constant_override(&"outline_size", OUTLINE_PX)


## Uma cápsula com filete de 1 px.
static func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(RIM_PX)
	box.set_corner_radius_all(CAPSULE_RADIUS_PX)
	return box


## Uma sombra curta embaixo: a cápsula e o aviso se destacam do mundo sem pesar.
static func _lift(box: StyleBoxFlat) -> StyleBoxFlat:
	box.shadow_color = COLOR_SHADOW
	box.shadow_size = SHADOW_PX
	box.shadow_offset = SHADOW_OFFSET
	return box


## A medalha do "+N": creme, com aro de cobre de 2 px.
static func _medal_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = _lift(_box(COLOR_PAGE, COLOR_COPPER))
	box.set_border_width_all(MEDAL_RING_PX)
	box.set_content_margin_all(float(MEDAL_MARGIN_PX))
	return box
