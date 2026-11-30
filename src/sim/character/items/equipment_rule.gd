class_name EquipmentRule
extends RefCounted
## O equipamento dos personagens (LW-148 parte 2b; docs/modules/character.md, E2, E7 e E9): equipar, desequipar, desgastar e o save do que está equipado. Funções estáticas, sem estado próprio: o que está equipado mora no `CharacterState` (`equipped`: slot -> `item_id`); a instância continua em `items`, então o peso total e o "um item, um lugar" não mudam ao equipar. Quem confere o módulo e o ator, publica `ItemEquipped` e `ItemBroken` e monta o save é o `CharacterModule`; aqui ficam as contas e a régua ÚNICA de problemas (`problems_of`), que o `on_load` e o `validate()` usam igual.

## A chave opcional do save de cada ator (só existe se ele tem ao menos um item equipado): `{slot: item_id}`.
const KEY_EQUIPPED: String = "equipped"


## O que `equip` fez: a recusa ou o sucesso (`result`), se o estado mudou de fato (`changed`; só então o módulo publica `ItemEquipped`) e o slot da definição do item (`slot`; vazio se a recusa veio antes de saber).
class EquipOutcome:
	extends RefCounted

	var result: Result
	var changed: bool
	var slot: String


	func _init(equip_result: Result, did_change: bool, item_slot: String) -> void:
		result = equip_result
		changed = did_change
		slot = item_slot


## Equipa a instância `item_id` do ator no slot da DEFINIÇÃO. Recusa item que não é do ator (`CHARACTER_ITEM_NOT_HERE`), definição desconhecida (`CHARACTER_ITEM_UNKNOWN`) e item inoperante (durabilidade zero, `CHARACTER_INVALID_VALUE`; vale também para o quebrado que já está equipado). Já equipado é sucesso sem efeito (`changed` falso). [PROPOSTA, o contrato não diz] Slot ocupado por OUTRO item: troca; o antigo continua em `items` (o peso não muda). Uma recusa não altera o estado.
static func equip(actor_id: int, state: CharacterState, item_id: int, catalog: ItemCatalog) -> EquipOutcome:
	if not state.items.has(item_id):
		return EquipOutcome.new(_not_here("request_equip", actor_id, item_id), false, "")
	var instance: ItemInstance = state.items[item_id]
	var def: ItemDef = catalog.def_of(instance.def_id)
	if def == null:
		return EquipOutcome.new(Result.failure(CharacterModule.CODE_ITEM_UNKNOWN, "CharacterModule.request_equip: ator %d, o item %d vem da definição '%s', que não consta do catálogo; não há como saber o slot." % [actor_id, item_id, instance.def_id]), false, "")
	if not ItemRule.is_operational(instance.durability):
		return EquipOutcome.new(Result.failure(CharacterModule.CODE_INVALID_VALUE, "CharacterModule.request_equip: ator %d, o item %d está inoperante (durabilidade %d); não equipa enquanto a durabilidade for zero." % [actor_id, item_id, instance.durability]), false, def.slot)
	if state.equipped.has(def.slot) and state.equipped[def.slot] == item_id:
		return EquipOutcome.new(Result.success(), false, def.slot)
	state.equipped[def.slot] = item_id
	return EquipOutcome.new(Result.success(), true, def.slot)


## Tira o item do slot: ele volta ao inventário (continua em `items`). Slot que não é `weapon` nem `armor`: `CHARACTER_SLOT_INVALID`; slot vazio: `CHARACTER_ITEM_NOT_HERE`. Sem evento. Uma recusa não altera o estado.
static func unequip(actor_id: int, state: CharacterState, slot: String) -> Result:
	if not ItemDefsLoader.SLOTS.has(slot):
		return Result.failure(CharacterModule.CODE_SLOT_INVALID, "CharacterModule.request_unequip: ator %d, slot '%s' inválido; esperado um de %s." % [actor_id, slot, str(ItemDefsLoader.SLOTS)])
	if not state.equipped.has(slot):
		return Result.failure(CharacterModule.CODE_ITEM_NOT_HERE, "CharacterModule.request_unequip: ator %d, o slot '%s' está vazio; não há o que desequipar." % [actor_id, slot])
	state.equipped.erase(slot)
	return Result.success()


## Gasta `amount` da durabilidade da instância, equipada ou não (a conta é da `ItemRule.wear`). Recusa item que não é do ator (`CHARACTER_ITEM_NOT_HERE`) e `amount` menor que 1 (`CHARACTER_INVALID_VALUE`). `broken` só é verdadeiro no desgaste que leva o item de mais que zero a zero: é ele que faz o módulo publicar `ItemBroken` UMA vez; desgastar de novo o que já está em zero é sucesso sem efeito. O item quebrado fica onde estava (equipado ou não): não é destruído e mantém o peso. Uma recusa não altera o estado.
static func wear(actor_id: int, state: CharacterState, item_id: int, amount: int) -> ItemWearResult:
	if not state.items.has(item_id):
		return ItemWearResult.new(_not_here("request_wear_item", actor_id, item_id), 0, false)
	if amount < 1:
		return ItemWearResult.new(Result.failure(CharacterModule.CODE_INVALID_VALUE, "CharacterModule.request_wear_item: ator %d, item %d, desgaste %d; esperado 1 ou mais." % [actor_id, item_id, amount]), 0, false)
	var instance: ItemInstance = state.items[item_id]
	var outcome: ItemRule.WearOutcome = ItemRule.wear(instance.durability, amount)
	instance.durability = outcome.durability
	return ItemWearResult.new(Result.success(), outcome.durability, outcome.just_broke)


