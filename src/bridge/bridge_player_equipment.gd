class_name BridgePlayerEquipment
extends RefCounted
## O repasse do EQUIPAMENTO e da MOCHILA do JOGADOR na ponte (LW-148b, parte 1; contrato em docs/modules/bridge.md, B4, e docs/modules/character.md, E2 e E7). O `SimBridge` só delega para cá. Sem estado e sem regra de jogo: equipar, desequipar, a troca em slot ocupado, a recusa de peça alheia ou quebrada e o slot da definição são do `character`; a ponte só repassa o comando (o `Result` volta SEM tradução), lê em cópia o que o slot guardava ANTES da chamada e junta os bens da economia à leitura.
## Quem confere a ponte sem jogo, sem o `character` ou (na leitura) sem a economia é o `SimBridge`, antes de chamar.


## EQUIPA a peça `item_id` do ator (`CharacterModule.request_equip`). O slot é o da DEFINIÇÃO da peça e a peça de antes é a que ocupava esse slot; os dois vêm de UMA `peek_inventory` lida antes do comando (peça que não é do ator, ator desconhecido ou definição desconhecida: slot vazio e sem peça de antes, e a recusa é a do `character`). Na troca a peça de antes continua na mochila (o `character` só grava a referência do slot).
static func equip(character: CharacterModule, actor_id: int, item_id: int) -> BridgePlayerEquipmentReplies.EquipReply:
	var views: Array[ItemView] = character.peek_inventory(actor_id).items
	var slot: String = ""
	for item: ItemView in views:
		if item.item_id == item_id:
			slot = item.slot
	var previous: int = _occupant(views, slot)
	return BridgePlayerEquipmentReplies.EquipReply.new(character.request_equip(actor_id, item_id), slot, previous)


## DESEQUIPA o slot `slot` do ator (`CharacterModule.request_unequip`): a peça volta à mochila e a resposta diz qual era (lida antes do comando). Slot que não é de equipar volta com `slot` vazio e a recusa do `character` (`CHARACTER_SLOT_INVALID`); slot vazio é recusa dele (`CHARACTER_ITEM_NOT_HERE`) com o slot pedido e sem peça de antes.
static func unequip(character: CharacterModule, actor_id: int, slot: String) -> BridgePlayerEquipmentReplies.EquipReply:
	var previous: int = _occupant(character.peek_inventory(actor_id).items, slot)
	var outcome: Result = character.request_unequip(actor_id, slot)
	return BridgePlayerEquipmentReplies.EquipReply.new(outcome, slot if ItemDefsLoader.SLOTS.has(slot) else "", previous)


## A mochila do ator, SÓ LEITURA e em cópias: as peças (`peek_inventory` do `character`), os bens e o peso carregado (a MESMA leitura de `BridgePlayerEconomy.view`, mais o peso unitário de `peek_good` para o peso de cada pilha), a lista de slots (`ItemDefsLoader.SLOTS`: a lista que o `character` usa para recusar slot inválido) e o peso total = peças mais bens (DEC-193: conta de consulta, não regra). Qualquer leitura que falha volta como veio, SEM lista parcial.
static func overview(character: CharacterModule, economy: EconomyModule, actor_id: int) -> BridgePlayerEquipmentReplies.InventoryViewReply:
	var inventory: CharacterInventoryQuery = character.peek_inventory(actor_id)
	if not inventory.result.ok:
		return BridgePlayerEquipmentReplies.InventoryViewReply.new(inventory.result)
	var owned: BridgePlayerEconomyReplies.PlayerEconomyReply = BridgePlayerEconomy.view(character, economy, actor_id)
	if not owned.result.ok:
		return BridgePlayerEquipmentReplies.InventoryViewReply.new(owned.result)
	var goods: Array[BridgePlayerEquipmentReplies.InventoryGoodEntry] = []
	for row: Dictionary in owned.goods:
		var good_id: String = str(row["good_id"])
		var quantity: int = int(row["quantity"])
		var unit: EconomyReplies.GoodQuery = economy.peek_good(good_id)
		if not unit.result.ok:
			return BridgePlayerEquipmentReplies.InventoryViewReply.new(unit.result)
		goods.append(BridgePlayerEquipmentReplies.InventoryGoodEntry.new(good_id, quantity, quantity * unit.weight, unit.category))
	var items: Array[BridgePlayerEquipmentReplies.InventoryItemEntry] = []
	for item: ItemView in inventory.items:
		items.append(BridgePlayerEquipmentReplies.InventoryItemEntry.new(item))
	var slots: Array[String] = []
	slots.assign(ItemDefsLoader.SLOTS)
	return BridgePlayerEquipmentReplies.InventoryViewReply.new(Result.success(), items, goods, slots, inventory.total_weight + owned.weight, owned.capacity, owned.funds)


## A peça que está no slot (`NO_ID` se o slot está vazio ou é vazio/desconhecido).
static func _occupant(views: Array[ItemView], slot: String) -> int:
	if slot.is_empty():
		return IdGenerator.NO_ID
	for item: ItemView in views:
		if item.equipped_slot == slot:
			return item.item_id
	return IdGenerator.NO_ID
