class_name ItemSaleRule
extends RefCounted
## A VENDA de uma instância de item no `character` (LW-148c C5-T2; docs/modules/character.md, E11; docs/modules/economy.md, 18.12): o valor pela qualidade, a conferência ÚNICA (a mesma da consulta `peek_item_value` e do comando `request_transfer_item` com a causa `sale`) e a saída da peça. Funções estáticas, sem estado próprio: o estado dos atores chega a cada chamada. Aqui não há dinheiro, mercado nem preço (o `market_id` é um número opaco, só repassado ao evento) e nada novo é salvo: a peça vendida só some da lista de instâncias.

## A única causa que o `request_transfer_item` aceita hoje (`theft` e `loot` entram nas tarefas deles, no mesmo comando).
const CAUSE_SALE: String = "sale"
## 10000 pontos-base = 100% do `base_value`.
const BASIS_POINTS: int = 10000


## O valor da peça: `max(1, floor(base_value × value_bp / 10000))`, em inteiros e sem sorteio. É o ÚNICO lugar da conta. A durabilidade, o dia e o mercado não entram. [HIP]
static func value_of(base_value: int, value_bp: int) -> int:
	return maxi(1, IntMath.floor_div(base_value * value_bp, BASIS_POINTS))


## A conferência ÚNICA da venda, nesta ordem: a instância `item_id` existe (`CHARACTER_ITEM_UNKNOWN`), é do ator (`CHARACTER_ITEM_NOT_HERE`; o ator, que quem chama já conferiu, está em `characters`) e não está equipada (`CHARACTER_ITEM_IN_USE`). Passando, devolve o valor pela faixa da qualidade. Só LÊ.
static func check(caller: String, characters: Dictionary[int, CharacterState], actor_id: int, item_id: int, catalog: ItemCatalog) -> ItemValue:
	var state: CharacterState = characters[actor_id]
	if not state.items.has(item_id):
		if InventoryRule.is_taken(characters, item_id):
			return ItemValue.new(Result.failure(CharacterModule.CODE_ITEM_NOT_HERE, "CharacterModule.%s: o item %d não é do ator %d; esperado um item_id da lista de peek_inventory." % [caller, item_id, actor_id]))
		return ItemValue.new(Result.failure(CharacterModule.CODE_ITEM_UNKNOWN, "CharacterModule.%s: ator %d, o item %d não existe; esperado um item_id da lista de peek_inventory." % [caller, actor_id, item_id]))
	if state.equipped.values().has(item_id):
		return ItemValue.new(Result.failure(CharacterModule.CODE_ITEM_IN_USE, "CharacterModule.%s: ator %d, o item %d está equipado; desequipe antes (request_unequip)." % [caller, actor_id, item_id]))
	var instance: ItemInstance = state.items[item_id]
	var def: ItemDef = catalog.def_of(instance.def_id)
	if def == null:
		return ItemValue.new(Result.failure(CharacterModule.CODE_ITEM_UNKNOWN, "CharacterModule.%s: ator %d, o item %d vem da definição '%s', que não consta do catálogo; não há como saber o valor dele." % [caller, actor_id, item_id, instance.def_id]))
	var tier: ItemDef.QualityTier = catalog.tier_row_of(instance.quality)
	if tier == null:
		return ItemValue.new(Result.failure(CharacterModule.CODE_INVALID_VALUE, "CharacterModule.%s: ator %d, o item %d tem qualidade %d sem faixa; esperada uma faixa de %d a %d." % [caller, actor_id, item_id, instance.quality, ItemRule.QUALITY_MIN, ItemRule.QUALITY_MAX]))
	return ItemValue.new(Result.success(), value_of(def.base_value, tier.value_bp), instance.quality, tier.id, instance.def_id)


## O comando `request_transfer_item` (o ator `from_id`, que quem chama já conferiu): confere a causa (só `sale`) e a MESMA `check` da consulta, ANTES de escrever (falhou: nada mudou e nada é publicado); passando, apaga SÓ a instância `item_id` (sem gravar marca de origem) e, como ÚLTIMO ato, publica `ItemSold` com a marca que ela já tinha. `to_id` é o `market_id`: só vai ao evento.
static func transfer(events: EventBus, characters: Dictionary[int, CharacterState], from_id: int, to_id: int, item_id: int, cause: String, catalog: ItemCatalog) -> Result:
	if cause != CAUSE_SALE:
		return Result.failure(CharacterModule.CODE_INVALID_VALUE, "CharacterModule.request_transfer_item: ator %d, item %d, causa '%s' não aceita; esperada '%s'." % [from_id, item_id, cause, CAUSE_SALE])
	var checked: ItemValue = check("request_transfer_item", characters, from_id, item_id, catalog)
	if not checked.result.ok:
		return checked.result
	var state: CharacterState = characters[from_id]
	var instance: ItemInstance = state.items[item_id]
	state.items.erase(item_id)
	events.publish(ItemSold.new(item_id, instance.def_id, from_id, to_id, instance.origin_owner_id))
	return checked.result
