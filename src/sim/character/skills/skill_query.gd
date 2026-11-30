class_name SkillQuery
extends RefCounted
## Resultado de `peek_skill` (LW-147b): `result.ok` diz se deu certo; só então `level`, `points` e `tier` valem. `tier` é o id do patamar do nível (`SkillRule.TIER_*`). Traz uma CÓPIA dos valores (inteiros e texto), nunca o objeto interno do módulo.

var result: Result
var level: int
var points: int
var tier: String


func _init(query_result: Result, current_level: int, current_points: int, current_tier: String) -> void:
	result = query_result
	level = current_level
	points = current_points
	tier = current_tier
