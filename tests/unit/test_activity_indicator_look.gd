extends GutTest
## A pintura do indicador de atividade no visual B (opção 1 que Arthur escolheu em 15/12/2026): cápsula verde-azulada, trilho escuro, ouro e cobre, o aviso em pílula e a medalha do "+N". Sem janela: confere os estilos que o desenho usa, não os pixels. O comportamento (barra, parada, avisos, "+N") é o que a `test_gather2_view` confere.

## Os valores que o tema B (`Inventory2ThemeB`, PR #393) dá aos nomes que a seção 8 de `docs/uxui/DIRECAO_VISUAL_B.md` cita, sem o alfa.
const NAV: String = "153e40"
const NAV_EDGE: String = "2f7068"
const NAV_TEXT: String = "f4ead2"
const GOLD: String = "f6c767"
const GOLD_EDGE: String = "c98b2c"
const COPPER: String = "c47a3c"
const COPPER_DARK: String = "6e3d1c"
const PAGE: String = "fdf0dc"
const BANNER_TEXT: String = "fff8e6"
const WOOD: String = "wood"
const GAIN_TEXT: String = "+1 Madeira"
const COUNT_TEXT: String = "1 de 3"
const MEDAL_RING_PX: int = 2

var _indicator: ActivityIndicator


func before_each() -> void:
	_indicator = add_child_autofree(ActivityIndicator.new()) as ActivityIndicator


func test_the_bar_sits_in_a_teal_capsule_with_a_gold_fill_and_a_copper_stop() -> void:
	_indicator.show_progress(0.4)
	var plate: StyleBoxFlat = _row().get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq([_hex(plate.bg_color), _hex(plate.border_color)], [NAV, NAV_EDGE], "A cápsula é o verde-azulado da barra de cima, com o filete mais claro.")
	assert_between(plate.bg_color.a, 0.8, 0.99, "Quase opaca: lê-se sobre qualquer fundo e ainda deixa o mundo passar.")
	assert_eq(plate.corner_radius_top_left, ActivityIndicator.CAPSULE_RADIUS_PX, "Arredondada por inteiro.")
	var bar: ProgressBar = _node(ActivityIndicator.BAR_NAME) as ProgressBar
	var fill: StyleBoxFlat = bar.get_theme_stylebox(&"fill") as StyleBoxFlat
	assert_eq([_hex(fill.bg_color), _hex(fill.border_color)], [GOLD, GOLD_EDGE], "O enchimento é o ouro, com filete de ouro escuro.")
	var track: StyleBoxFlat = bar.get_theme_stylebox(&"background") as StyleBoxFlat
	assert_lt(track.bg_color.get_luminance(), plate.bg_color.get_luminance(), "O trilho é mais escuro que a cápsula: o ouro se destaca.")
	var stop: Button = _node(ActivityIndicator.STOP_NAME) as Button
	var resting: StyleBoxFlat = stop.get_theme_stylebox(&"normal") as StyleBoxFlat
	var hovering: StyleBoxFlat = stop.get_theme_stylebox(&"hover") as StyleBoxFlat
	assert_eq([stop.text, _hex(resting.bg_color), _hex(resting.border_color)], [ActivityIndicator.STOP_MARK, COPPER, COPPER_DARK], "O × é redondo, de cobre.")
	assert_gt(hovering.bg_color.get_luminance(), resting.bg_color.get_luminance(), "Sob o mouse o × clareia.")
	assert_eq(_hex(stop.get_theme_color(&"font_color")), BANNER_TEXT, "O × é creme.")


func test_the_capsule_breathes_evenly_with_or_without_the_stop() -> void:
	var plate: StyleBoxFlat = _row().get_theme_stylebox(&"panel") as StyleBoxFlat
	_indicator.show_progress(0.5, true)
	assert_eq([plate.content_margin_left, plate.content_margin_right], [ActivityIndicator.PLATE_PAD_X_PX, ActivityIndicator.PLATE_PAD_STOP_PX], "Com o ×, o círculo acompanha a ponta da direita.")
	var with_stop: float = _row().get_combined_minimum_size().x
	_indicator.show_progress(0.5, false)
	assert_eq([plate.content_margin_left, plate.content_margin_right], [ActivityIndicator.PLATE_PAD_X_PX, ActivityIndicator.PLATE_PAD_X_PX], "Sem o ×, as duas pontas têm o mesmo respiro.")
	assert_lt(_row().get_combined_minimum_size().x, with_stop, "Sem o ×, a cápsula encolhe.")


