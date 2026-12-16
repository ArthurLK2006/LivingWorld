extends GutTest
## 18.10, emenda de 14/12/2026 (docs/modules/economy.md, "Unidade a unidade"): cada unidade da coleta entra na mochila quando se cumpre, no passo da economia; o `finish` entrega o resto; parar não traz parte; o que não cabe (ou não há) fica no nó, sem perda nem duplicação; salvar e carregar no meio retoma sem campo novo. Economia REAL (data/economy), pela porta do módulo (`with_module`, passos de 1 minuto); o peso das peças vem de um duplo da `PieceWeightPort`.

const START: int = 1000
const WOOD: String = ResourceRig.WOOD
const WOOD_MINUTES: int = 5
const WOOD_YIELD: int = 3
## Peças tão pesadas que nada cabe na mochila.
const TOO_HEAVY: int = 10000


class CarryDouble:
	extends PieceWeightPort
	var weight: int = 0

	func piece_weight(_owner_id: int) -> int:
		return weight


var _rigs: Array[ResourceRig] = []


func after_each() -> void:
	for rig: ResourceRig in _rigs:
		rig.release()
	_rigs.clear()


func _rig(minute: int = START, block: Dictionary = {}) -> ResourceRig:
	var rig: ResourceRig = ResourceRig.with_module(minute, block)
	_rigs.append(rig)
	return rig


func _carry(rig: ResourceRig) -> CarryDouble:
	var carry: CarryDouble = CarryDouble.new()
	rig.module.set_piece_weight_port(carry)
	return carry


## O peso de peças que deixa livre exatamente uma unidade de madeira na mochila do dono.
func _room_for_one(rig: ResourceRig, player: int) -> int:
	var goods: GoodsStore = rig.module._state.goods
	return goods.capacity_of(player) - goods.weight_of(player) - goods.weight_per_unit("wood")


func _stock(rig: ResourceRig) -> int:
	return rig.module.peek_resource_node(WOOD).stock


func _finish(rig: ResourceRig, player: int, carried: int = 0) -> ActivityReplies.GatherResult:
	return rig.module.request_finish_gather(player, carried)


func test_each_unit_enters_when_completed_and_the_end_brings_the_rest() -> void:
	var rig: ResourceRig = _rig()
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start()
	var stock: int = _stock(rig)
	var minute: int = 0
	for step: Array in [[1, 0], [2, 1], [3, 1], [4, 2], [5, 2], [9, 2]]:
		rig.runner.run_steps(step[0] - minute)
		minute = step[0]
		assert_eq([rig.held(player, "wood"), rig.module.peek_gather_delivered(player), _stock(rig)], [step[1], step[1], stock - step[1]], "no minuto %d" % minute)
	assert_eq(seen.size(), 0, "sem evento durante a coleta")
	var done: ActivityReplies.GatherResult = _finish(rig, player)
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.quantity, done.delivered_now], [WOOD_YIELD, 1], "o total e o que entrou no fim")
	assert_eq([rig.held(player, "wood"), _stock(rig)], [WOOD_YIELD, stock - WOOD_YIELD])
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 1, "o evento sai uma vez, no fim")
	assert_eq(ResourceRig.event_fields(seen[0])[3], WOOD_YIELD, "com o total da coleta")
	assert_true(rig.module.peek_goods_conservation().ok)


func test_stopping_after_two_units_keeps_them_and_brings_nothing_more() -> void:
	var rig: ResourceRig = _rig()
	var seen: Array[SimEvent] = rig.listen_gathered()
	var player: int = rig.gather_start()
	var stock: int = _stock(rig)
	rig.runner.run_steps(4)
	var stopped: ActivityReplies.CancelResult = rig.module.request_cancel_activity(player) as ActivityReplies.CancelResult
	assert_eq([stopped.ok, stopped.quantity], [true, 0], "parar não traz parte")
	rig.runner.run_steps(WOOD_MINUTES)
	assert_eq([rig.held(player, "wood"), _stock(rig), rig.module.peek_activity(player).active], [2, stock - 2, false])
	assert_eq(seen.size(), 0)
	assert_true(rig.module.peek_goods_conservation().ok)


