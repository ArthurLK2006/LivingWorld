extends GutTest
## E3-1 / S2b (contrato 18.14, R15 a R17; docs/modules/economy.md, 18.11): a sessão `craft` do jogador com SAÍDA EM BEM no módulo REAL da economia, pela porta duplo (`CraftGoodsRig`). Não há receita de bem nos dados reais: o rig injeta `ore` em `forgeable_goods` e a sessão parte com `output_good_id` e `output_quantity` (a receita é só um texto opaco para a economia).
## Prova: a entrada some (`forged`) e a saída nasce (`produced`) numa conclusão só, sem item e sem mexer em dinheiro; o razão de bens e o do dinheiro fecham e o `validate()` do módulo sai vazio; a partida recusa a forma errada da receita sem escrever; a conclusão confere ANTES de escrever (porta, entrada, capacidade dos bens) e, se recusar, nada muda e a sessão fica; a falha do registro do uso não desfaz a conclusão; a falha da criação depois da destruição é falha de integridade; cancelar não move bem; e a fabricação de ITEM de sempre segue igual (caso de controle).
## Cada `push_error` esperado é conferido (o GUT reprova o inesperado).

const ORE: String = CraftGoodsRig.ORE
const METAL: String = CraftGoodsRig.METAL
const WOOL: String = CraftGoodsRig.WOOL
const RECIPE: String = CraftGoodsRig.RECIPE
const QUANTITY: int = CraftGoodsRig.QUANTITY
const OUTPUT_QUANTITY: int = CraftGoodsRig.OUTPUT_QUANTITY
const MINUTES: int = CraftGoodsRig.MINUTES
const HELD: int = CraftGoodsRig.HELD
const SWORD: String = "item_test_sword"
const CHECK: String = "can_record_recipe_use"
const RECORD: String = "record_recipe_use"

var _rig: CraftGoodsRig


func before_each() -> void:
	_rig = CraftGoodsRig.build()


func after_each() -> void:
	_rig.release()


## Troca o jogo montado por outro com `held_ore` de minério (solta o anterior).
func _rebuild(held_ore: int) -> void:
	_rig.release()
	_rig = CraftGoodsRig.build(held_ore)


## Recusou sem escrever nada: o save da economia e o hash do mundo ficam como `before` e `hash_before`.
func _assert_unchanged(before: Dictionary, hash_before: String, label: String) -> void:
	assert_eq(_rig.module.serialize(), before, "%s: o save da economia fica igual." % label)
	assert_eq(_rig.world_hash(), hash_before, "%s: o hash do mundo fica igual." % label)


# ---------------------------------------------------------------- o caminho feliz

