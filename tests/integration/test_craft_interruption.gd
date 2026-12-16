extends GutTest
## LW-148 T5b1 (docs/modules/economy.md, 18.11, "salvar e carregar" e "falhas forçadas"; docs/modules/app.md, A7): a INTERRUPÇÃO da forja no JOGO REAL (`CraftGame`: dados reais, `SimulationHostNode`, `GameModules.register`, sem janela e sem ponte). (a) Salvar e carregar num MUNDO NOVO (o load real do host: runner e módulos novos pelo mesmo `register`) nos CINCO pontos (antes do `start`, logo depois, no meio, no minuto do fim antes do `finish`, depois do `finish`), terminar e conferir: 1 instância por ciclo, o metal consumido uma vez, 1 uso de `forging` e a PORTA VOLTA LIGADA depois do load (o `finish` que dá certo prova). (b) Falhas FORÇADAS no jogo real, com invólucros de teste no estoque (`CraftRig.RefusingStore`) e na porta (`CraftGame.FlakyPort`), SEM mudar código de produção. (c) Nada aqui depende da fila de eventos: cada cenário roda COM um ouvinte do `GoodsForged` e SEM nenhum (o barramento descarta o evento) e o estado final é o mesmo.
## Contas à mão: espada = 2 de metal, 20 minutos, dificuldade 20, qualidade 30; o jogador começa com 4 de metal. O `world.validate()` só vale entre passos, com a fila despachada: é conferido depois de um `wait(1)`.

## O meio da sessão de 20 minutos (estritamente entre o começo e o fim).
const MID: int = 10
const POINT_BEFORE_START: String = "before_start"
const POINT_AFTER_START: String = "after_start"
const POINT_MIDDLE: String = "middle"
const POINT_AT_END: String = "at_the_end"
const POINT_AFTER_FINISH: String = "after_finish"
const FAILURES: int = 3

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


func _state(game: CraftGame) -> Dictionary:
	return {"items": game.item_ids(), "held": game.held(), "forged": game.forged_total(), "skill": game.skill(), "active": game.session().active, "conserved": game.conserved()}


func _start(game: CraftGame) -> void:
	var started: ActivityReplies.ActivityResult = game.start()
	assert_true(started.result.ok, started.result.message)


func _finish(game: CraftGame) -> void:
	var done: ActivityReplies.CraftResult = game.finish()
	assert_true(done.result.ok, "o finish do mundo carregado entrega (a porta voltou ligada): %s" % done.result.message)


## Leva o jogo ao ponto em que o teste vai salvar.
func _advance_to(game: CraftGame, point: String) -> void:
	if point == POINT_BEFORE_START:
		return
	_start(game)
	if point == POINT_MIDDLE:
		game.wait(MID)
	elif point == POINT_AT_END or point == POINT_AFTER_FINISH:
		game.wait(CraftGame.MINUTES)
	if point == POINT_AFTER_FINISH:
		_finish(game)
		game.wait(1)


## Termina o ciclo no mundo CARREGADO e devolve quantos ciclos o jogador fez no total: o que faltava do ciclo do ponto; no ponto "depois do finish" o ciclo já tinha acabado, então faz um SEGUNDO ciclo inteiro (que só dá certo se a porta voltou ligada).
func _complete(game: CraftGame, point: String) -> int:
	if point == POINT_BEFORE_START or point == POINT_AFTER_FINISH:
		_start(game)
		game.wait(CraftGame.MINUTES)
	elif point == POINT_AFTER_START:
		game.wait(CraftGame.MINUTES)
	elif point == POINT_MIDDLE:
		game.wait(CraftGame.MINUTES - MID)
	_finish(game)
	game.wait(1)
	return 2 if point == POINT_AFTER_FINISH else 1


## O cenário inteiro: salva no ponto, carrega num mundo novo, termina e devolve o estado final, o que sobrou do estado salvo e quantos GoodsForged o ouvinte (se houve) viu depois do load.
func _run(point: String, listen: bool) -> Dictionary:
	var game: CraftGame = _game()
	_advance_to(game, point)
	var ids_saved: Array[int] = game.item_ids()
	var minute_saved: int = game.minute()
	var hash_saved: String = game.runner().world.state_hash()
	var loaded: Result = game.reload(game.capture())
	assert_true(loaded.ok, "o load real: %s" % loaded.message)
	assert_eq(game.minute(), minute_saved, "fechar e reabrir NÃO avança o relógio (%s)" % point)
	assert_eq(game.runner().world.state_hash(), hash_saved, "o mundo carregado é o salvo, byte a byte (%s)" % point)
	assert_eq(game.item_ids(), ids_saved, "as instâncias salvas voltam as mesmas (%s)" % point)
	var heard: Array[SimEvent] = game.listen_forged() if listen else ([] as Array[SimEvent])
	var cycles: int = _complete(game, point)
	return {"state": _state(game), "heard": heard.size(), "problems": game.world_problems(), "cycles": cycles, "saved_ids": ids_saved, "expected_skill": game.expected_skill(cycles)}


