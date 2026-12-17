extends GutTest
## LW-148 T5b1 (docs/modules/economy.md, 18.11; docs/modules/app.md, A7; docs/modules/character.md, E10): o CICLO COMPLETO da forja SEM ponte, no JOGO REAL (`CraftGame`: dados reais, `SimulationHostNode`, `GameModules.register`, sem janela): a receita da espada vem do `character.peek_craft_plan`, `economy.request_start_craft`, o tempo passa o `duration_minutes` pelo relógio do jogo, `economy.request_finish_craft` entrega a espada pela porta (o `ForgeDeliveryAdapter` que o `register` ligou), destrói o metal e só então registra o uso. O metal chega à mochila pelo estoque do mercado A (`request_transfer_goods`, a chamada que o teste da coleta já usa).
## Contas à mão: 1 espada de qualidade 30 (Comum, Aprendiz), metal -2, 1 uso de `forging` (a `SkillRule`), `GoodsForged` 1 vez; depois um SEGUNDO ciclo (a proficiência subiu e a conta segue certa) e o `finish` seguinte dá `ECON_NO_ACTIVITY`. Os testes NÃO dependem da fila de eventos: rodam também sem nenhum ouvinte (o barramento descarta o `GoodsForged`) e o estado final é o mesmo.

var _games: Array[CraftGame] = []


func after_each() -> void:
	for game: CraftGame in _games:
		game.release()
	_games.clear()


func _game() -> CraftGame:
	var game: CraftGame = CraftGame.mount()
	_games.append(game)
	assert_eq(game.problems, [] as Array[String], "o jogo real da forja montou")
	return game


## O estado que o ciclo muda, para comparar antes e depois (e entre execuções).
func _state(game: CraftGame) -> Dictionary:
	return {"items": game.item_ids(), "held": game.held(), "forged": game.forged_total(), "skill": game.skill(), "active": game.session().active, "conserved": game.conserved()}


## Parte, passa o tempo da receita e termina; devolve a resposta do `finish`.
func _cycle(game: CraftGame) -> ActivityReplies.CraftResult:
	var started: ActivityReplies.ActivityResult = game.start()
	assert_true(started.result.ok, started.result.message)
	game.wait(CraftGame.MINUTES)
	return game.finish()


func test_one_full_cycle_makes_exactly_one_sword_consumes_the_metal_and_registers_one_use() -> void:
	var game: CraftGame = _game()
	var forged_events: Array[SimEvent] = game.listen_forged()
	var plan: CraftPlanQuery = game.plan()
	assert_true(plan.result.ok, plan.result.message)
	assert_eq([plan.item_def_id, plan.good_id, plan.quantity, plan.duration_minutes, plan.difficulty], [CraftGame.ITEM, CraftGame.METAL, CraftGame.QUANTITY, CraftGame.MINUTES, CraftGame.DIFFICULTY], "o plano que a ponte passará à economia, lido do character")
	assert_eq([game.held(), game.item_ids(), game.skill()], [CraftGame.HELD, [] as Array[int], game.expected_skill(0)], "antes: 4 de metal, nenhuma instância, nenhum uso")
	var start_minute: int = game.minute()
	var started: ActivityReplies.ActivityResult = game.start()
	assert_true(started.result.ok, started.result.message)
	assert_eq(started.ends_minute, start_minute + CraftGame.MINUTES, "a sessão termina em duration_minutes")
	var running: ActivityReplies.ActivityQuery = game.session()
	assert_true(running.active, "a sessão está aberta")
	assert_eq(running.kind, ActivityBook.ACTIVITY_CRAFT)
	assert_eq(game.held(), CraftGame.HELD, "o metal só é gasto no finish")
	game.wait(CraftGame.MINUTES - 1)
	var early: ActivityReplies.CraftResult = game.finish()
	assert_false(early.result.ok, "um minuto antes do fim ainda não termina")
	assert_eq(early.result.code, EconomyCodes.ACTIVITY_NOT_DONE)
	assert_eq([game.item_ids(), game.held(), game.session().active], [[] as Array[int], CraftGame.HELD, true], "e a recusa não mexe em nada")
	game.wait(1)
	var done: ActivityReplies.CraftResult = game.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.recipe_id, done.good_id, done.quantity, done.item_def_id], [CraftGame.RECIPE, CraftGame.METAL, CraftGame.QUANTITY, CraftGame.ITEM], "o que a economia entregou")
	var swords: Array[ItemView] = game.swords()
	assert_eq(swords.size(), 1, "EXATAMENTE 1 espada na mochila do character")
	assert_eq([swords[0].quality, swords[0].quality_tier], [CraftGame.QUALITY, CraftGame.QUALITY_TIER], "qualidade 30 (Comum, Aprendiz)")
	assert_eq(game.item_ids().size(), 1, "e nenhuma outra instância")
	assert_eq(game.held(), CraftGame.HELD - CraftGame.QUANTITY, "o metal consumido: 2")
	assert_eq(game.forged_total(), CraftGame.QUANTITY, "destruído com o motivo forged, uma vez")
	assert_eq(game.skill(), game.expected_skill(1), "UM uso de forging (a conta à mão da SkillRule)")
	assert_false(game.session().active, "a sessão encerrou")
	assert_true(game.conserved(), "os bens e o dinheiro fecham")
	game.wait(1)
	assert_eq(game.world_problems(), [] as Array[String], "world.validate() vazio (entre passos, com a fila despachada)")
	assert_eq(forged_events.size(), 1, "GoodsForged UMA vez")
	assert_eq(CraftRig.forged_fields(forged_events[0]), [game.player, CraftGame.METAL, CraftGame.QUANTITY, CraftGame.ITEM], "com os quatro campos do ciclo")
	var after_one: Dictionary = _state(game)
	var again: ActivityReplies.CraftResult = game.finish()
	assert_false(again.result.ok, "o finish seguinte não acha atividade")
	assert_eq(again.result.code, EconomyCodes.NO_ACTIVITY)
	assert_eq(_state(game), after_one, "e não mexe em nada")


