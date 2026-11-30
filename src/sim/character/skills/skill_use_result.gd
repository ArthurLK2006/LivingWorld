class_name SkillUseResult
extends RefCounted
## Resultado de `request_use_skill` (LW-147b): `result.ok` diz se deu certo; só então `level`, `points` e `leveled_up` valem. `level` e `points` são o nível e os pontos DEPOIS do uso; `leveled_up` diz se o uso subiu pelo menos um nível (mesmo padrão de SpawnResult e CharacterQuery).

var result: Result
var level: int
var points: int
var leveled_up: bool


func _init(use_result: Result, new_level: int, new_points: int, did_level_up: bool) -> void:
	result = use_result
	level = new_level
	points = new_points
	leveled_up = did_level_up