## Roda o ponto COM e SEM ouvinte do GoodsForged e confere as contas à mão e a igualdade dos dois.
func _check_point(point: String) -> void:
	var without: Dictionary = _run(point, false)
	var with_listener: Dictionary = _run(point, true)
	var cycles: int = without["cycles"]
	var state: Dictionary = without["state"]
	assert_eq(state["items"].size(), cycles, "UMA espada por ciclo (%s)" % point)
	assert_eq((state["items"] as Array).slice(0, (without["saved_ids"] as Array).size()), without["saved_ids"], "a espada salva continua a MESMA (%s)" % point)
	assert_eq([state["held"], state["forged"]], [CraftGame.HELD - cycles * CraftGame.QUANTITY, cycles * CraftGame.QUANTITY], "o metal consumido UMA vez por ciclo (%s)" % point)
	assert_eq(state["skill"], without["expected_skill"], "UM uso de forging por ciclo, conta à mão (%s)" % point)
	assert_eq([state["active"], state["conserved"], without["problems"]], [false, true, [] as Array[String]], "sessão encerrada, bens e dinheiro fecham, world.validate() vazio (%s)" % point)
	assert_eq(with_listener["heard"], 1, "o ouvinte do mundo novo vê o GoodsForged do finish dele, UMA vez (%s)" % point)
	assert_eq(without["heard"], 0)
	assert_eq(with_listener["state"].keys(), state.keys())
	for key: String in state:
		if key != "items":
			assert_eq(with_listener["state"][key], state[key], "com e sem ouvinte o resultado é o mesmo: %s (%s)" % [key, point])
	assert_eq((with_listener["state"]["items"] as Array).size(), (state["items"] as Array).size(), "e o mesmo número de instâncias (%s)" % point)


func test_save_and_load_before_the_start() -> void:
	_check_point(POINT_BEFORE_START)


func test_save_and_load_right_after_the_start() -> void:
	_check_point(POINT_AFTER_START)


func test_save_and_load_in_the_middle_of_the_session() -> void:
	_check_point(POINT_MIDDLE)


func test_save_and_load_at_the_end_minute_before_the_finish() -> void:
	_check_point(POINT_AT_END)


func test_save_and_load_after_the_finish_keeps_the_sword_and_the_port_still_delivers() -> void:
	_check_point(POINT_AFTER_FINISH)


func test_saving_twice_in_a_row_does_not_duplicate_and_reopening_changes_nothing() -> void:
	var game: CraftGame = _game()
	_start(game)
	game.wait(MID)
	var first: Dictionary = game.capture()
	var second: Dictionary = game.capture()
	assert_eq(second, first, "salvar duas vezes seguidas dá o MESMO save")
	assert_true(game.reload(second).ok)
	assert_eq(game.capture(), first, "abrir e salvar de novo não muda o save")
	assert_eq(game.item_ids(), [] as Array[int], "nenhuma instância nasceu de salvar ou carregar")
	assert_eq(game.held(), CraftGame.HELD, "nem o metal mexeu")
	game.wait(CraftGame.MINUTES - MID)
	_finish(game)
	game.wait(1)
	assert_eq(game.item_ids().size(), 1, "UMA espada")
	assert_eq([game.held(), game.forged_total(), game.skill()], [CraftGame.HELD - CraftGame.QUANTITY, CraftGame.QUANTITY, game.expected_skill(1)], "metal consumido uma vez e um uso")


func test_a_failed_destruction_after_the_delivery_changes_nothing_and_the_same_finish_works_when_it_returns() -> void:
	var game: CraftGame = _game()
	_start(game)
	game.wait(CraftGame.MINUTES)
	var store: CraftRig.RefusingStore = game.arm_store()
	store.refuse = true
	var before: Dictionary = _state(game)
	var economy_before: Dictionary = game.economy().serialize()
	var character_before: Dictionary = game.character().serialize()
	for attempt: int in FAILURES:
		var failed: ActivityReplies.CraftResult = game.finish()
		assert_false(failed.result.ok, "a destruição falha: o finish falha (tentativa %d)" % attempt)
		assert_eq(failed.result.code, EconomyCodes.FORGE_FAILED)
		assert_eq(game.item_ids(), [] as Array[int], "ZERO instâncias novas: a criação foi desfeita (tentativa %d)" % attempt)
		assert_eq(_state(game), before, "bens, habilidade e sessão iguais (tentativa %d)" % attempt)
		assert_true(game.session().active, "a sessão FICA (tentativa %d)" % attempt)
		assert_eq(game.economy().serialize(), economy_before, "o bloco da economia não mudou (tentativa %d)" % attempt)
		assert_eq(game.character().serialize(), character_before, "o do character também (tentativa %d)" % attempt)
	assert_push_error_count(FAILURES)
	assert_eq(game.economy().peek_integrity_fault(), "", "falha de destruição com o desfazer em ordem não é falha de integridade")
	game.wait(1)
	assert_eq(game.world_problems(), [] as Array[String], "world.validate() vazio")
	store.refuse = false
	_finish(game)
	assert_eq(game.item_ids().size(), 1, "ligada de novo, o MESMO finish dá UM item")
	assert_eq([game.held(), game.forged_total(), game.skill(), game.session().active], [CraftGame.HELD - CraftGame.QUANTITY, CraftGame.QUANTITY, game.expected_skill(1), false], "metal consumido uma vez, um uso, sessão encerrada")
	game.wait(1)
	assert_eq([game.conserved(), game.world_problems()], [true, [] as Array[String]])


