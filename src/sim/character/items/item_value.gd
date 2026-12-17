class_name ItemValue
extends RefCounted
## A resposta de `peek_item_value` (LW-148c C5-T2; docs/modules/character.md, E11): a falha tratada, ou o valor da instância pela qualidade (`value`), a `quality` dela, a faixa (`tier_id`) e o tipo (`def_id`, E1-3: o mercado que renova cota cada tipo por si). Na falha: 0, 0, vazio e vazio. Só dados.

var result: Result
var value: int
var quality: int
var tier_id: String
var def_id: String


func _init(query_result: Result, item_value: int = 0, item_quality: int = 0, item_tier_id: String = "", item_def_id: String = "") -> void:
	result = query_result
	value = item_value
	quality = item_quality
	tier_id = item_tier_id
	def_id = item_def_id
