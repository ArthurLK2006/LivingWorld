class_name BridgePlayerItemsReplies
extends RefCounted
## Tipos de resposta da leitura das INSTÂNCIAS de item do JOGADOR na ponte (LW-148 T6; contrato em docs/modules/character.md, E10, e docs/modules/bridge.md). Como em `BridgePlayerCraftingReplies`, cada resposta traz um `Result` e CÓPIAS dos valores, só com campos simples, para a apresentação nunca citar tipo de `sim/`.
## Sem estado e sem regra de jogo. É uma leitura GENÉRICA (todas as instâncias do ator, forjadas, do kit ou de qualquer outra origem), para a mochila de equipamentos da oficina e, depois, a tela de venda do contrato 5.


## Uma instância de item do ator (cópia de `ItemView`): o id dela, a definição, a qualidade (1 a 100) e o patamar dela (`quality_tier`: o id da faixa do catálogo), a durabilidade e o slot em que está equipada (`weapon` ou `armor`; vazio = no inventário).
class PlayerItemEntry:
	extends RefCounted

	var item_id: int
	var def_id: String
	var quality: int
	var quality_tier: String
	var durability: int
	var equipped_slot: String

	func _init(view: ItemView) -> void:
		item_id = view.item_id
		def_id = view.def_id
		quality = view.quality
		quality_tier = view.quality_tier
		durability = view.durability
		equipped_slot = view.equipped_slot


## `peek_player_items`: as instâncias do ator, SÓ LEITURA e em cópias, em ordem crescente de `item_id`, mais o peso total que ele carrega (também as equipadas) e a capacidade configurada. `items`, `total_weight` e `capacity` só valem se `result.ok`; ator desconhecido ou módulo sem catálogo
## de itens: a falha como veio, com a lista vazia (nunca um número velho).
class PlayerItemsReply:
	extends RefCounted

	var result: Result
	var items: Array[PlayerItemEntry]
	var total_weight: int
	var capacity: int

	func _init(reply_result: Result, entries: Array[PlayerItemEntry] = [], carried_weight: int = 0, carry_capacity: int = 0) -> void:
		result = reply_result
		items = entries
		total_weight = carried_weight
		capacity = carry_capacity
