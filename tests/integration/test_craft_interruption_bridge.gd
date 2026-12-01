extends GutTest
## LW-148 T7 (docs/modules/economy.md, 18.11; docs/modules/app.md, A7): as INTERRUPÇÕES da fabricação PELA PONTE, no JOGO REAL do app (`CraftAppGame`; só `--headless`, sem janela). (a) AFASTAR-SE no meio cancela a sessão sozinho, pelo relato de posição: nada é gasto, nenhum item nasce e uma sessão nova conclui UMA espada. (b) SALVAR E CARREGAR nos CINCO pontos da fabricação (antes de partir,
## logo depois de partir, no meio, no minuto do fim antes de concluir e depois de concluir) com o MESMO serviço do F5 e do F9 do jogo (`GameAppNode.quick_save` e `quick_load`, o `DevQuickSave` numa pasta de teste, e o `SimulationHostNode.load_game` com os módulos refeitos pelo `GameModules.register`): depois de CADA carga o jogador é o MESMO ator, na mesma posição, com a mesma conta,
## o mesmo metal, os mesmos itens, a mesma habilidade, a mesma sessão e o mesmo relógio, e terminar a fabricação dá exatamente UMA espada, o metal descontado UMA vez e UM uso de `forging`. O jogo vivo é ESTRAGADO depois do F5 (conclui uma espada a mais) para provar que o F9 volta ao F5 e não ao mundo vivo. (e) SALVAR NO MEIO DA SESSÃO, FECHAR O JOGO e abrir outro: o relógio é o do save
## (o jogo fechado não avança o relógio) e a sessão ainda falta o que faltava. A falha de integridade (c) e a destruição recusada (d) ficam em `test_craft_integrity_bridge.gd`.

enum Point { BEFORE_START, AFTER_START, MIDDLE, AT_END, AFTER_FINISH }

## Metade da duração da espada (20 minutos).
const HALF_MINUTES: int = 10
## Quanto o jogo vivo anda depois do F5 antes de o jogo ser fechado ou recarregado.
const LIVE_EXTRA_MINUTES: int = 25

var _game: CraftAppGame


func before_each() -> void:
	_game = CraftAppGame.mount("lw148t7_interrupt")
	_game.open_player()
	assert_eq(_game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")


func after_each() -> void:
	_game.release()


## O jogador com o metal na mochila, junto da oficina.
func _ready_to_forge() -> void:
	assert_true(_game.give(CraftAppGame.QUANTITY).ok, "O estoque do mercado dá o metal.")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")


## Leva a fabricação até o ponto dado, SEM salvar. Devolve o minuto em que a sessão acaba (0 antes de partir).
func _play_to(point: Point) -> int:
	if point == Point.BEFORE_START:
		return 0
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_true(started.result.ok, started.result.message)
	match point:
		Point.MIDDLE:
			_game.wait(HALF_MINUTES)
		Point.AT_END:
			_game.advance_to(started.ends_minute)
		Point.AFTER_FINISH:
			_game.advance_to(started.ends_minute)
			var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
			assert_true(done.result.ok, done.result.message)
	return started.ends_minute


## Estraga o MUNDO VIVO depois do F5: conclui no relógio dele uma espada que o save não tem (com a sessão em curso, ou numa sessão nova com metal que o mercado dá), GASTA dinheiro (compra 1 de metal no mercado) e leva o jogador para LONGE da oficina. Depois do F9 a posição, a conta, o metal e os itens têm de ser os do F5, não os do jogo vivo.
func _spoil_the_live_world() -> void:
	if not _game.session().active:
		if _game.held() < CraftAppGame.QUANTITY:
			assert_true(_game.give(CraftAppGame.QUANTITY - _game.held()).ok)
		assert_true(_game.start().result.ok)
	_game.advance_to(_game.session().ends_minute)
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, done.result.message)
	assert_true(_game.go_market().ok, "O jogo vivo anda: o jogador vai ao mercado.")
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = _game.buy(1)
	assert_true(bought.result.ok, bought.result.message)
	_game.wait(LIVE_EXTRA_MINUTES)
	assert_true(_game.go_far().ok, "E sai para longe da oficina.")


