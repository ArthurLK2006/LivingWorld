extends GutTest
## A moldura comum do estilo B (`Inventory2Chrome`): os nós com a marca da tela, a janela no retângulo do estilo B e inteira na tela (a base de 1152 x 648 e a mínima), a cápsula com abas ou com o aviso fixo, as páginas, a faixa-título e o ✕. A tela vai num `SubViewport` do tamanho pedido, com um conteúdo parecido com o das telas de estação. Sem janela de verdade: cor e desenho não são conferidos.

const BASE: Vector2i = Vector2i(1152, 648)
const SMALLEST: Vector2i = Vector2i(900, 570)
const PREFIX: String = "Chr"
const LEFT_STRETCH: float = 0.455
const RIGHT_STRETCH: float = 0.545
const RATIO_TOLERANCE: float = 0.02
const SAMPLE: String = "Texto de prova"

var _chrome: Inventory2Chrome
var _root: Control
var _left: VBoxContainer
var _right: VBoxContainer


func test_the_frame_builds_the_parts_of_the_inventory_under_the_screens_prefix() -> void:
	await _frame(BASE, true)
	for part: String in ["Back", "Window", "Cover", "Margin", "Column", "Header", "Brand", "Nav", "NavTabs", "TopPurse", "TopCoins", "Close", "CloseIcon", "PlaqueRow", "Plaque", "PlaqueTitle", "Body"]:
		assert_not_null(_root.find_child(PREFIX + part, true, false), "Falta o nó %s%s." % [PREFIX, part])
	assert_null(_root.find_child("Inv2Window", true, false), "Nenhum nome do inventário vaza para a tela de estação.")
	assert_eq(_chrome.window.theme_type_variation, Inventory2Theme.BOOK_WINDOW, "A janela é a do livro.")
	assert_eq(_chrome.capsule.theme_type_variation, Inventory2ThemeB.NAV, "A cápsula é a da barra de cima.")
	assert_eq(_chrome.purse.theme_type_variation, Inventory2ThemeB.NAV, "As moedas ficam numa cápsula igual.")
	assert_eq(_chrome.plaque_title.theme_type_variation, Inventory2ThemeB.PLAQUE_TITLE, "O título da placa tem o papel de título de placa.")


func test_without_the_purse_there_is_no_coin_capsule() -> void:
	await _frame(BASE, false)
	assert_null(_chrome.purse, "Sem moedas, nada de cápsula de moedas.")
	assert_null(_root.find_child(PREFIX + "TopPurse", true, false), "E nenhum nó dela.")
	assert_not_null(_chrome.close_button, "O ✕ fica.")


func test_the_veil_covers_the_whole_screen_and_holds_the_mouse() -> void:
	await _frame(BASE, true)
	assert_eq(UiProbe.screen_rect(_chrome.back), Rect2(Vector2.ZERO, Vector2(BASE)), "O véu cobre a tela inteira.")
	assert_eq(_chrome.back.mouse_filter, Control.MOUSE_FILTER_STOP, "E segura o mouse: nada passa para o mundo.")


func test_the_window_takes_the_rectangle_of_the_b_style_and_stays_whole_at_both_sizes() -> void:
	for size: Vector2i in [BASE, SMALLEST]:
		await _frame(size, true)
		var wanted: Rect2 = Inventory2Window.rect_for(Vector2(size))
		assert_eq(UiProbe.screen_rect(_chrome.window), wanted, "A janela a %s tem o retângulo do estilo B." % size)
		var controls: Array[Control] = UiProbe.visible_controls(_root)
		var outside: Array[String] = UiProbe.outside_window(controls)
		assert_eq(outside.size(), 0, "A %s nada sai da tela: %s" % [size, "; ".join(outside)])
		var cut: Array[String] = UiProbe.cut_texts(controls)
		assert_eq(cut.size(), 0, "A %s nenhum texto é cortado: %s" % [size, "; ".join(cut)])
		var over: Array[String] = UiProbe.overlaps(controls)
		assert_eq(over.size(), 0, "A %s nada se sobrepõe: %s" % [size, "; ".join(over)])


func test_the_frame_alone_asks_for_less_than_the_smallest_window() -> void:
	await _frame(SMALLEST, true)
	var need: Vector2 = _chrome.window.get_combined_minimum_size()
	assert_lte(need.x, float(SMALLEST.x), "A moldura com a barra cheia cabe na largura mínima.")
	assert_lte(need.y, float(SMALLEST.y), "E na altura mínima.")