func test_a_second_cycle_keeps_every_count_right_after_the_proficiency_rose() -> void:
	var game: CraftGame = _game()
	var forged_events: Array[SimEvent] = game.listen_forged()
	assert_true(_cycle(game).result.ok, "primeiro ciclo")
	assert_eq(game.skill(), game.expected_skill(1))
	var first_sword: Array[int] = game.item_ids()
	var second: ActivityReplies.CraftResult = _cycle(game)
	assert_true(second.result.ok, second.result.message)
	var swords: Array[ItemView] = game.swords()
	assert_eq(swords.size(), 2, "duas espadas, cada ciclo UMA")
	assert_eq(swords[0].item_id, first_sword[0], "a primeira continua intacta")
	assert_ne(swords[1].item_id, first_sword[0], "a segunda é outra instância")
	assert_eq([swords[1].quality, swords[1].quality_tier], [CraftGame.QUALITY, CraftGame.QUALITY_TIER], "a segunda também sai com a qualidade do patamar lido na hora")
	assert_eq(game.held(), CraftGame.HELD - 2 * CraftGame.QUANTITY, "o metal consumido: 2 de cada vez")
	assert_eq(game.forged_total(), 2 * CraftGame.QUANTITY)
	assert_eq(game.skill(), game.expected_skill(2), "DOIS usos: a segunda conta parte da proficiência que a primeira deixou")
	assert_true(game.conserved(), "bens e dinheiro fecham")
	game.wait(1)
	assert_eq(game.world_problems(), [] as Array[String], "world.validate() vazio entre passos")
	assert_eq(forged_events.size(), 2, "GoodsForged uma vez por ciclo")
	var after_two: Dictionary = _state(game)
	var third: ActivityReplies.CraftResult = game.finish()
	assert_false(third.result.ok)
	assert_eq(third.result.code, EconomyCodes.NO_ACTIVITY, "o finish depois do segundo ciclo: ECON_NO_ACTIVITY")
	assert_eq(_state(game), after_two, "e nada mudou")
	var no_metal: ActivityReplies.ActivityResult = game.start()
	assert_false(no_metal.result.ok, "sem metal na mochila o terceiro ciclo nem parte")
	assert_eq(_state(game), after_two, "e a recusa não mexe em nada")


func test_the_result_is_the_same_with_a_listener_and_with_the_bus_dropping_the_event() -> void:
	var with_listener: CraftGame = _game()
	var heard: Array[SimEvent] = with_listener.listen_forged()
	assert_true(_cycle(with_listener).result.ok)
	var without_check: Dictionary = _state(with_listener)
	assert_eq(heard.size(), 0, "o evento só chega no despacho: o item já está na mochila SEM ele (a entrega é síncrona)")
	assert_eq(with_listener.swords().size(), 1, "a espada já existe antes de o GoodsForged ser despachado")
	with_listener.wait(1)
	assert_eq(heard.size(), 1, "com ouvinte: UMA vez")
	var dropped: CraftGame = _game()
	assert_true(_cycle(dropped).result.ok)
	assert_eq(_state(dropped), without_check, "sem ouvinte nenhum o estado é o mesmo, antes do despacho")
	dropped.wait(1)
	assert_eq(_state(dropped), _state(with_listener), "e depois do despacho que descarta o evento também")
	assert_eq(dropped.runner().world.context.events.validate(), [] as Array[String], "a fila não ficou com nada pendente")