func test_the_goods_session_turns_the_input_into_the_output_and_every_book_closes() -> void:
	var funds_before: int = _rig.module.peek_balance(_rig.player).balance
	var forged: Array[SimEvent] = _rig.listen_forged()
	var weight_before: int = _rig.state().goods.weight_of(_rig.player)
	var weight_after: int = weight_before - QUANTITY * _rig.state().goods.weight_per_unit(ORE) + OUTPUT_QUANTITY * _rig.state().goods.weight_per_unit(METAL)
	assert_eq([weight_before, weight_after], [36, 29], "As contas à mão: 6 de minério x 6, e depois 4 x 6 + 1 de metal x 5.")
	var started: ActivityReplies.ActivityResult = _rig.start()
	assert_true(started.result.ok, started.result.message)
	assert_eq(started.ends_minute, CraftGoodsRig.START + MINUTES, "Termina a duração depois da partida.")
	var session: ActivityReplies.ActivityQuery = _rig.session()
	assert_eq([session.active, session.kind, session.target_id, session.quantity, session.output_good_id, session.output_quantity], [true, "craft", RECIPE, QUANTITY, METAL, OUTPUT_QUANTITY], "A sessão guarda a receita, a entrada e a saída em bem.")
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD, 0], "Partir não move bem nenhum.")
	_rig.res.runner.run_steps(MINUTES)
	assert_eq(forged.size(), 0, "Nenhum `GoodsForged` antes de concluir.")
	var done: ActivityReplies.CraftResult = _rig.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.recipe_id, done.good_id, done.quantity, done.item_def_id, done.output_good_id, done.output_quantity], [RECIPE, ORE, QUANTITY, "", METAL, OUTPUT_QUANTITY], "A resposta traz a entrada destruída e a saída criada, sem item.")
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD - QUANTITY, OUTPUT_QUANTITY], "A entrada desceu e a saída entrou na mochila.")
	assert_eq(_rig.ledger_total("destroyed", ORE, "forged"), QUANTITY, "O razão de bens registra a entrada como destruída com o motivo `forged`.")
	assert_eq(_rig.ledger_total("created", METAL, "produced"), OUTPUT_QUANTITY, "E a saída como criada com o motivo `produced`.")
	assert_eq(_rig.port.calls, [CHECK, RECORD] as Array[String], "A porta: conferir antes, registrar o uso depois, e nenhum método do item.")
	assert_eq(_rig.port.weights, [weight_after] as Array[int], "A economia calculou o peso DEPOIS da conclusão, já com a saída.")
	assert_eq(_rig.port.recipes, [RECIPE, RECIPE] as Array[String], "Os dois métodos recebem a receita da sessão.")
	assert_false(_rig.session().active, "A sessão encerrou.")
	assert_eq(_rig.module.peek_balance(_rig.player).balance, funds_before, "Fabricar não move dinheiro.")
	assert_true(_rig.conserved(), "O dinheiro e os bens fecham.")
	assert_eq(_rig.module.validate(), [] as Array[String], "O `validate()` do módulo sai vazio.")
	_rig.res.runner.run_steps(1)
	assert_eq(forged.size(), 1, "O `GoodsForged` saiu UMA vez.")
	assert_eq(CraftRig.forged_fields(forged[0]), [_rig.player, ORE, QUANTITY, ""], "Com o `item_def_id` vazio: a saída é em bem.")
	assert_eq(_rig.finish().result.code, EconomyCodes.NO_ACTIVITY, "Um segundo pedido não faz nada.")
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD - QUANTITY, OUTPUT_QUANTITY], "E nada mais se moveu.")
	assert_true(_rig.conserved(), "Os livros seguem fechados.")


# ---------------------------------------------------------------- a partida

func test_the_start_needs_exactly_one_of_item_and_good_and_refuses_without_writing() -> void:
	var before: Dictionary = _rig.module.serialize()
	var hash_before: String = _rig.world_hash()
	var cases: Array = [
		["nem item nem bem de saída", _rig.start("", 0), EconomyCodes.DATA_INVALID],
		["item e bem de saída juntos", _rig.start(METAL, 1, QUANTITY, SWORD), EconomyCodes.DATA_INVALID],
		["quantidade de saída sem bem de saída nem item", _rig.start("", 3), EconomyCodes.DATA_INVALID],
		["item com quantidade de saída", _rig.start("", 3, QUANTITY, SWORD), EconomyCodes.DATA_INVALID],
		["receita sem id, com bem de saída", _rig.start(METAL, 1, QUANTITY, "", ORE, ""), EconomyCodes.DATA_INVALID],
		["bem de saída desconhecido", _rig.start("unobtainium", 1), EconomyCodes.UNKNOWN_GOOD],
		["quantidade de saída 0", _rig.start(METAL, 0), EconomyCodes.BAD_QUANTITY],
		["quantidade de saída negativa", _rig.start(METAL, -2), EconomyCodes.BAD_QUANTITY],
		["saída igual à entrada", _rig.start(ORE, 1), EconomyCodes.DATA_INVALID],
		["entrada que não é forjável", _rig.start(METAL, 1, QUANTITY, "", WOOL), EconomyCodes.NOT_FORGEABLE],
		["entrada em falta na partida", _rig.start(METAL, 1, HELD + 1), EconomyCodes.INSUFFICIENT_GOODS],
	]
	for entry: Array in cases:
		var refused: ActivityReplies.ActivityResult = entry[1]
		assert_eq(refused.result.code, entry[2], str(entry[0]))
		assert_eq(refused.ends_minute, 0, "%s: sem minuto de fim." % str(entry[0]))
		_assert_unchanged(before, hash_before, str(entry[0]))
	assert_false(_rig.session().active, "Nenhuma recusa abriu sessão.")
	assert_true(_rig.start().result.ok, "Controle: a forma certa parte.")
	assert_eq(_rig.start().result.code, EconomyCodes.ACTIVITY_BUSY, "Uma atividade por vez também na receita de bem.")
	assert_eq(_rig.session().output_good_id, METAL, "A sessão em curso é a primeira.")


