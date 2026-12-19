class_name DepositView
extends Node3D
## Jazidas no mundo: o modelo 3D de cada ponto de coleta da tabela `DepositTable`, uma cópia da cena do modelo por linha, de pé no ponto e filha desta view (que fica na origem do mundo).
## A posição horizontal e a altura do terreno são as do ponto da ponte, as mesmas do marcador da `InteractionView`, cuja coluna a cena esconde onde o modelo existe (`set_marker_replaced`): este modelo só desenha, sem colisão, sem texto,
## sem mexer na coleta nem na tecla, e nada é salvo. Cada modelo nasce ESCONDIDO e só fica visível enquanto o terreno do seu chunk existe (`set_chunk_visible`, ligado a `chunk_loaded` e
## `chunk_unloaded` pela cena, como as decorações): sem isso ele flutuaria no vazio onde o terreno foi descartado. A cor vem do vértice (o `.glb.import` liga a pós-importação da LWAE).

const NODE_PREFIX: String = "Deposit_"

## O nó raiz do modelo de cada ponto, pelo id do ponto.
var _nodes: Dictionary[String, Node3D] = {}
## Os modelos de cada chunk, para ligar e desligar a visibilidade sem procurar.
var _nodes_by_chunk: Dictionary[Vector2i, Array] = {}


## Cria um modelo por linha da tabela. Ponte ou tabela nula e ponte sem terreno ou sem pontos: push_error e nada é criado (devolve falso). Linha com ponto, modelo ou arquivo que
## não existe: push_error e só ela fica de fora (o ponto segue só com o marcador).
func setup(bridge: SimBridge, table: DepositTable.LoadResult) -> bool:
	_clear()
	if bridge == null or table == null:
		push_error("DepositView.setup: ponte ou tabela nula; esperado os dois.")
		return false
	var layout: BridgeReplies.TerrainLayoutReply = bridge.peek_terrain_layout()
	if not layout.result.ok:
		return _fail(layout.result)
	var reply: BridgeReplies.PointsReply = bridge.peek_points_of_interest()
	if not reply.result.ok:
		return _fail(reply.result)
	var points: Dictionary[String, BridgeReplies.PointReply] = {}
	for listed: BridgeReplies.PointReply in reply.points:
		points[listed.id] = listed
	var chunk_size_m: float = float(layout.chunk_cells) * layout.cell_size_m
	for deposit: DepositTable.Deposit in table.deposits:
		var point: BridgeReplies.PointReply = points.get(deposit.poi_id) as BridgeReplies.PointReply
		var model: DepositTable.Model = table.models.get(deposit.model_id) as DepositTable.Model
		if point == null or model == null:
			push_error("DepositView.setup: o ponto '%s' ou o modelo '%s' da tabela não existe; a jazida fica sem modelo." % [deposit.poi_id, deposit.model_id])
			continue
		var chunk: Vector2i = Vector2i(clampi(floori(point.x / chunk_size_m), 0, layout.chunk_count.x - 1), clampi(floori(point.z / chunk_size_m), 0, layout.chunk_count.y - 1))
		_add_deposit(point, model, chunk)
	return true


## Mostra ou esconde os modelos do chunk; chunk sem modelo não faz nada.
func set_chunk_visible(chunk: Vector2i, shown: bool) -> void:
	for node: Node3D in _nodes_by_chunk.get(chunk, []):
		node.visible = shown


func deposit_count() -> int:
	return _nodes.size()


## O modelo do ponto, ou nulo se o ponto não tem modelo.
func node_of(poi_id: String) -> Node3D:
	return _nodes.get(poi_id) as Node3D


func _add_deposit(point: BridgeReplies.PointReply, model: DepositTable.Model, chunk: Vector2i) -> void:
	var scene: PackedScene = load(model.path) as PackedScene
	var root: Node = scene.instantiate() if scene != null else null
	var instance: Node3D = root as Node3D
	if instance == null:
		if root != null:
			root.free()
		push_error("DepositView: o modelo '%s' (%s) não carregou como cena 3D; a jazida de '%s' fica sem modelo." % [model.id, model.path, point.id])
		return
	instance.name = NODE_PREFIX + point.id
	instance.visible = false
	add_child(instance)
	instance.position = Vector3(point.x, point.y, point.z)
	_nodes[point.id] = instance
	if not _nodes_by_chunk.has(chunk):
		_nodes_by_chunk[chunk] = []
	_nodes_by_chunk[chunk].append(instance)


func _fail(failure: Result) -> bool:
	push_error("DepositView.setup: %s (%s)" % [failure.message, failure.code])
	return false


func _clear() -> void:
	for node: Node3D in _nodes.values():
		remove_child(node)
		node.free()
	_nodes.clear()
	_nodes_by_chunk.clear()
