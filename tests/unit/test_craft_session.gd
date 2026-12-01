extends GutTest
## LW-148 T2b (docs/modules/economy.md, 18.3 e 18.11; nota canônica do contrato 4, emenda 2): o `request_finish_craft` de SETE passos com a PORTA DUPLO (chaves para falhar em cada um dos 4 métodos, inclusive devolvendo NULO) e um `GoodsStore` de teste que ACEITA o `check_destroy` e RECUSA a destruição de propósito. G1 (sucesso), G2 (falha nos passos 1 a 4: nada mudou), G3 (a destruição falha depois do `deliver`: DESFEITO), G4 (`record_use` falha: a conclusão vale), G5 (o mesmo `finish` repetido) e a FALHA DE INTEGRIDADE (a dupla falha e o `deliver` sem resultado utilizável).
## Cada `push_error` esperado é conferido (o GUT reprova o inesperado). Economia REAL pela porta do módulo (`CraftRig`); nada de `app`, ponte nem `character`.

var _rigs: Array[CraftRig] = []


func after_each() -> void:
	for rig: CraftRig in _rigs:
		rig.release()
	_rigs.clear()


func _rig(held: int = CraftRig.HELD) -> CraftRig:
	var rig: CraftRig = CraftRig.build(held)
	_rigs.append(rig)
	return rig


## O estado de antes de uma falha limpa: nada mudou (hash), o metal inteiro, nenhuma instância, nenhum uso, a sessão FICA e não há falha de integridade.
func _assert_untouched(rig: CraftRig, before: String, label: String) -> void:
	assert_eq(rig.world_hash(), before, "%s: o mundo não mudou" % label)
	assert_eq(rig.held(), CraftRig.HELD, "%s: o metal está inteiro" % label)
	assert_true(rig.port.items.is_empty(), "%s: nenhuma instância" % label)
	assert_eq(rig.port.uses, 0, "%s: nenhum uso" % label)
	assert_true(rig.module.peek_activity(rig.player).active, "%s: a sessão fica" % label)
	assert_true(rig.module.peek_integrity_fault().is_empty(), "%s: sem falha de integridade" % label)


func test_success_g1_exactly_one_item_one_destruction_one_use_one_event_in_order() -> void:
	var rig: CraftRig = _rig()
	var seen: Array[SimEvent] = rig.listen_forged()
	rig.start_and_wait()
	var done: ActivityReplies.CraftResult = rig.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.recipe_id, done.good_id, done.quantity, done.item_def_id], [CraftRig.RECIPE, CraftRig.METAL, CraftRig.QUANTITY, CraftRig.ITEM])
	assert_eq(rig.port.calls, ["can_deliver", "deliver", "destroy", "record_use"], "a ORDEM dos passos: o ponto de confirmação é a destruição, o uso só depois")
	assert_eq(rig.port.items.size(), 1, "exatamente 1 instância")
	assert_eq(rig.port.uses, 1, "1 uso")
	assert_eq(rig.port.weights, [(CraftRig.HELD - CraftRig.QUANTITY) * rig.state().goods.weight_per_unit(CraftRig.METAL)], "o can_deliver recebe o peso DEPOIS de descontar o material")
	assert_eq(rig.held(), CraftRig.HELD - CraftRig.QUANTITY)
	assert_eq(rig.forged_total(), CraftRig.QUANTITY, "a quantity destruída 1 vez, motivo forged")
	assert_false(rig.module.peek_activity(rig.player).active, "sessão encerrada")
	assert_true(rig.module.peek_integrity_fault().is_empty())
	assert_true(rig.module.debug_summary()["goods_conserved"] and rig.module.debug_summary()["money_conserved"], "a conservação fecha")
	rig.res.runner.run_steps(1)
	assert_eq(seen.size(), 1, "GoodsForged 1 vez")
	assert_eq(CraftRig.forged_fields(seen[0]), [rig.player, CraftRig.METAL, CraftRig.QUANTITY, CraftRig.ITEM])
	assert_eq(rig.finish().result.code, EconomyCodes.NO_ACTIVITY, "o segundo finish")
	assert_eq(rig.port.items.size(), 1, "nenhuma entrega dupla")


