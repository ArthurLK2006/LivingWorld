class_name ItemCreateResult
extends RefCounted
## Resultado de `request_create_item` (LW-148 parte 2a; API PROPOSTA, fora da tabela E7): `result.ok` diz se deu certo; só então `item_id` (o ID novo da instância) vale (mesmo padrão de SpawnResult e SkillUseResult).

var result: Result
var item_id: int


func _init(create_result: Result, new_item_id: int) -> void:
	result = create_result
	item_id = new_item_id
