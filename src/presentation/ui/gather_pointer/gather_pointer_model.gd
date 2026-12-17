class_name GatherPointerModel
extends RefCounted
## O modelo da seta da coleta (só apresentação): de CADA bem que um nó de recurso dá (madeira, minério...), o ponto de coleta mais perto do jogador, com a distância e o rumo em relação ao que a câmera olha. Só lê CÓPIAS da ponte (`PointReply` e `GatherNodeEntry`) e faz contas no plano do chão (x e z); sem nó, sem regra de jogo e sem sorteio. Quem desenha é a `GatherPointerView`.

## O passo (m) da distância mostrada: o número não pisca a cada passo do jogador.
const STEP_M: int = 5
## Abaixo deste comprimento ao quadrado um vetor conta como nulo (sem rumo).
const NULL_LENGTH_SQ: float = 0.0001
## Para onde a câmera "olha" quando olha reto para baixo ou para cima (sem frente no chão): o norte do mapa (-z).
const NORTH: Vector2 = Vector2(0.0, -1.0)


## O alvo de um bem: o nó e o ponto dele, onde ele fica no chão (x e z, em metros), a que distância o jogador o alcança e se o nó ainda tem estoque.
class Target:
	extends RefCounted

	var good_id: String
	var node_id: String
	var poi_id: String
	var position: Vector2
	var reach_m: float
	var has_stock: bool

	func _init(node: BridgePlayerGatheringReplies.GatherNodeEntry, point: BridgeReplies.PointReply) -> void:
		good_id = node.good_id
		node_id = node.node_id
		poi_id = node.poi_id
		position = Vector2(point.x, point.z)
		reach_m = point.reach_m
		has_stock = node.stock > 0


## Um alvo por bem, na ordem em que o bem aparece nos nós: o nó mais perto de `from` (x e z do jogador) que ainda tem estoque; se nenhum tem, o mais perto de todos (marcado sem estoque). Nó cujo ponto a ponte não listou é ignorado.
static func choose(points: Array[BridgeReplies.PointReply], nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry], from: Vector2) -> Array[Target]:
	var by_poi: Dictionary[String, BridgeReplies.PointReply] = {}
	for point: BridgeReplies.PointReply in points:
		by_poi[point.id] = point
	var best: Dictionary[String, Target] = {}
	var order: Array[String] = []
	for node: BridgePlayerGatheringReplies.GatherNodeEntry in nodes:
		var found: BridgeReplies.PointReply = by_poi.get(node.poi_id) as BridgeReplies.PointReply
		if found == null:
			continue
		var candidate: Target = Target.new(node, found)
		var current: Target = best.get(node.good_id) as Target
		if current == null:
			order.append(node.good_id)
			best[node.good_id] = candidate
		elif _is_better(candidate, current, from):
			best[node.good_id] = candidate
	var chosen: Array[Target] = []
	for good_id: String in order:
		chosen.append(best[good_id])
	return chosen


## O ponto do jogador no chão (x e z) a partir da posição no mundo.
static func ground_of(world_position: Vector3) -> Vector2:
	return Vector2(world_position.x, world_position.z)


## Para onde a câmera olha, no plano do chão e de comprimento 1; olhando reto para baixo ou para cima, o norte.
static func forward_of(view: Basis) -> Vector2:
	var flat: Vector2 = Vector2(-view.z.x, -view.z.z)
	return flat.normalized() if flat.length_squared() > NULL_LENGTH_SQ else NORTH


## O rumo do alvo em relação à frente da câmera, em radianos: 0 é à frente, positivo à direita (sentido horário visto de cima), negativo à esquerda. Sem frente ou sem distância, 0.
static func bearing(from: Vector2, forward: Vector2, to: Vector2) -> float:
	var direction: Vector2 = to - from
	if direction.length_squared() < NULL_LENGTH_SQ or forward.length_squared() < NULL_LENGTH_SQ:
		return 0.0
	return forward.angle_to(direction)


## A distância mostrada, arredondada ao `STEP_M` mais perto (metros inteiros).
static func rounded_meters(distance_m: float) -> int:
	return roundi(distance_m / float(STEP_M)) * STEP_M


## Com estoque vence quem tem; entre iguais, o mais perto; empate, o que veio antes.
static func _is_better(candidate: Target, current: Target, from: Vector2) -> bool:
	if candidate.has_stock != current.has_stock:
		return candidate.has_stock
	return from.distance_squared_to(candidate.position) < from.distance_squared_to(current.position)
