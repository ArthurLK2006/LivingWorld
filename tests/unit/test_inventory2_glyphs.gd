extends GutTest
## A biblioteca de desenhos vetoriais do estilo B (`Inventory2Glyphs`) e os cantos de cobre das páginas (`Inventory2Ornaments.brackets`). Sem janela: a aparência não é conferida (isso é da prévia e do olho de Arthur). Confere que todo desenho vira imagem (um SVG com erro não vira), que as caixas existem e que o tamanho da página não enche a guarda de imagens.

## Três tamanhos de página (px): dois quadros diferentes e um terceiro, o de uma janela arrastada pela borda.
const PAGE_SIZES: Array[Vector2] = [Vector2(520.0, 480.0), Vector2(533.0, 497.0), Vector2(611.0, 502.0)]
const SAMPLE_BACKDROP: Vector2 = Vector2(240.0, 44.0)
const VIEW_SIZE: Vector2i = Vector2i(800, 600)

var _draws: int = 0


func test_every_drawing_of_the_library_becomes_a_picture() -> void:
	var ids: Array[String] = Inventory2Glyphs.ids()
	assert_gt(ids.size(), 0, "A biblioteca tem desenhos.")
	for id: String in ids:
		var box: Vector2 = Inventory2Glyphs.box_of(id)
		assert_true(box.x > 0.0 and box.y > 0.0, "%s tem caixa." % id)
		var texture: Texture2D = Inventory2Glyphs.texture(id, maxf(box.x, box.y))
		assert_not_null(texture, "%s vira imagem." % id)
		if texture != null:
			assert_gt(texture.get_width() * texture.get_height(), 0, "%s não vem vazio." % id)


func test_a_drawing_that_does_not_exist_gives_nothing() -> void:
	assert_false(Inventory2Glyphs.has("sem_esse_desenho"))
	assert_eq(Inventory2Glyphs.svg("sem_esse_desenho"), "", "Sem SVG.")
	assert_null(Inventory2Glyphs.texture("sem_esse_desenho", 32.0), "Sem imagem.")
	assert_eq(Inventory2Glyphs.backdrop_svg("sem_tipo", SAMPLE_BACKDROP), "", "Fundo de tipo que não existe: vazio.")
	assert_null(Inventory2Glyphs.backdrop_texture("sem_tipo", SAMPLE_BACKDROP), "E sem imagem.")


func test_the_banner_the_plaque_and_the_brackets_are_valid_drawings() -> void:
	for kind: String in ["banner", "plaque", "brackets"]:
		var source: String = Inventory2Glyphs.backdrop_svg(kind, SAMPLE_BACKDROP)
		assert_false(source.is_empty(), "O fundo %s existe." % kind)
		assert_not_null(Inventory2Glyphs.rasterize(source, 1.0), "O fundo %s é um SVG válido." % kind)


func test_a_button_remembers_which_drawing_it_shows() -> void:
	var button: Button = Button.new()
	add_child_autofree(button)
	Inventory2Glyphs.put_icon(button, "gem", 16.0)
	assert_not_null(button.icon, "O botão ganha a imagem.")
	assert_eq(button.get_meta(Inventory2Glyphs.META_GLYPH), "gem", "E guarda qual é (a prévia sem janela lê a marca).")


func test_the_copper_corners_cost_one_small_picture_whatever_the_page_size() -> void:
	var port: SubViewport = SubViewport.new()
	port.size = VIEW_SIZE
	add_child_autofree(port)
	var page: Control = Control.new()
	page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	page.draw.connect(Inventory2Ornaments.brackets.bind(page))
	page.draw.connect(_count_draw)
	port.add_child(page)
	_draws = 0
	var counts: Array[int] = []
	for size: Vector2 in PAGE_SIZES:
		page.size = size
		page.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		counts.append(Inventory2Glyphs.cached_count())
	assert_gte(_draws, PAGE_SIZES.size(), "A página foi mesmo desenhada a cada tamanho (senão o teste não prova nada).")
	assert_eq(counts, [counts[0], counts[0], counts[0]], "Tamanho novo de página não guarda imagem nova: os quatro cantos são o mesmo glifo pequeno.")


func _count_draw() -> void:
	_draws += 1
