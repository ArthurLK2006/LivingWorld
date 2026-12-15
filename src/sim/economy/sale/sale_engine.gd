class_name SaleEngine
extends RefCounted
## A VENDA de equipamento ao mercado (LW-148c C5-T3; docs/modules/economy.md, 18.12): confere tudo, PAGA e TIRA a peça por último (do mais reversível ao menos reversível), com UM desfazer pontual (o pagamento volta) e a falha de integridade quando ele também falha. Não é um sistema de transações. Sem estado próprio: o módulo guarda a porta e a falha de integridade e faz a guarda de entrada. A economia não conhece o `character`: o `item_id` é um número opaco, repassado à porta sem conferir; o `ItemSold` é dele (aqui não sai evento).

## A direção do `item_sale` (18.5): do mercado para um dono de um destes tipos; o estorno é o caminho inverso. O `Ledger` não olha o tipo.
const SELLER_KINDS: Array[String] = [ActivityBook.KIND_PLAYER, "npc"]

var _state: EconomyState


## O tipo da peça da última cotação (o `SaleEngine` é montado a cada chamada).
var _item_def_id: String = ""


func _init(economy_state: EconomyState) -> void:
	_state = economy_state


## O passo 1, SÓ LEITURA, e a conferência ÚNICA da cotação e da venda. Ordem: porta, mercado e vendedor (conhecidos, depois abertos), `can_take`, valor, parâmetro dos dados e fundos do mercado.
func quote(market_id: int, seller_id: int, item_id: int, port: ItemSalePort) -> SaleReplies.SaleQuote:
	if port == null:
		return _refused(EconomyCodes.NO_SALE_PORT, "SaleEngine.quote: a porta de venda não está ligada (set_item_sale_port); sem ela nada se vende.")
	var parties: Result = _check_parties(market_id, seller_id)
	if not parties.ok:
		return SaleReplies.SaleQuote.new(parties)
	var answer: ItemSalePort.CanTakeResult = _can_take_of(port.can_take(seller_id, item_id))
	if answer == null or answer.result == null:
		var silent: String = "SaleEngine.quote: o can_take da porta devolveu nulo ou um tipo errado (passo 1, vendedor %d, item %d); nada mudou e nada foi pago." % [seller_id, item_id]
		push_error(silent)
		return _refused(EconomyCodes.SELL_FAILED, silent)
	if not answer.result.ok:
		return SaleReplies.SaleQuote.new(answer.result)
	var value: int = answer.item_value
	if value < 1:
		return _refused(EconomyCodes.BAD_VALUE, "SaleEngine.quote: o valor %d da peça %d é inválido; esperado 1 ou mais." % [value, item_id])
	var params: BuybackParams = _state.definitions.buyback_params
	if params == null:
		return _refused(EconomyCodes.DATA_INVALID, "SaleEngine.quote: falta o buyback_params (data/economy/buyback_params.json) nas definições; sem ele o mercado não sabe quanto pagar.")
	_item_def_id = answer.item_def_id
	var paid: int = _after_recent_sales(market_id, _paid_for(value, params.buyback_bp))
	var funds: Result = _state.ledger.check_transfer(market_id, seller_id, paid, Ledger.REASON_ITEM_SALE)
	if not funds.ok:
		if funds.code == EconomyCodes.INSUFFICIENT_FUNDS:
			funds = Result.failure(EconomyCodes.MARKET_NO_FUNDS, "SaleEngine.quote: o mercado %d tem saldo %d e a peça %d custa a ele %d." % [market_id, _state.ledger.balance_of(market_id), item_id, paid])
		return SaleReplies.SaleQuote.new(funds, value, paid)
	return SaleReplies.SaleQuote.new(Result.success(), value, paid)


