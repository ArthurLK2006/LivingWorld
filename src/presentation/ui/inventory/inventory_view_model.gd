class_name InventoryViewModel
extends RefCounted
## Os DADOS da tela de mochila e equipamento do jogador (LW-148b, parte 2; contrato em docs/modules/presentation.md, P8, e docs/modules/bridge.md, B4). Sem nó e sem texto: só números, ids e chaves de texto, que a `InventoryView` troca por frases e desenha. `refresh` faz UMA leitura da ponte (`peek_inventory_view`) e COPIA tudo em linhas próprias (`ItemRow`, `GoodRow`): nenhuma resposta da ponte é guardada.
## Só lê e NÃO tem regra de jogo: onde cada peça está equipada, se ela está quebrada, os pesos e a lista de slots são o que a ponte devolveu (o modelo nunca decide nem recalcula; `is_over_capacity` é só a comparação para EXIBIR o aviso de peso e nunca barra nada). Falhou (ponte nula ou leitura sem `result.ok`)? O modelo fica VAZIO e inválido: nenhum número da leitura anterior sobra. Quem decide QUANDO atualizar é a tela; o modelo não tem relógio.


## Uma peça do jogador (cópia de `InventoryItemEntry`): o id, a definição e a chave do nome, o slot da DEFINIÇÃO, a qualidade e o id do patamar dela, a durabilidade atual e a máxima, o peso, a raridade, o slot em que está equipada (vazio = na mochila) e se a ponte a diz quebrada.
class ItemRow:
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
	var is_broken: bool

	func _init(entry: BridgePlayerEquipmentReplies.InventoryItemEntry) -> void:
		item_id = entry.item_id
		def_id = entry.def_id
		name_key = entry.name_key
		slot = entry.slot
		quality = entry.quality
		quality_tier = entry.quality_tier
		durability = entry.durability
		durability_max = entry.durability_max
		weight = entry.weight
		rarity = entry.rarity
		equipped_slot = entry.equipped_slot
		is_broken = entry.broken

	## Está equipada (o slot onde está não é vazio).
	func is_equipped() -> bool:
		return not equipped_slot.is_empty()


## Um bem em quantidade (cópia de `InventoryGoodEntry`): o id, a chave do nome, a quantidade e o peso TOTAL da pilha.
class GoodRow:
	extends RefCounted

	var good_id: String
	var name_key: String
	var quantity: int
	var weight: int
	var category: String

	func _init(entry: BridgePlayerEquipmentReplies.InventoryGoodEntry) -> void:
		good_id = entry.good_id
		name_key = entry.name_key
		quantity = entry.quantity
		weight = entry.weight
		category = entry.category


var _is_valid: bool = false
var _slots: Array[String] = []
var _items: Array[ItemRow] = []
var _goods: Array[GoodRow] = []
var _total_weight: int = 0
var _capacity: int = 0
var _funds: int = 0


## Refaz o modelo inteiro (nunca soma à leitura anterior) para o jogador `actor_id`. Devolve falso, com o modelo vazio, se a ponte é nula ou se a leitura falha (sem jogo, sem economia, sem personagem, ator desconhecido ou sem conta). As peças vêm por `item_id` crescente e os bens por `good_id`, como a ponte os entrega.
func refresh(bridge: SimBridge, actor_id: int) -> bool:
	_clear()
	if bridge == null:
		return false
	var reply: BridgePlayerEquipmentReplies.InventoryViewReply = bridge.peek_inventory_view(actor_id)
	if not reply.result.ok:
		return false
	_slots.assign(reply.slots)
	for entry: BridgePlayerEquipmentReplies.InventoryItemEntry in reply.items:
		_items.append(ItemRow.new(entry))
	for entry: BridgePlayerEquipmentReplies.InventoryGoodEntry in reply.goods:
		_goods.append(GoodRow.new(entry))
	_total_weight = reply.total_weight
	_capacity = reply.capacity
	_funds = reply.funds
	_is_valid = true
	return true


## Verdadeiro só depois de um `refresh` que deu certo (e até o próximo `refresh`); a tela mostra "indisponível" quando é falso.
func is_valid() -> bool:
	return _is_valid


## A lista de slots de equipar que a ponte devolveu (hoje `weapon` e `armor`), numa CÓPIA: a tela faz um cartão por slot sem fixar categoria.
func slots() -> Array[String]:
	return _slots.duplicate()


## TODAS as peças (equipadas ou não), numa CÓPIA da lista e por `item_id` crescente; `item_row` acha a de `item_id` (nulo se não há).
func item_rows() -> Array[ItemRow]:
	return _items.duplicate()


func item_row(item_id: int) -> ItemRow:
	for row: ItemRow in _items:
		if row.item_id == item_id:
			return row
	return null


## A peça equipada no slot (nulo se o slot está vazio ou não existe).
func equipped_in(slot: String) -> ItemRow:
	if slot.is_empty():
		return null
	for row: ItemRow in _items:
		if row.equipped_slot == slot:
			return row
	return null


## As peças que NÃO estão equipadas, na ordem da ponte (numa CÓPIA).
func backpack_rows() -> Array[ItemRow]:
	var rows: Array[ItemRow] = []
	for row: ItemRow in _items:
		if not row.is_equipped():
			rows.append(row)
	return rows


## Os bens em quantidade, numa CÓPIA e na ordem da ponte.
func goods() -> Array[GoodRow]:
	return _goods.duplicate()


## O peso carregado (peças mais bens) e a capacidade, como a ponte os devolveu (zeros se o modelo é inválido).
func total_weight() -> int:
	return _total_weight


func capacity() -> int:
	return _capacity


## O dinheiro do jogador como a ponte o devolveu (zero se o modelo é inválido). Fora do `signature`: muda sem refazer os nós (o rodapé o escreve a cada leitura).
func funds() -> int:
	return _funds


## O peso passa da capacidade: SÓ para a tela mostrar o aviso (equipar e guardar não mudam o peso e nada é barrado por isto).
func is_over_capacity() -> bool:
	return _total_weight > _capacity


## Um resumo do que a tela mostra, para ela só refazer os nós quando algo mudou (um clique em andamento não perde o botão pela releitura periódica). Ficam fora o dinheiro e a categoria dos bens.
func signature() -> String:
	var parts: Array = [_is_valid, _slots, _total_weight, _capacity]
	for row: ItemRow in _items:
		parts.append([row.item_id, row.def_id, row.name_key, row.slot, row.quality, row.quality_tier, row.durability, row.durability_max, row.weight, row.rarity, row.equipped_slot, row.is_broken])
	for good: GoodRow in _goods:
		parts.append([good.good_id, good.name_key, good.quantity, good.weight])
	return str(parts)


func _clear() -> void:
	_is_valid = false
	_slots.clear()
	_items.clear()
	_goods.clear()
	_total_weight = 0
	_capacity = 0
	_funds = 0