func test_failures_in_steps_1_to_4_change_nothing_and_keep_the_session_g2() -> void:
	var rig: CraftRig = _rig()
	assert_eq(rig.finish().result.code, EconomyCodes.NO_ACTIVITY, "sem sessão")
	assert_true(rig.start().result.ok)
	assert_eq(rig.finish().result.code, EconomyCodes.ACTIVITY_NOT_DONE, "antes do fim")
	rig.res.runner.run_steps(CraftRig.MINUTES)
	rig.arm()
	var before: String = rig.world_hash()
	assert_true(rig.port.calls.is_empty(), "os passos 1 a 3 recusados antes da porta")
	rig.module.set_forge_delivery_port(null)
	assert_eq(rig.finish().result.code, EconomyCodes.NO_DELIVERY, "(2) porta ausente: falha fechada")
	_assert_untouched(rig, before, "porta ausente")
	rig.module.set_forge_delivery_port(rig.port)
	rig.port.modes["can_deliver"] = CraftRig.MODE_FAIL
	assert_eq(rig.finish().result.code, CraftRig.REFUSED, "(3) o can_deliver que recusa: a falha dele, repassada")
	assert_eq(rig.port.calls, ["can_deliver"])
	_assert_untouched(rig, before, "can_deliver recusa")
	rig.port.modes["can_deliver"] = CraftRig.MODE_NULL
	assert_eq(rig.finish().result.code, EconomyCodes.NO_DELIVERY, "(3) can_deliver NULO: falha limpa montada pela economia")
	assert_push_error("can_deliver da porta devolveu nulo")
	_assert_untouched(rig, before, "can_deliver nulo")
	rig.port.modes["can_deliver"] = CraftRig.MODE_OK
	rig.port.modes["deliver"] = CraftRig.MODE_FAIL
	rig.port.calls.clear()
	assert_eq(rig.finish().result.code, CraftRig.REFUSED, "(4) o deliver que falha (limpo): a falha dele")
	assert_eq(rig.port.calls, ["can_deliver", "deliver"], "nada foi destruído nem desfeito")
	assert_push_error("o deliver da porta falhou")
	_assert_untouched(rig, before, "deliver falha")
	rig.port.modes.clear()
	assert_true(rig.state().goods.destroy(rig.player, CraftRig.METAL, CraftRig.HELD, GoodsStore.REASON_CONSUMED).ok)
	rig.port.calls.clear()
	var gone: ActivityReplies.CraftResult = rig.finish()
	assert_eq(gone.result.code, EconomyCodes.INSUFFICIENT_GOODS, "(1) o bem sumiu no meio da sessão")
	assert_true(rig.port.calls.is_empty(), "nada chegou à porta")
	assert_true(rig.module.peek_activity(rig.player).active, "a sessão fica")


func test_deliver_without_a_usable_result_is_an_integrity_fault_and_the_material_stays() -> void:
	for mode: String in [CraftRig.MODE_NULL, CraftRig.MODE_NO_ID]:
		var rig: CraftRig = _rig()
		rig.start_and_wait()
		rig.port.modes["deliver"] = mode
		var done: ActivityReplies.CraftResult = rig.finish()
		assert_eq(done.result.code, EconomyCodes.INTEGRITY_FAULT, "deliver '%s': a economia não sabe se algo foi criado" % mode)
		assert_push_error("FALHA DE INTEGRIDADE")
		assert_false(rig.module.peek_activity(rig.player).active, "a sessão é encerrada")
		assert_false(rig.module.peek_integrity_fault().is_empty())
		assert_eq(rig.port.calls, ["can_deliver", "deliver"], "nada foi destruído nem desfeito (sem item_id para desfazer)")
		assert_eq(rig.held(), CraftRig.HELD, "o material não foi destruído")
		assert_eq(rig.start().result.code, EconomyCodes.INTEGRITY_FAULT, "a fabricação fica bloqueada")


func test_destruction_failure_after_deliver_is_undone_g3_and_the_same_finish_repeats_g5() -> void:
	var rig: CraftRig = _rig()
	var seen: Array[SimEvent] = rig.listen_forged()
	rig.start_and_wait()
	rig.store.refuse = true
	var before: String = rig.world_hash()
	var failed: ActivityReplies.CraftResult = rig.finish()
	assert_eq(failed.result.code, EconomyCodes.FORGE_FAILED, "a conclusão falhou e foi DESFEITA")
	assert_eq(rig.port.calls, ["can_deliver", "deliver", "destroy", "undo_deliver"])
	assert_eq(rig.port.undone_ids, rig.port.delivered_ids, "o undo_deliver recebe o MESMO item_id que o deliver devolveu, UMA vez")
	assert_eq(rig.port.undone_ids.size(), 1)
	_assert_untouched(rig, before, "conclusão desfeita")
	assert_eq(rig.forged_total(), 0, "nada foi destruído")
	for attempt: int in range(3):
		assert_eq(rig.finish().result.code, EconomyCodes.FORGE_FAILED, "tentativa %d" % attempt)
		_assert_untouched(rig, before, "repetição %d" % attempt)
	assert_eq(rig.port.undone_ids, rig.port.delivered_ids, "cada deliver desfeito pelo próprio item_id")
	assert_eq(rig.port.undone_ids.size(), 4)
	assert_push_error_count(4)
	rig.res.runner.run_steps(1)
	assert_true(seen.is_empty(), "o GoodsForged não sai na conclusão desfeita")
	rig.store.refuse = false
	assert_true(rig.finish().result.ok, "desligada a falha, a conclusão vale")
	assert_eq(rig.port.items.size(), 1, "1 item")
	assert_eq(rig.port.uses, 1, "1 uso")
	assert_eq(rig.held(), CraftRig.HELD - CraftRig.QUANTITY, "material consumido 1 vez")
	assert_eq(rig.forged_total(), CraftRig.QUANTITY)
	assert_false(rig.module.peek_activity(rig.player).active)
	rig.res.runner.run_steps(1)
	assert_eq(seen.size(), 1)
	assert_eq(rig.finish().result.code, EconomyCodes.NO_ACTIVITY)