## A régua ÚNICA do equipamento de UM ator (lista vazia = tudo certo), em ordem crescente do nome do slot: slot que não é `weapon` nem `armor`; item que não está nas `items` DO MESMO ator (slot com item de outro dono, ou item que não existe); item cujo slot na definição difere do slot em que está; o mesmo item em dois slots (um item, um lugar). NÃO confere a durabilidade: o item quebrado que continua equipado é válido. A definição desconhecida já é apontada pelo `InventoryRule.problems_of`. Quem chama diz de qual ator se trata.
static func problems_of(items: Dictionary[int, ItemInstance], equipped: Dictionary[String, int], catalog: ItemCatalog) -> Array[String]:
	var problems: Array[String] = []
	var slot_of: Dictionary[int, String] = {}
	for slot: String in _sorted_slots(equipped):
		var item_id: int = equipped[slot]
		if not ItemDefsLoader.SLOTS.has(slot):
			problems.append("slot '%s' inválido (esperado um de %s)" % [slot, str(ItemDefsLoader.SLOTS)])
			continue
		if not items.has(item_id):
			problems.append("slot '%s': o item %d não está entre os itens do ator (slot com item de outro dono ou item que não existe)" % [slot, item_id])
		else:
			var def: ItemDef = catalog.def_of(items[item_id].def_id)
			if def != null and def.slot != slot:
				problems.append("slot '%s': o item %d ('%s') é de outro slot ('%s')" % [slot, item_id, def.id, def.slot])
		if slot_of.has(item_id):
			problems.append("item %d está em dois slots ('%s' e '%s'; um item, um lugar)" % [item_id, slot_of[item_id], slot])
		else:
			slot_of[item_id] = slot
	return problems


## O que está equipado no formato do save: `{slot: item_id}`, em ordem crescente do nome do slot.
static func serialize(equipped: Dictionary[String, int]) -> Dictionary:
	var saved: Dictionary = {}
	for slot: String in _sorted_slots(equipped):
		saved[slot] = equipped[slot]
	return saved


## Lê a chave opcional "equipped" do registro de um ator para dentro de `state.equipped` (o estado que o módulo ainda não adotou; os `items` dele já foram lidos) e o confere pela MESMA régua do `validate()` (`problems_of`). Devolve o motivo da recusa, ou vazio se está tudo certo; a chave ausente também é certa (save de antes da parte 2b) e `{}` também. Sem catálogo de itens usável a chave é recusada: não há como conferir. `raw_entry` já é um objeto (conferido por quem montou o estado); o resto é Variant porque vem cru do JSON.
static func load_into(raw_entry: Variant, state: CharacterState, catalog: ItemCatalog) -> String:
	var entry: Dictionary = raw_entry
	if not entry.has(KEY_EQUIPPED):
		return ""
	if not catalog.problem.is_empty():
		return "o save traz '%s', mas os itens estão indisponíveis (%s)" % [KEY_EQUIPPED, catalog.problem]
	# Variant: valor cru do JSON; o tipo é conferido na linha seguinte.
	var raw_slots: Variant = entry[KEY_EQUIPPED]
	if typeof(raw_slots) != TYPE_DICTIONARY:
		return "'%s' deve ser um objeto {slot: item_id} (veio %s)" % [KEY_EQUIPPED, type_string(typeof(raw_slots))]
	var saved: Dictionary = raw_slots
	var slots: Array[String] = []
	for key: Variant in saved.keys():
		slots.append(str(key))
	slots.sort()
	for slot: String in slots:
		# Variant: valor cru do JSON; só vale se for inteiro (ou decimal sem fração).
		var raw_item: Variant = saved.get(slot)
		if not InventoryRule.is_int_like(raw_item):
			return "'%s', slot '%s': esperado o item_id como número inteiro" % [KEY_EQUIPPED, slot]
		state.equipped[slot] = int(raw_item)
	var problems: Array[String] = problems_of(state.items, state.equipped, catalog)
	return "" if problems.is_empty() else problems[0]


## O slot de cada item equipado (`item_id` -> slot), para a consulta mostrar onde cada instância está.
static func slots_by_item(equipped: Dictionary[String, int]) -> Dictionary[int, String]:
	var slot_of: Dictionary[int, String] = {}
	for slot: String in _sorted_slots(equipped):
		slot_of[equipped[slot]] = slot
	return slot_of


## Os nomes dos slots ocupados em ordem crescente: nunca visitar o Dictionary pela ordem natural (muda depois de carregar um save).
static func _sorted_slots(equipped: Dictionary[String, int]) -> Array[String]:
	var slots: Array[String] = []
	slots.assign(equipped.keys())
	slots.sort()
	return slots


static func _not_here(caller: String, actor_id: int, item_id: int) -> Result:
	return Result.failure(CharacterModule.CODE_ITEM_NOT_HERE, "CharacterModule.%s: o item %d não é do ator %d; esperado um item_id da lista de peek_inventory." % [caller, item_id, actor_id])
