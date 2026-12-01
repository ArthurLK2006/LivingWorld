extends GutTest
## LW-148 T7 (docs/modules/economy.md, 18.11, a integridade da conclusão; docs/modules/app.md, A7): as FALHAS DA CONCLUSÃO pela ponte, no JOGO REAL do app (`CraftAppGame`; só `--headless`, sem janela). As falhas são forçadas com os invólucros da T5b1 (`CraftGame.FlakyPort`: a porta real com o `undo_deliver` recusado; `CraftRig.RefusingStore`: o estoque que recusa a destruição); nenhum código de produção muda.
## (c) A DUPLA FALHA (a destruição do material recusada E o desfazer da entrega falhando): o `request_finish_craft` PELA PONTE devolve `ECON_INTEGRITY_FAULT`, a fabricação fica bloqueada (o `request_start_craft` seguinte também), o `world.validate()` ACUSA, o F5 é RECUSADO com a frase fixa `ui.save.blocked_integrity` e NENHUM arquivo novo é escrito (o último save bom segue o principal, byte a byte), e o F9 desse save
## devolve o mundo íntegro (a falha some, a fabricação volta, o jogador é o mesmo e há no máximo o que havia antes). (d) A DESTRUIÇÃO RECUSADA com o desfazer funcionando: `ECON_FORGE_FAILED` pela ponte, nada muda, repetida 3 vezes dá o mesmo estado, e com a destruição de volta a fabricação conclui UMA vez.
## (e) O PESO NA CONCLUSÃO: parte com a mochila ainda folgada, o jogador recebe metal até a economia recusar (a capacidade de bens) e o `request_finish_craft` é recusado pelo peso (`CHARACTER_TOO_HEAVY`), com a sessão e o material intactos; aliviado o peso, a MESMA sessão conclui UMA vez.

## Mais recusas do que backups (`SaveStore.DEFAULT_BACKUP_COUNT` = 3): nenhuma pode empurrar o save bom para fora da rotação.
const REFUSALS_BEYOND_BACKUPS: int = 5
## Teto de segurança do laço que dá metal ao jogador (a economia recusa antes, pela capacidade de bens).
const MAX_EXTRA_METAL: int = 20
const FORGE_FAILED_KEY: String = "craft.forge_failed"
const PORT_CALLS_WITH_UNDO: Array[String] = ["can_deliver", "deliver", "undo_deliver"]

var _game: CraftAppGame


