extends GutTest
## A conta da barra do Inventário 2.0 (`Inventory2Bar`): onde acaba o enchimento, onde começa o excesso e onde fica a marca do limite. Sem janela: o desenho em si não é conferido.

const EPSILON: float = 0.0001


func test_under_the_limit_the_fill_stops_at_the_value_and_the_tick_is_the_end() -> void:
	assert_eq(Inventory2Bar.fractions(30.0, 60.0), Vector3(0.5, 0.5, 1.0), "Metade da barra cheia e a marca no fim.")
	assert_eq(Inventory2Bar.fractions(0.0, 60.0), Vector3(0.0, 0.0, 1.0), "Vazia, com a marca no fim.")
	assert_eq(Inventory2Bar.fractions(60.0, 60.0), Vector3(1.0, 1.0, 1.0), "No limite exato não há excesso.")


func test_over_the_limit_the_scale_grows_and_the_tick_moves_in() -> void:
	var over: Vector3 = Inventory2Bar.fractions(65.0, 60.0)
	assert_almost_eq(over.x, 60.0 / 65.0, EPSILON, "O enchimento normal para na marca.")
	assert_eq(over.y, 1.0, "O excesso vai até o fim da barra.")
	assert_almost_eq(over.z, 60.0 / 65.0, EPSILON, "A marca fica onde o limite está na nova escala.")
	assert_gt(over.y, over.x, "Há excesso a desenhar.")


func test_without_a_limit_the_value_is_the_ratio_and_there_is_no_tick() -> void:
	assert_eq(Inventory2Bar.fractions(0.3, 0.0), Vector3(0.3, 0.0, Inventory2Bar.NO_TICK))
	assert_eq(Inventory2Bar.fractions(1.4, 0.0).x, 1.0, "Acima de 1 a barra só enche.")
	assert_eq(Inventory2Bar.fractions(0.5, -1.0).z, Inventory2Bar.NO_TICK, "Capacidade negativa (sem conferência) também não tem marca.")


func test_without_a_known_capacity_the_load_bar_is_empty_and_neutral_never_full_and_amber() -> void:
	var bar: Inventory2Bar = add_child_autofree(Inventory2Bar.new()) as Inventory2Bar
	for capacity: float in [0.0, -1.0]:
		bar.show_load(30.0, capacity)
		assert_eq(bar.current_fractions(), Vector3(0.0, 0.0, Inventory2Bar.NO_TICK), "Capacidade %s: barra vazia e sem marca." % capacity)
		assert_eq(bar.fill_color(), Inventory2Theme.COLOR_ACCENT, "E na cor normal, não no aviso.")


func test_no_tick_is_outside_the_bar() -> void:
	assert_lt(Inventory2Bar.NO_TICK, 0.0, "Sem marca é um valor fora da barra (0 já seria a borda esquerda).")


func test_a_negative_value_is_an_empty_bar() -> void:
	assert_eq(Inventory2Bar.fractions(-5.0, 60.0), Vector3(0.0, 0.0, 1.0))
	assert_eq(Inventory2Bar.fractions(-5.0, 0.0), Vector3(0.0, 0.0, Inventory2Bar.NO_TICK))


func test_the_fractions_stay_in_order_for_any_weight() -> void:
	for weight: int in range(0, 200, 7):
		var parts: Vector3 = Inventory2Bar.fractions(float(weight), 60.0)
		assert_true(parts.x <= parts.y + EPSILON and parts.y <= 1.0 + EPSILON, "Enchimento, excesso e fim em ordem com peso %d: %s." % [weight, parts])
		assert_true(parts.z > 0.0 and parts.z <= 1.0 and parts.x <= parts.z + EPSILON, "A marca fica dentro da barra, depois do enchimento normal, com peso %d: %s." % [weight, parts])


func test_the_fill_turns_to_warning_color_near_the_limit() -> void:
	var bar: Inventory2Bar = add_child_autofree(Inventory2Bar.new()) as Inventory2Bar
	bar.show_load(40.0, 60.0)
	assert_eq(bar.fill_color(), Inventory2Theme.COLOR_ACCENT, "Folga: cor normal.")
	bar.show_load(49.0, 60.0)
	assert_eq(bar.fill_color(), Inventory2Theme.COLOR_AMBER, "Passou de 80% do limite: aviso.")
	# A fronteira: 45 (75%) e 48 (os 80% exatos) ainda são folga; 48,1 e 51 (85%) já são aviso.
	for slack: float in [45.0, 48.0]:
		bar.show_load(slack, 60.0)
		assert_eq(bar.fill_color(), Inventory2Theme.COLOR_ACCENT, "%s de 60 ainda é folga." % slack)
	for warning: float in [48.1, 51.0]:
		bar.show_load(warning, 60.0)
		assert_eq(bar.fill_color(), Inventory2Theme.COLOR_AMBER, "%s de 60 já é aviso." % warning)
	bar.show_ratio(0.3, Inventory2Theme.COLOR_RARITY_COMMON)
	assert_eq(bar.fill_color(), Inventory2Theme.COLOR_RARITY_COMMON, "Proporção simples usa a cor dada.")
	assert_eq(bar.current_fractions(), Vector3(0.3, 0.0, Inventory2Bar.NO_TICK), "E a barra guarda o que mostra.")
