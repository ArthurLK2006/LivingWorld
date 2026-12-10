extends GutTest
## As camadas que o Inventário 2.0 esconde atrás de si (`Inventory2HiddenLayers`): só as irmãs de índice menor; cada uma volta como estava; quem se mostra sozinha nesse meio tempo é escondida de novo.

var _parent: Node
var _screen: CanvasLayer
var _layers: Inventory2HiddenLayers


func before_each() -> void:
	_parent = Node.new()
	add_child_autofree(_parent)
	_screen = _add_layer(7, true)
	_layers = Inventory2HiddenLayers.new()


func test_only_the_layers_below_are_hidden_and_each_comes_back_as_it_was() -> void:
	var below: CanvasLayer = _add_layer(1, true)
	var closed: CanvasLayer = _add_layer(5, false)
	var above: CanvasLayer = _add_layer(10, true)
	_layers.hide_below(_screen)
	assert_eq([below.visible, closed.visible, above.visible, _screen.visible], [false, false, true, true])
	_layers.restore()
	assert_eq([below.visible, closed.visible, above.visible], [true, false, true])


func test_a_layer_that_shows_itself_while_covered_is_hidden_again_and_shown_after() -> void:
	var gather: CanvasLayer = _add_layer(5, false)
	var line: Label = _add_text(gather)
	_layers.hide_below(_screen)
	gather.visible = true
	await wait_process_frames(2)
	assert_false(gather.visible, "Reaparecer sozinha não vale com o livro aberto.")
	assert_false(line.is_visible_in_tree(), "Nem o que está dentro dela fica na tela.")
	_layers.restore()
	assert_true(gather.visible, "Pediu para aparecer: aparece ao fechar.")
	assert_true(line.is_visible_in_tree(), "Com o conteúdo dela.")
	gather.visible = false
	gather.visible = true
	assert_true(gather.visible, "Devolvida, ninguém mais mexe nela.")


func test_closing_in_the_same_frame_a_layer_shows_itself_leaves_it_on_screen() -> void:
	var gather: CanvasLayer = _add_layer(5, false)
	var line: Label = _add_text(gather)
	_layers.hide_below(_screen)
	gather.visible = true
	_layers.restore()
	await wait_process_frames(2)
	assert_true(gather.visible, "O pedido de esconder que ficou na fila não vale depois de fechar.")
	assert_true(line.is_visible_in_tree())


func test_hiding_twice_and_a_freed_layer_do_not_break_the_return() -> void:
	var below: CanvasLayer = _add_layer(1, true)
	var gone: CanvasLayer = _add_layer(2, true)
	_layers.hide_below(_screen)
	_layers.hide_below(_screen)
	gone.visible = true
	gone.free()
	await wait_process_frames(2)
	_layers.restore()
	assert_true(below.visible)
	_layers.restore()
	assert_true(below.visible, "Devolver de novo não faz nada.")


## Um texto dentro da camada: é ele que ficava na tela quando o esconder acontecia no meio do aviso de visibilidade.
func _add_text(layer: CanvasLayer) -> Label:
	var line: Label = Label.new()
	layer.add_child(line)
	return line


func _add_layer(index: int, starts_visible: bool) -> CanvasLayer:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = index
	layer.visible = starts_visible
	_parent.add_child(layer)
	return layer
