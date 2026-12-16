extends GutTest
## LW-160c2 (docs/modules/economy.md, 18.10): PARTIR a coleta do jogador. A partida confere em ordem e SEM escrever (a recusa não muda um byte do save, nem o hash, nem gasta ID, nem abre o nó) e só depois abre o nó (no primeiro uso), materializa a regeneração e guarda a atividade com o rendimento já calculado; a ferramenta é exigida e NÃO se gasta. Aqui: o caminho feliz pela porta do módulo (`request_start_gather`), cada recusa com o código exato, a ORDEM das sete conferências (um estado em que duas falham, para cada par vizinho), o rendimento por patamar com a conta à mão (dados reais), o piso de 1 e uma atividade por dono.
## Economia REAL (data/economy). As recusas e a ordem usam o serviço `Gathering` sobre o estado montado à mão (`ResourceRig`), porque a porta não monta nó esvaziado nem dono fechado; o fim da coleta está em `test_gather_finish.gd` e `test_gather_cancel_save.gd`.

const START: int = 1000
const WOOD: String = ResourceRig.WOOD
const ORE: String = ResourceRig.ORE
const TIER: String = ResourceRig.TIER
## O dono que nunca abriu, o `npc` (que não coleta), o mercado que recebe o que esvazia o nó e o segundo jogador.
const UNKNOWN_OWNER: int = 999
const NPC_OWNER: int = 77
const DUMP_OWNER: int = 88
const SECOND_PLAYER: int = 12
## 29 ferramentas (peso 2: o machado de pedra e 28 de lastro) pesam 58 dos 60 do jogador: sobram 2 e não cabe uma madeira (peso 5).
const FULL_BAG_TOOLS: int = 29
## A duração da coleta de madeira (10 min) e o rendimento no patamar `apprentice` (3), de `resource_nodes.json`.
const WOOD_MINUTES: int = 5
const WOOD_YIELD: int = 3

var _rigs: Array[ResourceRig] = []


func after_each() -> void:
	for rig: ResourceRig in _rigs:
		rig.release()
	_rigs.clear()


func _track(rig: ResourceRig) -> ResourceRig:
	_rigs.append(rig)
	return rig


## O que uma recusa NÃO pode mudar: os bytes do save, o próximo ID e o nó ainda fechado (ou como estava).
func _snapshot(rig: ResourceRig) -> Array:
	return [rig.bytes(), rig.next_id(), rig.state.nodes.is_pristine()]


func _assert_refused(rig: ResourceRig, done: ActivityReplies.ActivityResult, code: String, before: Array, label: String) -> void:
	assert_false(done.result.ok, "%s: deveria recusar" % label)
	assert_eq(done.result.code, code, label)
	assert_eq(done.ends_minute, 0, "%s: a recusa não tem minuto de fim" % label)
	assert_eq(_snapshot(rig), before, "%s: nada mudou (save, próximo ID e nó fechado)" % label)
	assert_eq(rig.bytes().sha256_text(), str(before[0]).sha256_text(), "%s: o mesmo hash" % label)


## O nó aberto em `START` e esvaziado por TRANSFERÊNCIA para um mercado (o estoque cai a 0 sem passar pela mochila).
func _drain(rig: ResourceRig, node_id: String) -> void:
	assert_true(rig.open(node_id, START).ok)
	assert_true(rig.state.book.open_owner(DUMP_OWNER, "market").ok)
	assert_true(rig.state.goods.transfer(rig.owner_of(node_id), DUMP_OWNER, "wood", rig.stock_of(node_id)).ok)
	assert_eq(rig.stock_of(node_id), 0)


func test_a_start_opens_the_node_on_first_use_keeps_the_tool_and_delivers_nothing() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var player: int = rig.open_player()
	assert_false(rig.module.peek_resource_node(WOOD).opened, "antes da partida o nó nem existe")
	var next_before: int = int(rig.runner.world.context.ids.serialize()["next_id"])
	var started: ActivityReplies.ActivityResult = rig.module.request_start_gather(player, WOOD, TIER)
	assert_true(started.result.ok, started.result.message)
	assert_eq(started.ends_minute, START + WOOD_MINUTES, "agora + `duration_minutes`")
	var activity: ActivityReplies.ActivityQuery = rig.module.peek_activity(player)
	assert_eq([activity.active, activity.kind, activity.target_id, activity.started_minute, activity.ends_minute, activity.remaining_minutes, activity.tier_id, activity.quantity], [true, "gather", WOOD, START, START + WOOD_MINUTES, WOOD_MINUTES, TIER, WOOD_YIELD])
	var node: ResourceNodeReplies.ResourceNodeQuery = rig.module.peek_resource_node(WOOD)
	assert_eq([node.opened, node.stock], [true, node.max_stock], "o nó abriu no primeiro uso, cheio")
	assert_eq(int(rig.runner.world.context.ids.serialize()["next_id"]), next_before + 1, "abrir o nó gastou UM ID")
	assert_eq([rig.held(player, rig.tool_good()), rig.held(player, "wood")], [1, 0], "a ferramenta CONTINUA na mochila e nada foi entregue")
	assert_true(rig.module.peek_goods_conservation().ok)


