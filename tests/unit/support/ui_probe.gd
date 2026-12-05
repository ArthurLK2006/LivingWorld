class_name UiProbe
extends RefCounted
## Sondas de LAYOUT para testes de qualquer tela de `Control` SEM janela: só retângulos, tamanhos mínimos e eventos de entrada. Não há pixel: cor, contraste e desenho NÃO são conferidos.
## Os problemas voltam como frases (lista vazia = nada achado). Dentro de um `ScrollContainer` vale o que a rolagem alcança e mostra.
## [LIM] A sobreposição só é vista entre BOTÕES e entre filhos de uma mesma caixa ou grade: uma tampa que ignora o mouse, um rótulo solto por cima ou algo de OUTRA tela não é visto (a tampa que captura o mouse aparece no clique, que então não tem efeito).

## Folga de arredondamento (px) nas comparações de retângulo e de tamanho.
const SLACK_PX: float = 0.5


## Os controles visíveis na árvore sob `root` (ele incluso), sem os nós internos dos controles (as barras de rolagem).
static func visible_controls(root: Node) -> Array[Control]:
	var found: Array[Control] = []
	var control: Control = root as Control
	if control != null and control.is_visible_in_tree():
		found.append(control)
	for child: Node in root.get_children():
		found.append_array(visible_controls(child))
	return found


## Aparece de fato: visível na árvore, com área e sem transparência total (dele ou de um pai).
static func is_shown(control: Control) -> bool:
	if control == null or not control.is_visible_in_tree() or control.size.x <= 0.0 or control.size.y <= 0.0:
		return false
	var alpha: float = control.self_modulate.a
	var node: Node = control
	while node is CanvasItem:
		alpha *= (node as CanvasItem).modulate.a
		node = node.get_parent()
	return alpha > 0.0


## O retângulo do controle nas coordenadas do viewport (com a transformação da `CanvasLayer`).
static func screen_rect(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


## A rolagem mais próxima acima do controle, ou nulo.
static func scroll_of(control: Control) -> ScrollContainer:
	var node: Node = control.get_parent()
	while node != null:
		if node is ScrollContainer:
			return node as ScrollContainer
		node = node.get_parent()
	return null


## Inteiro à vista: dentro da janela e de todas as rolagens acima dele.
static func is_fully_in_view(control: Control) -> bool:
	var rect: Rect2 = screen_rect(control)
	var inside: bool = _encloses(control.get_viewport_rect(), rect)
	var scroll: ScrollContainer = scroll_of(control)
	while scroll != null:
		inside = inside and _encloses(screen_rect(scroll), rect)
		scroll = scroll_of(scroll)
	return is_shown(control) and inside


## Controles que saem da janela. Dentro de uma rolagem vale só a largura (a altura se alcança rolando, e a própria rolagem é conferida contra a janela).
static func outside_window(controls: Array[Control]) -> Array[String]:
	var problems: Array[String] = []
	for control: Control in controls:
		var rect: Rect2 = screen_rect(control)
		var scroll: ScrollContainer = scroll_of(control)
		if scroll == null:
			if not _encloses(control.get_viewport_rect(), rect):
				problems.append("%s fora da janela: %s em %s" % [control.name, rect, control.get_viewport_rect()])
			continue
		var view: Rect2 = screen_rect(scroll)
		if rect.position.x < view.position.x - SLACK_PX or rect.end.x > view.end.x + SLACK_PX:
			problems.append("%s mais largo que a rolagem: %s em %s" % [control.name, rect, view])
	return problems


## Textos cortados: `Label` ou `Button` menor que o mínimo dele, `Label` mostrando menos linhas do que tem, ou corte por `clip_text` ou reticências (aí o mínimo encolhe: vale a largura do texto na fonte do controle).
static func cut_texts(controls: Array[Control]) -> Array[String]:
	var problems: Array[String] = []
	for control: Control in controls:
		if not (control is Label or control is Button):
			continue
		var minimum: Vector2 = control.get_combined_minimum_size()
		if control.size.x < minimum.x - SLACK_PX or control.size.y < minimum.y - SLACK_PX:
			problems.append("%s menor que o texto: %s, mínimo %s" % [control.name, control.size, minimum])
		var label: Label = control as Label
		if label != null and label.get_visible_line_count() < label.get_line_count():
			problems.append("%s mostra %d de %d linhas" % [label.name, label.get_visible_line_count(), label.get_line_count()])
		var needed: float = _trimmed_text_width(control)
		if needed > 0.0:
			var available: float = control.size.x - control.get_theme_stylebox(&"normal").get_minimum_size().x
			if needed > available + SLACK_PX:
				problems.append("%s corta o texto: precisa de %d px e tem %d" % [control.name, ceili(needed), floori(available)])
	return problems


## Sobreposição: dois botões (pela parte que as rolagens mostram) ou dois filhos de uma mesma caixa ou grade (as linhas irmãs) cobrindo a mesma área.
static func overlaps(controls: Array[Control]) -> Array[String]:
	var problems: Array[String] = []
	for i: int in controls.size():
		for j: int in range(i + 1, controls.size()):
			var first: Control = controls[i]
			var second: Control = controls[j]
			var parent: Node = first.get_parent()
			var common: Rect2 = Rect2()
			if first is Button and second is Button:
				common = _shown_rect(first).intersection(_shown_rect(second))
			elif parent == second.get_parent() and (parent is BoxContainer or parent is GridContainer):
				common = screen_rect(first).intersection(screen_rect(second))
			if common.size.x > SLACK_PX and common.size.y > SLACK_PX:
				problems.append("%s e %s se sobrepõem em %s" % [first.name, second.name, common])
	return problems


## Clique de verdade com o botão esquerdo no CENTRO do controle: movimento, apertar e soltar pelo `push_input` do viewport dele (passa pelo `_input`, pela interface e por quem estiver por cima, como o do mouse).
static func click(control: Control) -> void:
	var point: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var viewport: Viewport = control.get_viewport()
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	viewport.push_input(motion, true)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.position = point
	press.global_position = point
	viewport.push_input(press, true)
	var release: InputEventMouseButton = InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = point
	release.global_position = point
	viewport.push_input(release, true)


## A largura da maior linha do texto, na fonte do controle, SE ele corta (`clip_text` ou reticências) e não quebra linha; senão 0.
static func _trimmed_text_width(control: Control) -> float:
	var label: Label = control as Label
	var button: Button = control as Button
	var trims: bool = false
	var wraps: bool = false
	var text: String = ""
	if label != null:
		trims = label.clip_text or label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
		wraps = label.autowrap_mode != TextServer.AUTOWRAP_OFF
		text = label.text
	elif button != null:
		trims = button.clip_text or button.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
		wraps = button.autowrap_mode != TextServer.AUTOWRAP_OFF
		text = button.text
	if not trims or wraps:
		return 0.0
	var font: Font = control.get_theme_font(&"font")
	var font_size: int = control.get_theme_font_size(&"font_size")
	var widest: float = 0.0
	for line: String in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return widest


## A parte do controle que as rolagens acima dele deixam ver (sem área = rolado para fora).
static func _shown_rect(control: Control) -> Rect2:
	var rect: Rect2 = screen_rect(control)
	var scroll: ScrollContainer = scroll_of(control)
	while scroll != null:
		rect = rect.intersection(screen_rect(scroll))
		scroll = scroll_of(scroll)
	return rect


static func _encloses(outer: Rect2, inner: Rect2) -> bool:
	return outer.grow(SLACK_PX).encloses(inner)
