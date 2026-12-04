class_name BridgePlayerSales
extends RefCounted
## O repasse da VENDA DE EQUIPAMENTO do JOGADOR na ponte (LW-148c C5-T4; contrato em docs/modules/economy.md, 18.12, e docs/modules/character.md, E11). O `SimBridge` só delega para cá. Sem estado e sem regra de jogo: a economia NÃO sabe onde as pessoas estão, então quem junta as peças é a ponte: (1) o ator é um personagem GUARDADO no `character`, e dele vem a posição; (2) a proximidade do mercado é REGRA do `world` (`MarketReach`), a MESMA do comércio (`BridgePlayerEconomy.trade`); (3) o valor da peça, a conta do que o mercado paga, os fundos, o pagamento, a retirada
## da peça (pela porta, que o `app` cumpre) e a falha de integridade são da economia (`request_sell_item` e `peek_sale_quote`). A ponte NUNCA tira a peça nem decide "equipada" ou "sem fundos": só repassa. A interface (C5-T5) chama só a ponte. Quem confere a ponte sem jogo, sem `character` ou sem `economy` é o `SimBridge`, antes de chamar.


## VENDE a peça `item_id` do ator ao mercado `market_id`, na ORDEM do contrato: (1) o ator é um personagem do `character` (senão, o código dele: ID solto, de NPC ou de outro dono), e dele vem a posição GUARDADA, nunca a da apresentação; (2) o mercado dá o assentamento (mercado inexistente: a ponte não responde e deixa a economia devolver o erro de sempre) e o ator está ao alcance de um mercado dele: a regra e o alcance são do `world` (`MarketReach`) e a recusa (`PLACE_TOO_FAR`) volta SEM tradução e ANTES de qualquer erro da economia (longe vence mercado sem fundos e peça equipada),
## sem mudar nada; (3) `EconomyModule.request_sell_item`, que confere tudo, paga e tira a peça pela porta, ATÔMICO: as falhas dela (`ECON_MARKET_NO_FUNDS`, `ECON_SELL_FAILED`, `ECON_INTEGRITY_FAULT`, a recusa do `character` como `CHARACTER_ITEM_IN_USE`...) voltam SEM reescrever (código, mensagem). A resposta traz sempre a chave do texto.
static func sell(character: CharacterModule, economy: EconomyModule, places: Array[Place], actor_id: int, market_id: int, item_id: int) -> BridgePlayerSalesReplies.SellItemReply:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return BridgePlayerSalesReplies.SellItemReply.new(known.result, item_id)
	var market: EconomyReplies.MarketQuery = economy.peek_market(market_id)
	if market.result.ok:
		var reach: Result = MarketReach.peek_within_reach(places, market.settlement_id, known.position)
		if not reach.ok:
			return BridgePlayerSalesReplies.SellItemReply.new(reach, item_id)
	var sold: SaleReplies.SellResult = economy.request_sell_item(market_id, actor_id, item_id)
	return BridgePlayerSalesReplies.SellItemReply.new(sold.result, item_id, sold.item_value, sold.paid)


## As OFERTAS do mercado `market_id` pelas peças do ator, SÓ LEITURA e em cópias (nada muda, nada é publicado; como `peek_trade_quote` e `peek_contract_board`, NÃO exige alcance: consultar não é vender). (1) O ator é um personagem do `character`; (2) o mercado existe (`peek_market`) e o saldo dele vem de `peek_balance`; (3) as peças são as de `peek_inventory` do `character` (a ordem dele) e, para CADA uma, a oferta é a cotação da economia (`peek_sale_quote`, a mesma conferência do `request_sell_item`): a recusa de uma peça
## (equipada, mercado sem fundos...) fica NA LINHA dela, como veio. Qualquer leitura que falha (ator, mercado, saldo ou inventário) volta como veio, SEM lista parcial.
static func offers(character: CharacterModule, economy: EconomyModule, actor_id: int, market_id: int) -> BridgePlayerSalesReplies.SaleOffersReply:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return BridgePlayerSalesReplies.SaleOffersReply.new(known.result, market_id)
	var market: EconomyReplies.MarketQuery = economy.peek_market(market_id)
	if not market.result.ok:
		return BridgePlayerSalesReplies.SaleOffersReply.new(market.result, market_id)
	var funds: EconomyReplies.BalanceQuery = economy.peek_balance(market_id)
	if not funds.result.ok:
		return BridgePlayerSalesReplies.SaleOffersReply.new(funds.result, market_id)
	var inventory: CharacterInventoryQuery = character.peek_inventory(actor_id)
	if not inventory.result.ok:
		return BridgePlayerSalesReplies.SaleOffersReply.new(inventory.result, market_id)
	var entries: Array[BridgePlayerSalesReplies.SaleOfferEntry] = []
	for item: ItemView in inventory.items:
		entries.append(BridgePlayerSalesReplies.SaleOfferEntry.new(item, economy.peek_sale_quote(market_id, actor_id, item.item_id)))
	return BridgePlayerSalesReplies.SaleOffersReply.new(Result.success(), market_id, funds.balance, entries)
