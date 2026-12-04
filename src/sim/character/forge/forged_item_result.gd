class_name ForgedItemResult
extends RefCounted
## A resposta de `request_create_forged_item` (LW-148 T3; docs/modules/character.md, E10): o resultado, o `item_id` da instância criada (`IdGenerator.NO_ID` se falhou), a qualidade que ela recebeu e o nível dessa qualidade (`common`, `well_made` ou `excellent`, as faixas de `quality_tiers.json`; vazio se falhou). Só dados.

var result: Result
var item_id: int
var quality: int
var quality_tier: String


func _init(create_result: Result, new_item_id: int = IdGenerator.NO_ID, new_quality: int = 0, new_quality_tier: String = "") -> void:
	result = create_result
	item_id = new_item_id
	quality = new_quality
	quality_tier = new_quality_tier
