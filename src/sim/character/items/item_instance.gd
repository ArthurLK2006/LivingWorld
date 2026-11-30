class_name ItemInstance
extends RefCounted
## Uma INSTÂNCIA de item em poder de um personagem (LW-148 parte 2a; docs/modules/character.md, E2): o `item_id` (de `ctx.ids`, nunca reutilizado), a definição de que veio (`def_id`, texto de `data/character/items.json`), a `quality` (1 a 100), a `durability` (0 a `durability_max` da definição; 0 = inoperante), o `weight` (inteiro, o da definição ao nascer) e a marca de origem (`origin_owner_id`; 0 = sem marca). Só dados: a instância NÃO empilha (cada uma tem qualidade e durabilidade próprias), não é bem da `economy` e está em UM lugar só. Quem a guarda e a recusa é o `CharacterModule`.

var item_id: int
var def_id: String
var quality: int
var durability: int
var weight: int
var origin_owner_id: int


func _init(new_item_id: int, new_def_id: String, new_quality: int, new_durability: int, new_weight: int, new_origin_owner_id: int = 0) -> void:
	item_id = new_item_id
	def_id = new_def_id
	quality = new_quality
	durability = new_durability
	weight = new_weight
	origin_owner_id = new_origin_owner_id


## Por que a instância não serve para a definição `def` (nulo = definição desconhecida); texto vazio = serve. A MESMA régua confere o save (`on_load`) e o estado em memória (`validate()`): `item_id` na faixa dos IDs válidos; qualidade de `ItemRule.QUALITY_MIN` a `ItemRule.QUALITY_MAX`; durabilidade de 0 a `durability_max` da definição; peso de 0 ao teto de segurança do carregador (`ItemDefsLoader.MAX_NUMBER`); marca de origem 0 (sem marca) ou um ID válido.
func problem_with(def: ItemDef) -> String:
	if item_id < IdGenerator.FIRST_ID or item_id > IdGenerator.MAX_ID:
		return "item %d: ID fora da faixa de %d a %d" % [item_id, IdGenerator.FIRST_ID, IdGenerator.MAX_ID]
	if def == null:
		return "item %d: definição '%s' desconhecida" % [item_id, def_id]
	if quality < ItemRule.QUALITY_MIN or quality > ItemRule.QUALITY_MAX:
		return "item %d: qualidade %d fora da faixa de %d a %d" % [item_id, quality, ItemRule.QUALITY_MIN, ItemRule.QUALITY_MAX]
	if durability < 0 or durability > def.durability_max:
		return "item %d: durabilidade %d fora da faixa de 0 a %d (o máximo de '%s')" % [item_id, durability, def.durability_max, def_id]
	if weight < 0 or weight > ItemDefsLoader.MAX_NUMBER:
		return "item %d: peso %d fora da faixa de 0 a %d" % [item_id, weight, ItemDefsLoader.MAX_NUMBER]
	if origin_owner_id < 0 or origin_owner_id > IdGenerator.MAX_ID:
		return "item %d: marca de origem %d fora da faixa de 0 a %d" % [item_id, origin_owner_id, IdGenerator.MAX_ID]
	return ""