# ---------------------------------------------------------------- a conclusão confere antes de escrever

func test_a_full_bag_refuses_the_finish_and_keeps_the_session_until_there_is_room() -> void:
	## 10 de minério pesam 60, a capacidade do jogador; 1 de minério (6) vira 3 de metal (15): depois a mochila pesaria 60 - 6 + 15 = 69.
	_rebuild(10)
	var forged: Array[SimEvent] = _rig.listen_forged()
	assert_true(_rig.start(METAL, 3, 1).result.ok, "A partida não confere o espaço: só a conclusão.")
	_rig.res.runner.run_steps(MINUTES)
	var before: Dictionary = _rig.module.serialize()
	var hash_before: String = _rig.world_hash()
	var refused: ActivityReplies.CraftResult = _rig.finish()
	assert_eq(refused.result.code, EconomyCodes.CAPACITY_EXCEEDED, refused.result.message)
	assert_string_contains(refused.result.message, "69", "A mensagem diz o peso que passaria.")
	assert_string_contains(refused.result.message, "60", "E a capacidade.")
	assert_eq([refused.recipe_id, refused.good_id, refused.quantity, refused.output_good_id, refused.output_quantity], ["", "", 0, "", 0], "Na recusa a resposta vem vazia.")
	_assert_unchanged(before, hash_before, "mochila cheia")
	assert_true(_rig.session().active, "A sessão fica.")
	assert_eq(_rig.port.calls, [CHECK] as Array[String], "A porta conferiu e o uso nunca foi registrado.")
	assert_eq(_rig.finish().result.code, EconomyCodes.CAPACITY_EXCEEDED, "Repetir dá a mesma recusa.")
	_assert_unchanged(before, hash_before, "mochila cheia, de novo")
	_rig.res.runner.run_steps(1)
	assert_eq(forged.size(), 0, "As recusas não publicam `GoodsForged`.")
	## Libera espaço: gasta 3 de minério (18 de peso); a conclusão passa a pesar 42 - 6 + 15 = 51.
	assert_true(_rig.state().goods.destroy(_rig.player, ORE, 3, GoodsStore.REASON_CONSUMED).ok, "O jogador libera espaço.")
	var done: ActivityReplies.CraftResult = _rig.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [10 - 3 - 1, 3], "Concluiu com o espaço liberado.")
	assert_eq(_rig.port.weights, [69, 69, 51] as Array[int], "A porta viu o peso de cada tentativa.")
	assert_eq(_rig.port.calls, [CHECK, CHECK, CHECK, RECORD] as Array[String], "O registro do uso só veio na conclusão que valeu.")
	assert_true(_rig.conserved(), "Os livros fecham.")
	_rig.res.runner.run_steps(1)
	assert_eq(forged.size(), 1, "Só a conclusão que valeu publicou o `GoodsForged`.")


