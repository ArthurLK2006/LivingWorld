class_name InventoryRule
extends RefCounted
## As contas e o formato do save do inventário (LW-148 parte 2a; docs/modules/character.md, E1, E2 e E7): a ordem crescente de `item_id`, o peso total, o save das instâncias (a chave OPCIONAL "items" de cada ator) e a régua ÚNICA de problemas (`problems_of`), que o `on_load` e o `validate()` do `CharacterModule` usam igual. Funções estáticas, sem estado: o inventário em si mora no `CharacterState`.

## A chave opcional do save de cada ator (só existe se ele tem ao menos uma instância) e os seis campos de cada instância.
const KEY_ITEMS: String = "items"
const KEY_ITEM_ID: String = "item_id"
const KEY_DEF_ID: String = "def_id"
const KEY_QUALITY: String = "quality"
const KEY_DURABILITY: String = "durability"
const KEY_WEIGHT: String = "weight"
const KEY_ORIGIN: String = "origin_owner_id"
## O maior inteiro que o decimal do JSON guarda sem perda (2^53 - 1).
const MAX_SAFE_INTEGER: int = 9007199254740991


## Os `item_id` em ordem crescente: nunca visitar o Dictionary pela ordem natural (muda depois de carregar um save).
static func sorted_ids(items: Dictionary[int, ItemInstance]) -> Array[int]:
	var ids: Array[int] = []
	ids.assign(items.keys())
	ids.sort()
	return ids


## A soma dos pesos das instâncias (a conta do limite duro da carga, E1).
static func total_weight(items: Dictionary[int, ItemInstance]) -> int:
	var total: int = 0
	for item_id: int in sorted_ids(items):
		total += items[item_id].weight
	return total


## As instâncias de `state` vistas de fora, em CÓPIA e em ordem crescente de `item_id` (LW-148 partes 2a, 2b e 148b): cada uma com a faixa da qualidade (do catálogo), a raridade, a chave do nome, o slot e o teto da durabilidade da DEFINIÇÃO (vazios e 0 se a definição não consta) e o slot em que está equipada (vazio = no inventário).
static func views_of(state: CharacterState, catalog: ItemCatalog) -> Array[ItemView]:
	var slot_of: Dictionary[int, String] = EquipmentRule.slots_by_item(state.equipped)
	var views: Array[ItemView] = []
	for item_id: int in sorted_ids(state.items):
		var instance: ItemInstance = state.items[item_id]
		var def: ItemDef = catalog.def_of(instance.def_id)
		var equipped_slot: String = slot_of.get(item_id, "")
		if def == null:
			views.append(ItemView.new(instance, catalog.tier_of(instance.quality), "", equipped_slot))
		else:
			views.append(ItemView.new(instance, catalog.tier_of(instance.quality), def.rarity, equipped_slot, def.name_key, def.slot, def.durability_max))
	return views


## Algum ator já tem o item `item_id`? (Para o ID novo nunca cair em cima de um item que existe.)
static func is_taken(states: Dictionary[int, CharacterState], item_id: int) -> bool:
	for state: CharacterState in states.values():
		if state.items.has(item_id):
			return true
	return false


## As instâncias no formato do save, em ordem crescente de `item_id`.
static func serialize(items: Dictionary[int, ItemInstance]) -> Array:
	var saved: Array = []
	for item_id: int in sorted_ids(items):
		var instance: ItemInstance = items[item_id]
		saved.append({KEY_ITEM_ID: item_id, KEY_DEF_ID: instance.def_id, KEY_QUALITY: instance.quality, KEY_DURABILITY: instance.durability, KEY_WEIGHT: instance.weight, KEY_ORIGIN: instance.origin_owner_id})
	return saved


