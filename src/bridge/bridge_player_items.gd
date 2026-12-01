class_name BridgePlayerItems
extends RefCounted
## O repasse da leitura das INSTÂNCIAS de item do JOGADOR na ponte (LW-148 T6; contrato em docs/modules/character.md, E10, e docs/modules/bridge.md). O `SimBridge` só delega para cá. Sem estado e sem regra de jogo: só LEITURA, em cópia, do que `peek_inventory` do `character` dá; nada é escrito e nenhuma linha é criada.
## Quem confere a ponte sem jogo ou sem o `character` é o `SimBridge`, antes de chamar.


## As instâncias do ator, em cópia e em ordem crescente de `item_id` (a ordem que o `character` já dá), com o peso total e a capacidade. Ator desconhecido ou módulo sem catálogo de itens: a falha do `character`, com a lista vazia.
static func view(character: CharacterModule, actor_id: int) -> BridgePlayerItemsReplies.PlayerItemsReply:
	var inventory: CharacterInventoryQuery = character.peek_inventory(actor_id)
	if not inventory.result.ok:
		return BridgePlayerItemsReplies.PlayerItemsReply.new(inventory.result)
	var entries: Array[BridgePlayerItemsReplies.PlayerItemEntry] = []
	for item: ItemView in inventory.items:
		entries.append(BridgePlayerItemsReplies.PlayerItemEntry.new(item))
	return BridgePlayerItemsReplies.PlayerItemsReply.new(Result.success(), entries, inventory.total_weight, inventory.capacity)
