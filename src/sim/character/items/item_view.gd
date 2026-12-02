class_name ItemView
extends RefCounted
## Uma instância vista de fora, em CÓPIA (LW-148 parte 2a; docs/modules/character.md, E7): `quality_tier` é o id da faixa da qualidade (as de `quality_tiers.json`) e `rarity` vem da DEFINIÇÃO do item, não da instância. `equipped_slot` (LW-148 parte 2b, [PROPOSTA pequena]) é o slot em que ela está equipada (`weapon` ou `armor`); texto vazio = está no inventário. `name_key`, `slot` e `durability_max` (LW-148b, aditivos, como `rarity`) também vêm da DEFINIÇÃO: a chave do texto do nome, o slot em que a definição se equipa (diferente de `equipped_slot`, que é onde esta instância ESTÁ) e o teto da durabilidade; definição desconhecida dá texto vazio e 0. Só valores (inteiros e texto), nunca o objeto interno do módulo.

var item_id: int
var def_id: String
var quality: int
var quality_tier: String
var durability: int
var weight: int
var rarity: String
var equipped_slot: String
var name_key: String
var slot: String
var durability_max: int


func _init(instance: ItemInstance, tier: String, def_rarity: String, equipped_in: String = "", def_name_key: String = "", def_slot: String = "", def_durability_max: int = 0) -> void:
	item_id = instance.item_id
	def_id = instance.def_id
	quality = instance.quality
	quality_tier = tier
	durability = instance.durability
	weight = instance.weight
	rarity = def_rarity
	equipped_slot = equipped_in
	name_key = def_name_key
	slot = def_slot
	durability_max = def_durability_max
