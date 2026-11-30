extends GutTest
## LW-160b2 (docs/modules/economy.md, 18.10): o ESTADO dos nós de recurso. O nó é um dono aberto SOB DEMANDA (ID novo, estoque cheio criado com o motivo `regrowth`) e a regeneração é PREGUIÇOSA: calculada na hora, em inteiros, pelo minuto do comando (`RegrowthRule`), nunca por tick. Aqui: a abertura e a atomicidade, a conta à mão (períodos, teto, resto, unidades por período), o estoque cheio que não acumula tempo, o mesmo resultado com passos de 1, 60 e 180 minutos (como o T5 de 9.16.8) e a conservação dos bens com `regrowth`.
## As consultas e o save estão em `test_resource_node_save.gd`. Economia REAL (madeira: 40, 2 por 60 min; minério: 30, 1 por 60 min), o serviço direto sobre o `EconomyState` (o comando público de coleta é da 160c).

const START: int = 1000
const WOOD: String = ResourceRig.WOOD
const ORE: String = ResourceRig.ORE
## Os passos do T5 (1 minuto, 1 hora e 3 horas) e os dois fins: 545 (sem chegar ao teto e com resto de tempo) e 1265 (o teto antes do fim).
const STEPS: Array[int] = [1, 60, 180]
const ENDS: Array[int] = [545, 1265]


## Cada linha parte do que a anterior deixou no MESMO nó: [minuto, estoque esperado, `last_regrow_minute` esperado].
func _walk(rig: ResourceRig, node_id: String, steps: Array[Array]) -> void:
	for step: Array in steps:
		assert_true(rig.materialize(node_id, int(step[0])).ok)
		assert_eq([rig.stock_of(node_id), rig.last_of(node_id)], [int(step[1]), int(step[2])], "%s no minuto %d" % [node_id, int(step[0])])


func test_opens_on_demand_with_full_stock_and_the_regrowth_reason() -> void:
	var rig: ResourceRig = ResourceRig.build()
	var before: ResourceNodeReplies.ResourceNodeQuery = rig.service().view_of(WOOD, START)
	assert_true(before.result.ok)
	assert_false(before.opened, "antes do primeiro uso o nó não existe no estado")
	assert_eq([before.good_id, before.stock, before.max_stock, before.next_regrow_minute], ["wood", 40, 40, RegrowthRule.NONE], "a consulta mostra o estoque cheio")
	assert_true(rig.state.nodes.is_pristine())
	assert_true(rig.state.book.is_empty(), "nenhum dono")
	var first_id: int = rig.next_id()
	assert_true(rig.open(WOOD, START).ok)
	var owner_id: int = rig.owner_of(WOOD)
	assert_eq(owner_id, first_id, "o dono tem o ID novo de `ids`")
	assert_eq(rig.next_id(), first_id + 1, "um ID gasto, uma vez")
	assert_eq(rig.state.book.kind_of(owner_id), "resource_node")
	assert_eq(rig.stock_of(WOOD), 40, "abre com o estoque cheio")
	assert_eq(rig.state.goods.total_by_reason("wood", GoodsStore.REASON_REGROWTH), 40, "criado com `regrowth`")
	assert_eq(rig.state.goods.total_by_reason("wood", GoodsStore.REASON_PRODUCED), 0, "e com nenhum outro motivo")
	assert_eq(rig.last_of(WOOD), START, "`last_regrow_minute` começa em agora")
	var after: ResourceNodeReplies.ResourceNodeQuery = rig.service().view_of(WOOD, START)
	assert_true(after.opened)
	assert_eq([after.stock, after.next_regrow_minute], [40, RegrowthRule.NONE])
	var saved: String = rig.bytes()
	assert_true(rig.open(WOOD, START + 500).ok, "abrir de novo é inofensivo")
	assert_eq(rig.next_id(), first_id + 1, "abrir de novo não gasta ID")
	assert_eq(rig.bytes(), saved, "nem recria o estoque, nem mexe no relógio")
	assert_eq(rig.state.goods.total_by_reason("wood", GoodsStore.REASON_REGROWTH), 40)