## A venda: o passo 1 (`quote`), o pagamento (2) e a retirada da peça (3, o ponto de confirmação). Só os passos 2 e 3 escrevem.
func sell(market_id: int, seller_id: int, item_id: int, port: ItemSalePort) -> SaleReplies.SellResult:
	var offer: SaleReplies.SaleQuote = quote(market_id, seller_id, item_id, port)
	if not offer.result.ok:
		return SaleReplies.SellResult.new(offer.result)
	var paid: int = offer.paid
	var payment: Result = _result_of(_state.ledger.transfer(market_id, seller_id, paid, Ledger.REASON_ITEM_SALE))
	if payment == null or not payment.ok:
		if payment == null:
			payment = Result.failure(EconomyCodes.SELL_FAILED, "SaleEngine.sell: o pagamento não deu resposta válida (passo 2, mercado %d, vendedor %d, item %d); o pagamento não chegou a ser feito e a peça fica." % [market_id, seller_id, item_id])
		push_error("SaleEngine.sell: o pagamento de %d falhou (%s); a peça %d fica com o vendedor %d e o take não é chamado." % [paid, payment.message, item_id, seller_id])
		return SaleReplies.SellResult.new(payment)
	var taken: Result = _result_of(port.take(seller_id, market_id, item_id))
	if taken == null:
		return _integrity_fault(market_id, seller_id, item_id, offer, "o take da porta devolveu nulo ou um tipo errado: não se sabe se a peça saiu, então NÃO houve estorno")
	if taken.ok:
		_state.recent_sales.note(market_id, _item_def_id)
		return SaleReplies.SellResult.new(Result.success(), offer.item_value, paid)
	var refund: Result = _result_of(_state.ledger.transfer(seller_id, market_id, paid, Ledger.REASON_ITEM_SALE_UNDO))
	if refund == null or not refund.ok:
		var refund_text: String = "resultado nulo ou de tipo errado" if refund == null else refund.message
		return _integrity_fault(market_id, seller_id, item_id, offer, "o take falhou (%s) e o estorno também (%s)" % [taken.message, refund_text])
	var undone: String = "SaleEngine.sell: o take da porta falhou (%s); o pagamento de %d foi DESFEITO e a peça %d fica com o vendedor %d (mercado %d)." % [taken.message, paid, item_id, seller_id, market_id]
	push_error(undone)
	return SaleReplies.SellResult.new(Result.failure(EconomyCodes.SELL_FAILED, undone))


## O mercado com regra de renovação paga menos a cada compra recente do mesmo tipo de peça (E1-2); sem regra, o preço inteiro.
func _after_recent_sales(market_id: int, paid: int) -> int:
	return maxi(1, IntMath.floor_div(paid * _state.recent_sales.factor_bp(market_id, _item_def_id), PriceMath.BASIS))


## `paid = max(1, floor_div(item_value × buyback_bp, 10000))` (18.5 e 18.12).
func _paid_for(item_value: int, buyback_bp: int) -> int:
	return maxi(1, IntMath.floor_div(item_value * buyback_bp, PriceMath.BASIS))


func _check_parties(market_id: int, seller_id: int) -> Result:
	if _state.markets == null or not _state.markets.has_market(market_id):
		return Result.failure(EconomyCodes.UNKNOWN_MARKET, "SaleEngine.quote: o mercado %d não existe (ou o módulo está sem preços: `price_params.json`)." % market_id)
	if not _state.book.has_owner(seller_id) or not SELLER_KINDS.has(_state.book.kind_of(seller_id)):
		return Result.failure(EconomyCodes.UNKNOWN_OWNER, "SaleEngine.quote: o vendedor %d não é um dono conhecido que vende (esperado um dono do tipo %s)." % [seller_id, " ou ".join(SELLER_KINDS)])
	var market_open: Result = _state.book.check_open(market_id)
	if not market_open.ok:
		return market_open
	return _state.book.check_open(seller_id)


func _refused(code: String, message: String) -> SaleReplies.SaleQuote:
	return SaleReplies.SaleQuote.new(Result.failure(code, message))


## Encerra a venda SEM mais nenhuma escrita: o módulo registra o texto como a falha de integridade (a mesma da forja), que bloqueia venda e fabricação e impede o save.
func _integrity_fault(market_id: int, seller_id: int, item_id: int, offer: SaleReplies.SaleQuote, cause: String) -> SaleReplies.SellResult:
	var text: String = "venda: mercado %d, vendedor %d, item_id %d, valor da peça %d, pago %d: %s" % [market_id, seller_id, item_id, offer.item_value, offer.paid, cause]
	push_error("SaleEngine.sell: FALHA DE INTEGRIDADE (%s); a venda e a fabricação ficam bloqueadas até o jogo ser reaberto." % text)
	return SaleReplies.SellResult.new(Result.failure(EconomyCodes.INTEGRITY_FAULT, "SaleEngine.sell: falha de integridade (%s)." % text))


# Variant: o que a porta devolve não é confiável (nulo e tipo errado são falhas); o tipo é conferido no `is`.
func _result_of(raw: Variant) -> Result:
	return raw as Result if raw is Result else null


# Variant: o que a porta devolve não é confiável (nulo e tipo errado são falhas); o tipo é conferido no `is`.
func _can_take_of(raw: Variant) -> ItemSalePort.CanTakeResult:
	return raw as ItemSalePort.CanTakeResult if raw is ItemSalePort.CanTakeResult else null
