class_name Inventory2HiddenLayers
extends RefCounted
## Os textos do jogo que ficariam atrás do livro (as camadas irmãs de índice MENOR que o da tela: o HUD, a linha da mochila, o aviso da oficina) saem enquanto ele está aberto; o mundo 3D continua visível, apagado pelo véu.
## Quem volta a se mostrar sozinha nesse meio tempo (a linha da mochila relê a ponte de tempos em tempos) é escondida de novo no mesmo quadro. Ao devolver, cada camada volta como estava, ou visível se pediu para aparecer.
## Limite conhecido: um pedido de ESCONDER feito enquanto coberta não é percebido (a camada já está escondida); quem se relê de tempos em tempos corrige na leitura seguinte.

var _wanted: Dictionary[CanvasLayer, bool] = {}


## Esconde as irmãs de `screen` que ficam abaixo dela. Chamado de novo, devolve antes e esconde outra vez.
func hide_below(screen: CanvasLayer) -> void:
	restore()
	if screen.get_parent() == null:
		return
	for node: Node in screen.get_parent().get_children():
		var sibling: CanvasLayer = node as CanvasLayer
		if sibling == null or sibling.layer >= screen.layer:
			continue
		_wanted[sibling] = sibling.visible
		sibling.visible = false
		sibling.visibility_changed.connect(_hide_again.bind(sibling))


## Devolve o que `hide_below` escondeu; sem nada escondido, não faz nada.
func restore() -> void:
	# Sem tipo no laço: uma camada já liberada não pode ser posta numa variável tipada.
	for key: Variant in _wanted.keys():
		if not is_instance_valid(key):
			continue
		var sibling: CanvasLayer = key
		sibling.visibility_changed.disconnect(_hide_again.bind(sibling))
		sibling.visible = _wanted[sibling]
	_wanted.clear()


func _hide_again(sibling: CanvasLayer) -> void:
	if sibling.visible:
		_wanted[sibling] = true
		# Adiado de propósito: esconder DENTRO do próprio `visibility_changed` deixa o conteúdo na tela, porque o Godot ainda propaga o "visível" aos filhos depois do sinal.
		_hide_if_covered.call_deferred(sibling)


## Sem tipo no parâmetro: entre o pedido e a execução a camada pode ter sido liberada. Se o livro já fechou, não faz nada.
func _hide_if_covered(sibling: Variant) -> void:
	if is_instance_valid(sibling) and _wanted.has(sibling):
		(sibling as CanvasLayer).visible = false
