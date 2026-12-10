extends GutTest
## Os construtores de nós do Inventário 2.0 (`Inventory2Nodes`): nome, pai, papel do tema, o mouse que passa e o lado fixo das figuras.

const NODE_NAME: String = "Inv2Probe"
const SIDE: float = 24.0


func test_a_label_gets_its_name_parent_and_role_and_lets_the_mouse_through() -> void:
	var parent: Control = add_child_autofree(Control.new()) as Control
	var label: Label = Inventory2Nodes.label(parent, NODE_NAME, Inventory2Theme.TITLE)
	assert_eq(label.get_parent(), parent)
	assert_eq([String(label.name), label.theme_type_variation, label.mouse_filter], [NODE_NAME, Inventory2Theme.TITLE, Control.MOUSE_FILTER_IGNORE])
	assert_eq(label.autowrap_mode, TextServer.AUTOWRAP_OFF)
	assert_eq(Inventory2Nodes.wrapped(parent, "Inv2Wrapped", Inventory2Theme.TITLE).autowrap_mode, TextServer.AUTOWRAP_WORD_SMART)


func test_an_icon_has_a_fixed_side_and_the_gem_takes_the_rarity_color() -> void:
	var parent: Control = add_child_autofree(Control.new()) as Control
	var icon: Inventory2Icon = Inventory2Nodes.icon(parent, NODE_NAME, Inventory2Icon.LOCK, SIDE)
	assert_eq([icon.icon_id, icon.size, icon.custom_minimum_size], [Inventory2Icon.LOCK, Vector2(SIDE, SIDE), Vector2(SIDE, SIDE)])
	var gem: Inventory2Icon = Inventory2Nodes.gem(parent, "rare", SIDE)
	assert_eq([gem.icon_id, gem.modulate], [Inventory2Icon.GEM, Inventory2Theme.rarity_color("rare")])
	assert_ne(gem.modulate, Inventory2Theme.rarity_color("common"), "a cor muda com a raridade")
