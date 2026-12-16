extends GutTest
## E4-1 (contrato 18.14, R7 a R12): a coleta do jogador com a ferramenta por TIPO e NÍVEL (o nó pede `tool_kind` + `min_tool_level`). A ferramenta usada é o bem do tipo, com 1 ou mais na mochila, de MAIOR nível; sem bem do tipo é `ECON_TOOL_MISSING`, com bem do tipo mas o melhor abaixo do nível pedido é `ECON_TOOL_LEVEL_TOO_LOW` (a mensagem diz os dois níveis), na mesma etapa de hoje (a 4ª) e sem escrever nada. O tempo usa o `work_time_bp` e o rendimento soma o `yield_bonus` ANTES da faixa da perícia (teto: o `max_stock`).
## A linha da coleta GUARDA a ferramenta (`tool_good_id`) e o total e as entregas se calculam por ela: vender a ferramenta no meio da coleta não muda nada. O nó da forma antiga segue como hoje (a linha sem ferramenta, as seis chaves). Economia REAL (data/economy) mais bens-ferramenta e nós de teste (`tests/unit/support/tool_level_rig.gd`); o dado real ainda não tem ferramenta por tipo e nível.

const ToolRig = preload("res://tests/unit/support/tool_level_rig.gd")
const START: int = 1000
const ORE: String = "ore"
## O mercado que recebe a ferramenta vendida.
const DUMP_OWNER: int = 88


## O que uma recusa NÃO pode mudar: os bytes do save, o próximo ID, o nó ainda fechado (ou como estava) e o livro de atividades.
func _snapshot(rig: ResourceRig) -> Array:
	return [rig.bytes(), rig.next_id(), rig.state.nodes.is_pristine(), rig.state.activities.is_pristine()]


func _assert_refused(rig: ResourceRig, done: ActivityReplies.ActivityResult, code: String, before: Array, label: String) -> void:
	assert_false(done.result.ok, "%s: deveria recusar" % label)
	assert_eq(done.result.code, code, label)
	assert_eq(done.ends_minute, 0, "%s: a recusa não tem minuto de fim" % label)
	assert_eq(_snapshot(rig), before, "%s: nada mudou (save, próximo ID, nó fechado e atividades)" % label)


func _started(rig: ResourceRig, node_id: String, tier_id: String = ResourceRig.TIER) -> ActivityReplies.ActivityResult:
	var started: ActivityReplies.ActivityResult = rig.start(node_id, START, tier_id)
	assert_true(started.result.ok, started.result.message)
	return started


func _row(rig: ResourceRig) -> ActivityBook.ActivityRow:
	return rig.state.activities.row_of(rig.player())


## O jogador "vende" a ferramenta: ela passa da mochila dele para um mercado.
func _sell(rig: ResourceRig, good_id: String) -> void:
	assert_true(rig.state.book.open_owner(DUMP_OWNER, "market").ok)
	assert_true(rig.state.goods.transfer(rig.player(), DUMP_OWNER, good_id, 1).ok)
	assert_eq(rig.state.goods.quantity_of(rig.player(), good_id), 0, "a ferramenta saiu da mochila")


func _remove_good(rig: ResourceRig, good_id: String) -> void:
	for good: GoodDef in rig.definitions.goods:
		if good.id == good_id:
			rig.definitions.goods.erase(good)
			return
	push_error("o bem '%s' não estava nos dados do teste" % good_id)


func test_without_a_tool_of_the_kind_the_node_is_refused_as_missing() -> void:
	var rig: ResourceRig = ToolRig.build()
	var before: Array = _snapshot(rig)
	_assert_refused(rig, rig.start(ToolRig.NODE_1, START), EconomyCodes.TOOL_MISSING, before, "mochila sem ferramenta")
	rig.equip(ToolRig.AXE_1, 1)
	before = _snapshot(rig)
	_assert_refused(rig, rig.start(ToolRig.NODE_1, START), EconomyCodes.TOOL_MISSING, before, "só um machado: outro tipo")
	rig.equip("tool", 1)
	before = _snapshot(rig)
	_assert_refused(rig, rig.start(ToolRig.NODE_1, START), EconomyCodes.TOOL_MISSING, before, "só o `tool` genérico: sem tipo e nível")
	assert_true(rig.state.nodes.is_pristine(), "o nó continua NÃO ABERTO")


