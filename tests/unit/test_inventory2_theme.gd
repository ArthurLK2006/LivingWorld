extends GutTest
## O estilo das telas de gestão (`Inventory2Theme`, direção R3): cantos arredondados, moldura da janela, botão principal e véu. Sem janela: a cor vista e o contraste não são conferidos.

## O foco do teclado tem de mudar o tom do botão em pelo menos isto de luminância (0 a 1): nos claros escurece, nos cheios clareia [HIP].
const MIN_FOCUS_CHANGE: float = 0.05
## A película do foco é translúcida: acima desta opacidade ela esconderia o fundo da seleção [HIP].
const MAX_FOCUS_TINT_ALPHA: float = 0.3
## Com menos segmentos por canto que isto a curva se vê facetada. O número vem do desenho aprovado, não da constante do tema: comparar a constante com ela mesma não pegaria uma troca do valor.
const MIN_SEGMENTS_FOR_ROUND: int = 4

var _theme: Theme


func before_each() -> void:
	_theme = Inventory2Theme.build()


func test_the_tooltip_uses_the_light_paper_and_the_dark_text() -> void:
	var box: StyleBoxFlat = _box(&"panel", &"TooltipPanel")
	assert_eq(box.bg_color, Inventory2Theme.COLOR_WINDOW)
	assert_eq(_theme.get_color(&"font_color", &"TooltipLabel"), Inventory2Theme.COLOR_TEXT)


func test_frames_have_soft_round_corners() -> void:
	var boxes: Array[StyleBoxFlat] = [_box(&"normal", &"Button"), _box(&"panel", &"PanelContainer"), _box(&"panel", Inventory2Theme.WINDOW), _box(&"normal", &"LineEdit")]
	for box: StyleBoxFlat in boxes:
		assert_gte(box.corner_detail, MIN_SEGMENTS_FOR_ROUND, "Vários segmentos por canto: o canto é redondo.")
		assert_gt(box.corner_radius_top_left, 0, "E a curva existe.")


func test_the_window_frame_is_thicker_rounder_and_casts_a_shadow() -> void:
	var window: StyleBoxFlat = _box(&"panel", Inventory2Theme.WINDOW)
	var panel: StyleBoxFlat = _box(&"panel", &"PanelContainer")
	assert_gt(window.border_width_left, panel.border_width_left, "A borda da janela é mais grossa que a dos painéis.")
	assert_gt(window.corner_radius_top_left, panel.corner_radius_top_left, "A curva da janela é maior que a dos painéis.")
	assert_gt(window.shadow_size, 0, "A janela tem sombra sobre o mundo escurecido.")
	assert_gt(window.shadow_color.a, 0.0, "E a sombra aparece.")
	assert_eq(_theme.get_type_variation_base(Inventory2Theme.WINDOW), &"PanelContainer", "A janela é um painel.")


func test_each_rarity_has_its_own_color_and_an_unknown_one_falls_back_to_common() -> void:
	assert_eq(Inventory2Theme.rarity_color("common"), Inventory2Theme.COLOR_RARITY_COMMON)
	assert_eq(Inventory2Theme.rarity_color("rare"), Inventory2Theme.COLOR_RARITY_RARE)
	assert_ne(Inventory2Theme.COLOR_RARITY_COMMON, Inventory2Theme.COLOR_RARITY_RARE, "Raridades diferentes, cores diferentes.")
	assert_eq(Inventory2Theme.rarity_color("legendary"), Inventory2Theme.COLOR_RARITY_COMMON, "Raridade sem cor própria cai na comum.")


func test_a_selected_button_has_a_thicker_accent_border_than_a_resting_one() -> void:
	for type: StringName in [&"Button", &"OptionButton", Inventory2Theme.SLOT, Inventory2Theme.BOOKMARK]:
		for state: StringName in [&"pressed", &"hover_pressed"]:
			var selected: StyleBoxFlat = _box(state, type)
			assert_eq(selected.border_width_left, Inventory2Theme.SELECTED_BORDER_PX, "%s em %s: borda de seleção." % [type, state])
			assert_eq(selected.border_color, Inventory2Theme.COLOR_ACCENT, "%s em %s: borda na cor de destaque." % [type, state])
		assert_lt(_box(&"normal", type).border_width_left, Inventory2Theme.SELECTED_BORDER_PX, "%s em repouso: borda mais fina." % type)