func before_each() -> void:
	_game = CraftAppGame.mount("lw148t7_integrity")
	_game.open_player()
	assert_eq(_game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")


func after_each() -> void:
	_game.release()


## O jogador junto da oficina, com o metal, e a sessão aberta e deixada no minuto do fim (antes de concluir).
func _session_at_the_end() -> void:
	assert_true(_game.give(CraftAppGame.QUANTITY).ok, "O estoque do mercado dá o metal.")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_true(started.result.ok, started.result.message)
	_game.advance_to(started.ends_minute)


func test_a_double_failure_blocks_the_craft_refuses_the_f5_and_the_f9_brings_the_good_world_back() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	_session_at_the_end()
	_game.settle()
	var good: Dictionary = _game.snapshot()
	assert_true(_game.f5().ok, "O último save BOM: a sessão no minuto do fim, antes de concluir.")
	var good_bytes: PackedByteArray = _game.main_file_bytes()
	var good_files: PackedStringArray = _game.saved_files()
	var port: CraftGame.FlakyPort = _game.flaky_port()
	port.fail_undo = true
	var store: CraftRig.RefusingStore = _game.arm_store()
	store.refuse = true
	var failed: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_push_error("FALHA DE INTEGRIDADE")
	assert_eq([failed.result.code, failed.text_key], [EconomyCodes.INTEGRITY_FAULT, BridgePlayerCraftingReplies.FALLBACK_KEY], "A dupla falha volta como `ECON_INTEGRITY_FAULT`, com a chave de reserva.")
	assert_eq(port.calls, PORT_CALLS_WITH_UNDO, "A porta foi chamada na ordem do contrato: pode entregar, entrega, e o desfazer (que falhou).")
	assert_false(_game.session().active, "A sessão foi encerrada: a entrega nunca se repete.")
	assert_eq([_game.new_swords(kit_ids).size(), _game.held()], [1, CraftAppGame.QUANTITY], "É a própria falha: a espada ficou na mochila e o material não foi destruído.")
	var blocked: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_eq(blocked.result.code, EconomyCodes.INTEGRITY_FAULT, "A fabricação fica BLOQUEADA: o `request_start_craft` seguinte também recusa.")
	assert_false(_game.session().active, "E nenhuma sessão abre.")
	var accused: Array[String] = _game.broken()
	assert_false(accused.is_empty(), "O `world.validate()` ACUSA a falha.")
	assert_true(" ".join(accused).contains("integrity"), "E diz que é a de integridade: %s" % [accused])
	for _attempt: int in REFUSALS_BEYOND_BACKUPS:
		assert_true(_game.press(InputActions.QUICK_SAVE), "A tecla é consumida mesmo recusada.")
		assert_push_error("falha de integridade")
		assert_eq(_game.notice(), {"key": DevQuickSave.KEY_BLOCKED_INTEGRITY, "values": {}}, "O aviso é a FRASE FIXA (`ui.save.blocked_integrity`), sem detalhe técnico.")
	var direct: Result = _game.f5()
	assert_push_error("falha de integridade")
	assert_eq(direct.code, DevQuickSave.CODE_BLOCKED_INTEGRITY, "Pelo serviço direto o F5 também é recusado, com o código da trava.")
	assert_eq(_game.saved_files(), good_files, "NENHUM arquivo novo foi escrito: nem .tmp, nem backup girado.")
	assert_eq(_game.main_file_bytes(), good_bytes, "O último save bom continua o principal, byte a byte.")
	assert_false(FileAccess.file_exists(_game.store().backup_path(DevQuickSave.DEV_SLOT, 1)), "O save bom NÃO virou .bak1.")
	assert_true(_game.press(InputActions.QUICK_LOAD), "O F9 é aceito.")
	assert_eq(_game.notice(), {"key": DevQuickSave.KEY_LOADED, "values": {}}, "O último save bom carregou.")
	assert_eq(_game.broken(), [] as Array[String], "A falha SUMIU: o mundo carregado é íntegro.")
	assert_eq(_game.snapshot(), good, "O jogador é o mesmo e há o que havia antes: nenhuma espada a mais, o material onde estava, a sessão no fim.")
	assert_eq(_game.new_swords(kit_ids).size(), 0)
	var forged: Array[SimEvent] = _game.listen_forged()
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, "A fabricação VOLTA: %s" % done.result.message)
	_game.wait(1)
	assert_eq([_game.new_swords(kit_ids).size(), _game.held(), _game.forged_total(), _game.skill(), forged.size()], [1, 0, CraftAppGame.QUANTITY, _game.expected_skill(1), 1], "Concluiu UMA espada, descontou o metal UMA vez, deu UM uso e emitiu UM `GoodsForged`.")
	assert_true(_game.give(CraftAppGame.QUANTITY).ok)
	assert_true(_game.go_workshop().ok)
	var next: BridgePlayerCraftingReplies.FinishCraftReply = _game.run_cycle()
	assert_true(next.result.ok, "E um ciclo novo também: %s" % next.result.message)
	assert_eq([_game.new_swords(kit_ids).size(), _game.skill()], [2, _game.expected_skill(2)])
	assert_eq(_game.broken(), [] as Array[String])


