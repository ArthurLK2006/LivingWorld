extends GutTest
## LW-148 T7 (docs/modules/economy.md, 18.11): o SOAK CURTO e DETERMINÍSTICO da fabricação, no JOGO REAL do app (`CraftAppGame`, com os 138 NPCs; só `--headless`, sem janela), como teste de integração comum (o molde de `tests/soak/` pede um `run_*` e roda fora da suíte; este roda na suíte). O jogador fabrica espadas em ciclo por 3 DIAS simulados:
## a cada 3 horas pega 3 de metal do ESTOQUE dos mercados (`request_transfer_goods`: nenhum dinheiro se move; o A, depois o B e o C), parte a sessão junto da oficina, espera os 20 minutos e conclui, até a mochila encher (o peso recusa a partida) ou o metal acabar. Três rodadas com a MESMA semente: duas fabricando e uma de CONTROLE, em que o jogador NÃO fabrica.
## O controle tira dos mercados o MESMO metal nas MESMAS vagas e o põe num depósito (um dono do tipo `site`): tirar metal do estoque é um efeito de mercado por si só (há NPCs cujo comportamento muda com o estoque), então comparar com um mundo sem esse consumo mediria o mercado, não a forja. Com o consumo igual, o que sobra é a fabricação.
## Prova: (1) a conservação do dinheiro e dos bens e o `world.validate()` fecham TODO DIA; (2) as duas rodadas fabricando dão o MESMO `state_hash` (por dia e no fim): determinismo; (3) nenhum NPC morre, e o mundo dos NPCs (o estado do módulo, o dinheiro e os bens de cada um) e os saldos e todos os estoques dos três mercados são IGUAIS aos do controle: a fabricação do jogador não os toca; (4) a contagem de espadas no mundo é o kit de origem mais as fabricadas, o metal destruído é 3 por espada e a habilidade é a conta à mão da regra.
## O que este soak NÃO mede (diverge do soak do contrato, `economy.md` 18.11): o metal NÃO é comprado (vem do estoque dos mercados e nenhum dinheiro se move), só a ESPADA é fabricada (as armaduras dependem do instrutor, T4, ainda sem ponte), não há teto de mercado e não se registra o tempo nem o metal até o Mestre; e a forja só roda até a mochila encher (cerca de 1,6 dia e 12 espadas): o resto dos 3 dias só deixa o mundo andar. O critério (18) e o teto ficam PENDENTES.

const DAYS: int = 3
## Uma tentativa de ciclo a cada 3 horas: 8 por dia (1440 / 180).
const SLOT_MINUTES: int = 180
const SLOTS_PER_DAY: int = 8
## O depósito do controle: um dono do tipo `site` (capacidade de sobra), com um id que o jogo não usa.
const SINK_ID: int = 900001
const SINK_KIND: String = "site"


## O número de espadas que existem no mundo (as instâncias de todos os personagens, não só as do jogador).
func _all_swords(game: CraftAppGame) -> int:
	var total: int = 0
	for actor_id: int in game.character().peek_actor_ids():
		for view: ItemView in game.character().peek_inventory(actor_id).items:
			if view.def_id == CraftAppGame.ITEM:
				total += 1
	return total


## O dinheiro e os bens de cada NPC que tem conta na economia.
func _npc_holdings(game: CraftAppGame) -> Dictionary:
	var holdings: Dictionary = {}
	for npc_id: int in game.host.npc.peek_npc_ids():
		var money: EconomyReplies.BalanceQuery = game.economy().peek_balance(npc_id)
		if money.result.ok:
			holdings[npc_id] = [money.balance, game.economy().peek_inventory(npc_id).rows]
	return holdings


## O estoque de metal dos três mercados (A, B, C).
func _metal_stocks(game: CraftAppGame) -> Array[int]:
	var stocks: Array[int] = []
	for settlement: String in CraftAppGame.SETTLEMENTS:
		stocks.append(game.economy().peek_stock(game.economy().peek_market_of(settlement).market_id, CraftAppGame.METAL).value)
	return stocks


## O saldo e TODOS os estoques (e preços) de cada um dos três mercados.
func _markets(game: CraftAppGame) -> Dictionary:
	var markets: Dictionary = {}
	for settlement: String in CraftAppGame.SETTLEMENTS:
		var market: EconomyReplies.MarketQuery = game.economy().peek_market_of(settlement)
		markets[settlement] = {"balance": game.economy().peek_balance(market.market_id).balance, "rows": market.rows}
	return markets


## Um ciclo na vaga `slot`: o metal do estoque dos mercados (a vaga é anotada em `feed_slots`), partir, esperar o fim e concluir. Devolve os minutos que passaram (0 sem metal ou com a mochila cheia, que PARA as tentativas).
func _cycle(game: CraftAppGame, report: Dictionary, slot: int) -> int:
	if not game.give(CraftAppGame.QUANTITY).ok:
		return 0
	(report["feed_slots"] as Array[int]).append(slot)
	var started: BridgePlayerCraftingReplies.StartCraftReply = game.start()
	if not started.result.ok:
		assert_eq(started.result.code, CharacterModule.CODE_TOO_HEAVY, "A única recusa esperada do ciclo é a mochila cheia.")
		report["bag_full"] = true
		return 0
	game.advance_to(started.ends_minute)
	var done: BridgePlayerCraftingReplies.FinishCraftReply = game.finish()
	assert_true(done.result.ok, done.result.message)
	report["made"] = int(report["made"]) + 1
	return CraftAppGame.MINUTES