func test_the_pages_share_the_width_by_the_stretch_and_get_the_copper_corners() -> void:
	await _frame(BASE, true)
	var left_page: Control = _left.get_parent() as Control
	var right_page: Control = _right.get_parent() as Control
	assert_eq(left_page.theme_type_variation, Inventory2Theme.PAGE, "A página é de creme.")
	assert_almost_eq(left_page.size.x / right_page.size.x, LEFT_STRETCH / RIGHT_STRETCH, RATIO_TOLERANCE, "As larguras seguem a razão pedida.")
	assert_gt(left_page.draw.get_connections().size(), 0, "A página desenha os cantos de cobre.")
	assert_eq(left_page.get_parent(), _chrome.body, "As páginas entram no corpo.")


func test_a_tab_is_a_toggle_with_its_glyph_and_a_chip_is_a_label_with_a_picture() -> void:
	await _frame(BASE, true)
	var tab: Button = _chrome.add_tab(PREFIX + "TabOne", "star")
	assert_true(tab.toggle_mode, "A aba alterna, como as do inventário.")
	assert_eq(tab.theme_type_variation, Inventory2ThemeB.NAV_TAB, "Com o papel de aba da barra.")
	assert_eq(tab.get_meta(Inventory2Glyphs.META_GLYPH), "star", "E a figura que o desenho sem janela lê.")
	assert_eq(tab.get_parent(), _chrome.capsule_line, "Dentro da cápsula.")
	var chip: Label = _chrome.add_chip(PREFIX + "Chip", "scroll")
	chip.text = SAMPLE
	await _settle()
	assert_eq(chip.theme_type_variation, Inventory2ThemeB.NAV_TEXT, "O aviso tem o texto da barra.")
	var icon: Inventory2Icon = _root.find_child(PREFIX + "ChipIcon", true, false) as Inventory2Icon
	assert_not_null(icon, "Com a figura ao lado.")
	assert_eq(icon.icon_id, "scroll", "A pedida.")
	assert_true(UiProbe.screen_rect(_chrome.capsule).encloses(UiProbe.screen_rect(chip)), "O texto fica dentro da cápsula.")


func test_the_banner_has_its_badge_and_a_title_and_the_title_leads_back_to_the_banner() -> void:
	await _frame(BASE, true)
	var title: Label = Inventory2Chrome.banner(_left, PREFIX + "Banner", "scroll", PREFIX + "BannerTitle")
	title.text = SAMPLE
	await _settle()
	assert_eq(title.theme_type_variation, Inventory2ThemeB.BANNER_TITLE, "O título tem o papel de título de faixa.")
	var banner: Control = Inventory2Chrome.banner_of(title)
	assert_eq(banner.name, PREFIX + "Banner", "A faixa é o pai do pai do título.")
	assert_eq((banner as Inventory2Backdrop).kind, "banner", "Com o fundo de faixa.")
	assert_eq((_root.find_child(PREFIX + "BannerBadge", true, false) as Inventory2Icon).icon_id, "scroll", "E o emblema pedido.")
	assert_gte(banner.size.y, Inventory2Chrome.BANNER_HEIGHT_PX - 0.5, "A faixa tem a altura do estilo B.")


func test_the_close_button_is_round_and_a_real_click_on_it_is_heard() -> void:
	await _frame(BASE, true)
	assert_eq(_chrome.close_button.theme_type_variation, Inventory2Theme.CLOSE_MARK, "O ✕ é o redondo do estilo B.")
	assert_eq(_chrome.close_button.custom_minimum_size, Vector2(Inventory2Chrome.CLOSE_BUTTON_PX, Inventory2Chrome.CLOSE_BUTTON_PX), "Com o lado do estilo B.")
	watch_signals(_chrome.close_button)
	UiProbe.click(_chrome.close_button)
	await _settle()
	assert_signal_emitted(_chrome.close_button, "pressed", "O clique no ✕ chega ao botão (o véu não o come).")


## A moldura montada num `SubViewport` do tamanho pedido, com duas páginas, uma faixa e um texto em cada, como nas telas de estação.
func _frame(size: Vector2i, with_purse: bool) -> void:
	var port: SubViewport = SubViewport.new()
	port.size = size
	add_child_autofree(port)
	_root = Control.new()
	_root.theme = Inventory2ThemeB.build()
	port.add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chrome = Inventory2Chrome.new()
	_chrome.build(_root, PREFIX, with_purse)
	_chrome.brand.name_label.text = SAMPLE
	_chrome.plaque_title.text = SAMPLE
	if with_purse:
		_chrome.coins.text = "100"
	_chrome.add_tab(PREFIX + "TabA", "backpack").text = SAMPLE
	_left = _chrome.add_page(PREFIX + "Left", LEFT_STRETCH)
	_right = _chrome.add_page(PREFIX + "Right", RIGHT_STRETCH)
	Inventory2Chrome.banner(_left, PREFIX + "LeftBanner", "scroll", PREFIX + "LeftTitle").text = SAMPLE
	Inventory2Chrome.banner(_right, PREFIX + "RightBanner", "bag", PREFIX + "RightTitle").text = SAMPLE
	_chrome.fit_window(Vector2(size))
	await _settle()


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
