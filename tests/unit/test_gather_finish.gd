extends GutTest
## LW-160c2 (docs/modules/economy.md, 18.10): TERMINAR a coleta. A entrega só acontece em `request_finish_gather`, UMA vez, por TRANSFERÊNCIA do nó para o jogador (nada é criado nem destruído; só a materialização cria, com `regrowth`), limitada pelo estoque e pela mochila; o `GoodsGathered` sai uma vez e só com `quantity` de 1 ou mais; um segundo `finish` é `ECON_NO_ACTIVITY`. Aqui: o tempo (antes do fim, no minuto exato), a transferência e a conservação, o evento, o estoque e a capacidade limitando (parcial, e "nada cabe" que MANTÉM a atividade sem gravar nada), o nó vazio, o dono fechado e a regeneração que conta UMA vez.
## Economia REAL (data/economy), pela porta do módulo (`with_module`, passos de 1 minuto); o dono fechado e a regeneração usam o serviço `Gathering` sobre o estado montado à mão. A partida está em `test_gather_start.gd`; o cancelar e o salvar no meio, em `test_gather_cancel_save.gd`.

const START: int = 1000
const WOOD: String = ResourceRig.WOOD
const TIER: String = ResourceRig.TIER
## Madeira (`resource_nodes.json`): 10 minutos, rendimento 3 no patamar `apprentice`, dificuldade 5, estoque cheio 40 e regeneração de 2 por 60 minutos.
const WOOD_MINUTES: int = 5
const WOOD_YIELD: int = 3
const WOOD_DIFFICULTY: int = 5
const REGROW_UNITS: int = 2
const REGROW_MINUTES: int = 60
## 26 ferramentas (peso 2) pesam 52 de 60: sobram 8 e cabe 1 madeira (peso 5); 29 pesam 58 e não cabe nenhuma.
const TOOLS_ROOM_FOR_ONE: int = 26
const TOOLS_NO_ROOM: int = 29
const DUMP_OWNER: int = 88

var _rigs: Array[ResourceRig] = []


func after_each() -> void:
	for rig: ResourceRig in _rigs:
		rig.release()
	_rigs.clear()


func _track(rig: ResourceRig) -> ResourceRig:
	_rigs.append(rig)
	return rig


## Os totais criados e destruídos por bem e motivo (o que a conservação confere), do bloco do módulo.
func _totals(rig: ResourceRig) -> Array:
	var goods: Dictionary = rig.module.serialize()["goods"]
	return [goods["created"], goods["destroyed"]]


func test_finish_without_activity_and_before_the_end_changes_nothing_and_the_exact_minute_delivers() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.open_player()
	var none: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_eq([none.result.code, none.quantity, none.node_id, none.good_id, none.difficulty], [EconomyCodes.NO_ACTIVITY, 0, "", "", 0], "sem atividade: erro com os campos vazios")
	assert_eq(rig.module.request_finish_gather(999).result.code, EconomyCodes.NO_ACTIVITY, "dono desconhecido também")
	assert_true(rig.module.request_start_gather(player, WOOD, TIER).result.ok)
	rig.runner.run_steps(WOOD_MINUTES - 1)
	assert_eq(rig.module.peek_activity(player).remaining_minutes, 1, "falta um minuto")
	var before: String = rig.runner.world.state_hash()
	var early: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_eq([early.result.code, early.quantity], [EconomyCodes.ACTIVITY_NOT_DONE, 0], "um minuto ANTES do fim")
	assert_eq(rig.runner.world.state_hash(), before, "e nada mudou")
	rig.runner.run_steps(1)
	assert_eq(rig.module.peek_activity(player).remaining_minutes, 0)
	var done: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_true(done.result.ok, "no minuto EXATO do fim já vale")
	assert_eq(done.quantity, WOOD_YIELD)
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 1)


func test_the_delivery_is_a_transfer_the_event_goes_out_once_and_a_second_finish_delivers_nothing() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start()
	rig.runner.run_steps(WOOD_MINUTES)
	var totals: Array = _totals(rig)
	var node_stock: int = rig.module.peek_resource_node(WOOD).stock
	var done: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.quantity, done.node_id, done.good_id, done.difficulty], [WOOD_YIELD, WOOD, "wood", WOOD_DIFFICULTY])
	assert_eq([done.delivered_now, rig.module.peek_resource_node(WOOD).stock], [1, node_stock - 1], "no `finish` só sai a última: as outras entraram durante a coleta (18.10)")
	assert_eq(rig.held(player, "wood"), WOOD_YIELD, "e a mochila fica com a coleta inteira")
	assert_eq(rig.held(player, rig.tool_good()), 1, "a ferramenta continua")
	assert_true(rig.module.peek_goods_conservation().ok)
	assert_eq(_totals(rig), totals, "nada foi criado nem destruído no `finish`: só a transferência")
	assert_false(rig.module.peek_activity(player).active, "a atividade encerrou")
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 1, "o evento sai UMA vez")
	assert_eq(ResourceRig.event_fields(seen[0]), [player, WOOD, "wood", WOOD_YIELD, WOOD_DIFFICULTY], "com os cinco campos certos")
	var bytes: String = rig.module_bytes()
	var again: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_eq([again.result.code, again.quantity], [EconomyCodes.NO_ACTIVITY, 0], "nenhuma entrega dupla")
	assert_eq(rig.module_bytes(), bytes, "e nada mudou")
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 1, "o segundo `finish` não publica")