func test_a_null_destruction_after_deliver_is_a_failed_destruction_and_is_undone_not_a_second_item() -> void:
	var rig: CraftRig = _rig()
	var seen: Array[SimEvent] = rig.listen_forged()
	rig.start_and_wait()
	rig.store.return_null = true
	var before: String = rig.world_hash()
	assert_eq(rig.finish().result.code, EconomyCodes.FORGE_FAILED, "o estoque devolveu NULO: a destruição FALHOU e a criação foi DESFEITA")
	assert_eq(rig.port.calls, ["can_deliver", "deliver", "destroy", "undo_deliver"])
	assert_eq(rig.port.undone_ids, rig.port.delivered_ids, "o undo_deliver recebe o MESMO item_id que o deliver devolveu")
	_assert_untouched(rig, before, "destruição nula")
	for attempt: int in range(2):
		assert_eq(rig.finish().result.code, EconomyCodes.FORGE_FAILED, "tentativa %d: outra falha, NUNCA um segundo item" % attempt)
		_assert_untouched(rig, before, "repetição %d" % attempt)
	assert_eq(rig.port.undone_ids.size(), 3, "cada deliver foi desfeito pelo próprio item_id")
	assert_push_error_count(3)
	rig.store.return_null = false
	assert_true(rig.finish().result.ok, "desligada a falha, a conclusão vale")
	assert_eq([rig.port.items.size(), rig.port.uses, rig.held(), rig.forged_total()], [1, 1, CraftRig.HELD - CraftRig.QUANTITY, CraftRig.QUANTITY], "1 item, 1 uso, o material destruído 1 vez")
	rig.res.runner.run_steps(1)
	assert_eq(seen.size(), 1, "o GoodsForged sai uma vez, só na conclusão que valeu")


func test_a_null_destruction_and_a_failing_undo_is_an_integrity_fault() -> void:
	var rig: CraftRig = _rig()
	rig.start_and_wait()
	rig.store.return_null = true
	rig.port.modes["undo_deliver"] = CraftRig.MODE_FAIL
	assert_eq(rig.finish().result.code, EconomyCodes.INTEGRITY_FAULT, "a dupla falha (destruição nula e undo que falha): ECON_INTEGRITY_FAULT")
	assert_push_error("FALHA DE INTEGRIDADE")
	assert_false(rig.module.peek_activity(rig.player).active, "a sessão é encerrada")
	assert_false(rig.module.peek_integrity_fault().is_empty(), "a falha fica registrada")
	assert_eq(rig.port.items.size(), 1, "no máximo 1 instância sobra")
	assert_eq(rig.held(), CraftRig.HELD, "o material não foi consumido")
	assert_eq(rig.start().result.code, EconomyCodes.INTEGRITY_FAULT, "a fabricação fica bloqueada")