func test_a_save_taken_between_failed_attempts_loads_clean_and_finishes_once() -> void:
	var game: CraftGame = _game()
	_start(game)
	game.wait(CraftGame.MINUTES)
	var store: CraftRig.RefusingStore = game.arm_store()
	store.refuse = true
	assert_eq(game.finish().result.code, EconomyCodes.FORGE_FAILED)
	assert_push_error("a criação do item")
	game.wait(1)
	assert_true(game.reload(game.capture()).ok, "o save depois da falha carrega")
	assert_eq([game.item_ids(), game.held(), game.session().active], [[] as Array[int], CraftGame.HELD, true], "sem o item, com o metal e com a sessão")
	_finish(game)
	game.wait(1)
	assert_eq([game.item_ids().size(), game.held(), game.forged_total(), game.skill()], [1, CraftGame.HELD - CraftGame.QUANTITY, CraftGame.QUANTITY, game.expected_skill(1)])


func test_a_double_failure_stops_the_game_and_the_save_taken_before_returns_to_integrity() -> void:
	var game: CraftGame = _game()
	_start(game)
	game.wait(CraftGame.MINUTES)
	var payload: Dictionary = game.capture()
	var store: CraftRig.RefusingStore = game.arm_store()
	store.refuse = true
	var port: CraftGame.FlakyPort = game.flaky_port()
	port.fail_undo = true
	var failed: ActivityReplies.CraftResult = game.finish()
	assert_false(failed.result.ok)
	assert_push_error("FALHA DE INTEGRIDADE")
	assert_eq(failed.result.code, EconomyCodes.INTEGRITY_FAULT, "a destruição falhou e o desfazer também: falha de integridade")
	assert_true(port.calls.has("undo_deliver"), "a economia tentou desfazer")
	assert_false(game.session().active, "a sessão foi encerrada")
	assert_ne(game.economy().peek_integrity_fault(), "", "o motivo fica anotado")
	var blocked_start: ActivityReplies.ActivityResult = game.start()
	assert_false(blocked_start.result.ok, "start recusado")
	assert_eq(blocked_start.result.code, EconomyCodes.INTEGRITY_FAULT)
	var blocked_finish: ActivityReplies.CraftResult = game.finish()
	assert_false(blocked_finish.result.ok, "finish recusado")
	var problems: Array[String] = game.world_problems()
	assert_false(problems.is_empty(), "world.validate() NÃO vazio: o jogo parou")
	assert_true(" ".join(problems).contains("integrity"), "e diz que é a integridade: %s" % str(problems))
	assert_lte(game.item_ids().size(), 1, "resíduo R2: no MÁXIMO 1 instância existe (o desfazer falhou, mas nada duplicou)")
	assert_eq(game.held(), CraftGame.HELD, "resíduo R2: o metal está intacto (a destruição falhou)")
	var restored: Result = game.reload(payload)
	assert_true(restored.ok, "o save de ANTES carrega: %s" % restored.message)
	assert_eq([game.item_ids(), game.held(), game.session().active, game.skill()], [[] as Array[int], CraftGame.HELD, true, game.expected_skill(0)], "volta íntegro: sem o item, com o material, a sessão intacta")
	assert_eq([game.economy().peek_integrity_fault(), game.world_problems()], ["", [] as Array[String]], "sem falha anotada e com o mundo válido")
	_finish(game)
	game.wait(1)
	assert_eq([game.item_ids().size(), game.held(), game.forged_total(), game.skill()], [1, CraftGame.HELD - CraftGame.QUANTITY, CraftGame.QUANTITY, game.expected_skill(1)], "terminar dá UM item, o metal consumido uma vez e um uso")
	assert_true(game.conserved(), "bens e dinheiro fecham")