func test_an_unknown_node_is_refused_and_an_unopened_node_is_left_alone() -> void:
	var rig: ResourceRig = ResourceRig.build()
	var next_id: int = rig.next_id()
	for refused: Result in [rig.open("node_nope", START), rig.materialize("node_nope", START), rig.service().view_of("node_nope", START).result]:
		assert_false(refused.ok)
		assert_eq(refused.code, EconomyCodes.UNKNOWN_NODE)
	var saved: String = rig.bytes()
	assert_true(rig.materialize(WOOD, START + 9999).ok, "materializar nó ainda não aberto: nada")
	assert_eq(rig.bytes(), saved)
	assert_eq(rig.next_id(), next_id, "nenhum ID gasto")
	assert_true(rig.state.nodes.is_pristine())


func test_the_rule_by_hand() -> void:
	# [estoque, last, agora, max_stock, unidades por período, minutos por período] -> [criadas, novo last, novo estoque]
	var cases: Array[Array] = [
		[[10, 1000, 1059, 40, 2, 60], [0, 1000, 10]],
		[[10, 1000, 1060, 40, 2, 60], [2, 1060, 12]],
		[[10, 1000, 1130, 40, 2, 60], [4, 1120, 14]],
		[[10, 1120, 1179, 40, 2, 60], [0, 1120, 10]],
		[[35, 1000, 1300, 40, 2, 60], [5, 1300, 40]],
		[[38, 1000, 1075, 40, 2, 60], [2, 1075, 40]],
		[[40, 1000, 1600, 40, 2, 60], [0, 1600, 40]],
		[[0, 2000, 2427, 30, 1, 60], [7, 2420, 7]],
		[[10, 1000, 900, 40, 2, 60], [0, 1000, 10]],
		[[10, 1000, 1005, 40, 3, 5], [3, 1005, 13]],
		# Cheio e `agora` ANTES do relógio do nó: o relógio nunca recua.
		[[40, 2000, 1500, 40, 2, 60], [0, 2000, 40]],
		# Estoque acima do teto (save corrompido): o que falta tem piso 0, então nada nasce nem fica negativo.
		[[45, 1000, 1200, 40, 2, 60], [0, 1200, 45]],
	]
	for entry: Array in cases:
		var given: Array[int] = []
		given.assign(entry[0])
		var outcome: RegrowthRule.Outcome = RegrowthRule.apply(given[0], given[1], given[2], given[3], given[4], given[5])
		assert_eq([outcome.units, outcome.last_regrow_minute, outcome.stock], entry[1], "caso %s" % str(given))
	var running: RegrowthRule.Outcome = RegrowthRule.apply(10, 1000, 1130, 40, 2, 60)
	assert_eq(RegrowthRule.next_regrow_minute(running, 40, 60), 1180, "a próxima unidade vem 60 min depois do relógio novo")
	var full: RegrowthRule.Outcome = RegrowthRule.apply(35, 1000, 1300, 40, 2, 60)
	assert_eq(RegrowthRule.next_regrow_minute(full, 40, 60), RegrowthRule.NONE, "cheio: nenhuma")


func test_regrowth_by_hand_two_units_an_hour_on_the_wood_node() -> void:
	var rig: ResourceRig = ResourceRig.build()
	assert_true(rig.open(WOOD, START).ok)
	assert_true(rig.take(WOOD, 30, START).ok)
	assert_eq([rig.stock_of(WOOD), rig.last_of(WOOD)], [10, START], "o jogador levou 30 de 40")
	_walk(rig, WOOD, [[1059, 10, 1000], [1060, 12, 1060], [1119, 12, 1060], [1190, 16, 1180], [1239, 16, 1180], [1240, 18, 1240], [1840, 38, 1840], [1900, 40, 1900], [2900, 40, 2900]])


func test_regrowth_by_hand_one_unit_an_hour_on_the_ore_node() -> void:
	var rig: ResourceRig = ResourceRig.build()
	assert_true(rig.open(ORE, START).ok)
	assert_true(rig.take(ORE, 30, START).ok)
	assert_eq(rig.stock_of(ORE), 0, "o nó esvaziado")
	_walk(rig, ORE, [[1059, 0, 1000], [1060, 1, 1060], [1493, 8, 1480], [1539, 8, 1480], [1540, 9, 1540], [4000, 30, 4000]])


