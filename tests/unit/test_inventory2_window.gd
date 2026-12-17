extends GutTest
## A janela do Inventário 2.0 (`Inventory2Window`): só conta, sem nó. O que a tela real mostra é conferido em `test_inventory2_real_scene.gd`.

const BASE: Vector2 = Vector2(1152.0, 648.0)
## O tamanho a 1152 x 648 no estilo B (98% da largura e 97% da altura): quase a tela inteira, como na imagem de Arthur.
const STUDY_SIZE: Vector2 = Vector2(1128.0, 628.0)
const SCREENS: Array[Vector2] = [Vector2(1152.0, 648.0), Vector2(1280.0, 720.0), Vector2(1920.0, 1080.0), Vector2(2560.0, 1080.0), Vector2(3840.0, 2160.0), Vector2(1000.0, 600.0), Vector2(1000.0, 1000.0), Vector2(900.0, 580.0), Vector2(800.0, 600.0), Vector2(320.0, 240.0)]
## Uma tela que mal comporta o tamanho mínimo da janela com a folga de cada lado (900 x 570 mais 8 px por lado, e 1 px de sobra em cada eixo) e em que a fração da tela ainda dá MENOS que o mínimo.
const JUST_ENOUGH: Vector2 = Vector2(917.0, 587.0)
const SMALLER_THAN_THE_MARGINS: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(10.0, 10.0), Vector2(16.0, 300.0)]
const WIDTHS: Array[float] = [320.0, 640.0, 800.0, 1000.0, 1152.0, 1280.0, 1600.0, 1920.0, 2560.0, 3840.0]
const FIXED_HEIGHT: float = 720.0
const FIXED_WIDTH: float = 1280.0
const HEIGHTS: Array[float] = [240.0, 480.0, 600.0, 648.0, 720.0, 900.0, 1080.0, 2160.0]
## O centro cai em px inteiros: no máximo meio pixel de erro por eixo.
const CENTER_SLACK_PX: float = 0.5


func test_base_screen_gets_the_size_of_the_study() -> void:
	assert_eq(Inventory2Window.rect_for(BASE).size, STUDY_SIZE, "A 1152 x 648 a janela tem o tamanho do estilo B.")


func test_window_is_inside_the_screen_centered_and_keeps_its_margin() -> void:
	for screen: Vector2 in SCREENS:
		var rect: Rect2 = Inventory2Window.rect_for(screen)
		assert_true(Rect2(Vector2.ZERO, screen).encloses(rect), "Dentro da tela %s: %s." % [screen, rect])
		assert_almost_eq(rect.get_center(), screen * 0.5, Vector2(CENTER_SLACK_PX, CENTER_SLACK_PX), "Centralizada em %s." % screen)
		assert_gte(rect.position.x, Inventory2Window.EDGE_PX, "Folga à esquerda em %s." % screen)
		assert_gte(rect.position.y, Inventory2Window.EDGE_PX, "Folga em cima em %s." % screen)


func test_big_screens_get_the_maximum_and_leave_the_world_around() -> void:
	for screen: Vector2 in [Vector2(1920.0, 1080.0), Vector2(2560.0, 1080.0), Vector2(3840.0, 2160.0)]:
		var rect: Rect2 = Inventory2Window.rect_for(screen)
		assert_eq(rect.size, Inventory2Window.MAX_SIZE, "Teto em %s." % screen)
		assert_lt(rect.size.x, screen.x, "Sobra mundo dos lados em %s." % screen)


func test_the_minimum_holds_whenever_the_screen_allows_it() -> void:
	var needed: Vector2 = Inventory2Window.MIN_SIZE + Vector2(Inventory2Window.EDGE_PX, Inventory2Window.EDGE_PX) * 2.0
	for screen: Vector2 in SCREENS:
		if screen.x >= needed.x and screen.y >= needed.y:
			var size: Vector2 = Inventory2Window.rect_for(screen).size
			assert_true(size.x >= Inventory2Window.MIN_SIZE.x and size.y >= Inventory2Window.MIN_SIZE.y, "Mínimo em %s: %s." % [screen, size])


func test_a_screen_just_big_enough_gets_exactly_the_minimum() -> void:
	var rect: Rect2 = Inventory2Window.rect_for(JUST_ENOUGH)
	assert_eq(rect.size, Inventory2Window.MIN_SIZE, "A fração da tela daria menos que o mínimo: vale o mínimo.")
	assert_eq(rect.position, Vector2(8.0, 8.0), "Centralizada: sobra 1 px em cada eixo e o meio pixel cai para baixo, na folga mínima.")


func test_a_screen_smaller_than_the_margins_gets_an_empty_window_never_a_negative_one() -> void:
	var margins: float = Inventory2Window.EDGE_PX * 2.0
	for screen: Vector2 in SMALLER_THAN_THE_MARGINS:
		var rect: Rect2 = Inventory2Window.rect_for(screen)
		for axis: int in 2:
			assert_gte(rect.size[axis], 0.0, "Tamanho nunca negativo em %s: %s." % [screen, rect.size])
			if screen[axis] <= margins:
				assert_eq(rect.size[axis], 0.0, "Sem espaço além das folgas em %s (eixo %d): lado zero." % [screen, axis])
		assert_true(Rect2(Vector2.ZERO, screen).encloses(rect), "Mesmo vazia, dentro da tela %s: %s." % [screen, rect])


func test_a_bigger_screen_never_shrinks_the_window() -> void:
	var previous: float = 0.0
	for width: float in WIDTHS:
		var current: float = Inventory2Window.rect_for(Vector2(width, FIXED_HEIGHT)).size.x
		assert_gte(current, previous, "Largura %d não encolhe." % int(width))
		previous = current
	previous = 0.0
	for height: float in HEIGHTS:
		var current: float = Inventory2Window.rect_for(Vector2(FIXED_WIDTH, height)).size.y
		assert_gte(current, previous, "Altura %d não encolhe." % int(height))
		previous = current


func test_everything_is_in_whole_pixels() -> void:
	for screen: Vector2 in SCREENS:
		var rect: Rect2 = Inventory2Window.rect_for(screen)
		assert_eq(rect.position, rect.position.floor(), "Posição inteira em %s." % screen)
		assert_eq(rect.size, rect.size.floor(), "Tamanho inteiro em %s." % screen)