func test_the_keyboard_focus_is_a_ring_in_the_text_color_and_a_film_that_show_even_on_the_selected_button() -> void:
	for type: StringName in [&"Button", &"OptionButton", Inventory2Theme.SLOT, Inventory2Theme.BOOKMARK]:
		var focus: StyleBoxFlat = _box(&"focus", type)
		var resting: Color = _box(&"normal", type).bg_color
		assert_eq([focus.border_width_left, focus.border_color], [Inventory2Theme.SELECTED_BORDER_PX, Inventory2Theme.COLOR_TEXT], "%s: o foco é uma borda grossa na cor do texto." % type)
		assert_ne(focus.border_color, _box(&"pressed", type).border_color, "%s: o foco usa outra cor que a da seleção, senão sumiria no botão escolhido." % type)
		assert_lte(focus.bg_color.a, MAX_FOCUS_TINT_ALPHA, "%s: a película do foco é translúcida: o fundo da seleção continua à vista." % type)
		assert_gte(resting.get_luminance() - resting.blend(focus.bg_color).get_luminance(), MIN_FOCUS_CHANGE, "%s: e o foco escurece o botão (a película verde-azulada sobre o fundo claro), não só a borda." % type)


func test_the_bookmark_is_a_button_with_text_only_and_no_room_reserved_for_an_icon() -> void:
	var bookmark: StyleBoxFlat = _box(&"normal", Inventory2Theme.BOOKMARK)
	assert_eq(bookmark.content_margin_left, _box(&"normal", &"Button").content_margin_left)
	assert_eq(bookmark.content_margin_left, bookmark.content_margin_right, "A folga é igual dos dois lados.")
	assert_eq(_theme.get_type_variation_base(Inventory2Theme.BOOKMARK), &"Button", "O marcador é um botão.")


func test_the_inset_panel_is_darker_than_the_window_and_still_a_round_panel() -> void:
	var inset: StyleBoxFlat = _box(&"panel", Inventory2Theme.INSET)
	assert_eq(_theme.get_type_variation_base(Inventory2Theme.INSET), &"PanelContainer", "O painel escuro é um painel.")
	assert_eq(inset.bg_color, Inventory2Theme.COLOR_BACK, "Na cor de fundo mais funda da página.")
	assert_lt(inset.bg_color.get_luminance(), Inventory2Theme.COLOR_WINDOW.get_luminance(), "Mais fundo que a janela.")
	assert_gte(inset.corner_detail, MIN_SEGMENTS_FOR_ROUND, "Com o canto redondo como os demais.")
	assert_gt(inset.content_margin_left, 0.0, "E com folga para o conteúdo não encostar na borda.")


func test_the_gold_and_the_small_warning_have_their_own_color_and_size() -> void:
	assert_eq(_theme.get_color(&"font_color", Inventory2Theme.GOLD), Inventory2Theme.COLOR_GOLD, "As moedas em dourado.")
	assert_eq(_theme.get_color(&"font_color", Inventory2Theme.WARN_SMALL), Inventory2Theme.COLOR_WARN, "O aviso pequeno no vermelho do aviso.")
	assert_lt(_theme.get_font_size(&"font_size", Inventory2Theme.WARN_SMALL), _theme.get_font_size(&"font_size", Inventory2Theme.WARN), "E menor que o aviso comum.")
	for role: StringName in [Inventory2Theme.GOLD, Inventory2Theme.WARN_SMALL]:
		assert_eq(_theme.get_type_variation_base(role), &"Label", "%s é um rótulo." % role)


func test_the_card_labels_have_their_own_size_and_color() -> void:
	var expected: Dictionary[StringName, Array] = {
		Inventory2Theme.HEADING: [Inventory2Theme.FONT_HEADING, Inventory2Theme.COLOR_TEXT],
		Inventory2Theme.ACCENT_TEXT: [Inventory2Theme.FONT_BODY, Inventory2Theme.COLOR_ACCENT],
		Inventory2Theme.KEY: [Inventory2Theme.FONT_BODY, Inventory2Theme.COLOR_MUTED],
	}
	for role: StringName in expected:
		assert_eq(_theme.get_type_variation_base(role), &"Label", "%s é um rótulo." % role)
		assert_eq([_theme.get_font_size(&"font_size", role), _theme.get_color(&"font_color", role)], expected[role], "Tamanho e cor de %s." % role)
	assert_gt(Inventory2Theme.FONT_HEADING, Inventory2Theme.FONT_BODY, "O nome do cartão é maior que o texto.")