func test_the_exact_capacity_still_fits_and_one_unit_more_does_not() -> void:
	## 9 de minério (54) e 1 de minério vira 2 de metal (10): depois a mochila pesa 54 - 6 + 10 = 58, mais a lã (peso 1 cada).
	_rebuild(9)
	_rig.give(WOOL, 2)
	_rig.start_and_wait(METAL, 2, 1)
	var exact: ActivityReplies.CraftResult = _rig.finish()
	assert_true(exact.result.ok, "Com 2 de lã a conclusão pesa 60, o limite exato: cabe. %s" % exact.result.message)
	assert_eq(_rig.port.weights, [60] as Array[int])
	_rebuild(9)
	_rig.give(WOOL, 3)
	_rig.start_and_wait(METAL, 2, 1)
	var before: Dictionary = _rig.module.serialize()
	var hash_before: String = _rig.world_hash()
	var over: ActivityReplies.CraftResult = _rig.finish()
	assert_eq(over.result.code, EconomyCodes.CAPACITY_EXCEEDED, "Com 3 de lã a conclusão pesaria 61: não cabe.")
	assert_eq(_rig.port.weights, [61] as Array[int])
	_assert_unchanged(before, hash_before, "um a mais")


func test_the_finish_refuses_before_the_time_and_when_the_input_is_gone_and_changes_nothing() -> void:
	_rebuild(2)
	var forged: Array[SimEvent] = _rig.listen_forged()
	assert_true(_rig.start().result.ok)
	var before: Dictionary = _rig.module.serialize()
	var hash_before: String = _rig.world_hash()
	assert_eq(_rig.finish().result.code, EconomyCodes.ACTIVITY_NOT_DONE, "Antes do relógio chegar.")
	_assert_unchanged(before, hash_before, "antes da hora")
	_rig.res.runner.run_steps(MINUTES)
	assert_true(_rig.state().goods.destroy(_rig.player, ORE, 1, GoodsStore.REASON_CONSUMED).ok, "O jogador perde 1 de minério no meio da sessão.")
	before = _rig.module.serialize()
	hash_before = _rig.world_hash()
	var refused: ActivityReplies.CraftResult = _rig.finish()
	assert_eq(refused.result.code, EconomyCodes.INSUFFICIENT_GOODS, refused.result.message)
	_assert_unchanged(before, hash_before, "entrada insuficiente")
	assert_true(_rig.session().active, "A sessão fica.")
	assert_eq(_rig.port.calls, [] as Array[String], "A porta nem foi consultada: a conferência da entrada vem antes.")
	_rig.res.runner.run_steps(1)
	assert_eq(forged.size(), 0, "As recusas não publicam `GoodsForged`.")
	assert_true(_rig.state().goods.create(_rig.player, ORE, 1, GoodsStore.REASON_GAME_START).ok, "O jogador recupera o minério.")
	assert_true(_rig.finish().result.ok, "Com a entrada de volta a mesma sessão conclui.")
	_rig.res.runner.run_steps(1)
	assert_eq(forged.size(), 1, "Só a conclusão que valeu publicou o `GoodsForged`.")


func test_the_refusals_of_the_check_are_passed_on_and_change_nothing() -> void:
	var forged: Array[SimEvent] = _rig.listen_forged()
	_rig.start_and_wait()
	var before: Dictionary = _rig.module.serialize()
	var hash_before: String = _rig.world_hash()
	_rig.port.modes[CHECK] = CraftGoodsRig.MODE_FAIL
	var refused: ActivityReplies.CraftResult = _rig.finish()
	assert_eq(refused.result.code, CraftGoodsRig.REFUSED, "A recusa do `character` volta como veio.")
	_assert_unchanged(before, hash_before, "recusa da porta")
	assert_true(_rig.session().active, "A sessão fica.")
	assert_eq(_rig.port.calls, [CHECK] as Array[String], "Nenhum outro método foi chamado depois da recusa.")
	_rig.port.modes[CHECK] = CraftGoodsRig.MODE_NULL
	var silent: ActivityReplies.CraftResult = _rig.finish()
	assert_eq(silent.result.code, EconomyCodes.NO_DELIVERY, "Resposta nula da porta conta como falha do método.")
	assert_push_error("can_record_recipe_use da porta devolveu nulo")
	_assert_unchanged(before, hash_before, "porta nula")
	_rig.module.set_forge_delivery_port(null)
	assert_eq(_rig.finish().result.code, EconomyCodes.NO_DELIVERY, "Sem porta ligada a conclusão recusa.")
	_assert_unchanged(before, hash_before, "sem porta")
	_rig.res.runner.run_steps(1)
	assert_eq(forged.size(), 0, "As recusas não publicam `GoodsForged`.")
	_rig.module.set_forge_delivery_port(_rig.port)
	_rig.port.modes.erase(CHECK)
	assert_true(_rig.finish().result.ok, "Com a porta de volta a mesma sessão conclui.")
	_rig.res.runner.run_steps(1)
	assert_eq(forged.size(), 1, "Só a conclusão que valeu publicou o `GoodsForged`.")