func test_a_full_node_does_not_accumulate_time() -> void:
	# 10 horas e 37 minutos: NÃO é múltiplo de `regrow_minutes` (60), então um relógio que só andasse `períodos x 60` ficaria 37 minutos atrás de agora e este teste reprovaria (com 600 os dois coincidiriam).
	const FULL_FOR: int = 637
	var rig: ResourceRig = ResourceRig.build()
	assert_true(rig.open(WOOD, START).ok)
	# O nó fica cheio; o jogador chega e leva 10: o comando materializa ANTES e o cheio leva o relógio a agora.
	assert_true(rig.take(WOOD, 10, START + FULL_FOR).ok)
	assert_eq(rig.last_of(WOOD), START + FULL_FOR, "cheio não acumula tempo: o relógio foi a agora, sem o resto de tempo")
	assert_eq(rig.stock_of(WOOD), 30)
	assert_true(rig.materialize(WOOD, START + FULL_FOR + 59).ok)
	assert_eq(rig.stock_of(WOOD), 30, "conta do minuto do esvaziamento, não das 10 horas")
	assert_true(rig.materialize(WOOD, START + FULL_FOR + 60).ok)
	assert_eq(rig.stock_of(WOOD), 32)
	assert_eq(rig.last_of(WOOD), START + FULL_FOR + 60)


## Abre os dois nós, o jogador leva 30 de madeira e 10 de minério no minuto de abertura e o tempo corre em passos de `step` minutos até `end` minutos depois (com uma conferência final no fim exato).
func _run_path(step: int, end: int) -> Array:
	var rig: ResourceRig = ResourceRig.build()
	var all_ok: bool = rig.open(WOOD, START).ok and rig.open(ORE, START).ok and rig.take(WOOD, 30, START).ok and rig.take(ORE, 10, START).ok
	var minute: int = START + step
	while minute <= START + end:
		all_ok = all_ok and rig.materialize(WOOD, minute).ok and rig.materialize(ORE, minute).ok
		minute += step
	all_ok = all_ok and rig.materialize(WOOD, START + end).ok and rig.materialize(ORE, START + end).ok
	assert_true(all_ok, "o caminho (passo %d, fim %d) não falhou" % [step, end])
	return [rig.bytes(), rig.stock_of(WOOD), rig.last_of(WOOD), rig.stock_of(ORE), rig.last_of(ORE)]


func test_the_result_does_not_depend_on_the_step_size() -> void:
	var by_end: Dictionary[int, Array] = {}
	for end: int in ENDS:
		by_end[end] = _run_path(STEPS[0], end)
		for step: int in STEPS.slice(1):
			assert_eq(_run_path(step, end), by_end[end], "o mesmo save e os mesmos números no passo de %d (fim em %d)" % [step, end])
	assert_eq(by_end[545].slice(1), [28, 1540, 29, 1540], "9 períodos: +18 de madeira e +9 de minério; o resto de 5 minutos fica no relógio")
	assert_eq(by_end[1265].slice(1), [40, START + 1265, 30, START + 1265], "o teto: os dois cheios, relógio em agora (o minuto do fim)")


func test_conservation_closes_with_regrowth() -> void:
	var rig: ResourceRig = ResourceRig.build()
	assert_true(rig.open(WOOD, START).ok)
	assert_true(rig.give(WOOD, 10, START).ok, "10 de madeira (50 de peso) cabem no jogador (60)")
	assert_true(rig.take(WOOD, 20, START + 5).ok)
	assert_eq(rig.stock_of(WOOD), 10)
	assert_true(rig.materialize(WOOD, START + 135).ok)
	assert_eq(rig.stock_of(WOOD), 14, "2 períodos de 60 min desde o relógio do nó: +4")
	assert_true(EconomyQueries.peek_goods_conservation(rig.state).ok, "os bens fecham")
	var rows: Array[Dictionary] = rig.state.goods.conservation_rows()
	assert_eq(rows.size(), 1, "só a madeira teve movimento")
	assert_eq([rows[0]["good_id"], rows[0]["created"], rows[0]["destroyed"], rows[0]["in_stock"], rows[0]["ok"]], ["wood", 44, 20, 24, true])
	assert_eq(rig.state.goods.total_by_reason("wood", GoodsStore.REASON_REGROWTH), 44, "tudo o que nasceu foi `regrowth`")
	assert_eq(rig.stock_of(WOOD), 40 - 10 - 20 + 4, "o estoque do nó ganhou só o que o `regrowth` criou")
	var problems: Array[String] = EconomyPersistence.validation_problems(rig.state)
	assert_eq(problems.size(), 0, str(problems))


