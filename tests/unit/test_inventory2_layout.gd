extends GutTest
## O desenho de uma peça na grade e na lista (`Inventory2Layout`) com dados montados à mão: nenhum item dos dados é raro, então só assim a cor da raridade rara é conferida. Sem janela: a cor vista não é conferida, só a dada ao nó.

const DURABILITY: int = 100
const WEIGHT: int = 4
const QUALITY: int = 70
const RATIO_EPSILON: float = 0.0001

var _layout: Inventory2Layout


func before_each() -> void:
	_layout = Inventory2Layout.new()
	_layout.build(add_child_autofree(Control.new()) as Control)


func test_the_quality_bar_goes_as_far_as_the_quality_of_the_simulation_does() -> void:
	assert_eq(Inventory2Layout.QUALITY_MAX, float(ItemRule.QUALITY_MAX))


func test_a_rare_piece_has_the_rare_color_on_the_gem_and_on_the_quality_bar_in_the_grid() -> void:
	var tile: Button = _layout.add_tile(_entry(1, "rare"), "", "")
	assert_eq((tile.find_child("Inv2Gem", true, false) as Inventory2Icon).modulate, Inventory2Theme.COLOR_RARITY_RARE, "O losango da peça rara na cor rara.")
	var bar: Inventory2Bar = tile.find_child("Inv2Quality", true, false) as Inventory2Bar
	assert_eq(bar.fill_color(), Inventory2Theme.COLOR_RARITY_RARE, "E a barra de qualidade também.")
	assert_almost_eq(bar.current_fractions().x, float(QUALITY) / Inventory2Layout.QUALITY_MAX, RATIO_EPSILON, "Com a qualidade da peça.")


func test_a_rare_piece_has_the_rare_color_on_the_gem_in_the_list() -> void:
	var row: Button = _layout.add_row(_entry(1, "rare"), "Espada", "", "")
	assert_eq((row.find_child("Inv2Gem", true, false) as Inventory2Icon).modulate, Inventory2Theme.COLOR_RARITY_RARE)


func test_each_piece_takes_the_color_of_its_own_rarity() -> void:
	var rare: Button = _layout.add_tile(_entry(1, "rare"), "", "")
	var common: Button = _layout.add_tile(_entry(2, "common"), "", "")
	assert_eq((rare.find_child("Inv2Gem", true, false) as Inventory2Icon).modulate, Inventory2Theme.COLOR_RARITY_RARE)
	assert_eq((common.find_child("Inv2Gem", true, false) as Inventory2Icon).modulate, Inventory2Theme.COLOR_RARITY_COMMON)
	assert_eq((rare.find_child("Inv2Quality", true, false) as Inventory2Bar).fill_color(), Inventory2Theme.COLOR_RARITY_RARE)
	assert_eq((common.find_child("Inv2Quality", true, false) as Inventory2Bar).fill_color(), Inventory2Theme.COLOR_RARITY_COMMON)


## Uma espada montada à mão, com a raridade pedida.
func _entry(item_id: int, rarity: String) -> Inventory2Entries.Entry:
	var view: ItemView = ItemView.new(ItemInstance.new(item_id, "item_sword", QUALITY, DURABILITY, WEIGHT), "common", rarity, "", "item.item_sword.name", "weapon", DURABILITY)
	var entry: Inventory2Entries.Entry = Inventory2Entries.Entry.new()
	entry.key = Inventory2Entries.ITEM_KEY % item_id
	entry.icon_id = "item_sword"
	entry.name = "Espada"
	entry.weight = WEIGHT
	entry.quality = QUALITY
	entry.item = InventoryViewModel.ItemRow.new(BridgePlayerEquipmentReplies.InventoryItemEntry.new(view))
	return entry
