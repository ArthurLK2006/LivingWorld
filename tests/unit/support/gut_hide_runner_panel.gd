extends GutHookScript
## Esconde o painel do próprio programa de testes. Com a escala da tela ligada ele cobre o ponto onde os testes de cena real clicam e engole o clique.


func run() -> void:
	var layer: CanvasLayer = gut.get_node("/root/GutRunner/GutLayer") as CanvasLayer
	layer.visible = false
