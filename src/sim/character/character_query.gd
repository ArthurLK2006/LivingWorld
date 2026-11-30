class_name CharacterQuery
extends RefCounted
## Resultado de `peek_character`: `result.ok` diz se deu certo; só então `position` e `yaw` valem.
## Traz uma CÓPIA dos valores (Vector3, float e String são valores), nunca o objeto interno do módulo. `origin_id` (LW-149b) é o id da origem do personagem; vazio = sem origem.

var result: Result
var position: Vector3
var yaw: float
var origin_id: String


func _init(query_result: Result, current_position: Vector3, current_yaw: float, current_origin_id: String = "") -> void:
	result = query_result
	position = current_position
	yaw = current_yaw
	origin_id = current_origin_id