func test_a_refused_destruction_with_a_working_undo_changes_nothing_and_finishes_once_when_it_works_again() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	_session_at_the_end()
	var forged: Array[SimEvent] = _game.listen_forged()
	var port: CraftGame.FlakyPort = _game.flaky_port()
	var store: CraftRig.RefusingStore = _game.arm_store()
	store.refuse = true
	var before: Dictionary = _game.snapshot()
	for attempt: int in 3:
		var failed: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
		assert_push_error("foi DESFEITA")
		assert_eq([failed.result.code, failed.text_key], [EconomyCodes.FORGE_FAILED, FORGE_FAILED_KEY], "Tentativa %d: a destruição recusada volta como `ECON_FORGE_FAILED`." % attempt)
		assert_eq(_game.snapshot(), before, "Tentativa %d: nada mudou (nem o material, nem os itens, nem a habilidade, nem a sessão)." % attempt)
		assert_eq(_game.broken(), [] as Array[String], "Tentativa %d: o desfazer funcionou, o mundo segue íntegro." % attempt)
	assert_eq([port.calls.count("deliver"), port.calls.count("undo_deliver"), port.calls.count("record_use")], [3, 3, 0], "Cada tentativa entregou e desfez; nenhuma deu uso.")
	assert_true(_game.session().active, "A sessão continua para tentar de novo.")
	assert_eq([_game.forged_total(), forged.size()], [0, 0], "Nada foi destruído e nenhum `GoodsForged` saiu.")
	store.refuse = false
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, "Com a destruição de volta a fabricação conclui: %s" % done.result.message)
	assert_eq([_game.new_swords(kit_ids).size(), _game.held(), _game.forged_total(), _game.skill()], [1, 0, CraftAppGame.QUANTITY, _game.expected_skill(1)], "UMA espada, o metal descontado UMA vez e UM uso.")
	assert_eq([port.calls.count("record_use"), port.calls.count("undo_deliver")], [1, 3], "A conclusão registrou o uso uma vez e não desfez nada.")
	assert_false(_game.session().active)
	assert_eq(_game.broken(), [] as Array[String])
	assert_eq(_game.finish().result.code, EconomyCodes.NO_ACTIVITY, "Um novo pedido não faz nada.")


func test_a_bag_that_fills_up_during_the_session_refuses_the_delivery_and_keeps_everything() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	assert_true(_game.give(CraftAppGame.QUANTITY).ok)
	assert_true(_game.go_workshop().ok)
	assert_true(_game.run_cycle().result.ok, "Uma espada antes: a mochila de itens passa a pesar mais.")
	assert_true(_game.give(CraftAppGame.QUANTITY).ok)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start()
	assert_true(started.result.ok, "A sessão parte com a mochila folgada: %s" % started.result.message)
	var extra: int = 0
	while extra < MAX_EXTRA_METAL and _game.give(1).ok:
		extra += 1
	assert_gt(extra, 0, "O jogador recebeu metal durante a sessão, até a economia recusar.")
	_game.advance_to(started.ends_minute)
	var before: Dictionary = _game.snapshot()
	var refused: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_eq([refused.result.code, refused.text_key], [CharacterModule.CODE_TOO_HEAVY, "craft.too_heavy"], "Na conclusão o peso recusa a entrega.")
	assert_eq(_game.snapshot(), before, "Sessão, material e itens intactos.")
	assert_eq([_game.session().active, _game.held(), _game.forged_total()], [true, CraftAppGame.QUANTITY + extra, CraftAppGame.QUANTITY], "O material não foi gasto e nada foi destruído.")
	assert_eq(_game.broken(), [] as Array[String])
	assert_true(_game.economy().request_transfer_goods(_game.player, _game.market_id(), CraftAppGame.METAL, extra).ok, "O jogador devolve o metal que sobrava.")
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, "Aliviado o peso, a MESMA sessão conclui: %s" % done.result.message)
	assert_eq([_game.new_swords(kit_ids).size(), _game.held(), _game.forged_total(), _game.skill()], [2, 0, 2 * CraftAppGame.QUANTITY, _game.expected_skill(2)], "UMA espada a mais, o metal descontado UMA vez e UM uso.")
	assert_eq(_game.broken(), [] as Array[String])