func test_a_node_with_less_stock_than_the_yield_delivers_what_is_there() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start()
	assert_true(rig.move(rig.node_owner(WOOD), rig.market_id(), "wood", rig.module.peek_resource_node(WOOD).stock - 1).ok, "o nó fica com 1")
	rig.runner.run_steps(WOOD_MINUTES)
	var done: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_eq(done.quantity, 1, "rendimento 3, estoque 1: entrega 1")
	assert_eq([rig.held(player, "wood"), rig.module.peek_resource_node(WOOD).stock], [1, 0])
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 1)
	assert_eq(ResourceRig.event_fields(seen[0])[3], 1, "o evento diz o que foi entregue")


func test_a_bag_with_room_for_one_of_three_delivers_one_and_the_event_says_one() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start(TOOLS_ROOM_FOR_ONE)
	rig.runner.run_steps(WOOD_MINUTES)
	var done: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_true(done.result.ok, done.result.message)
	assert_eq(done.quantity, 1, "cabe só 1 de 3: entrega parcial")
	assert_false(rig.module.peek_activity(player).active)
	rig.runner.run_steps(1)
	assert_eq([seen.size(), ResourceRig.event_fields(seen[0])[3]], [1, 1])


func test_when_nothing_fits_the_finish_fails_keeps_the_activity_and_delivers_after_making_room() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start(TOOLS_ROOM_FOR_ONE)
	assert_true(rig.move(rig.node_owner(WOOD), rig.market_id(), "wood", 10).ok, "o nó perde 10: há regeneração por gravar")
	assert_true(rig.move(rig.market_id(), player, rig.tool_good(), TOOLS_NO_ROOM - TOOLS_ROOM_FOR_ONE).ok, "a mochila enche: não cabe nenhuma madeira")
	rig.runner.run_steps(2 * REGROW_MINUTES + WOOD_MINUTES)
	var bytes: String = rig.module_bytes()
	var failed: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_eq([failed.result.code, failed.quantity], [EconomyCodes.CAPACITY_EXCEEDED, 0], "nada cabe")
	assert_eq(rig.module_bytes(), bytes, "NADA mudou: nem a regeneração foi gravada")
	assert_true(rig.module.peek_activity(player).active, "a atividade ficou")
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 0, "falha não publica")
	assert_true(rig.move(player, rig.market_id(), ResourceRig.BALLAST, 8).ok, "o jogador libera espaço (devolve 8 do lastro de peso 2)")
	var done: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_true(done.result.ok, done.result.message)
	assert_eq(done.quantity, WOOD_YIELD)
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 1)


func test_an_emptied_node_at_the_end_closes_the_activity_with_zero_and_no_event() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start()
	assert_true(rig.move(rig.node_owner(WOOD), rig.market_id(), "wood", rig.module.peek_resource_node(WOOD).stock).ok, "o nó esvaziou")
	rig.runner.run_steps(WOOD_MINUTES)
	var done: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_true(done.result.ok, "nó vazio no fim não é falha")
	assert_eq(done.quantity, 0)
	assert_false(rig.module.peek_activity(player).active, "a atividade encerrou")
	assert_eq(rig.held(player, "wood"), 0)
	assert_eq(rig.module.request_finish_gather(player).result.code, EconomyCodes.NO_ACTIVITY)
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 0, "quantidade 0 não publica")


func test_a_closed_owner_at_the_end_fails_without_writing() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	assert_true(rig.start(WOOD, START).result.ok)
	assert_true(rig.state.book.close_owner(rig.player()).ok)
	var bytes: String = rig.bytes()
	var failed: ActivityReplies.GatherResult = rig.finish(START + WOOD_MINUTES)
	assert_eq([failed.result.code, failed.quantity], [EconomyCodes.OWNER_CLOSED, 0])
	assert_eq(rig.bytes(), bytes, "falha sem escrever")
	assert_true(rig.state.activities.has_activity(rig.player()), "a atividade continua")


