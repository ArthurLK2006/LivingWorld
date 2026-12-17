class_name Inventory2Window
extends RefCounted
## O tamanho e a posição da JANELA do Inventário 2.0 (estudo B, escolhido por Arthur em 06/12/2026): centralizada, com o mundo visível ao redor e um teto de tamanho, para a tela grande não esticar a grade nem o cartão. Só conta: sem nó, sem escala própria.

## A fração da tela que a janela ocupa [HIP]: a 1152 x 648 dá 1128 x 628, quase a tela inteira, como na imagem de Arthur (o estilo B: `docs/uxui/DIRECAO_VISUAL_B.md`).
const WIDTH_FRACTION: float = 0.98
const HEIGHT_FRACTION: float = 0.97
## Os limites (px) [HIP]: abaixo do mínimo a janela só cede para caber na tela; acima do teto o mundo aparece mais ao redor. O mínimo cobre o que o conteúdo pede, medido na cena real, num quadro de 920 x 590: 889 x 544 no estilo B (a largura vem das duas páginas lado a lado; a altura, da página do equipamento: título, quatro cartões de lugar, atributos e o rodapé de carga). Menor que o pedido o Godot esticaria a janela para fora do retângulo.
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