## A vaga do controle: o mesmo metal sai dos mercados e vai direto para o depósito, sem fabricar.
func _feed_the_sink(game: CraftAppGame) -> void:
	assert_true(game.give(CraftAppGame.QUANTITY).ok, "O controle tira o mesmo metal.")
	var moved: Result = game.economy().request_transfer_goods(game.player, SINK_ID, CraftAppGame.METAL, CraftAppGame.QUANTITY)
	assert_true(moved.ok, moved.message)


## UMA rodada de `DAYS` dias: a que fabrica (`control` falso) ou a de controle, que repete as vagas `replay` sem fabricar. Devolve o que as asserções comparam e solta o jogo.
func _play(control: bool, replay: Array[int]) -> Dictionary:
	var game: CraftAppGame = CraftAppGame.mount("lw148t7_soak")
	game.open_player()
	assert_eq(game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")
	assert_true(game.go_workshop().ok, "O jogador está junto da oficina.")
	if control:
		assert_true(game.economy().request_open_owner(SINK_ID, SINK_KIND).ok, "O depósito do controle abre.")
	var report: Dictionary = {"day_hashes": [] as Array[String], "open_days": [] as Array[int], "feed_slots": [] as Array[int], "made": 0, "bag_full": false, "kit": _all_swords(game)}
	for day: int in DAYS:
		for index: int in SLOTS_PER_DAY:
			var slot: int = day * SLOTS_PER_DAY + index
			var spent: int = 0
			if control and replay.has(slot):
				_feed_the_sink(game)
			elif not control and not bool(report["bag_full"]):
				spent = _cycle(game, report, slot)
			game.wait(SLOT_MINUTES - spent)
		(report["day_hashes"] as Array[String]).append(game.runner().world.state_hash())
		if not game.broken().is_empty():
			(report["open_days"] as Array[int]).append(day)
			gut.p("dia %d: %s" % [day, game.broken()])
	report["final_hash"] = game.runner().world.state_hash()
	report["minute"] = game.minute()
	report["swords"] = _all_swords(game)
	report["forged"] = game.forged_total()
	report["skill_ok"] = game.skill() == game.expected_skill(int(report["made"]))
	report["npc_counts"] = game.host.npc.peek_counts()
	report["npc"] = game.host.npc.serialize()
	report["npc_holdings"] = _npc_holdings(game)
	report["stocks"] = _metal_stocks(game)
	report["markets"] = _markets(game)
	game.release()
	return report


func test_three_days_of_forging_are_deterministic_conserved_and_leave_the_npc_world_alone() -> void:
	var first: Dictionary = _play(false, [] as Array[int])
	var second: Dictionary = _play(false, [] as Array[int])
	var control: Dictionary = _play(true, first["feed_slots"] as Array[int])
	var runs: Dictionary = {"primeira": first, "segunda": second, "controle": control}
	for label: String in runs:
		var run: Dictionary = runs[label]
		assert_eq(run["open_days"], [] as Array[int], "Rodada %s: o dinheiro, os bens e o `validate` fecham todo dia." % label)
		var counts: Dictionary = run["npc_counts"]
		assert_eq([counts["dead"], counts["alive"] == counts["total"]], [0, true], "Rodada %s: nenhum NPC morreu." % label)
	assert_eq(first["minute"], control["minute"], "As rodadas andaram o mesmo relógio.")
	gut.p("soak: %d espadas fabricadas (mochila cheia: %s), vagas com metal %s, estoques de metal A/B/C %s, NPCs %s." % [first["made"], first["bag_full"], first["feed_slots"], first["stocks"], first["npc_counts"]])
	assert_gt(int(first["made"]), 0, "O jogador fabricou: o soak exercitou a forja.")
	assert_eq(first["swords"], int(first["kit"]) + int(first["made"]), "A contagem total de espadas é o kit de origem mais as fabricadas.")
	assert_eq(first["forged"], CraftAppGame.QUANTITY * int(first["made"]), "O metal destruído é 3 por espada fabricada, nem mais nem menos.")
	assert_true(first["skill_ok"], "A habilidade é a conta à mão da regra, uso por uso.")
	assert_eq([first["swords"], first["forged"], first["made"], first["feed_slots"]], [second["swords"], second["forged"], second["made"], second["feed_slots"]], "As duas rodadas fabricaram o mesmo, nas mesmas vagas.")
	assert_eq(first["day_hashes"], second["day_hashes"], "A mesma semente dá o MESMO `state_hash`, dia a dia.")
	assert_eq(first["final_hash"], second["final_hash"], "E no fim dos %d dias." % DAYS)
	var daily: Array[String] = first["day_hashes"]
	assert_ne(daily[0], daily[DAYS - 1], "O hash acompanha o mundo: dias diferentes, hashes diferentes (a igualdade acima não é vazia).")
	assert_eq([control["made"], control["swords"], control["forged"]], [0, control["kit"], 0], "O controle não fabricou nada.")
	assert_eq(control["stocks"], first["stocks"], "O controle tirou dos mercados o mesmo metal: os estoques de metal são os mesmos.")
	assert_eq(control["markets"], first["markets"], "E os saldos e TODOS os estoques dos três mercados são os mesmos.")
	assert_false((first["npc_holdings"] as Dictionary).is_empty(), "Há NPCs com conta para comparar.")
	assert_eq(first["npc"], control["npc"], "O mundo dos NPCs é IGUAL ao da rodada sem fabricação: a forja do jogador não o toca.")
	assert_eq(first["npc_holdings"], control["npc_holdings"], "E o dinheiro e os bens de cada NPC também.")
