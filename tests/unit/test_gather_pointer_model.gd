extends GutTest
## UI-G6 (coleta: achar): o modelo puro da seta da coleta (`GatherPointerModel`): escolhe, para cada bem que um nó de recurso dá, o ponto de coleta mais perto do jogador (de preferência com estoque) e conta o rumo pela frente da câmera no plano do chão e a distância mostrada. Só cópias da ponte (`PointReply` e `GatherNodeEntry`) e contas; sem cena, sem ponte de verdade.

const WOOD: String = "wood"
const ORE: String = "ore"
const FULL: int = 10
const EMPTY: int = 0
const MAX_STOCK: int = 40
const TOLERANCE: float = 0.0001
## O alcance da interação, o mesmo da simulação (a ponte o repassa em cada ponto).
const REACH_M: float = InteractionService.INTERACT_REACH_M


func _point(id: String, x: float, z: float) -> BridgeReplies.PointReply:
	return BridgeReplies.PointReply.new(PointOfInterest.new(id, "wood_node", Vector3(x, 7.0, z), "poi.test"))


func _node(id: String, poi: String, good: String, stock: int) -> BridgePlayerGatheringReplies.GatherNodeEntry:
	return BridgePlayerGatheringReplies.GatherNodeEntry.new(id, poi, good, stock, MAX_STOCK, true)


func _choose(points: Array[BridgeReplies.PointReply], nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry], from: Vector2) -> Array[GatherPointerModel.Target]:
	return GatherPointerModel.choose(points, nodes, from)


func test_chooses_the_nearest_point_of_each_good() -> void:
	var points: Array[BridgeReplies.PointReply] = [_point("p_wood_far", 300.0, 100.0), _point("p_wood_near", 100.0, 100.0), _point("p_ore", 500.0, 500.0)]
	var nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [_node("n_wood_far", "p_wood_far", WOOD, FULL), _node("n_wood_near", "p_wood_near", WOOD, FULL), _node("n_ore", "p_ore", ORE, FULL)]
	var chosen: Array[GatherPointerModel.Target] = _choose(points, nodes, Vector2(120.0, 100.0))
	assert_eq(chosen.size(), 2, "um alvo por bem (madeira e minério)")
	assert_eq(chosen[0].good_id, WOOD)
	assert_eq(chosen[0].poi_id, "p_wood_near", "dos dois bosques, o mais perto")
	assert_eq(chosen[1].good_id, ORE)
	var far_side: Array[GatherPointerModel.Target] = _choose(points, nodes, Vector2(290.0, 100.0))
	assert_eq(far_side[0].poi_id, "p_wood_far", "andando para o outro lado, o mais perto muda")


func test_target_keeps_the_ground_position_the_reach_and_the_node() -> void:
	var points: Array[BridgeReplies.PointReply] = [_point("p_wood", 225.0, 575.0)]
	var nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [_node("n_wood", "p_wood", WOOD, FULL)]
	var target: GatherPointerModel.Target = _choose(points, nodes, Vector2.ZERO)[0]
	assert_eq(target.position, Vector2(225.0, 575.0), "x e z do ponto (a altura não entra)")
	assert_eq(target.reach_m, REACH_M, "o alcance é o da ponte")
	assert_eq(target.node_id, "n_wood")
	assert_true(target.has_stock)


func test_prefers_a_node_with_stock_over_a_nearer_empty_one() -> void:
	var points: Array[BridgeReplies.PointReply] = [_point("p_near_empty", 110.0, 100.0), _point("p_far_full", 400.0, 100.0)]
	var nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [_node("n_empty", "p_near_empty", WOOD, EMPTY), _node("n_full", "p_far_full", WOOD, FULL)]
	var target: GatherPointerModel.Target = _choose(points, nodes, Vector2(100.0, 100.0))[0]
	assert_eq(target.poi_id, "p_far_full", "o bosque vazio não serve de alvo se há outro com madeira")
	assert_true(target.has_stock)


func test_falls_back_to_the_nearest_empty_node_and_marks_it() -> void:
	var points: Array[BridgeReplies.PointReply] = [_point("p_a", 110.0, 100.0), _point("p_b", 400.0, 100.0)]
	var nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [_node("n_a", "p_a", WOOD, EMPTY), _node("n_b", "p_b", WOOD, EMPTY)]
	var target: GatherPointerModel.Target = _choose(points, nodes, Vector2(100.0, 100.0))[0]
	assert_eq(target.poi_id, "p_a", "todos vazios: o mais perto")
	assert_false(target.has_stock, "e a linha sabe que está sem estoque")


func test_skips_a_node_whose_point_the_bridge_did_not_list() -> void:
	var points: Array[BridgeReplies.PointReply] = [_point("p_known", 400.0, 100.0)]
	var nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [_node("n_lost", "p_unknown", WOOD, FULL), _node("n_known", "p_known", WOOD, FULL), _node("n_ore_lost", "p_unknown_2", ORE, FULL)]
	var chosen: Array[GatherPointerModel.Target] = _choose(points, nodes, Vector2.ZERO)
	assert_eq(chosen.size(), 1, "o bem sem nenhum ponto conhecido não ganha linha")
	assert_eq(chosen[0].poi_id, "p_known")