func test_an_unknown_closed_or_non_player_owner_is_not_a_gatherer() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	assert_true(rig.state.book.open_owner(NPC_OWNER, "npc").ok)
	assert_true(rig.state.goods.create(NPC_OWNER, rig.tool_good(), 1, GoodsStore.REASON_GAME_START).ok)
	var before: Array = _snapshot(rig)
	_assert_refused(rig, rig.gathering().start(UNKNOWN_OWNER, WOOD, TIER, START, rig.ids), EconomyCodes.NOT_GATHERER, before, "dono inexistente")
	_assert_refused(rig, rig.gathering().start(NPC_OWNER, WOOD, TIER, START, rig.ids), EconomyCodes.NOT_GATHERER, before, "dono do tipo npc")
	assert_true(rig.state.book.close_owner(rig.player()).ok)
	before = _snapshot(rig)
	_assert_refused(rig, rig.start(WOOD, START), EconomyCodes.NOT_GATHERER, before, "dono fechado")


func test_an_unknown_node_is_refused() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	_assert_refused(rig, rig.start("node_nope", START), EconomyCodes.UNKNOWN_NODE, _snapshot(rig), "nó fora dos dados")


func test_a_second_start_of_the_same_owner_is_busy_and_the_first_goes_on() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	assert_true(rig.start(WOOD, START).result.ok)
	var activities: Dictionary = rig.state.activities.serialize()
	_assert_refused(rig, rig.start(ORE, START + 1), EconomyCodes.ACTIVITY_BUSY, _snapshot(rig), "segunda partida do mesmo dono")
	assert_eq(rig.state.activities.serialize(), activities, "a primeira atividade continua como estava")
	assert_null(rig.state.nodes.row_of(ORE), "o minério nunca abriu")


func test_two_players_can_gather_at_the_same_node_one_each() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	assert_true(rig.state.book.open_owner(SECOND_PLAYER, "player").ok)
	assert_true(rig.state.goods.create(SECOND_PLAYER, rig.tool_good(), 1, GoodsStore.REASON_GAME_START).ok)
	assert_true(rig.start(WOOD, START).result.ok)
	var second: ActivityReplies.ActivityResult = rig.gathering().start(SECOND_PLAYER, WOOD, TIER, START + 3, rig.ids)
	assert_true(second.result.ok, second.result.message)
	assert_eq(second.ends_minute, START + 3 + WOOD_MINUTES)
	assert_eq(rig.state.activities.owner_ids().size(), 2, "uma atividade para cada jogador, no mesmo nó")


func test_a_missing_tool_is_refused_even_at_the_first_use_of_the_node() -> void:
	var rig: ResourceRig = ResourceRig.build()
	assert_true(rig.state.book.open_owner(rig.player(), ResourceRig.KIND_PLAYER).ok)
	var before: Array = _snapshot(rig)
	_assert_refused(rig, rig.start(WOOD, START), EconomyCodes.TOOL_MISSING, before, "sem ferramenta, nó fechado")
	assert_true(rig.state.nodes.is_pristine(), "o nó continua NÃO ABERTO")


func test_an_opened_and_emptied_node_is_refused() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	_drain(rig, WOOD)
	_assert_refused(rig, rig.start(WOOD, START), EconomyCodes.NODE_EMPTY, _snapshot(rig), "nó esvaziado")


func test_a_full_bag_is_refused() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip_wood_tools(FULL_BAG_TOOLS)
	_assert_refused(rig, rig.start(WOOD, START), EconomyCodes.CAPACITY_EXCEEDED, _snapshot(rig), "mochila cheia")
	assert_true(rig.state.nodes.is_pristine(), "o nó continua NÃO ABERTO")


func test_an_unknown_tier_is_refused() -> void:
	var rig: ResourceRig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	_assert_refused(rig, rig.start(WOOD, START, "grandmaster"), EconomyCodes.BAD_TIER, _snapshot(rig), "patamar desconhecido")
	assert_true(rig.state.nodes.is_pristine(), "o nó continua NÃO ABERTO")


