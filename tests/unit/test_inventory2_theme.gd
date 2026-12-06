extends GutTest
## O estilo do Inventário 2.0 (`Inventory2Theme`): cantos cortados, moldura da janela e véu. Sem janela: a cor vista e o contraste não são conferidos.

var _theme: Theme


func before_each() -> void:
	_theme = Inventory2Theme.build()


func test_frames_have_cut_corners_not_round_ones() -> void:
	var boxes: Array[StyleBoxFlat] = [_box(&"normal", &"Button"), _box(&"panel", &"PanelContainer"), _box(&"panel", Inventory2Theme.WINDOW), _box(&"normal", &"LineEdit")]
	for box: StyleBoxFlat in boxes:
		assert_eq(box.corner_detail, Inventory2Theme.CHAMFER_DETAIL, "Um segmento por canto: o canto é cortado, não redondo.")
		assert_gt(box.corner_radius_top_left, 0, "E o corte existe.")


func test_the_window_frame_is_thicker_rounder_and_casts_a_shadow() -> void:
	var window: StyleBoxFlat = _box(&"panel", Inventory2Theme.WINDOW)
	var panel: StyleBoxFlat = _box(&"panel", &"PanelContainer")
	assert_gt(window.border_width_left, panel.border_width_left, "A borda da janela é mais grossa que a dos painéis.")
	assert_gt(window.corner_radius_top_left, panel.corner_radius_top_left, "O corte da janela é maior que o dos painéis.")
	assert_gt(window.shadow_size, 0, "A janela tem sombra sobre o mundo escurecido.")
	assert_gt(window.shadow_color.a, 0.0, "E a sombra aparece.")
	assert_eq(_theme.get_type_variation_base(Inventory2Theme.WINDOW), &"PanelContainer", "A janela é um painel.")


func test_the_veil_lets_the_world_show_and_the_window_is_almost_solid() -> void:
	assert_true(Inventory2Theme.COLOR_VEIL.a > 0.0 and Inventory2Theme.COLOR_VEIL.a < 1.0, "O véu escurece sem esconder o mundo.")
	assert_gte(Inventory2Theme.COLOR_WINDOW.a, 0.9, "A janela quase não deixa ver através: o texto fica legível.")


func _box(state: StringName, type: StringName) -> StyleBoxFlat:
	return _theme.get_stylebox(state, type) as StyleBoxFlat
