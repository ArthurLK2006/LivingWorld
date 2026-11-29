class_name ItemWearResult
extends RefCounted
## Resultado de `request_wear_item` (LW-148 parte 2b): `result.ok` diz se deu certo; só então `durability` (a durabilidade DEPOIS do desgaste, nunca abaixo de 0) e `broken` valem. `broken` é verdadeiro só no desgaste que LEVOU o item a zero (o mesmo que publica `ItemBroken`, uma única vez); desgastar de novo o que já está em zero é sucesso com `broken` falso (mesmo padrão de SkillUseResult e ItemCreateResult).

var result: Result
var durability: int
var broken: bool


func _init(wear_result: Result, new_durability: int, did_break: bool) -> void:
	result = wear_result
	durability = new_durability
	broken = did_break