## Mochila que só tem lugar para uma: a primeira entra, as outras ficam no nó, e o fim encerra com o que entrou (como a entrega parcial de antes).
func test_a_full_backpack_leaves_the_rest_in_the_node_and_the_end_keeps_what_entered() -> void:
	var rig: ResourceRig = _rig()
	var seen: Array[SimEvent] = rig.listen_gathered()
	var carry: CarryDouble = _carry(rig)
	var player: int = rig.gather_start()
	var stock: int = _stock(rig)
	carry.weight = _room_for_one(rig, player)
	rig.runner.run_steps(WOOD_MINUTES)
	assert_eq([rig.held(player, "wood"), _stock(rig)], [1, stock - 1])
	var done: ActivityReplies.GatherResult = _finish(rig, player, carry.weight)
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.quantity, done.delivered_now], [1, 0])
	assert_false(rig.module.peek_activity(player).active)
	assert_eq([rig.held(player, "wood"), _stock(rig)], [1, stock - 1], "sem perda nem duplicação")
	rig.runner.run_steps(1)
	assert_eq(seen.size(), 1)
	assert_true(rig.module.peek_goods_conservation().ok)


func test_when_nothing_ever_fits_the_activity_waits_for_room() -> void:
	var rig: ResourceRig = _rig()
	var carry: CarryDouble = _carry(rig)
	var player: int = rig.gather_start()
	var stock: int = _stock(rig)
	carry.weight = TOO_HEAVY
	rig.runner.run_steps(WOOD_MINUTES)
	assert_eq(_finish(rig, player, TOO_HEAVY).result.code, EconomyCodes.CAPACITY_EXCEEDED)
	assert_eq([rig.held(player, "wood"), _stock(rig), rig.module.peek_activity(player).active], [0, stock, true], "nada entrou e a coleta espera")
	var done: ActivityReplies.GatherResult = _finish(rig, player)
	assert_eq([done.quantity, done.delivered_now, rig.held(player, "wood")], [WOOD_YIELD, WOOD_YIELD, WOOD_YIELD])
	assert_true(rig.module.peek_goods_conservation().ok)


func test_room_that_opens_in_the_middle_receives_the_units_already_completed() -> void:
	var rig: ResourceRig = _rig()
	var carry: CarryDouble = _carry(rig)
	var player: int = rig.gather_start()
	carry.weight = TOO_HEAVY
	rig.runner.run_steps(3)
	assert_eq(rig.held(player, "wood"), 0)
	carry.weight = 0
	rig.runner.run_steps(1)
	assert_eq(rig.held(player, "wood"), 2, "as duas já cumpridas")
	rig.runner.run_steps(1)
	assert_eq([_finish(rig, player).quantity, rig.held(player, "wood")], [WOOD_YIELD, WOOD_YIELD])


func test_a_node_that_runs_out_gives_what_it_has_without_loss() -> void:
	var rig: ResourceRig = _rig()
	var player: int = rig.gather_start()
	var owner_id: int = rig.node_owner(WOOD)
	assert_true(rig.move(owner_id, rig.market_id(), "wood", rig.held(owner_id, "wood") - 2).ok, "o nó fica com 2")
	rig.runner.run_steps(WOOD_MINUTES)
	assert_eq([rig.held(player, "wood"), _stock(rig)], [2, 0])
	var done: ActivityReplies.GatherResult = _finish(rig, player)
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.quantity, done.delivered_now, rig.held(player, "wood")], [2, 0, 2])
	assert_false(rig.module.peek_activity(player).active)
	assert_true(rig.module.peek_goods_conservation().ok)


## Salvar no meio (com uma unidade já na mochila) e carregar retoma sem repetir: o mesmo que a coleta sem interrupção.
func test_saving_after_one_unit_loads_and_continues_without_repeating() -> void:
	var straight: ResourceRig = _rig()
	var lone: int = straight.gather_start()
	straight.runner.run_steps(WOOD_MINUTES)
	assert_eq(_finish(straight, lone).quantity, WOOD_YIELD)

	var first: ResourceRig = _rig()
	var player: int = first.gather_start()
	first.runner.run_steps(3)
	assert_eq(first.held(player, "wood"), 1)
	var block: Dictionary = first.module.serialize()
	var saved: Dictionary = block["activities"][str(player)]
	assert_eq(saved.keys().size(), ActivityBook.FIELDS.size() + 1, "sem campo novo no save além da chave da ferramenta (`tool_good_id`, R11): o nó da madeira é por tipo e nível desde a S6b")
	assert_eq(saved["quantity"], WOOD_YIELD - 1, "a linha guarda o que falta")
	var second: ResourceRig = _rig(START + 3, block)
	assert_eq(second.module.peek_gather_delivered(player), 1)
	second.runner.run_steps(WOOD_MINUTES - 3)
	assert_eq(second.held(player, "wood"), 2)
	var done: ActivityReplies.GatherResult = _finish(second, player)
	assert_eq([done.quantity, done.delivered_now, second.held(player, "wood")], [WOOD_YIELD, 1, WOOD_YIELD])
	assert_eq(second.module_bytes(), straight.module_bytes(), "o mesmo estado da coleta sem interrupção")
	assert_true(second.module.peek_goods_conservation().ok)
