class_name BridgePlayerSalesReplies
extends RefCounted
## Tipos de resposta da VENDA DE EQUIPAMENTO do JOGADOR na ponte (LW-148c C5-T4; contrato em docs/modules/economy.md, 18.12, e docs/modules/bridge.md, "Venda de equipamento"). Como em `BridgePlayerCraftingReplies`, cada resposta traz um `Result` e CÓPIAS dos valores, só com campos simples, para a apresentação nunca citar tipo de `sim/`.
## Sem estado e sem regra de jogo: é o lugar dos tipos e da tabela das chaves de texto (DEC-036: a resposta traz a CHAVE, nunca o texto). As chaves `sale.*` são o contrato com a interface (C5-T5), que cria os textos em `data/text/pt_br.json`; a ponte não escreve texto nenhum.

## A chave do texto do sucesso da venda e a de reserva da recusa.
const KEY_SOLD: String = "sale.sold"
const FALLBACK_KEY: String = "sale.failed"
## A chave de cada recusa que tem texto próprio, pelo código de quem recusou (o `world`, a economia ou o `character`). A falha de integridade (`ECON_INTEGRITY_FAULT`: a venda e a fabricação ficam bloqueadas e o jogo avisa que não salva; C5-T5) tem a chave `sale.integrity`. Os outros códigos (`ECON_SELL_FAILED`, mercado desconhecido, vendedor sem conta, valor ou dado inválido, ator desconhecido...) usam `FALLBACK_KEY`.
const FAILURE_KEYS: Dictionary[String, String] = {
	MarketReach.CODE_PLACE_TOO_FAR: "sale.too_far",
	EconomyCodes.MARKET_NO_FUNDS: "sale.market_no_funds",
	EconomyCodes.INTEGRITY_FAULT: "sale.integrity",
	CharacterModule.CODE_ITEM_IN_USE: "sale.in_use",
	CharacterModule.CODE_ITEM_UNKNOWN: "sale.no_item",
	CharacterModule.CODE_ITEM_NOT_HERE: "sale.no_item",
}


## A chave do texto da recusa com o código dado (`FALLBACK_KEY` se o código não tem texto próprio).
static func failure_key(code: String) -> String:
	var key: String = FAILURE_KEYS.get(code, FALLBACK_KEY)
	return key


## `request_sell_item`: o desfecho da venda de UMA peça. `item_id` é a peça pedida (volta sempre, para a tela casar a resposta); `item_value` (o valor da peça, do `character`) e `paid` (o que o mercado pagou, da economia) SÓ valem se `result.ok`: numa falha nada foi pago e os dois ficam em 0. `text_key` é SEMPRE a chave do texto a mostrar, nunca o texto: no sucesso, `sale.sold`; na recusa, a do código (`FAILURE_KEYS`) ou a de reserva.
class SellItemReply:
	extends RefCounted

	var result: Result
	var item_id: int
	var item_value: int
	var paid: int
	var text_key: String

	func _init(reply_result: Result, id_of_item: int = 0, value_of_item: int = 0, amount_paid: int = 0) -> void:
		result = reply_result
		item_id = id_of_item
		item_value = value_of_item
		paid = amount_paid
		text_key = BridgePlayerSalesReplies.KEY_SOLD if reply_result.ok else BridgePlayerSalesReplies.failure_key(reply_result.code)


## Uma linha de `peek_sale_offers`: a peça do jogador (as instâncias do `character`: id, definição, qualidade e o nível dela, e o slot em que está equipada, vazio se no inventário) e a oferta do mercado, tal como a economia a cotou (`peek_sale_quote`). `item_value` e `paid` vêm preenchidos quando a conta foi feita (a peça vendável e o mercado sem fundos, para a tela mostrar quanto ele pagaria); nas outras recusas são 0. `sellable` é a cotação ter dado certo; se não, `refusal_code` e `refusal_message` são
## os da recusa COMO VIERAM (a peça equipada é do `character`: `CHARACTER_ITEM_IN_USE`; o mercado sem fundos é da economia: `ECON_MARKET_NO_FUNDS`) e `refusal_key` é a chave do texto dela. A ponte NÃO decide nada aqui: `equipped_slot` é só um dado copiado, e quem recusa é a economia.
class SaleOfferEntry:
	extends RefCounted

	var item_id: int
	var def_id: String
	var quality: int
	var quality_tier: String
	var equipped_slot: String
	var item_value: int
	var paid: int
	var sellable: bool
	var refusal_code: String
	var refusal_message: String
	var refusal_key: String

	func _init(item: ItemView, quote: SaleReplies.SaleQuote) -> void:
		item_id = item.item_id
		def_id = item.def_id
		quality = item.quality
		quality_tier = item.quality_tier
		equipped_slot = item.equipped_slot
		item_value = quote.item_value
		paid = quote.paid
		sellable = quote.result.ok
		refusal_code = "" if sellable else quote.result.code
		refusal_message = "" if sellable else quote.result.message
		refusal_key = "" if sellable else BridgePlayerSalesReplies.failure_key(quote.result.code)


## `peek_sale_offers`: as ofertas de um mercado pelas peças do jogador, SÓ LEITURA e em cópias (sem `text_key`: é consulta, não comando), na ordem crescente de `item_id` do `character`. `market_id` volta como foi pedido; `market_funds` é o saldo do mercado (do `Ledger`, pela economia) e `offers` só valem se `result.ok`. Ator ou mercado desconhecido, ou qualquer das leituras com falha: a falha como veio, SEM lista parcial (nunca um número velho).
class SaleOffersReply:
	extends RefCounted

	var result: Result
	var market_id: int
	var market_funds: int
	var offers: Array[SaleOfferEntry]

	func _init(reply_result: Result, id_of_market: int = 0, funds_of_market: int = 0, entries: Array[SaleOfferEntry] = []) -> void:
		result = reply_result
		market_id = id_of_market
		market_funds = funds_of_market
		offers = entries
