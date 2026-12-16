extends GutTest
## E4-1 (contrato 18.14, R19 e R20): as LEITURAS e o texto da ferramenta por tipo e nível. Os nós (`peek_resource_node` e `peek_resource_nodes`) trazem `tool_good_id` (a forma antiga), `tool_kind` e `min_tool_level`; a atividade (`peek_activity`) traz o `tool_good_id` que a coleta guardou; os bens (`peek_good`) trazem `tool_kind`, `tool_level`, `work_time_bp` e `yield_bonus`; a ponte (`peek_gather_nodes`) repassa o requisito do nó. Com os dados REAIS de hoje tudo fica nos padrões (a ferramenta é o bem exato `tool`, sem tipo nem nível); a forma nova aparece com bens e nós de teste (`tests/unit/support/tool_level_rig.gd`).
## A recusa por nível tem a chave de texto `gather.tool_level_too_low` (o texto final é da UX/UI) em `data/text/pt_br.json`, no mapa de recusas da ponte.

const ToolRig = preload("res://tests/unit/support/tool_level_rig.gd")
const START: int = 1000
const KEY_LEVEL_TOO_LOW: String = "gather.tool_level_too_low"

var _rigs: Array[ResourceRig] = []
var _host: SimulationHostNode
var _app: GameAppNode


func after_each() -> void:
	for rig: ResourceRig in _rigs:
		rig.release()
	_rigs.clear()
	if _host != null:
		_app.free()
		if _host.runner != null:
			_host.runner.finish()
		_host.free()
		_host = null


func _track(rig: ResourceRig) -> ResourceRig:
	_rigs.append(rig)
	return rig


## O módulo da economia (`EconomyModule` num runner só com ele, como `ResourceRig.with_module`) sobre as definições de teste: bens-ferramenta e nós por tipo e nível mais os dados reais.
func _module_with_test_data() -> ResourceRig:
	var rig: ResourceRig = _track(ToolRig.build())
	rig.module = EconomyModule.new(false, rig.definitions)
	rig.runner = SimulationRunner.new(ResourceRig.SEED, START)
	assert_true(rig.runner.register_module("economy", rig.module).ok, "o módulo registra")
	rig.runner.start_new_game()
	return rig


## S3a (ligação pedra e bronze): as ferramentas por tipo e nível reais ([tool_kind, tool_level, work_time_bp, yield_bonus]; as quatro picaretas e, na S6b, os quatro machados) e o requisito dos nós reais ([tool_kind, min_tool_level, tool_good_id]): a madeira pede machado nível 1 (S6b; antes, o bem `tool` exato), o minério picareta nível 1 e o minério de ferro nível 2.
const LEVELED_GOODS: Dictionary = {"pickaxe_stone": ["pickaxe", 1, 10000, 0], "pickaxe_bronze": ["pickaxe", 2, 8000, 0], "pickaxe_iron": ["pickaxe", 3, 8000, 1], "pickaxe_steel": ["pickaxe", 4, 6500, 1], "axe_stone": ["axe", 1, 10000, 0], "axe_bronze": ["axe", 2, 8000, 0], "axe_iron": ["axe", 3, 8000, 1], "axe_steel": ["axe", 4, 6500, 1]}
const REAL_NODES: Dictionary = {"node_wood_a": ["axe", 1, ""], "node_ore_b": ["pickaxe", 1, ""], "node_iron_c": ["pickaxe", 2, ""]}


## Os campos do requisito de cada nó da lista, por `node_id`: [tool_kind, min_tool_level, tool_good_id].
func _requirements_of(rows: Array[ResourceNodeReplies.ResourceNodeQuery]) -> Dictionary:
	var found: Dictionary = {}
	for row: ResourceNodeReplies.ResourceNodeQuery in rows:
		found[row.node_id] = [row.tool_kind, row.min_tool_level, row.tool_good_id]
	return found


func _entries_requirements(entries: Array[BridgePlayerGatheringReplies.GatherNodeEntry]) -> Dictionary:
	var found: Dictionary = {}
	for entry: BridgePlayerGatheringReplies.GatherNodeEntry in entries:
		found[entry.node_id] = [entry.tool_kind, entry.min_tool_level, entry.tool_good_id]
	return found