## Depois do F9 o jogador é o do F5, por inteiro, e os livros fecham.
func _assert_restored(saved: Dictionary) -> void:
	assert_eq(_game.snapshot(), saved, "O F9 devolveu o jogador do F5: mesmo ator, mesma posição, mesma conta, mesmo metal, mesmos itens, mesma habilidade, mesma sessão e mesmo relógio.")
	var stored: BridgeReplies.SavedPlayerReply = _game.bridge().peek_saved_player()
	assert_true(stored.result.ok, stored.result.message)
	var saved_position: Vector3 = saved["position"]
	assert_eq([stored.actor_id, stored.x_m, stored.z_m], [_game.player, saved_position.x, saved_position.z], "O jogador que o corpo adotaria é o MESMO ator, na mesma posição.")
	assert_eq(_game.broken(), [] as Array[String], "Depois da carga o dinheiro, os bens e o `validate` fecham.")


## Termina a fabricação a partir do estado carregado e confere o desfecho: UMA espada, o metal descontado UMA vez, UM uso, sessão encerrada e o `GoodsForged` UMA vez (nenhum, se a conclusão já estava no save).
func _finish_from_here(point: Point, kit_ids: Array[int]) -> void:
	var forged: Array[SimEvent] = _game.listen_forged()
	if point == Point.BEFORE_START:
		var cycle: BridgePlayerCraftingReplies.FinishCraftReply = _game.run_cycle()
		assert_true(cycle.result.ok, cycle.result.message)
	elif point == Point.AFTER_FINISH:
		assert_eq(_game.finish().result.code, EconomyCodes.NO_ACTIVITY, "Já estava concluída: um segundo pedido não faz nada.")
	else:
		_game.advance_to(_game.session().ends_minute)
		var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
		assert_true(done.result.ok, done.result.message)
	_game.wait(1)
	assert_eq(_game.new_swords(kit_ids).size(), 1, "Exatamente UMA espada nova.")
	assert_eq([_game.held(), _game.forged_total()], [0, CraftAppGame.QUANTITY], "O metal foi descontado UMA vez.")
	assert_eq(_game.skill(), _game.expected_skill(1), "UM uso de `forging`.")
	assert_false(_game.session().active, "A sessão encerrou.")
	assert_eq(forged.size(), 0 if point == Point.AFTER_FINISH else 1, "O `GoodsForged` sai UMA vez no mundo carregado (o de antes do save ficou no mundo antigo).")
	assert_eq(_game.broken(), [] as Array[String])


## O hash final da MESMA jogada sem interrupção: outro jogo novo, o mesmo roteiro até o ponto e o mesmo fim, SEM F5, SEM estrago e SEM F9. O F5 e o F9 não podem deixar rastro: o mundo termina igual.
func _uninterrupted_final_hash(point: Point) -> String:
	var interrupted: CraftAppGame = _game
	_game = CraftAppGame.mount("lw148t7_straight")
	_game.open_player()
	var kit_ids: Array[int] = _game.item_ids()
	_ready_to_forge()
	_play_to(point)
	_game.settle()
	_finish_from_here(point, kit_ids)
	var final_hash: String = _game.runner().world.state_hash()
	_game.release()
	_game = interrupted
	return final_hash


## O roteiro dos cinco pontos: jogar até o ponto, F5, estragar o mundo vivo, F9, conferir o jogador e o `state_hash` e terminar (o hash final é o de uma execução sem interrupção).
func _check_point(point: Point) -> void:
	var kit_ids: Array[int] = _game.item_ids()
	_ready_to_forge()
	var ends: int = _play_to(point)
	_game.settle()
	if point == Point.AT_END:
		assert_eq([_game.minute(), _game.remaining(), _game.session().active], [ends, 0, true], "No ponto do fim o relógio está NO minuto do fim e a sessão ainda não foi concluída.")
	var saved: Dictionary = _game.snapshot()
	var hash_at_save: String = _game.runner().world.state_hash()
	var made_at_save: int = _game.new_swords(kit_ids).size()
	assert_eq(made_at_save, 1 if point == Point.AFTER_FINISH else 0)
	assert_eq(_game.session().active, point != Point.BEFORE_START and point != Point.AFTER_FINISH, "A sessão do ponto está como se esperava.")
	assert_true(_game.f5().ok, "O F5 gravou.")
	_spoil_the_live_world()
	assert_ne(_game.snapshot(), saved, "O mundo vivo mudou depois do F5.")
	var loaded: Result = _game.f9()
	assert_true(loaded.ok, loaded.message)
	assert_eq(_game.runner().world.state_hash(), hash_at_save, "O F9 devolveu o MESMO `state_hash` do F5.")
	_assert_restored(saved)
	if point == Point.AT_END:
		assert_eq([_game.minute(), _game.remaining(), _game.session().active], [ends, 0, true], "Depois do F9 ainda é o minuto do fim, com a sessão por concluir.")
	_finish_from_here(point, kit_ids)
	var final_hash: String = _game.runner().world.state_hash()
	assert_eq(final_hash, _uninterrupted_final_hash(point), "O mundo no fim é o MESMO de uma execução sem F5, sem estrago e sem F9.")


