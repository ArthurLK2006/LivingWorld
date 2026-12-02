class_name SaleSpyBridge
extends SimBridge
## A PONTE-ESPIÃ dos testes da aba "Vender equipamento" (LW-148c C5-T5): repassa tudo à ponte de verdade (a do jogo que o teste monta com `SaleAppGame`: mesmos módulos, mesmo mundo) e ANOTA o que a tela mandou. `sales` guarda `[actor_id, market_id, item_id]` de CADA `request_sell_item` (o teste confere QUANTAS e com quais ids); `requests` guarda o nome de todo pedido que a tela poderia mandar (venda, compra e as três ações de
## contrato), para provar que a aba de venda não manda mais nada; `offer_reads` conta as leituras `peek_sale_offers` (a lista tem de ser relida a cada atualização). Sem lógica própria: nenhum valor é trocado.

var sales: Array[Array] = []
var requests: Array[String] = []
var offer_reads: int = 0
## Ligado, `peek_sale_offers` FALHA (a leitura que some: ator sem conta, jogo sem módulo...), para provar o "indisponível" e a recuperação.
var fail_reads: bool = false


func request_sell_item(actor_id: int, market_id: int, item_id: int) -> BridgePlayerSalesReplies.SellItemReply:
	sales.append([actor_id, market_id, item_id])
	requests.append("sell")
	return super(actor_id, market_id, item_id)


func peek_sale_offers(actor_id: int, market_id: int) -> BridgePlayerSalesReplies.SaleOffersReply:
	offer_reads += 1
	if fail_reads:
		return BridgePlayerSalesReplies.SaleOffersReply.new(Result.failure("SALE_SPY_READ_FAILS", "SaleSpyBridge: leitura recusada de propósito (duplo de teste)."), market_id)
	return super(actor_id, market_id)


func request_trade(actor_id: int, market_id: int, good_id: String, quantity: int, side: String) -> BridgePlayerEconomyReplies.PlayerTradeReply:
	requests.append("trade")
	return super(actor_id, market_id, good_id, quantity, side)


func request_contract_accept(actor_id: int, contract_id: int) -> BridgePlayerContractsReplies.ContractActionReply:
	requests.append("accept")
	return super(actor_id, contract_id)


func request_contract_deliver(actor_id: int, contract_id: int) -> BridgePlayerContractsReplies.ContractActionReply:
	requests.append("deliver")
	return super(actor_id, contract_id)


func request_contract_abandon(actor_id: int, contract_id: int) -> BridgePlayerContractsReplies.ContractActionReply:
	requests.append("abandon")
	return super(actor_id, contract_id)