func test_a_lower_level_is_refused_with_both_levels_and_in_the_same_step_as_the_missing_tool() -> void:
	var rig: ResourceRig = ToolRig.build()
	rig.equip(ToolRig.PICK_1, 1)
	rig.equip(ToolRig.PICK_2, 1)
	var before: Array = _snapshot(rig)
	var done: ActivityReplies.ActivityResult = rig.start(ToolRig.NODE_3, START)
	_assert_refused(rig, done, EconomyCodes.TOOL_LEVEL_TOO_LOW, before, "o melhor é de nível 2 e o nó pede 3")
	assert_string_contains(done.result.message, "nível 3")
	assert_string_contains(done.result.message, "nível 2")
	assert_false(done.result.message.contains("nível 1"), "a mensagem diz o nível do MELHOR, não o de qualquer um")
	assert_true(rig.state.nodes.is_pristine(), "o nó continua NÃO ABERTO")
	# A 4ª recusa vem ANTES do estoque do nó (a 5ª): o nó aberto e esvaziado ainda recusa pelo nível.
	assert_true(rig.open(ToolRig.NODE_3, START).ok)
	assert_true(rig.state.book.open_owner(DUMP_OWNER, "market").ok)
	assert_true(rig.state.goods.transfer(rig.owner_of(ToolRig.NODE_3), DUMP_OWNER, ORE, rig.stock_of(ToolRig.NODE_3)).ok)
	assert_eq(rig.stock_of(ToolRig.NODE_3), 0, "o nó está vazio")
	before = _snapshot(rig)
	_assert_refused(rig, rig.start(ToolRig.NODE_3, START), EconomyCodes.TOOL_LEVEL_TOO_LOW, before, "nó vazio: a ferramenta vem antes do estoque")
	# E depois da 3ª: uma atividade em curso vence a ferramenta.
	_started(rig, ToolRig.NODE_1)
	before = _snapshot(rig)
	_assert_refused(rig, rig.start(ToolRig.NODE_3, START + 1), EconomyCodes.ACTIVITY_BUSY, before, "atividade em curso vence a ferramenta")


func test_an_equal_or_higher_level_serves_and_the_row_keeps_the_tool_used() -> void:
	# O nó de nível 2 dura 7 minutos e rende 2 por coleta: a de nível 2 (80% do tempo, +1) e a de nível 3 (50%, +2).
	var cases: Array = [
		[ToolRig.PICK_2, START + 5, 3],
		[ToolRig.PICK_3, START + 3, 4],
	]
	for entry: Array in cases:
		var rig: ResourceRig = ToolRig.build()
		rig.equip(str(entry[0]), 1)
		var started: ActivityReplies.ActivityResult = _started(rig, ToolRig.NODE_2)
		assert_eq([started.ends_minute, _row(rig).quantity, _row(rig).tool_good_id], [entry[1], entry[2], entry[0]], "a ferramenta %s serve ao nó de nível 2" % str(entry[0]))
		assert_eq(_row(rig).ends_minute, started.ends_minute, "a linha guarda o mesmo fim")


func test_with_several_tools_of_the_kind_the_best_level_decides_the_time_and_the_yield() -> void:
	# O nó de nível 1 dura 10 minutos e rende 2. Os bens entram FORA da ordem de nível; o machado (70%, +3) é de outro tipo e não conta.
	var cases: Array = [
		[[ToolRig.PICK_1], START + 10, 2, ToolRig.PICK_1],
		[[ToolRig.PICK_1, ToolRig.PICK_2], START + 8, 3, ToolRig.PICK_2],
		[[ToolRig.PICK_3, ToolRig.PICK_1, ToolRig.PICK_2], START + 5, 4, ToolRig.PICK_3],
		[[ToolRig.PICK_2, ToolRig.AXE_1, ToolRig.PICK_1], START + 8, 3, ToolRig.PICK_2],
	]
	for entry: Array in cases:
		var rig: ResourceRig = ToolRig.build()
		for good_id: String in entry[0]:
			rig.equip(good_id, 1)
		var started: ActivityReplies.ActivityResult = _started(rig, ToolRig.NODE_1)
		assert_eq([started.ends_minute, _row(rig).quantity, _row(rig).tool_good_id], [entry[1], entry[2], entry[3]], "ferramentas %s" % str(entry[0]))