func test_an_activity_on_a_node_that_never_opened_is_a_data_problem_and_changes_nothing() -> void:
	var rig: ResourceRig = ResourceRig.build()
	assert_true(rig.begin_gather(WOOD, START, START + WOOD_MINUTES), "atividade montada à mão, sem a partida abrir o nó")
	var bytes: String = rig.bytes()
	var failed: ActivityReplies.GatherResult = rig.finish(START + WOOD_MINUTES)
	assert_eq([failed.result.code, failed.quantity], [EconomyCodes.DATA_INVALID, 0])
	assert_eq(rig.bytes(), bytes)


func test_the_regrowth_is_counted_once() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	assert_true(rig.start(WOOD, START).result.ok)
	var max_stock: int = rig.stock_of(WOOD)
	assert_true(rig.take(WOOD, 10, START).ok, "o nó fica com 10 a menos")
	var now: int = START + 2 * REGROW_MINUTES + WOOD_MINUTES
	var done: ActivityReplies.GatherResult = rig.finish(now)
	assert_true(done.result.ok, done.result.message)
	var grown: int = mini(2 * REGROW_UNITS, 10)
	assert_eq(done.quantity, WOOD_YIELD)
	assert_eq(rig.stock_of(WOOD), max_stock - 10 + grown - WOOD_YIELD, "estoque = o que ficou + 2 períodos de regeneração - o entregue")
	assert_eq(rig.state.goods.total_by_reason("wood", GoodsStore.REASON_REGROWTH), max_stock + grown, "o criado com `regrowth` é só o que o nó realmente ganhou")
	assert_eq(rig.state.goods.total_by_reason("wood", GoodsStore.REASON_PRODUCED), 0)
	assert_eq(rig.last_of(WOOD), START + 2 * REGROW_MINUTES, "`last_regrow_minute` anda períodos x `regrow_minutes`")
	assert_eq(rig.state.goods.quantity_of(rig.player(), "wood"), WOOD_YIELD)
	assert_true(rig.state.goods.is_conserved())
	var bytes: String = rig.bytes()
	assert_true(rig.materialize(WOOD, now).ok, "materializar de novo no mesmo minuto")
	assert_eq(rig.bytes(), bytes, "o tempo não conta duas vezes")


func test_a_drained_node_that_regrows_before_a_late_finish_delivers_what_grew() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	assert_true(rig.start(WOOD, START).result.ok)
	assert_true(rig.take(WOOD, rig.stock_of(WOOD), START).ok, "o nó esvaziou")
	var done: ActivityReplies.GatherResult = rig.finish(START + WOOD_MINUTES + REGROW_MINUTES)
	assert_true(done.result.ok, done.result.message)
	assert_eq(done.quantity, REGROW_UNITS, "entrega o que o nó regenerou até AGORA, não o que tinha no fim da coleta")
	assert_eq(rig.state.goods.quantity_of(rig.player(), "wood"), REGROW_UNITS)
	assert_eq(rig.stock_of(WOOD), 0, "o que regenerou foi para a mochila")
	assert_true(rig.state.goods.is_conserved())


func test_an_emptied_node_wins_over_a_full_bag_at_the_end() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start(TOOLS_ROOM_FOR_ONE)
	assert_true(rig.move(rig.node_owner(WOOD), rig.market_id(), "wood", rig.module.peek_resource_node(WOOD).stock).ok, "o nó esvaziou")
	assert_true(rig.move(rig.market_id(), player, rig.tool_good(), TOOLS_NO_ROOM - TOOLS_ROOM_FOR_ONE).ok, "a mochila encheu: não cabe nenhuma madeira")
	rig.runner.run_steps(WOOD_MINUTES)
	var done: ActivityReplies.GatherResult = rig.module.request_finish_gather(player)
	assert_true(done.result.ok, "nó vazio vence mochila cheia: não é falha de capacidade")
	assert_eq(done.quantity, 0)
	assert_false(rig.module.peek_activity(player).active, "a atividade encerrou (não ficou presa)")
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 0, "quantidade 0 não publica")


func test_an_activity_on_an_unknown_node_is_refused_without_writing() -> void:
	var rig: ResourceRig = ResourceRig.build()
	assert_true(rig.begin_gather("node_ghost", START, START + WOOD_MINUTES), "atividade montada à mão num nó que não consta dos dados")
	var bytes: String = rig.bytes()
	var failed: ActivityReplies.GatherResult = rig.finish(START + WOOD_MINUTES)
	assert_eq([failed.result.code, failed.quantity], [EconomyCodes.UNKNOWN_NODE, 0])
	assert_eq(rig.bytes(), bytes, "falha sem escrever")