## A régua ÚNICA dos itens de UM ator (lista vazia = tudo certo), em ordem crescente de `item_id`: o item em dois lugares (`owner_of` guarda quem já o tem; quem chama usa o MESMO mapa ator a ator, em ordem crescente de ID) e os problemas da própria instância (`ItemInstance.problem_with`); por fim o peso total contra a capacidade (negativa = sem conferência).
static func problems_of(actor_id: int, items: Dictionary[int, ItemInstance], catalog: ItemCatalog, capacity: int, owner_of: Dictionary[int, int]) -> Array[String]:
	var problems: Array[String] = []
	for item_id: int in sorted_ids(items):
		if owner_of.has(item_id):
			problems.append("item %d já está com o ator %d (um item, um lugar)" % [item_id, owner_of[item_id]])
		else:
			owner_of[item_id] = actor_id
		var instance: ItemInstance = items[item_id]
		var problem: String = instance.problem_with(catalog.def_of(instance.def_id))
		if not problem.is_empty():
			problems.append(problem)
	var carried: int = total_weight(items)
	if capacity >= 0 and carried > capacity:
		problems.append("peso total %d acima da capacidade %d" % [carried, capacity])
	return problems


## Lê a chave opcional "items" do registro de um ator para dentro de `items` (o inventário de um estado que ainda não foi adotado pelo módulo) e o confere pela MESMA régua do `validate()` (`problems_of`). Devolve o motivo da recusa, ou vazio se está tudo certo; a chave ausente também é certa (save de antes da LW-148). Sem catálogo usável o save com `items` é recusado: não há como conferir as definições. `raw_entry` já é um objeto (conferido por quem montou o estado); o resto é Variant porque vem cru do JSON.
static func load_into(raw_entry: Variant, items: Dictionary[int, ItemInstance], catalog: ItemCatalog, capacity: int, actor_id: int, owner_of: Dictionary[int, int]) -> String:
	var entry: Dictionary = raw_entry
	if not entry.has(KEY_ITEMS):
		return ""
	if not catalog.problem.is_empty():
		return "o save traz '%s', mas os itens estão indisponíveis (%s)" % [KEY_ITEMS, catalog.problem]
	# Variant: valor cru do JSON; o tipo é conferido na linha seguinte.
	var raw_list: Variant = entry[KEY_ITEMS]
	if typeof(raw_list) != TYPE_ARRAY:
		return "'%s' deve ser uma lista de itens (veio %s)" % [KEY_ITEMS, type_string(typeof(raw_list))]
	var listed: Array = raw_list
	for index: int in range(listed.size()):
		var instance: ItemInstance = _read_instance(listed[index])
		if instance == null:
			return "'%s', posição %d: esperado {%s, %s, %s, %s, %s, %s} com números inteiros e o def_id em texto" % [KEY_ITEMS, index, KEY_ITEM_ID, KEY_DEF_ID, KEY_QUALITY, KEY_DURABILITY, KEY_WEIGHT, KEY_ORIGIN]
		if items.has(instance.item_id):
			return "item %d aparece duas vezes na lista" % instance.item_id
		items[instance.item_id] = instance
	var problems: Array[String] = problems_of(actor_id, items, catalog, capacity, owner_of)
	return "" if problems.is_empty() else problems[0]


## O JSON devolve todo número como decimal: vale inteiro, ou decimal sem fração dentro da faixa exata. `raw_value` é Variant porque vem cru do JSON.
static func is_int_like(raw_value: Variant) -> bool:
	if typeof(raw_value) == TYPE_INT:
		return true
	if typeof(raw_value) != TYPE_FLOAT:
		return false
	var number: float = raw_value
	return is_finite(number) and number == floorf(number) and absf(number) <= float(MAX_SAFE_INTEGER)


## Uma instância a partir de um registro salvo; nulo se faltar campo ou o tipo estiver errado (os valores são conferidos depois, por `problems_of`). `raw_record` é Variant porque vem cru do JSON.
static func _read_instance(raw_record: Variant) -> ItemInstance:
	if typeof(raw_record) != TYPE_DICTIONARY:
		return null
	var record: Dictionary = raw_record
	for key: String in [KEY_ITEM_ID, KEY_QUALITY, KEY_DURABILITY, KEY_WEIGHT, KEY_ORIGIN]:
		if not is_int_like(record.get(key)):
			return null
	if typeof(record.get(KEY_DEF_ID)) != TYPE_STRING:
		return null
	return ItemInstance.new(int(record[KEY_ITEM_ID]), str(record[KEY_DEF_ID]), int(record[KEY_QUALITY]), int(record[KEY_DURABILITY]), int(record[KEY_WEIGHT]), int(record[KEY_ORIGIN]))
