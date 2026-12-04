extends GutTest
## A sonda de layout `UiProbe` virou regra para toda tela (docs/operacao/MAESTRO.md, seção 2, item 9): aqui se prova que ela PEGA o que diz pegar. Os controles moram numa `CanvasLayer` alta, acima de qualquer interface do executor dos testes. SEM janela.

const LONG_TEXT: String = "Armadura pesada de ferro reforçado, qualidade excelente"
const NARROW_PX: float = 60.0
const LAYER: int = 100
## Sem janela o viewport raiz nasce com 64 x 64: os testes usam o tamanho padrão do projeto.
const WINDOW: Vector2i = Vector2i(1152, 648)

var _root: Control
var _original_size: Vector2i


func before_each() -> void:
	_original_size = get_tree().root.size
	get_tree().root.size = WINDOW
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = LAYER
	add_child_autofree(layer)
	_root = Control.new()
	_root.size = Vector2(400.0, 300.0)
	layer.add_child(_root)


func after_each() -> void:
	get_tree().root.size = _original_size


func _label(text: String, width: float) -> Label:
	var label: Label = Label.new()
	label.text = text
	_root.add_child(label)
	label.size = Vector2(width, 30.0)
	return label


func _button(text: String, at: Vector2, size: Vector2) -> Button:
	var button: Button = Button.new()
	button.text = text
	_root.add_child(button)
	button.position = at
	button.size = size
	return button


func _cut(control: Control) -> int:
	await get_tree().process_frame
	return UiProbe.cut_texts([control] as Array[Control]).size()


func test_a_label_that_fits_is_not_reported() -> void:
	assert_eq(await _cut(_label("Oi", 200.0)), 0)


func test_a_clipped_or_trimmed_text_is_reported_even_though_the_minimum_size_shrank() -> void:
	var clipped: Label = _label(LONG_TEXT, NARROW_PX)
	clipped.clip_text = true
	clipped.size = Vector2(NARROW_PX, 30.0)
	assert_eq(await _cut(clipped), 1, "Cortado por clip_text.")
	var dotted: Label = _label(LONG_TEXT, NARROW_PX)
	dotted.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dotted.size = Vector2(NARROW_PX, 30.0)
	assert_eq(await _cut(dotted), 1, "Cortado por reticências.")
	var button: Button = _button(LONG_TEXT, Vector2(0.0, 100.0), Vector2(NARROW_PX, 30.0))
	button.clip_text = true
	button.size = Vector2(NARROW_PX, 30.0)
	assert_eq(await _cut(button), 1, "Botão cortado.")


func test_a_wrapped_label_that_hides_lines_is_reported() -> void:
	var label: Label = _label(LONG_TEXT, NARROW_PX)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 1
	await get_tree().process_frame
	label.size = Vector2(NARROW_PX, 30.0)
	assert_gt(await _cut(label), 0)


func test_a_control_outside_the_window_and_overlapping_buttons_are_reported() -> void:
	var first: Button = _button("Um", Vector2(10.0, 10.0), Vector2(80.0, 30.0))
	var second: Button = _button("Dois", Vector2(200.0, 10.0), Vector2(80.0, 30.0))
	await get_tree().process_frame
	assert_eq(UiProbe.overlaps([first, second] as Array[Control]).size(), 0, "Separados.")
	second.position = Vector2(40.0, 20.0)
	assert_eq(UiProbe.overlaps([first, second] as Array[Control]).size(), 1, "Um sobre o outro.")
	assert_eq(UiProbe.outside_window([first] as Array[Control]).size(), 0)
	first.position = Vector2(first.get_viewport_rect().size.x + 10.0, 0.0)
	assert_eq(UiProbe.outside_window([first] as Array[Control]).size(), 1, "Fora da janela.")


func test_the_click_reaches_the_button_and_a_cover_that_takes_the_mouse_stops_it() -> void:
	var button: Button = _button("Aperte", Vector2(10.0, 10.0), Vector2(120.0, 40.0))
	var pressed: Array[int] = [0]
	button.pressed.connect(func() -> void: pressed[0] += 1)
	await get_tree().process_frame
	UiProbe.click(button)
	assert_eq(pressed[0], 1, "O clique de mouse aperta o botão.")
	var cover: ColorRect = ColorRect.new()
	_root.add_child(cover)
	cover.position = Vector2.ZERO
	cover.size = Vector2(300.0, 200.0)
	await get_tree().process_frame
	UiProbe.click(button)
	assert_eq(pressed[0], 1, "Com uma tampa que captura o mouse, o clique não chega.")
