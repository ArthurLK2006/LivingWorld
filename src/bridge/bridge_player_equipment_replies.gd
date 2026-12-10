class_name BridgePlayerEquipmentReplies
extends RefCounted
## Tipos de resposta do EQUIPAMENTO e da MOCHILA do JOGADOR na ponte (LW-148b, parte 1; contrato em docs/modules/bridge.md, B4, e docs/modules/character.md, E2 e E7). Como em `BridgePlayerItemsReplies`, cada resposta traz um `Result` e CÓPIAS dos valores, só com campos simples, para a apresentação nunca citar tipo de `sim/`.
## Sem estado e sem regra de jogo: é o lugar dos tipos e da chave do nome de um bem. A resposta traz CHAVES de texto, nunca o texto (DEC-036): a do nome da peça vem da definição (`name_key`) e a do bem segue a convenção da oficina, porque a economia não expõe o `name_key` do bem.

## A chave do texto do nome de um bem, pela convenção da oficina (`good.<id>.name`).
const GOOD_NAME_KEY: String = "good.%s.name"


## `request_equip` e `request_unequip`: `result` é o do `character` SEM tradução (código e mensagem como vieram). `slot` é o slot afetado (no equipar, o da DEFINIÇÃO da peça; no desequipar, o pedido) ou vazio se nem chegou a ser conhecido (peça que não é do ator, ator desconhecido, slot que não existe). `previous_item_id` é a peça que o slot guardava ANTES da chamada, lida pela mesma
## `peek_inventory` (`IdGenerator.NO_ID` se vazio): no equipar é a que volta à mochila na troca (a própria `item_id` se ela já estava equipada: sucesso sem efeito); no desequipar é a que voltou à mochila. Uma recusa não muda nada.
class EquipReply:
	extends RefCounted

	var result: Result
	var slot: String
	var previous_item_id: int

	func _init(reply_result: Result, affected_slot: String = "", id_of_previous: int = IdGenerator.NO_ID) -> void:
		result = reply_result
		slot = affected_slot
		previous_item_id = id_of_previous


## Uma peça do ator na tela de inventário (cópia de `ItemView`): o id, a definição e a chave do nome dela, o `slot` da DEFINIÇÃO (onde ela se equipa), a qualidade (1 a 100) e o patamar (`quality_tier`, o id da faixa), a durabilidade atual e a máxima, o peso, a raridade, `equipped_slot` (onde a instância ESTÁ equipada; vazio = na mochila) e `broken` (durabilidade zero: a mesma conta do `character`,
## `ItemRule.is_operational`; a peça quebrada continua na mochila, mantém o peso e não equipa).
class InventoryItemEntry:
	extends RefCounted

	var item_id: int
	var def_id: String
	var name_key: String
	var slot: String
	var quality: int
	var quality_tier: String
	var durability: int
	var durability_max: int
	var weight: int
	var rarity: String
	var equipped_slot: String
	var broken: bool

	func _init(view: ItemView) -> void:
		item_id = view.item_id
		def_id = view.def_id
		name_key = view.name_key
		slot = view.slot
		quality = view.quality
		quality_tier = view.quality_tier
		durability = view.durability
		durability_max = view.durability_max
		weight = view.weight
		rarity = view.rarity
		equipped_slot = view.equipped_slot
		broken = not ItemRule.is_operational(view.durability)


## Um bem em quantidade da mochila (da economia): `good_id`, a chave do nome (convenção `good.<id>.name`), a `quantity` e o `weight` TOTAL da pilha (quantidade vezes o peso unitário de `peek_good`).
class InventoryGoodEntry:
	extends RefCounted

	var good_id: String
	var name_key: String
	var quantity: int
	var weight: int
	var category: String

	func _init(id_of_good: String, units: int, pile_weight: int, good_category: String = "") -> void:
		good_id = id_of_good
		name_key = BridgePlayerEquipmentReplies.GOOD_NAME_KEY % id_of_good
		quantity = units
		weight = pile_weight
		category = good_category


## `peek_inventory_view`: a mochila do ator, SÓ LEITURA e em cópias. `items` são as peças em ordem crescente de `item_id` (a do `character`), `goods` os bens por `good_id` crescente (a da economia), `slots` a LISTA de slots de equipar (a tela a lê: categoria nova entra sem mudar a tela), `total_weight` o peso carregado (peças mais bens: a soma das duas consultas, DEC-193) e `capacity` a capacidade
## de peso do dono na economia (a mesma que o `character` recebe). Tudo só vale se `result.ok`; ator desconhecido, jogador sem conta ou qualquer leitura que falha: a falha COMO VEIO, com as listas vazias e zeros (nunca lista parcial nem número velho).
class InventoryViewReply:
	extends RefCounted

	var result: Result
	var items: Array[InventoryItemEntry]
	var goods: Array[InventoryGoodEntry]
	var slots: Array[String]
	var total_weight: int
	var capacity: int
	## O dinheiro do jogador (a mesma leitura de saldo da tela de mercado).
	var funds: int

	func _init(reply_result: Result, entries: Array[InventoryItemEntry] = [], owned_goods: Array[InventoryGoodEntry] = [], known_slots: Array[String] = [], carried_weight: int = 0, carry_capacity: int = 0, owner_funds: int = 0) -> void:
		result = reply_result
		items = entries
		goods = owned_goods
		slots = known_slots
		total_weight = carried_weight
		capacity = carry_capacity
		funds = owner_funds
