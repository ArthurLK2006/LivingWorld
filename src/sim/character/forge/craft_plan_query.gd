class_name CraftPlanQuery
extends RefCounted
## A resposta de `peek_craft_plan` (LW-148 T3; docs/modules/character.md, E10; 18.14): o plano que a ponte passa à economia (`item_def_id` OU a saída em bem `output_good_id` e `output_quantity`, `good_id`, `quantity`, `duration_minutes`, `station_kind` e a `difficulty` que alimenta o uso de `forging`). `result.ok` e `result.code` dizem se há plano; sem plano (falha) os campos ficam vazios. Receita de bem: `item_def_id` vazio. Receita de item: `output_good_id` vazio e `output_quantity` 0. Só dados.

var result: Result
var item_def_id: String = ""
var good_id: String = ""
var quantity: int = 0
var output_good_id: String = ""
var output_quantity: int = 0
var duration_minutes: int = 0
var station_kind: String = ""
var difficulty: int = 0


func _init(query_result: Result, recipe: ForgeRecipeDef = null) -> void:
	result = query_result
	if recipe == null:
		return
	item_def_id = recipe.item_def_id
	good_id = recipe.good_id
	quantity = recipe.quantity
	output_good_id = recipe.output_good_id
	output_quantity = recipe.output_quantity
	duration_minutes = recipe.duration_minutes
	station_kind = recipe.station_kind
	difficulty = recipe.difficulty