func test_work_time_bp_shortens_the_gather_by_floor_and_never_below_one_minute() -> void:
	var rig: ResourceRig = ToolRig.build()
	rig.equip(ToolRig.PICK_2, 1)
	assert_eq(_started(rig, ToolRig.NODE_1).ends_minute, START + 8, "10 minutos a 8000 pontos-base: 8")
	var quick: ResourceRig = ToolRig.build()
	quick.equip(ToolRig.PICK_2, 1)
	assert_eq(_started(quick, ToolRig.NODE_QUICK).ends_minute, START + 1, "1 minuto a 80% daria 0: o piso é 1")
	var rounded: ResourceRig = ToolRig.build()
	rounded.equip(ToolRig.PICK_2, 1)
	assert_eq(_started(rounded, ToolRig.NODE_2).ends_minute, START + 5, "7 minutos a 80% = 5,6: pelo piso, 5")


func test_yield_bonus_is_added_before_the_tier_and_the_total_is_capped_by_max_stock() -> void:
	# `master` (20000 pontos-base): (2 + bônus) * 2. O bônus entra ANTES da faixa: nível 2 (+1) rende 6, não 4 + 1.
	var by_level: Array = [[ToolRig.PICK_1, 4], [ToolRig.PICK_2, 6], [ToolRig.PICK_3, 8]]
	for entry: Array in by_level:
		var rig: ResourceRig = ToolRig.build()
		rig.equip(str(entry[0]), 1)
		_started(rig, ToolRig.NODE_1, "master")
		assert_eq(_row(rig).quantity, entry[1], "rendimento de %s no patamar master" % str(entry[0]))
	# O nó pequeno guarda 3: nível 1 rende 2, nível 2 rende 3 e nível 3 renderia 4, mas o teto é o estoque cheio do nó.
	var capped: Array = [[ToolRig.PICK_1, 2], [ToolRig.PICK_2, 3], [ToolRig.PICK_3, 3]]
	for entry: Array in capped:
		var rig: ResourceRig = ToolRig.build()
		rig.equip(str(entry[0]), 1)
		_started(rig, ToolRig.NODE_SMALL)
		assert_eq(_row(rig).quantity, entry[1], "rendimento de %s no nó de estoque 3" % str(entry[0]))


func test_the_line_keeps_the_tool_and_the_activity_read_and_the_save_show_it() -> void:
	var rig: ResourceRig = ToolRig.build()
	rig.equip(ToolRig.PICK_2, 1)
	_started(rig, ToolRig.NODE_1)
	var player: int = rig.player()
	assert_eq(_row(rig).tool_good_id, ToolRig.PICK_2, "a linha guarda a ferramenta usada")
	var saved: Dictionary = rig.state.activities.serialize()
	var entry: Dictionary = saved[str(player)]
	assert_eq([entry.size(), entry.get("tool_good_id")], [ActivityBook.FIELDS.size() + 1, ToolRig.PICK_2], "o save leva a chave nova, só aqui")
	var reloaded: ActivityBook = ActivityBook.new()
	assert_true(reloaded.load_from(saved).ok)
	assert_eq(reloaded.row_of(player).tool_good_id, ToolRig.PICK_2, "e ela volta do save")
	assert_eq(EconomyQueries.peek_activity(rig.state, player, START).tool_good_id, ToolRig.PICK_2, "a leitura da atividade a mostra")
	assert_eq(rig.gathering().delivered_in(player), 0, "nada entrou ainda")


## Roda a coleta do nó de nível 1 com a picareta de nível 2 (8 minutos, total 3) e devolve [fim, total na partida, entregue no meio, minério no meio, total no fim, entregue no fim, minério no fim]. `sell`: vende a ferramenta logo depois da partida.
func _run_to_the_end(sell: bool) -> Array:
	var rig: ResourceRig = ToolRig.build()
	rig.equip(ToolRig.PICK_2, 1)
	var started: ActivityReplies.ActivityResult = _started(rig, ToolRig.NODE_1)
	var total: int = _row(rig).quantity
	if sell:
		_sell(rig, ToolRig.PICK_2)
	rig.gathering().deliver_due(START + 6, null)
	var middle_delivered: int = rig.gathering().delivered_in(rig.player())
	var middle_ore: int = rig.state.goods.quantity_of(rig.player(), ORE)
	var finished: ActivityReplies.GatherResult = rig.finish(started.ends_minute)
	assert_true(finished.result.ok, finished.result.message)
	return [started.ends_minute, total, middle_delivered, middle_ore, finished.quantity, finished.delivered_now, rig.state.goods.quantity_of(rig.player(), ORE)]


