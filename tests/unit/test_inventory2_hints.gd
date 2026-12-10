extends GutTest
## A barra de dicas do pé da janela (`Inventory2Hints`): cada dica é um grupo com uma plaquinha por tecla e o que elas fazem; mostrar de novo troca o conteúdo; em largura pequena os grupos descem de linha sem cortar texto. Sem janela: o desenho não é conferido.

const FRAMES_TO_SETTLE: int = 3
## Largura que não comporta as duas dicas lado a lado.
const NARROW_PX: float = 150.0
## Largura que comporta as duas dicas lado a lado.
const WIDE_PX: float = 600.0

var _bar: Inventory2Hints


func before_each() -> void:
	_bar = Inventory2Hints.new()
	_bar.theme = Inventory2Theme.build()
	add_child_autofree(_bar)


func test_each_hint_shows_one_keycap_per_key_and_then_what_they_do() -> void:
	_bar.show_hints(_two_hints())
	assert_eq(_bar.get_child_count(), 2, "Um grupo por dica.")
	assert_eq(_described(0), ["[I]", "[Escape]", "fecham"])
	assert_eq(_described(1), ["[Tab]", "muda o foco"])
	var cap: Control = _bar.get_child(0).get_child(0) as Control
	var label: Label = cap.get_child(0) as Label
	assert_eq([cap.theme_type_variation, label.theme_type_variation], [Inventory2Theme.KEYCAP, Inventory2Theme.SMALL], "A tecla é uma plaquinha com o nome em letra pequena.")
	var action: Label = _bar.get_child(0).get_child(2) as Label
	assert_eq(action.theme_type_variation, Inventory2Theme.ON_COVER, "O que ela faz vai no texto claro, sobre o couro.")
	for control: Control in UiProbe.visible_controls(_bar):
		assert_eq(control.focus_mode, Control.FOCUS_NONE, "Nada nas dicas entra na ordem do Tab: %s." % control.name)


func test_showing_again_replaces_what_was_there() -> void:
	_bar.show_hints(_two_hints())
	var only_one: Array[Inventory2Hints.Hint] = [Inventory2Hints.Hint.new(["Enter"], "equipa")]
	_bar.show_hints(only_one)
	assert_eq(_bar.get_child_count(), 1, "As dicas de antes saem.")
	assert_eq(_described(0), ["[Enter]", "equipa"])


func test_side_by_side_when_wide_and_one_per_line_when_narrow_without_cutting_text() -> void:
	_bar.show_hints(_two_hints())
	for width: float in [WIDE_PX, NARROW_PX]:
		_bar.size = Vector2(width, 0.0)
		await _settle()
		var first: Rect2 = UiProbe.screen_rect(_bar.get_child(0) as Control)
		var second: Rect2 = UiProbe.screen_rect(_bar.get_child(1) as Control)
		assert_eq(second.position.y >= first.end.y - UiProbe.SLACK_PX, width == NARROW_PX, "Com %s px o segundo grupo só desce de linha quando falta largura: %s e %s." % [width, first, second])
		if width == WIDE_PX:
			var inside: float = UiProbe.screen_rect(_bar.get_child(1).get_child(1) as Control).position.x - UiProbe.screen_rect(_bar.get_child(1).get_child(0) as Control).end.x
			assert_gt(second.position.x - first.end.x, 2.0 * inside, "Uma dica fica bem mais longe da outra que a tecla do próprio texto.")
		var controls: Array[Control] = UiProbe.visible_controls(_bar)
		var problems: Array[String] = UiProbe.cut_texts(controls) + UiProbe.overlaps(controls)
		assert_eq(problems.size(), 0, "Com %s px: %s" % [width, "; ".join(problems)])


func _two_hints() -> Array[Inventory2Hints.Hint]:
	return [Inventory2Hints.Hint.new(["I", "Escape"], "fecham"), Inventory2Hints.Hint.new(["Tab"], "muda o foco")]


## O grupo `index` como texto: "[tecla]" para cada plaquinha e o texto do que fazem.
func _described(index: int) -> Array[String]:
	var parts: Array[String] = []
	for child: Node in _bar.get_child(index).get_children():
		if child is PanelContainer:
			parts.append("[%s]" % (child.get_child(0) as Label).text)
		else:
			parts.append((child as Label).text)
	return parts


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame
