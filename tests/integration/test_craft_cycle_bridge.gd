extends GutTest
## LW-148 T7 (docs/modules/economy.md, 18.11; docs/modules/app.md, A7): o CICLO DE FABRICAÇÃO do jogador PELA PONTE, no JOGO REAL do app (`CraftAppGame`: `GameAppNode.start_default_game`, a população de NPCs e os dados de `data/`; só `--headless`, sem janela). É o que a tela da oficina chama: nascer e abrir a conta, COMPRAR o metal no mercado A (`request_trade`),
## ir para junto da oficina (`request_report_position`), `peek_recipes`, `request_start_craft`, o relógio andar a duração da receita e `request_finish_craft`. Tudo o que se confere é lido PELAS LEITURAS DA PONTE (`peek_player_items`, `peek_craft_skill`, `peek_player_economy`, `peek_craft`) e pelos livros da economia.
## Prova: UMA espada nova de qualidade 30 (Comum) além das do kit de origem, o metal desce 2, UM uso de `forging` (a conta à mão pela `SkillRule`), a sessão encerrada, o jogador pagando o que o mercado recebe, o `GoodsForged` saindo UMA vez, a conservação do dinheiro e dos bens e o `world.validate()` fechando a cada passo; um segundo ciclo (a proficiência subiu); as recusas pela ponte (sem metal, receita travada, longe, ocupado, mochila cheia) sem mudar nada.

const MAX_CYCLES: int = 14
const FINISHED_KEY: String = "craft.finished"
const STARTED_KEY: String = "craft.started"
const QUALITY_TIER: String = "common"

var _game: CraftAppGame


func before_each() -> void:
	_game = CraftAppGame.mount("lw148t7_cycle")
	_game.open_player()
	assert_eq(_game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")


func after_each() -> void:
	_game.release()


## O jogador junto ao mercado A compra o metal de uma espada PELA PONTE e confere o que a compra mexe: a cotação, o que o jogador pagou e o que o mercado recebeu (o mesmo valor, até o último centavo, lido SEM passar o relógio), o metal na mochila e os livros fechados. Devolve o que pagou.
func _buy_metal() -> int:
	assert_true(_game.go_market().ok, "O jogador está junto ao mercado.")
	var quote: BridgePlayerEconomyReplies.TradeQuoteReply = _game.bridge().peek_trade_quote(_game.player, _game.market_id(), CraftAppGame.METAL, CraftAppGame.QUANTITY, BridgePlayerEconomyReplies.SIDE_BUY)
	assert_true(quote.result.ok, quote.result.message)
	var funds_before: int = _game.funds()
	var market_before: int = _game.market_funds()
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = _game.buy(CraftAppGame.QUANTITY)
	assert_true(bought.result.ok, bought.result.message)
	assert_eq([bought.quantity, bought.total], [CraftAppGame.QUANTITY, quote.total], "Comprou o que a cotação disse, pelo preço dela.")
	assert_gt(bought.total, 0, "O metal custa dinheiro.")
	assert_eq([funds_before - _game.funds(), _game.market_funds() - market_before], [bought.total, bought.total], "O jogador pagou o que o mercado recebeu, até o último centavo.")
	assert_eq(_game.held(), CraftAppGame.QUANTITY, "O metal está na mochila.")
	assert_eq(_game.broken(), [] as Array[String], "Depois da compra o dinheiro e os bens fecham.")
	return bought.total


## Anda `minutes` minutos UM a UM e confere a cada passo que o dinheiro, os bens e o `world.validate()` fecham.
func _run_closed(minutes: int) -> void:
	for _step: int in minutes:
		_game.wait(1)
		assert_eq(_game.broken(), [] as Array[String], "Fecha no minuto %d." % _game.minute())


func test_the_first_cycle_buys_the_metal_forges_one_sword_and_every_book_closes() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	var kit_swords: int = _game.swords().size()
	var funds_at_start: int = _game.funds()
	var paid: int = _buy_metal()
	assert_eq(_game.funds(), funds_at_start - paid, "O dinheiro do jogador é o do começo menos a compra.")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	var known: Array[String] = []
	for entry: BridgePlayerCraftingReplies.RecipeEntry in _game.bridge().peek_recipes(_game.player).recipes:
		if entry.known:
			known.append(entry.recipe_id)
	assert_eq(known, [CraftAppGame.RECIPE, "forge_smelt_bronze", "forge_pickaxe_bronze", "forge_axe_bronze"] as Array[String], "Só as do Aprendiz são conhecidas (a espada, as duas do bronze e o machado de bronze, lista exata; P59: 4 receitas): as armaduras estão travadas.")
	var sword: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry()
	assert_eq([sword.held, sword.quantity, sword.duration_minutes, sword.quality_preview], [CraftAppGame.QUANTITY, CraftAppGame.QUANTITY, CraftAppGame.MINUTES, CraftAppGame.QUALITY], "A lista mostra o metal que há na mochila e a qualidade que sairá.")
	var forged: Array[SimEvent] = _game.listen_forged()
	var begin: int = _game.minute()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_true(started.result.ok, started.result.message)
	assert_eq([started.recipe_id, started.ends_minute, started.text_key], [CraftAppGame.RECIPE, begin + CraftAppGame.MINUTES, STARTED_KEY])
	var view: BridgePlayerCraftingReplies.CraftViewReply = _game.session()
	assert_eq([view.active, view.recipe_id, view.item_def_id, view.good_id, view.quantity, view.started_minute, view.ends_minute], [true, CraftAppGame.RECIPE, CraftAppGame.ITEM, CraftAppGame.METAL, CraftAppGame.QUANTITY, begin, begin + CraftAppGame.MINUTES], "A sessão está aberta, com o que a receita manda.")
	assert_eq([_game.held(), _game.funds(), _game.new_swords(kit_ids).size(), _game.forged_total()], [CraftAppGame.QUANTITY, funds_at_start - paid, 0, 0], "Partir não gasta nada: o material só sai na conclusão.")
	_run_closed(CraftAppGame.MINUTES)
	assert_eq(_game.minute(), begin + CraftAppGame.MINUTES, "O relógio andou a duração da receita.")
	assert_eq(forged.size(), 0, "Nenhum `GoodsForged` antes de concluir.")
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.recipe_id, done.item_def_id, done.good_id, done.quantity, done.text_key], [CraftAppGame.RECIPE, CraftAppGame.ITEM, CraftAppGame.METAL, CraftAppGame.QUANTITY, FINISHED_KEY], "Concluiu o item e o material da receita.")
	var made: Array[BridgePlayerItemsReplies.PlayerItemEntry] = _game.new_swords(kit_ids)
	assert_eq(made.size(), 1, "UMA espada nova.")
	assert_eq(_game.swords().size(), kit_swords + 1, "Além das do kit de origem.")
	assert_eq([made[0].def_id, made[0].quality, made[0].quality_tier], [CraftAppGame.ITEM, CraftAppGame.QUALITY, QUALITY_TIER], "De qualidade 30 (Comum).")
	for kept: int in kit_ids:
		assert_true(_game.item_ids().has(kept), "O item %d do kit de origem continua." % kept)
	assert_eq(_game.held(), 0, "O metal desceu 2: os 2 comprados.")
	assert_eq(_game.forged_total(), CraftAppGame.QUANTITY, "O livro de bens registra os 2 como destruídos com o motivo `forged`.")
	assert_eq(_game.skill(), _game.expected_skill(1), "UM uso de `forging`: nível e pontos são os da regra da habilidade.")
	assert_false(_game.session().active, "A sessão encerrou.")
	assert_eq(_game.funds(), funds_at_start - paid, "Fabricar não move dinheiro.")
	var items: BridgePlayerItemsReplies.PlayerItemsReply = _game.bridge().peek_player_items(_game.player)
	assert_true(items.total_weight <= items.capacity, "A mochila não passou do limite.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de concluir os livros fecham.")
	_game.wait(1)
	assert_eq(forged.size(), 1, "O `GoodsForged` saiu UMA vez.")
	assert_eq(_game.broken(), [] as Array[String])
	assert_eq(_game.finish().result.code, EconomyCodes.NO_ACTIVITY, "Um segundo pedido não faz nada.")
	assert_eq([_game.swords().size(), _game.held(), _game.forged_total()], [kit_swords + 1, 0, CraftAppGame.QUANTITY])


func test_a_second_cycle_after_the_proficiency_rose_keeps_the_account_right() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	_buy_metal()
	assert_true(_game.go_workshop().ok)
	var forged: Array[SimEvent] = _game.listen_forged()
	var first: BridgePlayerCraftingReplies.FinishCraftReply = _game.run_cycle()
	assert_true(first.result.ok, first.result.message)
	var made_first: Array[BridgePlayerItemsReplies.PlayerItemEntry] = _game.new_swords(kit_ids)
	assert_eq(made_first.size(), 1)
	assert_eq(_game.skill(), _game.expected_skill(1))
	## A compra já se conferiu no primeiro ciclo: o metal do segundo vem do ESTOQUE do mercado, pela economia (nenhum dinheiro se move).
	var funds_before: int = _game.funds()
	assert_true(_game.give(CraftAppGame.QUANTITY).ok, "O estoque do mercado dá o metal do segundo ciclo.")
	var preview: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry()
	assert_eq(preview.held, CraftAppGame.QUANTITY)
	assert_true(_game.go_workshop().ok)
	var second: BridgePlayerCraftingReplies.FinishCraftReply = _game.run_cycle()
	assert_true(second.result.ok, second.result.message)
	var made: Array[BridgePlayerItemsReplies.PlayerItemEntry] = _game.new_swords(kit_ids)
	assert_eq(made.size(), 2, "Duas espadas novas, e a primeira continua.")
	var made_ids: Array[int] = [made[0].item_id, made[1].item_id]
	assert_true(made_ids.has(made_first[0].item_id), "A primeira espada continua na mochila.")
	assert_ne(made[0].item_id, made[1].item_id, "Duas instâncias diferentes.")
	var newest: BridgePlayerItemsReplies.PlayerItemEntry = made[1] if made[0].item_id == made_first[0].item_id else made[0]
	assert_eq([newest.quality, newest.quality_tier], [preview.quality_preview, preview.quality_tier_preview], "A segunda espada tem a qualidade que a lista anunciava para a proficiência de então.")
	assert_true(newest.quality >= made_first[0].quality, "Com a proficiência maior a qualidade não cai.")
	assert_eq(_game.skill(), _game.expected_skill(2), "DOIS usos: a conta à mão da regra da habilidade continua certa.")
	assert_eq([_game.held(), _game.funds(), _game.forged_total()], [0, funds_before, 2 * CraftAppGame.QUANTITY], "O metal desceu 2 outra vez; nenhum dinheiro se moveu.")
	_game.wait(1)
	assert_eq(forged.size(), 2, "Um `GoodsForged` por ciclo.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_refusals_through_the_bridge_change_nothing() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	var funds_before: int = _game.funds()
	assert_true(_game.go_workshop().ok)
	var empty: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_eq([empty.result.code, empty.text_key], [EconomyCodes.INSUFFICIENT_GOODS, "craft.no_material"], "Sem metal: a economia recusa.")
	assert_true(_game.give(CraftAppGame.QUANTITY).ok)
	var locked: BridgePlayerCraftingReplies.StartCraftReply = _game.start(CraftAppGame.LOCKED_RECIPE)
	assert_eq([locked.result.code, locked.text_key], [CharacterModule.CODE_RECIPE_LOCKED, "craft.locked"], "Receita travada (a leve): o `character` recusa, mesmo com o metal.")
	assert_true(_game.go_far().ok, "O jogador vai a 80 m da oficina.")
	var far: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_eq([far.result.code, far.text_key], [InteractionService.CODE_TOO_FAR, "craft.too_far"], "Longe da oficina: a ponte recusa e nada parte.")
	assert_false(_game.session().active)
	assert_true(_game.go_workshop().ok)
	var first: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_true(first.result.ok, first.result.message)
	var again: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_eq([again.result.code, again.text_key], [EconomyCodes.ACTIVITY_BUSY, "craft.busy"], "Sessão ocupada: uma atividade por vez.")
	assert_eq(_game.session().ends_minute, first.ends_minute, "A primeira sessão continua a mesma.")
	assert_true(_game.go_far().ok, "O relato de posição segue aceito.")
	assert_false(_game.session().active, "Longe, a sessão foi cancelada pelo relato.")
	_game.advance_to(first.ends_minute)
	assert_eq(_game.finish().result.code, EconomyCodes.NO_ACTIVITY, "Longe da oficina nada é concluído, nem depois do fim.")
	assert_eq([_game.item_ids(), _game.held(), _game.funds(), _game.forged_total()], [kit_ids, CraftAppGame.QUANTITY, funds_before, 0], "Nenhuma recusa gastou, entregou ou moveu nada.")
	assert_eq(_game.skill(), _game.expected_skill(0), "Nenhum uso de `forging`.")
	assert_eq(_game.broken(), [] as Array[String])


func test_a_full_bag_refuses_the_start_and_keeps_the_material() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	assert_true(_game.go_workshop().ok)
	var made: int = 0
	var refused: BridgePlayerCraftingReplies.StartCraftReply = null
	for _cycle: int in MAX_CYCLES:
		assert_true(_game.give(CraftAppGame.QUANTITY).ok, "Os estoques dos mercados dão o metal do ciclo.")
		var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
		if not started.result.ok:
			refused = started
			break
		_game.advance_to(started.ends_minute)
		var finished: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
		assert_true(finished.result.ok, finished.result.message)
		made += 1
	assert_not_null(refused, "A mochila enche antes de %d espadas." % MAX_CYCLES)
	if refused == null:
		return
	assert_gt(made, 0, "Coube ao menos uma espada.")
	assert_eq([refused.result.code, refused.text_key], [CharacterModule.CODE_TOO_HEAVY, "craft.too_heavy"], "Mochila cheia: o peso recusa a partida.")
	assert_eq(_game.new_swords(kit_ids).size(), made, "Nenhuma espada a mais foi entregue.")
	assert_false(_game.session().active, "A recusa não abriu sessão.")
	assert_eq(_game.held(), CraftAppGame.QUANTITY, "O material NÃO foi gasto.")
	var before: Dictionary = _game.snapshot()
	for _repeat: int in 2:
		assert_eq(_game.start().result.code, CharacterModule.CODE_TOO_HEAVY, "Repetir dá a mesma recusa.")
		assert_eq(_game.snapshot(), before, "E nada muda.")
	assert_eq([_game.forged_total(), _game.skill()], [made * CraftAppGame.QUANTITY, _game.expected_skill(made)], "Só as %d espadas entregues gastaram metal e deram uso." % made)
	var items: BridgePlayerItemsReplies.PlayerItemsReply = _game.bridge().peek_player_items(_game.player)
	assert_true(items.total_weight <= items.capacity, "A mochila nunca passou do limite.")
	assert_eq(_game.broken(), [] as Array[String])
