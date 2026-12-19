extends GutTest
## Quais receitas OFICIAIS (`data/economy/recipes.json`) só produzem quando a venda paga o custo (`only_if_profitable`). Arthur aprovou a fundição em 09/12/2026 e a
## mina e os cortadores de madeira em 10/12/2026, sem estender a regra a outras produções: ligar ou desligar uma receita tem de passar por aqui. A conta da regra é
## coberta por `test_supply_rules_margin.gd` e `test_supply_rules_book.gd`.

const RECIPES_FILE: String = "res://data/economy/recipes.json"
const APPROVED: Array[String] = ["cut_wood", "mine_ore", "smelt_metal"]


func test_only_the_approved_recipes_wait_for_a_sale_that_pays() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RECIPES_FILE))
	assert_true(parsed is Array, "%s tem de ser uma lista." % RECIPES_FILE)
	if not parsed is Array:
		return
	var marked: Array[String] = []
	for row: Dictionary in parsed:
		if bool(row.get("only_if_profitable", false)):
			marked.append(str(row["id"]))
	marked.sort()
	assert_eq(marked, APPROVED, "A regra \"só produz se compensa\" vale só nas receitas aprovadas.")