func test_a_failed_destruction_changes_nothing_and_creates_no_output() -> void:
	for mode: String in [CraftGoodsRig.MODE_FAIL, CraftGoodsRig.MODE_NULL]:
		_rebuild(HELD)
		var forged: Array[SimEvent] = _rig.listen_forged()
		_rig.start_and_wait()
		var armed: CraftRig.RefusingStore = _rig.refusing_destroy_store()
		armed.refuse = mode == CraftGoodsRig.MODE_FAIL
		armed.return_null = mode == CraftGoodsRig.MODE_NULL
		var before: Dictionary = _rig.module.serialize()
		var hash_before: String = _rig.world_hash()
		var failed: ActivityReplies.CraftResult = _rig.finish()
		assert_eq(failed.result.code, EconomyCodes.FORGE_FAILED, "%s: %s" % [mode, failed.result.message])
		assert_push_error("a destruição de")
		_assert_unchanged(before, hash_before, mode)
		assert_true(_rig.session().active, "%s: a sessão fica." % mode)
		assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD, 0], "%s: a saída não foi criada." % mode)
		assert_eq(_rig.port.calls, [CHECK] as Array[String], "%s: o uso nunca foi registrado." % mode)
		_rig.res.runner.run_steps(1)
		assert_eq(forged.size(), 0, "%s: a recusa não publica `GoodsForged`." % mode)
		armed.refuse = false
		armed.return_null = false
		assert_true(_rig.finish().result.ok, "%s: sem a falha a mesma sessão conclui." % mode)
		_rig.res.runner.run_steps(1)
		assert_eq(forged.size(), 1, "%s: só a conclusão que valeu publicou o `GoodsForged`." % mode)


# ---------------------------------------------------------------- depois da destruição

func test_a_failed_use_record_keeps_the_conclusion() -> void:
	_rig.start_and_wait()
	_rig.port.modes[RECORD] = CraftGoodsRig.MODE_FAIL
	var done: ActivityReplies.CraftResult = _rig.finish()
	assert_true(done.result.ok, "A conclusão vale, sem a proficiência. %s" % done.result.message)
	assert_push_error("record_recipe_use da porta falhou")
	assert_eq([done.good_id, done.quantity, done.output_good_id, done.output_quantity], [ORE, QUANTITY, METAL, OUTPUT_QUANTITY])
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD - QUANTITY, OUTPUT_QUANTITY], "Entrada gasta e saída criada.")
	assert_false(_rig.session().active, "A sessão encerrou.")
	assert_eq([_rig.port.calls, _rig.port.uses], [[CHECK, RECORD] as Array[String], 0], "O registro foi tentado e falhou.")
	assert_true(_rig.conserved())
	_rig.port.modes[RECORD] = CraftGoodsRig.MODE_NULL
	_rig.start_and_wait()
	assert_true(_rig.finish().result.ok, "Resposta nula do registro também não desfaz a conclusão.")
	assert_push_error("record_recipe_use da porta falhou")
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD - 2 * QUANTITY, 2 * OUTPUT_QUANTITY], "A segunda conclusão também valeu.")
	assert_true(_rig.conserved())


