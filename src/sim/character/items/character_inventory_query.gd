class_name CharacterInventoryQuery
extends RefCounted
## Resultado de `peek_inventory` (LW-148 parte 2a): `result.ok` diz se deu certo; só então `items` (as instâncias do ator em ordem crescente de `item_id`), `total_weight` (a soma dos pesos delas) e `capacity` (a capacidade de carga configurada, ou -1 se o módulo não confere o peso) valem. Traz CÓPIAS (`ItemView`), nunca os objetos internos do módulo.

var result: Result
var items: Array[ItemView]
var total_weight: int
var capacity: int


func _init(query_result: Result, views: Array[ItemView], carried_weight: int, carry_capacity: int) -> void:
	result = query_result
	items = views
	total_weight = carried_weight
	capacity = carry_capacity
