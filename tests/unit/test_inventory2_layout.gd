extends GutTest
## O desenho de uma peça na grade e na lista (`Inventory2Layout`) com dados montados à mão: nenhum item dos dados é raro, então só assim a cor da raridade rara é conferida. Sem janela: a cor vista não é conferida, só a dada ao nó.

const DURABILITY: int = 100
const WEIGHT: int = 4
const QUALITY: int = 70
## O mínimo que o teste força para esticar a janela (px), maior que qualquer tela.
const STRETCH_PX: float = 2000.0

var _layout: Inventory2Layout


func before_each() -> void:
	_layout = Inventory2Layout.new()
	_layout.build(add_child_autofree(Control.new()) as Control)


func test_the_quality_number_goes_as_far_as_the_quality_of_the_simulation_does() -> void:
	var entry: Inventory2Entries.Entry = _entry(1, "common")
	entry.item.quality = ItemRule.QUALITY_MAX
	var quality: Label = _layout.add_tile(entry, "", "").find_child("Inv2Quality", true, false) as Label
	assert_eq(quality.text, str(ItemRule.QUALITY_MAX))
	assert_lte(quality.get_combined_minimum_size().x, Inventory2Tiles.CORNER_PX, "O maior número cabe no canto, sem invadir a imagem.")


func test_a_rare_piece_has_the_rare_color_on_the_gem_and_its_quality_number_in_the_color_of_the_tier() -> void:
	var tile: Button = _layout.add_tile(_entry(1, "rare", "excellent"), "", "")
	assert_eq((tile.find_child("Inv2Gem", true, false) as Inventory2Icon).modulate, Inventory2Theme.COLOR_RARITY_RARE, "O losango da peça rara na cor rara.")
	var quality: Label = tile.find_child("Inv2Quality", true, false) as Label
	assert_eq(quality.get_theme_color(&"font_color"), Inventory2Theme.COLOR_TIER_EXCELLENT, "O número na cor da faixa, não na da raridade.")
	assert_eq(quality.text, str(QUALITY), "Com a qualidade da peça.")


func test_a_rare_piece_has_the_rare_color_on_the_gem_in_the_list() -> void:
	var row: Button = _layout.add_row(_entry(1, "rare"), "Espada", "", "")
	assert_eq((row.find_child("Inv2Gem", true, false) as Inventory2Icon).modulate, Inventory2Theme.COLOR_RARITY_RARE)


func test_each_piece_takes_the_color_of_its_own_rarity() -> void:
	var rare: Button = _layout.add_tile(_entry(1, "rare"), "", "")
	var common: Button = _layout.add_tile(_entry(2, "common"), "", "")
	assert_eq((rare.find_child("Inv2Gem", true, false) as Inventory2Icon).modulate, Inventory2Theme.COLOR_RARITY_RARE)
	assert_eq((common.find_child("Inv2Gem", true, false) as Inventory2Icon).modulate, Inventory2Theme.COLOR_RARITY_COMMON)
	assert_eq((rare.find_child("Inv2Quality", true, false) as Label).get_theme_color(&"font_color"), Inventory2Theme.COLOR_TIER_COMMON, "A raridade não tinge o número.")
	assert_eq((common.find_child("Inv2Quality", true, false) as Label).get_theme_color(&"font_color"), Inventory2Theme.COLOR_TIER_COMMON)


## Uma espada montada à mão, com a raridade pedida.
func _entry(item_id: int, rarity: String, tier: String = "common") -> Inventory2Entries.Entry:
	var view: ItemView = ItemView.new(ItemInstance.new(item_id, "item_sword", QUALITY, DURABILITY, WEIGHT), tier, rarity, "", "item.item_sword.name", "weapon", DURABILITY)
	var entry: Inventory2Entries.Entry = Inventory2Entries.Entry.new()
	entry.key = Inventory2Entries.ITEM_KEY % item_id
	entry.icon_id = "item_sword"
	entry.name = "Espada"
	entry.weight = WEIGHT
	entry.quality = QUALITY
	entry.item = InventoryViewModel.ItemRow.new(BridgePlayerEquipmentReplies.InventoryItemEntry.new(view))
	return entry


## Com o livro fechado os textos com quebra de linha ainda não têm largura e pedem uma linha por letra: o ajuste da janela feito nessa hora não pode guardá-la esticada. Quando o mínimo volta ao normal, ela volta ao retângulo da conta sozinha.
func test_a_window_fitted_while_its_content_is_stretched_returns_to_the_computed_rectangle() -> void:
	var viewport: Vector2 = Vector2(1152.0, 648.0)
	_layout.window.custom_minimum_size = Vector2(0.0, STRETCH_PX)
	_layout.fit_window(viewport)
	await get_tree().process_frame
	assert_gte(_layout.window.size.y, STRETCH_PX, "Esticada pelo mínimo do conteúdo: o defeito reproduzido.")
	_layout.window.custom_minimum_size = Vector2.ZERO
	await get_tree().process_frame
	assert_eq(Rect2(_layout.window.position, _layout.window.size), Inventory2Window.rect_for(viewport), "Com o mínimo de volta ao normal, a janela está no retângulo da conta.")