func test_equally_near_nodes_keep_the_first_one() -> void:
	var points: Array[BridgeReplies.PointReply] = [_point("p_first", 90.0, 100.0), _point("p_second", 110.0, 100.0)]
	var nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [_node("n_first", "p_first", WOOD, FULL), _node("n_second", "p_second", WOOD, FULL)]
	var target: GatherPointerModel.Target = _choose(points, nodes, Vector2(100.0, 100.0))[0]
	assert_eq(target.poi_id, "p_first", "a 10 m dos dois: fica o que veio primeiro (a escolha não pula de um lado a outro)")


func test_empty_inputs_give_no_target() -> void:
	var no_points: Array[BridgeReplies.PointReply] = []
	var no_nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = []
	var points: Array[BridgeReplies.PointReply] = [_point("p", 1.0, 1.0)]
	var nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [_node("n", "p", WOOD, FULL)]
	assert_eq(_choose(no_points, no_nodes, Vector2.ZERO).size(), 0)
	assert_eq(_choose(points, no_nodes, Vector2.ZERO).size(), 0, "sem nós, nada a apontar")
	assert_eq(_choose(no_points, nodes, Vector2.ZERO).size(), 0, "sem pontos, nada a apontar")


func test_goods_keep_the_order_in_which_they_first_appear() -> void:
	var points: Array[BridgeReplies.PointReply] = [_point("p_ore", 10.0, 10.0), _point("p_wood", 20.0, 20.0)]
	var nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = [_node("n_ore", "p_ore", ORE, FULL), _node("n_wood", "p_wood", WOOD, FULL)]
	var chosen: Array[GatherPointerModel.Target] = _choose(points, nodes, Vector2.ZERO)
	assert_eq(chosen[0].good_id, ORE)
	assert_eq(chosen[1].good_id, WOOD, "a ordem das linhas é a dos nós, não a da distância")


func test_ground_of_drops_the_height() -> void:
	assert_eq(GatherPointerModel.ground_of(Vector3(3.0, 99.0, 4.0)), Vector2(3.0, 4.0))


func test_bearing_is_zero_ahead_positive_to_the_right_and_negative_to_the_left() -> void:
	var from: Vector2 = Vector2(100.0, 100.0)
	var north: Vector2 = Vector2(0.0, -1.0)
	assert_almost_eq(GatherPointerModel.bearing(from, north, Vector2(100.0, 40.0)), 0.0, TOLERANCE, "à frente")
	assert_almost_eq(GatherPointerModel.bearing(from, north, Vector2(160.0, 100.0)), PI / 2.0, TOLERANCE, "olhando o norte, o leste fica à direita")
	assert_almost_eq(GatherPointerModel.bearing(from, north, Vector2(40.0, 100.0)), -PI / 2.0, TOLERANCE, "e o oeste, à esquerda")
	assert_almost_eq(absf(GatherPointerModel.bearing(from, north, Vector2(100.0, 160.0))), PI, TOLERANCE, "atrás")
	var east: Vector2 = Vector2(1.0, 0.0)
	assert_almost_eq(GatherPointerModel.bearing(from, east, Vector2(100.0, 40.0)), -PI / 2.0, TOLERANCE, "olhando o leste, o norte fica à esquerda")


func test_bearing_without_a_direction_or_a_distance_is_zero() -> void:
	var from: Vector2 = Vector2(5.0, 5.0)
	assert_eq(GatherPointerModel.bearing(from, Vector2(0.0, -1.0), from), 0.0, "em cima do ponto não há rumo")
	assert_eq(GatherPointerModel.bearing(from, Vector2.ZERO, Vector2(50.0, 5.0)), 0.0, "sem frente não há rumo")


func test_forward_follows_where_the_camera_looks_on_the_ground() -> void:
	var north: Vector2 = GatherPointerModel.forward_of(Basis.IDENTITY)
	assert_almost_eq(north.x, 0.0, TOLERANCE)
	assert_almost_eq(north.y, -1.0, TOLERANCE, "sem giro, a câmera olha o norte (-z)")
	var west: Vector2 = GatherPointerModel.forward_of(Basis(Vector3.UP, PI / 2.0))
	assert_almost_eq(west.x, -1.0, TOLERANCE, "girada 90 graus para a esquerda, olha o oeste")
	assert_almost_eq(west.y, 0.0, TOLERANCE)
	var tilted: Vector2 = GatherPointerModel.forward_of(Basis(Vector3.RIGHT, -PI / 4.0))
	assert_almost_eq(tilted.length(), 1.0, TOLERANCE, "inclinada para baixo, a frente no chão ainda tem comprimento 1")
	assert_almost_eq(tilted.y, -1.0, TOLERANCE)


func test_forward_looking_straight_down_falls_back_to_the_north() -> void:
	var down: Basis = Basis.looking_at(Vector3.DOWN, Vector3.FORWARD)
	assert_eq(GatherPointerModel.forward_of(down), Vector2(0.0, -1.0), "olhando reto para baixo não há frente no chão: o norte")


func test_rounded_meters_goes_in_steps_of_five() -> void:
	assert_eq(GatherPointerModel.rounded_meters(0.0), 0)
	assert_eq(GatherPointerModel.rounded_meters(2.4), 0)
	assert_eq(GatherPointerModel.rounded_meters(2.6), 5)
	assert_eq(GatherPointerModel.rounded_meters(7.4), 5)
	assert_eq(GatherPointerModel.rounded_meters(7.6), 10)
	assert_eq(GatherPointerModel.rounded_meters(123.0), 125)
	assert_eq(GatherPointerModel.rounded_meters(1000.0), 1000)
