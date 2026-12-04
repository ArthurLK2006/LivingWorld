class_name RecipeListQuery
extends RefCounted
## A resposta de `peek_recipes` (LW-148 T3; docs/modules/character.md, E10): o resultado e as receitas vistas pelo ator, em cópia e na ordem do arquivo (vazia se falhou). Só dados.

var result: Result
var recipes: Array[RecipeView]


func _init(query_result: Result, listed_recipes: Array[RecipeView]) -> void:
	result = query_result
	recipes = listed_recipes