func test_moving_away_in_the_middle_cancels_the_session_by_itself_and_nothing_is_spent() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	_ready_to_forge()
	var funds: int = _game.funds()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_true(started.result.ok, started.result.message)
	_game.wait(HALF_MINUTES)
	assert_true(_game.session().active, "No meio, junto da oficina, a sessão segue.")
	assert_true(_game.go_far().ok, "O relato de posição de quem se afasta segue aceito.")
	assert_false(_game.session().active, "Ao se afastar a sessão some sozinha.")
	assert_false(_game.economy().peek_activity(_game.player).active, "E a economia também encerrou a atividade.")
	assert_eq([_game.item_ids(), _game.held(), _game.funds(), _game.forged_total(), _game.skill()], [kit_ids, CraftAppGame.QUANTITY, funds, 0, _game.expected_skill(0)], "Nada foi gasto, nenhum item nasceu e nenhum uso foi dado.")
	_game.advance_to(started.ends_minute + 5)
	assert_eq(_game.finish().result.code, EconomyCodes.NO_ACTIVITY, "Cancelada: nada a terminar, nem depois do fim.")
	assert_eq(_game.broken(), [] as Array[String])
	assert_true(_game.go_workshop().ok, "De volta à oficina.")
	var again: BridgePlayerCraftingReplies.FinishCraftReply = _game.run_cycle()
	assert_true(again.result.ok, again.result.message)
	assert_eq([_game.new_swords(kit_ids).size(), _game.held(), _game.forged_total(), _game.skill()], [1, 0, CraftAppGame.QUANTITY, _game.expected_skill(1)], "Uma sessão nova conclui UMA espada: a cancelada não deixou rastro.")
	assert_eq(_game.broken(), [] as Array[String])


func test_f5_f9_before_the_start() -> void:
	_check_point(Point.BEFORE_START)


func test_f5_f9_right_after_the_start() -> void:
	_check_point(Point.AFTER_START)


func test_f5_f9_in_the_middle_of_the_session() -> void:
	_check_point(Point.MIDDLE)


func test_f5_f9_at_the_minute_of_the_end_before_finishing() -> void:
	_check_point(Point.AT_END)


func test_f5_f9_after_finishing() -> void:
	_check_point(Point.AFTER_FINISH)


func test_saving_in_the_middle_and_reopening_the_game_does_not_advance_the_clock() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	_ready_to_forge()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_true(started.result.ok, started.result.message)
	_game.wait(HALF_MINUTES)
	_game.settle()
	var saved: Dictionary = _game.snapshot()
	var left: int = _game.remaining()
	assert_eq(left, started.ends_minute - _game.minute(), "Falta o que falta.")
	assert_gt(left, 0, "Salvou no meio: a sessão ainda não acabou.")
	assert_true(_game.f5().ok)
	_game.wait(LIVE_EXTRA_MINUTES)
	assert_gt(_game.minute(), started.ends_minute, "O jogo vivo passou do fim da sessão.")
	var reopened: Result = _game.reopen()
	assert_true(reopened.ok, reopened.message)
	assert_eq(_game.minute(), saved["minute"], "O jogo fechado não avançou o relógio: é o minuto do save, não o do jogo vivo.")
	_assert_restored_session(saved, left)
	var early: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_eq([early.result.code, early.text_key], [EconomyCodes.ACTIVITY_NOT_DONE, "craft.not_done"], "O fim não chegou: o jogo fechado não adiantou a sessão.")
	_game.wait(left - 1)
	assert_eq(_game.finish().result.code, EconomyCodes.ACTIVITY_NOT_DONE, "Falta um minuto.")
	_game.wait(1)
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([_game.new_swords(kit_ids).size(), _game.held(), _game.forged_total(), _game.skill()], [1, 0, CraftAppGame.QUANTITY, _game.expected_skill(1)], "Concluiu UMA vez, no relógio do jogo.")
	assert_eq(_game.broken(), [] as Array[String])


func _assert_restored_session(saved: Dictionary, left: int) -> void:
	_assert_restored(saved)
	var view: BridgePlayerCraftingReplies.CraftViewReply = _game.session()
	assert_eq([view.active, view.recipe_id, view.remaining_minutes], [true, CraftAppGame.RECIPE, left], "A sessão continua, com o mesmo tempo por correr.")