func test_the_checks_run_in_the_contract_order_for_every_neighbour_pair() -> void:
	# 1 < 2: dono desconhecido E nó desconhecido.
	var rig: ResourceRig = ResourceRig.build()
	_assert_refused(rig, rig.gathering().start(UNKNOWN_OWNER, "node_nope", TIER, START, rig.ids), EconomyCodes.NOT_GATHERER, _snapshot(rig), "1 antes de 2")
	# 2 < 3: nó desconhecido E atividade em curso.
	rig = ResourceRig.build()
	rig.equip(rig.tool_good(), 1)
	assert_true(rig.begin_gather(WOOD, START, START + WOOD_MINUTES))
	_assert_refused(rig, rig.start("node_nope", START), EconomyCodes.UNKNOWN_NODE, _snapshot(rig), "2 antes de 3")
	# 3 < 4: atividade em curso E sem ferramenta.
	rig = ResourceRig.build()
	assert_true(rig.begin_gather(WOOD, START, START + WOOD_MINUTES))
	_assert_refused(rig, rig.start(WOOD, START), EconomyCodes.ACTIVITY_BUSY, _snapshot(rig), "3 antes de 4")
	# 4 < 5: sem ferramenta E nó esvaziado.
	rig = ResourceRig.build()
	assert_true(rig.state.book.open_owner(rig.player(), ResourceRig.KIND_PLAYER).ok)
	_drain(rig, WOOD)
	_assert_refused(rig, rig.start(WOOD, START), EconomyCodes.TOOL_MISSING, _snapshot(rig), "4 antes de 5")
	# 5 < 6: nó esvaziado E mochila cheia.
	rig = ResourceRig.build()
	rig.equip_wood_tools(FULL_BAG_TOOLS)
	_drain(rig, WOOD)
	_assert_refused(rig, rig.start(WOOD, START), EconomyCodes.NODE_EMPTY, _snapshot(rig), "5 antes de 6")
	# 6 < 7: mochila cheia E patamar desconhecido.
	rig = ResourceRig.build()
	rig.equip_wood_tools(FULL_BAG_TOOLS)
	_assert_refused(rig, rig.start(WOOD, START, "grandmaster"), EconomyCodes.CAPACITY_EXCEEDED, _snapshot(rig), "6 antes de 7")


func test_the_yield_follows_the_tier_by_hand_with_the_real_data() -> void:
	# Madeira rende 3: 3 x 10000 / 10000 = 3; 3 x 15000 / 10000 = 4 (4,5); 3 x 20000 / 10000 = 6. Minério rende 2: 2; 3; 4 (com os dados antigos, 12500 e 15000, o Profissional rendia o mesmo que o Aprendiz).
	for expected: Array in [[WOOD, "apprentice", 3], [WOOD, "professional", 4], [WOOD, "master", 6], [ORE, "apprentice", 2], [ORE, "professional", 3], [ORE, "master", 4]]:
		var rig: ResourceRig = ResourceRig.build()
		# O minério pede picareta de nível 1 (ligação pedra e bronze, S3a): a de pedra; a madeira pede machado de nível 1 (S6b): o de pedra.
		rig.equip("pickaxe_stone" if str(expected[0]) == ORE else rig.tool_good(), 1)
		var started: ActivityReplies.ActivityResult = rig.start(str(expected[0]), START, str(expected[1]))
		assert_true(started.result.ok, started.result.message)
		assert_eq(rig.state.activities.row_of(rig.player()).quantity, int(expected[2]), "%s no patamar %s" % [str(expected[0]), str(expected[1])])


func test_the_yield_never_falls_below_one() -> void:
	var rig: ResourceRig = ResourceRig.build()
	ResourceNodeBook.definition_in(rig.definitions, WOOD).yield_units = 1
	var tier: GatherTierDef = rig.definitions.gather_tiers[0]
	tier.yield_bp = 5000
	rig.equip(rig.tool_good(), 1)
	assert_true(rig.start(WOOD, START, tier.id).result.ok)
	assert_eq(rig.state.activities.row_of(rig.player()).quantity, 1, "1 x 5000 / 10000 = 0 vira 1, nunca 0")


func test_a_refusal_never_materializes_the_regrowth() -> void:
	var rig: ResourceRig = ResourceRig.build()
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(rig.definitions, WOOD)
	rig.equip_wood_tools(FULL_BAG_TOOLS)
	assert_true(rig.open(WOOD, START).ok)
	assert_true(rig.take(WOOD, 10, START).ok, "o nó perdeu 10: há regeneração por gravar")
	var later: int = START + 2 * node.regrow_minutes + 10
	_assert_refused(rig, rig.start(WOOD, later), EconomyCodes.CAPACITY_EXCEEDED, _snapshot(rig), "mochila cheia com regeneração por gravar")
	assert_eq([rig.stock_of(WOOD), rig.last_of(WOOD)], [node.max_stock - 10, START], "a projeção NÃO foi gravada")


func test_a_drained_node_with_regrowth_due_passes_the_stock_check_by_the_projection() -> void:
	var rig: ResourceRig = ResourceRig.build()
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(rig.definitions, WOOD)
	rig.equip(rig.tool_good(), 1)
	_drain(rig, WOOD)
	var later: int = START + node.regrow_minutes
	var started: ActivityReplies.ActivityResult = rig.start(WOOD, later)
	assert_true(started.result.ok, "a projeção já mostra a primeira unidade regenerada")
	assert_eq([rig.stock_of(WOOD), rig.last_of(WOOD)], [node.regrow_units, later], "e a escrita da partida materializou")


func test_a_module_without_setup_refuses_the_start_cleanly() -> void:
	var module: EconomyModule = EconomyModule.new()
	var refused: ActivityReplies.ActivityResult = module.request_start_gather(1, WOOD, TIER)
	assert_false(refused.result.ok)
	assert_eq([refused.result.code, refused.ends_minute], [EconomyCodes.DATA_INVALID, 0], "sem `setup` (sem IDs nem relógio): falha limpa, sem erro de script")
