class_name ItemView
extends RefCounted
## Uma instância vista de fora, em CÓPIA (LW-148 parte 2a; docs/modules/character.md, E7): `quality_tier` é o id da faixa da qualidade (as de `quality_tiers.json`) e `rarity` vem da DEFINIÇÃO do item, não da instância. Só valores (inteiros e texto), nunca o objeto interno do módulo.

var item_id: int
var def_id: String
var quality: int
var quality_tier: String
var durability: int
var weight: int
var rarity: String


func _init(instance: ItemInstance, tier: String, def_rarity: String) -> void:
	item_id = instance.item_id
	def_id = instance.def_id
	quality = instance.quality
	quality_tier = tier
	durability = instance.durability
	weight = instance.weight
	rarity = def_rarity