func test_double_failure_ends_the_session_registers_the_integrity_fault_and_blocks_fabrication() -> void:
	for undo_mode: String in [CraftRig.MODE_FAIL, CraftRig.MODE_NULL]:
		var rig: CraftRig = _rig()
		var seen: Array[SimEvent] = rig.listen_forged()
		rig.start_and_wait()
		rig.store.refuse = true
		rig.port.modes["undo_deliver"] = undo_mode
		var done: ActivityReplies.CraftResult = rig.finish()
		assert_eq(done.result.code, EconomyCodes.INTEGRITY_FAULT, "a dupla falha (undo '%s'): ECON_INTEGRITY_FAULT e NÃO ECON_FORGE_FAILED" % undo_mode)
		assert_push_error("FALHA DE INTEGRIDADE")
		assert_false(rig.module.peek_activity(rig.player).active, "a sessão é encerrada (sem laço de duplicação)")
		var fault: String = rig.module.peek_integrity_fault()
		assert_false(fault.is_empty(), "a falha fica registrada")
		assert_true(fault.contains(str(rig.port.delivered_ids[0])) and fault.contains(CraftRig.METAL), "com o item_id e o bem: %s" % fault)
		assert_eq(rig.port.items.size(), 1, "no máximo 1 instância sobra")
		assert_eq(rig.held(), CraftRig.HELD, "o material não foi consumido")
		var frozen: String = rig.world_hash()
		var calls_before: int = rig.port.calls.size()
		assert_eq(rig.start().result.code, EconomyCodes.INTEGRITY_FAULT, "o start recusa")
		assert_eq(rig.finish().result.code, EconomyCodes.INTEGRITY_FAULT, "o finish recusa com a falha (e não NO_ACTIVITY)")
		assert_eq(rig.world_hash(), frozen, "sem mudar nada")
		assert_eq(rig.port.calls.size(), calls_before, "sem segunda criação: a porta nem é chamada")
		var problems: Array[String] = rig.module.validate()
		assert_true(not problems.is_empty() and problems[0].begins_with("[integrity]"), "o validate() acusa: %s" % str(problems))
		assert_eq(rig.module.debug_summary()["integrity_fault"], fault, "o debug_summary mostra a falha")
		assert_false(JSON.stringify(rig.module.serialize()).contains("integrity"), "o serialize NÃO contém a falha")
		var twin: CraftRig = _rig()
		twin.start_and_wait()
		assert_true(twin.module.request_cancel_activity(twin.player).ok)
		assert_eq(rig.res.module_bytes(), twin.res.module_bytes(), "o save é o do estado sem a sessão: a falha não vai para o disco")
		rig.res.runner.run_steps(1)
		assert_true(seen.is_empty(), "sem GoodsForged")
		assert_true(rig.module.on_load(rig.module.serialize()).ok)
		assert_true(rig.module.peek_integrity_fault().is_empty(), "uma carga limpa apaga a falha")
		assert_true(rig.module.validate().is_empty())
		assert_true(rig.start().result.ok, "e a fabricação volta")


func test_record_use_failure_keeps_the_item_and_the_consumption_without_proficiency_g4() -> void:
	for mode: String in [CraftRig.MODE_FAIL, CraftRig.MODE_NULL]:
		var rig: CraftRig = _rig()
		var seen: Array[SimEvent] = rig.listen_forged()
		rig.start_and_wait()
		rig.port.modes["record_use"] = mode
		var done: ActivityReplies.CraftResult = rig.finish()
		assert_true(done.result.ok, "record_use '%s': a conclusão VALE" % mode)
		assert_push_error("o record_use da porta falhou")
		assert_eq(rig.port.items.size(), 1, "o item fica")
		assert_eq(rig.held(), CraftRig.HELD - CraftRig.QUANTITY, "o consumo fica")
		assert_eq(rig.port.uses, 0, "sem proficiência")
		assert_false(rig.module.peek_activity(rig.player).active, "sessão encerrada")
		assert_true(rig.module.peek_integrity_fault().is_empty())
		assert_eq(rig.port.calls, ["can_deliver", "deliver", "destroy", "record_use"], "nenhum desfazer")
		rig.res.runner.run_steps(1)
		assert_eq(seen.size(), 1, "o GoodsForged sai (a conclusão valeu)")


func test_cancel_moves_no_goods_and_the_session_runs_on_the_simulation_clock() -> void:
	var rig: CraftRig = _rig()
	assert_true(rig.start().result.ok)
	assert_eq(rig.module.peek_activity(rig.player).remaining_minutes, CraftRig.MINUTES, "o relógio da simulação: sem passos, a sessão não anda (pausa congela)")
	rig.res.runner.run_steps(10)
	var progress: ActivityReplies.ActivityQuery = rig.module.peek_activity(rig.player)
	assert_eq([progress.kind, progress.target_id, progress.quantity, progress.tier_id, progress.remaining_minutes], ["craft", CraftRig.RECIPE, CraftRig.QUANTITY, "", CraftRig.MINUTES - 10], "o peek_activity serve à craft")
	assert_true(rig.module.request_cancel_activity(rig.player).ok)
	assert_false(rig.module.peek_activity(rig.player).active)
	assert_eq(rig.held(), CraftRig.HELD, "cancelar não move bem")
	assert_eq(rig.forged_total(), 0)
	assert_true(rig.port.calls.is_empty(), "nem chama a porta")
	assert_true(rig.start().result.ok, "e dá para fabricar de novo")