func test_a_failed_creation_after_the_destruction_is_an_integrity_fault() -> void:
	for mode: String in [CraftGoodsRig.MODE_FAIL, CraftGoodsRig.MODE_NULL]:
		_rebuild(HELD)
		var forged: Array[SimEvent] = _rig.listen_forged()
		_rig.start_and_wait()
		var armed: CraftGoodsRig.CreateRefusingStore = _rig.refusing_create_store()
		armed.refuse = mode == CraftGoodsRig.MODE_FAIL
		armed.return_null = mode == CraftGoodsRig.MODE_NULL
		var failed: ActivityReplies.CraftResult = _rig.finish()
		assert_eq(failed.result.code, EconomyCodes.INTEGRITY_FAULT, "%s: %s" % [mode, failed.result.message])
		assert_push_error("FALHA DE INTEGRIDADE")
		assert_false(_rig.session().active, "%s: a sessão foi encerrada, para nunca repetir." % mode)
		assert_string_contains(_rig.module.peek_integrity_fault(), METAL, "%s: o texto técnico diz a saída." % mode)
		assert_string_contains(_rig.module.peek_integrity_fault(), ORE, "%s: e a entrada." % mode)
		assert_eq(_rig.port.calls, [CHECK] as Array[String], "%s: o uso nunca foi registrado." % mode)
		assert_false(_rig.module.validate().is_empty(), "%s: o `validate()` acusa a falha de integridade." % mode)
		assert_eq(_rig.start().result.code, EconomyCodes.INTEGRITY_FAULT, "%s: com a falha, nenhuma partida nova." % mode)
		assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD - QUANTITY, 0], "%s: a entrada foi destruída e a saída não nasceu." % mode)
		assert_eq(_rig.ledger_total("destroyed", ORE, "forged"), QUANTITY, "%s: a entrada consta como destruída com o motivo `forged`." % mode)
		assert_eq(_rig.ledger_total("created", METAL, "produced"), 0, "%s: nenhuma saída consta como criada." % mode)
		assert_true(_rig.conserved(), "%s: os livros de dinheiro e de bens fecham." % mode)
		assert_eq(_rig.finish().result.code, EconomyCodes.INTEGRITY_FAULT, "%s: com a falha, nenhuma conclusão nova." % mode)
		_rig.res.runner.run_steps(1)
		assert_eq(forged.size(), 0, "%s: nenhum `GoodsForged`: a conclusão não valeu." % mode)


# ---------------------------------------------------------------- cancelar, o item e a porta base

func test_cancelling_midway_moves_no_good() -> void:
	assert_true(_rig.start().result.ok)
	_rig.res.runner.run_steps(6)
	var cancelled: Result = _rig.module.request_cancel_activity(_rig.player)
	assert_true(cancelled.ok, cancelled.message)
	assert_false(_rig.session().active, "A sessão acabou.")
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD, 0], "Nenhum bem se moveu.")
	assert_eq([_rig.ledger_total("destroyed", ORE, "forged"), _rig.ledger_total("created", METAL, "produced")], [0, 0], "O razão não registrou nada.")
	assert_eq(_rig.port.calls, [] as Array[String], "A porta nem foi chamada.")
	assert_true(_rig.conserved())
	assert_eq(_rig.finish().result.code, EconomyCodes.NO_ACTIVITY, "Cancelada: nada a concluir.")


func test_the_item_session_of_always_still_delivers_the_item_and_keeps_its_keys() -> void:
	var item_rig: CraftRig = CraftRig.build()
	item_rig.start_and_wait()
	var activities: Dictionary = item_rig.module.serialize().get("activities", {})
	var row: Dictionary = activities[str(item_rig.player)]
	assert_eq(row.keys(), ActivityBook.CRAFT_FIELDS, "A linha do item tem EXATAMENTE as oito chaves de sempre.")
	var session: ActivityReplies.ActivityQuery = item_rig.module.peek_activity(item_rig.player)
	assert_eq([session.output_good_id, session.output_quantity], ["", 0], "A leitura da sessão de item não traz saída em bem.")
	var done: ActivityReplies.CraftResult = item_rig.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.recipe_id, done.good_id, done.quantity, done.item_def_id, done.output_good_id, done.output_quantity], [CraftRig.RECIPE, CraftRig.METAL, CraftRig.QUANTITY, CraftRig.ITEM, "", 0], "A resposta do item de sempre, com os campos novos vazios e 0.")
	assert_eq(item_rig.port.calls, ["can_deliver", "deliver", "destroy", "record_use"] as Array[String], "Os quatro métodos do item, na ordem de sempre, e nenhum dos novos.")
	assert_eq(item_rig.forged_total(), CraftRig.QUANTITY, "O metal foi destruído com o motivo `forged`.")
	item_rig.release()