func test_with_the_real_data_only_the_four_pickaxes_and_the_four_axes_carry_the_new_read_fields_and_the_rest_stays_at_the_default() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	for good: GoodDef in rig.definitions.goods:
		var read: EconomyReplies.GoodQuery = rig.module.peek_good(good.id)
		assert_true(read.result.ok, read.result.message)
		assert_eq([read.tool_kind, read.tool_level, read.work_time_bp, read.yield_bonus], LEVELED_GOODS.get(good.id, ["", 0, GoodDef.FULL_WORK_TIME_BP, 0]), "o bem '%s' só tem tipo e nível se o dado disser (as quatro picaretas e os quatro machados)" % good.id)
	var listed: ResourceNodeReplies.ResourceNodesQuery = rig.module.peek_resource_nodes()
	assert_true(listed.result.ok)
	assert_eq(listed.rows.size(), rig.definitions.resource_nodes.size(), "todos os nós")
	for row: ResourceNodeReplies.ResourceNodeQuery in listed.rows:
		var node: ResourceNodeDef = ResourceNodeBook.definition_in(rig.definitions, row.node_id)
		assert_eq(not node.tool_good_id.is_empty(), row.tool_kind.is_empty(), "o nó pede OU o bem exato OU tipo e nível (R5), nunca nenhum")
		assert_eq([row.tool_kind, row.min_tool_level, row.tool_good_id], REAL_NODES[row.node_id], "o nó '%s' pede o que o dado manda" % row.node_id)
		assert_eq(rig.module.peek_resource_node(row.node_id).tool_good_id, node.tool_good_id, "a consulta de um nó diz o mesmo")
	var player: int = rig.gather_start()
	var activity: ActivityReplies.ActivityQuery = rig.module.peek_activity(player)
	assert_true(activity.active, "a coleta de madeira partiu")
	assert_eq(activity.tool_good_id, rig.tool_good(), "a coleta da madeira (nó por tipo e nível, S6b) guarda o machado que usou; a do nó da forma antiga, sem ferramenta guardada, está em test_gather_tool_levels")
	assert_eq(rig.module.peek_activity(player + 1000).tool_good_id, "", "dono sem atividade: vazio")


func test_with_the_real_data_the_bridge_nodes_stay_at_the_defaults() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START))
	var listed: BridgePlayerGatheringReplies.GatherNodesReply = BridgePlayerGathering.nodes(rig.module)
	assert_true(listed.result.ok, listed.result.message)
	assert_eq(listed.nodes.size(), rig.definitions.resource_nodes.size())
	for entry: BridgePlayerGatheringReplies.GatherNodeEntry in listed.nodes:
		assert_eq([entry.tool_kind, entry.min_tool_level, entry.tool_good_id], REAL_NODES[entry.node_id], "a linha do nó '%s'" % entry.node_id)


func test_the_real_bridge_entry_point_lists_the_requirement_of_the_real_nodes() -> void:
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.start_default_game(_host)
	var listed: BridgePlayerGatheringReplies.GatherNodesReply = _app.peek_bridge().peek_gather_nodes()
	assert_true(listed.result.ok, listed.result.message)
	assert_false(listed.nodes.is_empty(), "os nós reais")
	for entry: BridgePlayerGatheringReplies.GatherNodeEntry in listed.nodes:
		assert_eq([entry.tool_kind, entry.min_tool_level, entry.tool_good_id], REAL_NODES[entry.node_id], "o nó real '%s' pede o que o dado manda (a madeira machado nível 1, o minério picareta nível 1)" % entry.node_id)


func test_the_new_form_shows_in_the_node_good_and_bridge_reads() -> void:
	var rig: ResourceRig = _module_with_test_data()
	var expected: Dictionary = {
		ToolRig.NODE_1: [ToolRig.KIND, 1, ""],
		ToolRig.NODE_2: [ToolRig.KIND, 2, ""],
		ToolRig.NODE_3: [ToolRig.KIND, 3, ""],
		ToolRig.NODE_SMALL: [ToolRig.KIND, 1, ""],
		ToolRig.NODE_QUICK: [ToolRig.KIND, 1, ""],
		ResourceRig.WOOD: ["axe", 1, ""],
		ToolRig.NODE_OLD: ["", 0, "tool"],
		ResourceRig.ORE: ["pickaxe", 1, ""],
		"node_iron_c": ["pickaxe", 2, ""],
	}
	var node: ResourceNodeReplies.ResourceNodeQuery = rig.module.peek_resource_node(ToolRig.NODE_2)
	assert_true(node.result.ok, node.result.message)
	assert_eq([node.tool_kind, node.min_tool_level, node.tool_good_id], [ToolRig.KIND, 2, ""], "a consulta de um nó novo")
	var listed: ResourceNodeReplies.ResourceNodesQuery = rig.module.peek_resource_nodes()
	assert_eq(_requirements_of(listed.rows), expected, "a lista de nós: a forma nova e a antiga lado a lado")
	var bridge: BridgePlayerGatheringReplies.GatherNodesReply = BridgePlayerGathering.nodes(rig.module)
	assert_true(bridge.result.ok, bridge.result.message)
	assert_eq(_entries_requirements(bridge.nodes), expected, "a ponte repassa o requisito de cada nó")
	var pick: EconomyReplies.GoodQuery = rig.module.peek_good(ToolRig.PICK_2)
	assert_true(pick.result.ok, pick.result.message)
	assert_eq([pick.good_id, pick.tool_kind, pick.tool_level, pick.work_time_bp, pick.yield_bonus], [ToolRig.PICK_2, ToolRig.KIND, 2, 8000, 1], "o bem-ferramenta")
	assert_eq(pick.category, GoodDef.CATEGORY_TOOL)
	var unknown: EconomyReplies.GoodQuery = rig.module.peek_good("good_that_does_not_exist")
	assert_eq(unknown.result.code, EconomyCodes.UNKNOWN_GOOD)
	assert_eq([unknown.tool_kind, unknown.tool_level, unknown.work_time_bp, unknown.yield_bonus], ["", 0, GoodDef.FULL_WORK_TIME_BP, 0], "bem desconhecido: os padrões")


