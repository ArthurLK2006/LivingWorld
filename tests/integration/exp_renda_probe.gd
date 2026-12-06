extends GutTest
## SONDA do experimento E2 (temporária): mostra as formas das respostas da coleta, do mercado e dos contratos. Não vai para o main.


func _dump(obj: Object) -> String:
	var parts: Array[String] = []
	for prop: Dictionary in obj.get_property_list():
		if (int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			var value: Variant = obj.get(prop["name"])
			var text: String = str(value)
			if text.length() > 200:
				text = text.substr(0, 200) + "..."
			parts.append("%s=%s" % [prop["name"], text])
	return ", ".join(parts)


func test_probe() -> void:
	var game: SaleCycleGame = SaleCycleGame.open("exp_e2_probe")
	assert_eq(game.problems, [] as Array[String], "montagem")
	game.open_player()
	assert_eq(game.problems, [] as Array[String], "jogador")
	var eco: EconomyModule = game.economy()
	var mid: int = game.market_of("test_settlement_a")
	gut.p("PROBE player=%d mercado A=%d saldo=%d funds=%d" % [game.player, mid, game.balance_of("test_settlement_a"), game.funds()])
	var market: EconomyReplies.MarketQuery = eco.peek_market(mid)
	gut.p("PROBE market rows=%d" % market.rows.size())
	for row: Dictionary in market.rows:
		var good_id: String = str(row.get("good_id", ""))
		if ["wood", "ore", "metal", "bread", "tool"].has(good_id):
			gut.p("PROBE market row %s" % str(row))
	gut.p("PROBE inventory %s" % _dump(eco.peek_inventory(mid)))
	gut.p("PROBE terms wood %s" % _dump(eco.peek_terms("wood", mid, game.player)))
	gut.p("PROBE price wood %s" % _dump(eco.peek_price(mid, "wood")))
	gut.p("PROBE player economy %s" % _dump(game.bridge().peek_player_economy(game.player)))
	gut.p("PROBE nodes %s" % str(eco.peek_resource_nodes().nodes if "nodes" in eco.peek_resource_nodes() else _dump(eco.peek_resource_nodes())))
	for entry: BridgePlayerGatheringReplies.GatherNodeEntry in game.bridge().peek_gather_nodes().nodes:
		gut.p("PROBE gathernode %s" % _dump(entry))
	gut.p("PROBE skill %s" % _dump(game.bridge().peek_gather_skill(game.player)))
	# a ferramenta em A
	game.go_to("test_settlement_a")
	var tool_quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.quote("test_settlement_a", 1, "tool")
	gut.p("PROBE tool quote %s" % _dump(tool_quote))
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = game.buy("test_settlement_a", 1, "tool")
	gut.p("PROBE tool buy %s | funds=%d" % [_dump(bought), game.funds()])
	# coleta de madeira
	game.go_wood()
	var started: BridgePlayerGatheringReplies.StartReply = game.bridge().request_start_gather(game.player, "poi_wood_a")
	gut.p("PROBE start %s | minute=%d" % [_dump(started), game.minute()])
	gut.p("PROBE view %s" % _dump(game.bridge().peek_gather(game.player)))
	game.advance_to(started.ends_minute)
	var done: BridgePlayerGatheringReplies.FinishReply = game.bridge().request_finish_gather(game.player)
	gut.p("PROBE finish %s | minute=%d" % [_dump(done), game.minute()])
	gut.p("PROBE skill after %s" % _dump(game.bridge().peek_gather_skill(game.player)))
	gut.p("PROBE held wood=%d" % game.held("wood"))
	# vender: cotação em A, B e C
	for settlement: String in SaleCycleGame.MARKET_PLACES:
		game.go_to(settlement)
		var sell_quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.bridge().peek_trade_quote(game.player, game.market_of(settlement), "wood", 3, BridgePlayerEconomyReplies.SIDE_SELL)
		gut.p("PROBE sell quote %s: %s" % [settlement, _dump(sell_quote)])
		var buy_quote: BridgePlayerEconomyReplies.TradeQuoteReply = game.bridge().peek_trade_quote(game.player, game.market_of(settlement), "wood", 3, BridgePlayerEconomyReplies.SIDE_BUY)
		gut.p("PROBE buy quote %s: %s" % [settlement, _dump(buy_quote)])
		var board: BridgePlayerContractsReplies.ContractBoardReply = game.bridge().peek_contract_board(game.player, game.market_of(settlement))
		gut.p("PROBE board %s: %s" % [settlement, _dump(board)])
	gut.p("PROBE contracts (todos os estados) %d" % eco.peek_contracts().contracts.size())
	gut.p("PROBE ledger rows %s" % str(eco.peek_ledger_totals().rows))
	# pontos de coleta: quais existem na ponte
	game.release()
