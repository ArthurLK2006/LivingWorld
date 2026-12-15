class_name RecipeView
extends RefCounted
## Uma receita de fabricação vista por um ator (LW-148 T3; docs/modules/character.md, E10; 18.14): cópia dos dados da receita mais o que o ator sabe dela. `known_by` é `milestone`, `instructor` ou `none`; `quality_preview` é a qualidade que a produção teria HOJE (a mesma conta da criação) e `quality_tier_preview`, o nível dela. A saída é de UMA forma: item (`item_def_id`) ou bem (`output_good_id` e `output_quantity`); na receita de bem `item_def_id` é vazio e não há qualidade (`quality_preview` 0, `quality_tier_preview` vazio). Só dados.

var recipe_id: String
var item_def_id: String
var good_id: String
var quantity: int
var output_good_id: String = ""
var output_quantity: int = 0
var duration_minutes: int
var station_kind: String
var known: bool
var known_by: String
var milestone_tier: String
var instructor_occupation_id: String
var instructor_price: int
var quality_preview: int
var quality_tier_preview: String


func _init(recipe: ForgeRecipeDef, how_known: String, preview_quality: int, preview_tier: String) -> void:
	recipe_id = recipe.id
	item_def_id = recipe.item_def_id
	good_id = recipe.good_id
	quantity = recipe.quantity
	output_good_id = recipe.output_good_id
	output_quantity = recipe.output_quantity
	duration_minutes = recipe.duration_minutes
	station_kind = recipe.station_kind
	known = how_known != ForgeRule.KNOWN_BY_NONE
	known_by = how_known
	milestone_tier = recipe.milestone_tier
	instructor_occupation_id = recipe.instructor_occupation_id
	instructor_price = recipe.instructor_price
	quality_preview = preview_quality
	quality_tier_preview = preview_tier