func test_opening_is_atomic_when_the_stock_does_not_fit() -> void:
	var probe: ResourceRig = ResourceRig.build()
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(probe.definitions, WOOD)
	var full_weight: int = node.max_stock * probe.state.goods.weight_per_unit(node.good_id)
	var small: ResourceRig = ResourceRig.build(full_weight - 1)
	var next_id: int = small.next_id()
	var refused: Result = small.open(WOOD, START)
	assert_false(refused.ok)
	assert_eq(refused.code, EconomyCodes.CAPACITY_EXCEEDED)
	assert_eq(small.next_id(), next_id, "nenhum ID gasto")
	assert_true(small.state.book.is_empty(), "nenhum dono novo")
	assert_true(small.state.goods.is_pristine(), "nenhum bem criado")
	assert_true(small.state.nodes.is_pristine())
	assert_false(small.service().view_of(WOOD, START).opened)
	var exact: ResourceRig = ResourceRig.build(full_weight)
	assert_true(exact.open(WOOD, START).ok, "a capacidade exata basta")
	assert_eq(exact.stock_of(WOOD), node.max_stock)


func test_opening_refuses_an_owner_kind_that_is_missing_or_has_money_without_spending_an_id() -> void:
	var missing: ResourceRig = ResourceRig.build()
	var kept: Array[OwnerKindDef] = []
	for kind: OwnerKindDef in missing.definitions.kinds:
		if kind.id != ResourceNodeBook.KIND_NODE:
			kept.append(kind)
	missing.definitions.kinds = kept
	var rich: ResourceRig = ResourceRig.build()
	for kind: OwnerKindDef in rich.definitions.kinds:
		if kind.id == ResourceNodeBook.KIND_NODE:
			kind.initial_balance = 5
	for rig: ResourceRig in [missing, rich]:
		var next_id: int = rig.next_id()
		var refused: Result = rig.open(WOOD, START)
		assert_false(refused.ok)
		assert_eq(refused.code, EconomyCodes.DATA_INVALID)
		assert_eq(rig.next_id(), next_id, "nenhum ID gasto")
		assert_true(rig.state.book.is_empty())
		assert_true(rig.state.nodes.is_pristine())


func test_opening_refuses_a_node_whose_good_is_unknown_without_spending_an_id() -> void:
	var rig: ResourceRig = ResourceRig.build()
	var unknown_good: Array[ResourceNodeDef] = [ResourceNodeDef.new("node_bad", "no_such_good", "poi_bad", 10, 1, 60, 1, 10, 5, "tool")]
	rig.definitions.resource_nodes = unknown_good
	var next_id: int = rig.next_id()
	var refused: Result = rig.open("node_bad", START)
	assert_false(refused.ok)
	assert_eq(refused.code, EconomyCodes.UNKNOWN_GOOD)
	assert_eq(rig.next_id(), next_id, "nenhum ID gasto")
	assert_true(rig.state.book.is_empty(), "nenhum dono novo")
	assert_true(rig.state.nodes.is_pristine())


func test_a_failure_creating_the_stock_is_not_ignored() -> void:
	# A madeira cheia pesa 200. O `GoodsStore` do estado guarda o tipo de capacidade 199, mas a conferência prévia do serviço lê a lista de tipos das definições, trocada aqui por um tipo de 1000: só a CRIAÇÃO do estoque falha.
	var rig: ResourceRig = ResourceRig.build(199)
	var swapped: Array[OwnerKindDef] = []
	for kind: OwnerKindDef in rig.definitions.kinds:
		swapped.append(OwnerKindDef.new(kind.id, 1000, 0) if kind.id == ResourceNodeBook.KIND_NODE else kind)
	rig.definitions.kinds = swapped
	var refused: Result = rig.open(WOOD, START)
	assert_false(refused.ok, "a falha da criação do estoque volta para quem chamou")
	assert_eq(refused.code, EconomyCodes.CAPACITY_EXCEEDED)
	assert_true(rig.state.nodes.is_pristine(), "e o nó não entra no livro")
