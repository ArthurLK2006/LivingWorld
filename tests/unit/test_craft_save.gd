extends GutTest
## LW-148 T2b (docs/modules/economy.md, 18.11, "Conservação, save e hash"): salvar e carregar a sessão `craft` EM ANDAMENTO (a mesma sessão volta, com o relógio da simulação: jogo fechado não avança), terminar depois com 1 item e o material destruído 1 vez, e a PORTA, que é campo do módulo, sobrevive ao `on_load` (sem ela o `finish` devolveria `ECON_NO_DELIVERY`). Salvar depois do `finish` guarda o item e a sessão encerrada (sem a chave `activities`).

var _rigs: Array[CraftRig] = []


func after_each() -> void:
	for rig: CraftRig in _rigs:
		rig.release()
	_rigs.clear()


func _track(rig: CraftRig) -> CraftRig:
	_rigs.append(rig)
	return rig


func test_save_and_load_the_session_in_progress_then_finish_once() -> void:
	var rig: CraftRig = _track(CraftRig.build())
	assert_true(rig.start().result.ok)
	rig.res.runner.run_steps(10)
	var block: Dictionary = rig.module.serialize()
	var row: Dictionary = block["activities"][str(rig.player)]
	assert_eq([row["kind"], row["target_id"], row["tier_id"], row["quantity"], row["good_id"], row["item_def_id"]], ["craft", CraftRig.RECIPE, "", CraftRig.QUANTITY, CraftRig.METAL, CraftRig.ITEM])
	var reloaded: CraftRig = _track(CraftRig.build_from(block, CraftRig.START + 10, rig.player))
	assert_eq(reloaded.res.module_bytes(), rig.res.module_bytes(), "salvar e carregar: os mesmos bytes")
	var after: ActivityReplies.ActivityQuery = reloaded.module.peek_activity(reloaded.player)
	assert_eq([after.active, after.kind, after.remaining_minutes], [true, "craft", CraftRig.MINUTES - 10], "o relógio não andou com o jogo fechado")
	assert_eq(reloaded.finish().result.code, EconomyCodes.ACTIVITY_NOT_DONE)
	reloaded.res.runner.run_steps(CraftRig.MINUTES - 10)
	assert_true(reloaded.finish().result.ok)
	assert_eq([reloaded.port.items.size(), reloaded.port.uses, reloaded.held(), reloaded.forged_total()], [1, 1, CraftRig.HELD - CraftRig.QUANTITY, CraftRig.QUANTITY], "1 item, 1 uso, o material destruído 1 vez")
	assert_false(reloaded.module.serialize().has("activities"), "um save DEPOIS guarda a sessão encerrada")
	assert_eq(reloaded.finish().result.code, EconomyCodes.NO_ACTIVITY)
	assert_eq(reloaded.port.items.size(), 1)


func test_save_after_an_undone_conclusion_is_the_block_from_before_and_finishes_once() -> void:
	var rig: CraftRig = _track(CraftRig.build())
	rig.start_and_wait()
	var before: Dictionary = rig.module.serialize()
	rig.store.refuse = true
	assert_eq(rig.finish().result.code, EconomyCodes.FORGE_FAILED, "a conclusão falhou e foi desfeita")
	assert_push_error_count(1)
	var after: Dictionary = rig.module.serialize()
	assert_eq(JSON.stringify(after), JSON.stringify(before), "salvar DEPOIS da conclusão desfeita dá o MESMO bloco de antes (sessão, material e saldo)")
	var reloaded: CraftRig = _track(CraftRig.build_from(after, CraftRig.START + CraftRig.MINUTES, rig.player))
	assert_true(reloaded.finish().result.ok, "carregado, o finish conclui")
	assert_eq([reloaded.port.items.size(), reloaded.port.uses, reloaded.held(), reloaded.forged_total()], [1, 1, CraftRig.HELD - CraftRig.QUANTITY, CraftRig.QUANTITY], "1 item, 1 uso, o material destruído 1 vez")


func test_the_port_is_a_module_field_that_survives_on_load() -> void:
	var rig: CraftRig = _track(CraftRig.build())
	assert_true(rig.start().result.ok)
	var block: Dictionary = rig.module.serialize()
	rig.res.runner.run_steps(CraftRig.MINUTES)
	assert_true(rig.module.on_load(block).ok, "o load troca o estado (a sessão volta)")
	var done: ActivityReplies.CraftResult = rig.finish()
	assert_true(done.result.ok, "a porta continua ligada depois do load: %s" % done.result.message)
	assert_eq(rig.port.items.size(), 1)