func test_the_activity_read_shows_the_tool_the_gather_kept() -> void:
	var rig: ResourceRig = ToolRig.build()
	rig.equip(ToolRig.PICK_3, 1)
	var started: ActivityReplies.ActivityResult = rig.start(ToolRig.NODE_1, START)
	assert_true(started.result.ok, started.result.message)
	var player: int = rig.player()
	var activity: ActivityReplies.ActivityQuery = EconomyQueries.peek_activity(rig.state, player, START)
	assert_eq([activity.active, activity.kind, activity.target_id, activity.tool_good_id], [true, "gather", ToolRig.NODE_1, ToolRig.PICK_3])
	assert_eq([activity.ends_minute, activity.quantity], [started.ends_minute, 4], "os campos de sempre seguem a ferramenta (tempo e rendimento)")
	assert_eq(EconomyQueries.peek_activity(rig.state, player + 1000, START).tool_good_id, "", "dono sem atividade: vazio")


func test_the_replies_built_with_fewer_arguments_keep_the_defaults() -> void:
	var good: EconomyReplies.GoodQuery = EconomyReplies.GoodQuery.new(Result.success(), "g", "", 0, 5, 2, "tool")
	assert_eq([good.tool_kind, good.tool_level, good.work_time_bp, good.yield_bonus], ["", 0, GoodDef.FULL_WORK_TIME_BP, 0])
	assert_eq(ActivityReplies.ActivityQuery.new(Result.success()).tool_good_id, "")
	var node: ResourceNodeReplies.ResourceNodeQuery = ResourceNodeReplies.ResourceNodeQuery.new(Result.success())
	assert_eq([node.tool_good_id, node.tool_kind, node.min_tool_level], ["", "", 0])
	var entry: BridgePlayerGatheringReplies.GatherNodeEntry = BridgePlayerGatheringReplies.GatherNodeEntry.new("n", "p", "g", 1, 2, true)
	assert_eq([entry.tool_kind, entry.min_tool_level, entry.tool_good_id], ["", 0, ""])


func test_the_level_refusal_has_its_own_text_key_in_the_texts() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(EconomyCodes.TOOL_LEVEL_TOO_LOW, "ECON_TOOL_LEVEL_TOO_LOW")
	assert_ne(EconomyCodes.TOOL_LEVEL_TOO_LOW, EconomyCodes.TOOL_MISSING, "outro código, na mesma etapa")
	var refusal: Result = Result.failure(EconomyCodes.TOOL_LEVEL_TOO_LOW, "recusa de teste")
	assert_eq(BridgePlayerGatheringReplies.StartReply.new(refusal).text_key, KEY_LEVEL_TOO_LOW)
	assert_eq(BridgePlayerGatheringReplies.FinishReply.new(refusal).text_key, KEY_LEVEL_TOO_LOW)
	assert_true(loaded.texts.has_key(KEY_LEVEL_TOO_LOW), "Falta a chave '%s' em data/text/pt_br.json." % KEY_LEVEL_TOO_LOW)
	assert_ne(loaded.texts.get_text(KEY_LEVEL_TOO_LOW), "[%s]" % KEY_LEVEL_TOO_LOW, "A chave devolveu a própria chave.")
	assert_ne(loaded.texts.get_text(KEY_LEVEL_TOO_LOW), loaded.texts.get_text("gather.tool_missing"), "o texto da falta de nível não é o da falta de ferramenta")
	var missing: Result = Result.failure(EconomyCodes.TOOL_MISSING, "recusa de teste")
	assert_eq(BridgePlayerGatheringReplies.StartReply.new(missing).text_key, "gather.tool_missing", "a recusa de hoje segue com o texto de hoje")
