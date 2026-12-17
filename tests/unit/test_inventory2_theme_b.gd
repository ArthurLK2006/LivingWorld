extends GutTest
## O estilo B (`Inventory2ThemeB`): todo papel que a tela monta existe no tema (senão o controle cai no aspecto padrão do Godot e ninguém nota) e o cartão que aceita a peça arrastada tem a cara própria. Sem janela: a cor vista não é conferida.


func test_every_role_the_screen_builds_is_defined_by_the_theme() -> void:
	var root: Control = Control.new()
	root.theme = Inventory2ThemeB.build()
	add_child_autofree(root)
	var layout: Inventory2Layout = Inventory2Layout.new()
	layout.build(root)
	var roles: int = 0
	var missing: Array[String] = []
	for node: Node in root.find_children("*", "Control", true, false):
		var role: StringName = (node as Control).theme_type_variation
		if role == &"":
			continue
		roles += 1
		if root.theme.get_type_variation_base(role) == &"":
			missing.append("%s (%s)" % [role, node.name])
	assert_gt(roles, 0, "A tela usa papéis do tema (senão a busca não olhou nada).")
	assert_eq(missing, [] as Array[String], "Papéis usados e não definidos no tema B.")


func test_the_place_that_takes_the_dragged_piece_has_its_own_green_look() -> void:
	var theme: Theme = Inventory2ThemeB.build()
	var lit: StyleBoxFlat = theme.get_stylebox(&"normal", Inventory2ThemeB.SLOT_DROP) as StyleBoxFlat
	var plain: StyleBoxFlat = theme.get_stylebox(&"normal", Inventory2Theme.SLOT) as StyleBoxFlat
	assert_not_null(lit, "O cartão aceso tem estilo próprio.")
	assert_ne(lit.border_color, plain.border_color, "A beirada muda.")
	assert_ne(lit.bg_color, plain.bg_color, "O fundo também.")
	assert_true(lit.border_color.g > lit.border_color.r and lit.border_color.g > lit.border_color.b, "E a beirada é verde.")
	assert_eq(theme.get_type_variation_base(Inventory2ThemeB.SLOT_DROP), &"Button", "É um botão, como os outros cartões.")