func test_the_pill_is_a_thin_round_framed_panel_with_little_room_around_its_text() -> void:
	var pill: StyleBoxFlat = _box(&"panel", Inventory2Theme.PILL)
	assert_eq(_theme.get_type_variation_base(Inventory2Theme.PILL), &"PanelContainer", "A pílula é um painel.")
	assert_eq(pill.border_width_left, 1, "Moldura fina.")
	assert_gte(pill.corner_detail, MIN_SEGMENTS_FOR_ROUND, "Canto redondo como os demais.")
	assert_eq([pill.content_margin_left, pill.content_margin_top], [float(Inventory2Theme.PILL_PADDING_X_PX), float(Inventory2Theme.PILL_PADDING_Y_PX)], "Folga maior dos lados que em cima.")
	assert_lt(pill.content_margin_top, pill.content_margin_left)


func test_the_keycap_is_a_framed_panel_like_a_resting_button_with_little_room_around_its_text() -> void:
	var cap: StyleBoxFlat = _box(&"panel", Inventory2Theme.KEYCAP)
	assert_eq(_theme.get_type_variation_base(Inventory2Theme.KEYCAP), &"PanelContainer", "A tecla é um painel.")
	assert_eq([cap.border_color, cap.border_width_left > 0], [Inventory2Theme.COLOR_BORDER, true], "Com moldura na cor dos botões em repouso.")
	assert_eq([cap.content_margin_left, cap.content_margin_top], [float(Inventory2Theme.KEYCAP_PADDING_X_PX), float(Inventory2Theme.PILL_PADDING_Y_PX)], "Folga maior dos lados que em cima.")


func test_the_primary_button_has_a_lip_that_goes_away_when_pressed_and_its_focus_is_still_visible() -> void:
	var normal: StyleBoxFlat = _box(&"normal", Inventory2Theme.PRIMARY)
	assert_eq(_theme.get_type_variation_base(Inventory2Theme.PRIMARY), &"Button", "O botão principal é um botão.")
	assert_eq([normal.bg_color, normal.border_color], [Inventory2Theme.COLOR_ACTION, Inventory2Theme.COLOR_ACTION_LIP], "Cheio na cor da ação, com o degrau mais escuro.")
	assert_eq([normal.border_width_bottom > 0, normal.border_width_top], [true, 0], "O degrau é só embaixo.")
	assert_ne(_box(&"hover", Inventory2Theme.PRIMARY).bg_color, normal.bg_color, "Com o mouse em cima muda.")
	var pressed: StyleBoxFlat = _box(&"pressed", Inventory2Theme.PRIMARY)
	assert_lt(pressed.bg_color.get_luminance(), normal.bg_color.get_luminance(), "Apertado escurece: o clique dá retorno.")
	assert_eq(pressed.border_width_bottom, 0, "O degrau some.")
	assert_gt(pressed.content_margin_top, normal.content_margin_top, "E o texto desce.")
	assert_eq(pressed.content_margin_top + pressed.content_margin_bottom, normal.content_margin_top + normal.content_margin_bottom, "Sem mudar a altura do botão.")
	var disabled: StyleBoxFlat = _box(&"disabled", Inventory2Theme.PRIMARY)
	assert_eq([disabled.bg_color, disabled.border_width_bottom], [Inventory2Theme.COLOR_DISABLED_FILL, 0], "Desativado, apagado e sem degrau.")
	var focus: StyleBoxFlat = _box(&"focus", Inventory2Theme.PRIMARY)
	assert_eq([focus.border_color, focus.border_width_left], [Inventory2Theme.COLOR_TEXT, Inventory2Theme.SELECTED_BORDER_PX], "O foco é um anel na cor do texto.")
	var lit: Color = normal.bg_color.blend(focus.bg_color)
	assert_gte(lit.get_luminance() - normal.bg_color.get_luminance(), MIN_FOCUS_CHANGE, "E o foco clareia o botão.")
	assert_eq(_theme.get_color(&"font_disabled_color", Inventory2Theme.PRIMARY), Inventory2Theme.COLOR_DISABLED)


func test_the_veil_lets_the_world_show_and_the_window_is_almost_solid() -> void:
	assert_true(Inventory2Theme.COLOR_VEIL.a > 0.0 and Inventory2Theme.COLOR_VEIL.a < 1.0, "O véu escurece sem esconder o mundo.")
	assert_gte(Inventory2Theme.COLOR_WINDOW.a, 0.9, "A janela quase não deixa ver através: o texto fica legível.")


func _box(state: StringName, type: StringName) -> StyleBoxFlat:
	return _theme.get_stylebox(state, type) as StyleBoxFlat