## O mesmo, parando no meio: [quanto entrou no cancelamento, o bem, o minério na mochila, se ainda há atividade].
func _run_cancelled(sell: bool) -> Array:
	var rig: ResourceRig = ToolRig.build()
	rig.equip(ToolRig.PICK_2, 1)
	_started(rig, ToolRig.NODE_1)
	if sell:
		_sell(rig, ToolRig.PICK_2)
	var cancelled: ActivityReplies.CancelResult = rig.gathering().cancel(rig.player(), START + 6)
	return [cancelled.quantity, cancelled.good_id, rig.state.goods.quantity_of(rig.player(), ORE), rig.state.activities.has_activity(rig.player())]


func test_selling_the_tool_in_the_middle_changes_neither_the_total_nor_the_deliveries() -> void:
	var kept: Array = _run_to_the_end(false)
	assert_eq(kept, [START + 8, 3, 2, 2, 3, 1, 3], "com a ferramenta: 8 minutos, total 3 (2 de rendimento + 1), 2 entram aos 6 minutos e 1 no fim")
	assert_eq(_run_to_the_end(true), kept, "vendida logo depois da partida: o mesmo resultado, a cada passo")
	var stopped: Array = _run_cancelled(false)
	assert_eq(stopped, [2, ORE, 2, false], "cancelar aos 6 minutos entrega as 2 cumpridas")
	assert_eq(_run_cancelled(true), stopped, "cancelar sem a ferramenta entrega o mesmo")


func test_a_tool_that_vanished_from_the_data_gives_the_yield_without_it_with_the_floor() -> void:
	var rig: ResourceRig = ToolRig.build()
	rig.equip(ToolRig.PICK_2, 1)
	var started: ActivityReplies.ActivityResult = _started(rig, ToolRig.NODE_1)
	var player: int = rig.player()
	rig.gathering().deliver_due(START + 6, null)
	assert_eq(rig.gathering().delivered_in(player), 2, "com a ferramenta nos dados: total 3, falta 1")
	_remove_good(rig, ToolRig.PICK_2)
	assert_eq(rig.gathering().delivered_in(player), 1, "sem o bem nos dados: o rendimento sem ferramenta (2), com o piso do que falta (1): 2 - 1")
	var finished: ActivityReplies.GatherResult = rig.finish(started.ends_minute)
	assert_true(finished.result.ok, finished.result.message)
	assert_eq(rig.state.goods.quantity_of(player, ORE), 3, "nada se perde: 2 já tinham entrado e 1 entra no fim")
	assert_false(rig.state.activities.has_activity(player), "e a coleta se encerra")


func test_an_old_form_node_behaves_as_before_and_ignores_the_leveled_tools() -> void:
	var rig: ResourceRig = ToolRig.build()
	rig.equip(ToolRig.OLD_TOOL, 1)
	rig.equip(ToolRig.PICK_3, 1)
	var started: ActivityReplies.ActivityResult = _started(rig, ToolRig.NODE_OLD)
	assert_eq(started.ends_minute, START + 5, "o tempo do nó, sem `work_time_bp`: 5 minutos (os do nó de teste da forma antiga, os mesmos que o nó real da madeira tinha até a S6b)")
	assert_eq([_row(rig).quantity, _row(rig).tool_good_id], [3, ""], "o rendimento do nó, sem `yield_bonus`, e nenhuma ferramenta guardada na linha")
	var entry: Dictionary = rig.state.activities.serialize()[str(rig.player())]
	assert_eq(entry.keys(), ActivityBook.FIELDS, "a linha salva com as seis chaves de hoje")
	assert_eq(EconomyQueries.peek_activity(rig.state, rig.player(), START).tool_good_id, "", "e a leitura da atividade não mostra ferramenta")
	var bare: ResourceRig = ToolRig.build()
	bare.equip(ToolRig.PICK_3, 1)
	var before: Array = _snapshot(bare)
	_assert_refused(bare, bare.start(ToolRig.NODE_OLD, START), EconomyCodes.TOOL_MISSING, before, "nó antigo sem o bem exato: tipo e nível não o substituem")