func test_the_count_is_cream_and_goes_inside_the_capsule() -> void:
	_indicator.show_progress(0.2)
	_indicator.set_count(COUNT_TEXT)
	var count: Label = _node(ActivityIndicator.COUNT_NAME) as Label
	assert_eq([count.visible, count.text, _hex(count.get_theme_color(&"font_color"))], [true, COUNT_TEXT, NAV_TEXT])
	assert_true(_row().is_ancestor_of(count), "O número vai dentro da cápsula.")


func test_the_short_message_is_a_teal_pill_with_a_copper_edge_above_the_capsule() -> void:
	_indicator.show_progress(0.2)
	_indicator.show_message("Coleta cancelada.")
	var message: Label = _node(ActivityIndicator.MESSAGE_NAME) as Label
	var pill: StyleBoxFlat = message.get_theme_stylebox(&"normal") as StyleBoxFlat
	assert_eq([_hex(pill.bg_color), _hex(pill.border_color), _hex(message.get_theme_color(&"font_color"))], [NAV, COPPER, NAV_TEXT], "Pílula verde-azulada, filete de cobre, letra creme.")
	assert_eq(pill.corner_radius_top_left, ActivityIndicator.CAPSULE_RADIUS_PX, "A pílula é redonda como a cápsula.")
	assert_false(_row().is_ancestor_of(message), "O aviso fica sobre a cápsula, não dentro dela.")
	assert_lt(message.position.y + message.size.y, _row().position.y, "E acima dela.")


func test_the_gain_shows_the_good_picture_in_a_cream_medal_with_a_copper_ring() -> void:
	_indicator.gain(GAIN_TEXT, WOOD)
	var medal: PanelContainer = _node(ActivityIndicator.MEDAL_NAME) as PanelContainer
	var rim: StyleBoxFlat = medal.get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq([_hex(rim.bg_color), _hex(rim.border_color), rim.border_width_left], [PAGE, COPPER, MEDAL_RING_PX], "Medalha creme com aro de cobre.")
	var picture: Inventory2Icon = _node(ActivityIndicator.GAIN_ICON_NAME) as Inventory2Icon
	assert_eq([picture.icon_id, medal.is_ancestor_of(picture)], [WOOD, true], "A imagem oficial do bem vai dentro da medalha.")
	var text: Label = _node(ActivityIndicator.GAIN_TEXT_NAME) as Label
	assert_eq(text.text, GAIN_TEXT)
	assert_ne(_hex(text.get_theme_color(&"font_color")), _hex(text.get_theme_color(&"font_outline_color")), "A letra se destaca do próprio contorno.")
	assert_eq(text.get_theme_constant(&"outline_size"), ActivityIndicator.OUTLINE_PX, "O contorno deixa o texto ler sobre qualquer fundo do mundo.")
	assert_eq(_indicator.gain_count(), 1)


func test_a_gain_without_a_picture_has_no_medal() -> void:
	_indicator.gain(GAIN_TEXT, "")
	assert_null(_indicator.find_child(ActivityIndicator.MEDAL_NAME, true, false), "Sem imagem, sem medalha vazia.")
	assert_eq((_node(ActivityIndicator.GAIN_TEXT_NAME) as Label).text, GAIN_TEXT)
	assert_eq(_indicator.gain_count(), 1)


func test_the_capsule_stays_centered_on_the_anchor_point() -> void:
	_indicator.show_progress(0.5)
	_indicator.set_count(COUNT_TEXT)
	var row: Control = _row()
	assert_almost_eq(row.position + row.size * 0.5, _indicator.screen_position(), Vector2.ONE, "O centro da cápsula é o ponto do mundo.")


func test_only_the_stop_button_takes_the_mouse() -> void:
	_indicator.show_progress(0.5)
	_indicator.set_count(COUNT_TEXT)
	_indicator.show_message("Coleta cancelada.")
	_indicator.gain(GAIN_TEXT, WOOD)
	var stop: Control = _node(ActivityIndicator.STOP_NAME)
	var offenders: Array[String] = []
	for child: Node in _indicator.find_children("*", "Control", true, false):
		var control: Control = child as Control
		if control != stop and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			offenders.append(String(control.name))
	assert_eq(offenders, [], "Nada na cápsula, no aviso ou no +N rouba o mouse do jogo.")
	assert_eq([_indicator.mouse_filter, stop.focus_mode], [Control.MOUSE_FILTER_IGNORE, Control.FOCUS_NONE], "Nem o teclado.")


func _row() -> PanelContainer:
	return _node(ActivityIndicator.ROW_NAME) as PanelContainer


func _node(node_name: String) -> Control:
	return _indicator.find_child(node_name, true, false) as Control


static func _hex(color: Color) -> String:
	return color.to_html(false)
