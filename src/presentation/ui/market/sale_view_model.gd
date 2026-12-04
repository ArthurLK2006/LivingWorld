class_name SaleViewModel
extends RefCounted
## O MODELO DE VISTA da aba "Vender equipamento" da tela de mercado (LW-148c C5-T5; contrato em docs/modules/presentation.md, "Aba de venda de equipamento (LW-148c C5-T5)"): `refresh` lê a ponte (SÓ `peek_sale_offers`) e COPIA o que a tela precisa: as linhas, na ORDEM que a ponte entregou, e o saldo do mercado; nenhuma resposta da ponte é guardada. Só lê: não escreve nada e NÃO tem
## regra de jogo. "Equipada", "mercado sem fundos", o valor da peça e o que o mercado paga são da ponte (`sellable`, `refusal_key`, `item_value` e `paid`); o modelo só os repassa. Falha da leitura (sem jogo, sem conta, mercado desconhecido): inválido, sem linhas e sem saldo, NUNCA um número da leitura anterior.


## Uma linha da lista: a peça do jogador e a oferta do mercado por ela, como a ponte entregou. `refusal_key` é a CHAVE do texto da recusa (vazia na peça vendável).
class Row:
	var item_id: int
	var def_id: String
	var quality: int
	var quality_tier: String
	var item_value: int
	var paid: int
	var sellable: bool
	var refusal_key: String

	func _init(entry: BridgePlayerSalesReplies.SaleOfferEntry) -> void:
		item_id = entry.item_id
		def_id = entry.def_id
		quality = entry.quality
		quality_tier = entry.quality_tier
		item_value = entry.item_value
		paid = entry.paid
		sellable = entry.sellable
		refusal_key = entry.refusal_key

	## A conta da oferta foi feita (a peça vendável ou o mercado sem fundos, que mostra quanto pagaria): só então o valor e o que o mercado paga valem; nas outras recusas a ponte os entrega em 0 e a tela não os mostra.
	func has_numbers() -> bool:
		return sellable or item_value > 0


var _is_valid: bool = false
var _market_funds: int = 0
var _rows: Array[Row] = []


## Lê as ofertas do mercado `market_id` pelas peças do jogador `actor_id`. Verdadeiro se a leitura deu certo; falso (e tudo vazio) se falhou. SEM guardar a resposta da ponte.
func refresh(bridge: SimBridge, actor_id: int, market_id: int) -> bool:
	_clear()
	if bridge == null:
		return false
	var reply: BridgePlayerSalesReplies.SaleOffersReply = bridge.peek_sale_offers(actor_id, market_id)
	if not reply.result.ok:
		return false
	_market_funds = reply.market_funds
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in reply.offers:
		_rows.append(Row.new(entry))
	_is_valid = true
	return true


func is_valid() -> bool:
	return _is_valid


## O saldo do mercado da última leitura boa (0 se a leitura falhou).
func market_funds() -> int:
	return _market_funds


## As linhas da última leitura boa, na ordem da ponte (cópia da lista).
func rows() -> Array[Row]:
	var copy: Array[Row] = []
	copy.assign(_rows)
	return copy


func _clear() -> void:
	_is_valid = false
	_market_funds = 0
	_rows.clear()