func test_a_saved_output_good_that_the_data_no_longer_has_refuses_the_finish_and_keeps_the_input() -> void:
	## Um build novo pode ter tirado o bem de saída que o save guardou (o carregamento tolera): a conclusão recusa ANTES de destruir a entrada.
	_rig.start_and_wait()
	_rig.state().activities.row_of(_rig.player).output_good_id = "good_that_a_new_build_removed"
	var before: Dictionary = _rig.module.serialize()
	var hash_before: String = _rig.world_hash()
	var refused: ActivityReplies.CraftResult = _rig.finish()
	assert_eq(refused.result.code, EconomyCodes.UNKNOWN_GOOD, refused.result.message)
	_assert_unchanged(before, hash_before, "bem de saída que sumiu dos dados")
	assert_true(_rig.session().active, "A sessão fica.")
	assert_eq(_rig.port.calls, [] as Array[String], "A porta nem foi consultada.")
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD, 0], "A entrada não foi gasta.")
	assert_true(_rig.module.request_cancel_activity(_rig.player).ok, "O jogador cancela a sessão e fica com o minério.")
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD, 0], "Cancelar não move bem.")
	assert_true(_rig.conserved())


func test_a_goods_session_in_progress_survives_the_save_and_the_load_of_the_module() -> void:
	assert_true(_rig.start().result.ok)
	_rig.res.runner.run_steps(5)
	var block: Dictionary = _rig.module.serialize()
	var activities: Dictionary = block.get("activities", {})
	var row: Dictionary = activities[str(_rig.player)]
	assert_eq(row.keys(), ActivityBook.CRAFT_OUTPUT_FIELDS, "O save da sessão tem as oito chaves de sempre e as duas da saída em bem.")
	assert_eq([row["item_def_id"], row["output_good_id"], row["output_quantity"]], ["", METAL, OUTPUT_QUANTITY], "O item vazio e a saída em bem.")
	var player: int = _rig.player
	_rig.release()
	_rig = CraftGoodsRig.build_from(block, CraftGoodsRig.START + 5, player)
	assert_eq(_rig.module.validate(), [] as Array[String], "O módulo carregado se confere vazio.")
	var session: ActivityReplies.ActivityQuery = _rig.session()
	assert_eq([session.active, session.output_good_id, session.output_quantity, session.remaining_minutes], [true, METAL, OUTPUT_QUANTITY, MINUTES - 5], "A sessão voltou, com a saída em bem e o que falta.")
	assert_eq(_rig.module.serialize().get("activities"), block.get("activities"), "Ida e volta: a mesma linha.")
	_rig.res.runner.run_steps(MINUTES - 5)
	var done: ActivityReplies.CraftResult = _rig.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([_rig.held(ORE), _rig.held(METAL)], [HELD - QUANTITY, OUTPUT_QUANTITY], "A sessão carregada conclui como a original.")
	assert_true(_rig.conserved(), "Os livros fecham.")


func test_the_base_port_refuses_the_two_new_methods() -> void:
	var base: ForgeDeliveryPort = ForgeDeliveryPort.new()
	assert_eq(base.can_record_recipe_use(1, RECIPE, 0).code, EconomyCodes.NO_DELIVERY, "Porta sem implementação não confere nada.")
	assert_eq(base.record_recipe_use(1, RECIPE).code, EconomyCodes.NO_DELIVERY, "Nem registra.")
