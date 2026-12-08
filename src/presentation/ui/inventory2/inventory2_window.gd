class_name Inventory2Window
extends RefCounted
## O tamanho e a posição da JANELA do Inventário 2.0 (estudo B, escolhido por Arthur em 06/12/2026): centralizada, com o mundo visível ao redor e um teto de tamanho, para a tela grande não esticar a grade nem o cartão. Só conta: sem nó, sem escala própria.

## A fração da tela que a janela ocupa [HIP]: a 1152 x 648 dá 1088 x 596, como no estudo.
const WIDTH_FRACTION: float = 0.945
const HEIGHT_FRACTION: float = 0.92
## Os limites (px) [HIP]: abaixo do mínimo a janela só cede para caber na tela; acima do teto o mundo aparece mais ao redor. O mínimo cobre o que o conteúdo pede, medido na cena real (`test_inventory2_real_scene.gd`): 755 x 550 no livro (a altura vem da página do equipamento: título, quatro lugares, atributos e rodapé). Menor que o pedido o Godot esticaria a janela para fora do retângulo.
const MIN_SIZE: Vector2 = Vector2(900.0, 570.0)
const MAX_SIZE: Vector2 = Vector2(1400.0, 820.0)
## A folga mínima (px) entre a janela e a borda da tela, mesmo numa tela menor que o mínimo.
const EDGE_PX: float = 8.0


## O retângulo da janela numa tela de `viewport` px: uma fração da tela, entre o mínimo e o teto, sempre dentro dela, centralizado e em px inteiros.
static func rect_for(viewport: Vector2) -> Rect2:
	var size: Vector2 = Vector2(_fit(viewport.x, WIDTH_FRACTION, MIN_SIZE.x, MAX_SIZE.x), _fit(viewport.y, HEIGHT_FRACTION, MIN_SIZE.y, MAX_SIZE.y))
	return Rect2(((viewport - size) * 0.5).floor(), size)


static func _fit(screen: float, fraction: float, minimum: float, maximum: float) -> float:
	var room: float = maxf(screen - EDGE_PX * 2.0, 0.0)
	return floorf(minf(clampf(screen * fraction, minimum, maximum), room))
