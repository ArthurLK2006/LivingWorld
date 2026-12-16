extends GutTest
## Jazida de bronze no mundo, com a cena principal REAL (`res://scenes/main.tscn`) e SEM janela: a `MainWorldView` monta a `DepositView` pela tabela de apresentação; o modelo de `poi_ore_b`
## fica sobre o ponto, na altura do terreno, com a cor de vértice ligada no material, e aparece e some com o chunk dele pelos mesmos sinais do terreno que a decoração usa. O marcador e a tecla
## são da `InteractionView` e não mudam. O jogo do autoload `GameApp` VIVE entre os testes: nada aqui supõe o estado dele.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const ORE_POI: String = "poi_ore_b"
const MAX_PLANE_ERROR_M: float = 0.05
const MAX_HEIGHT_ERROR_M: float = 0.2
## A geometria do modelo (a união das malhas) tem o centro sobre o ponto, com folga para um disco de base que não seja perfeitamente simétrico [HIP].
const MAX_CENTER_ERROR_M: float = 0.25

var _main: Node
var _bridge: SimBridge
var _view: DepositView


func before_each() -> void:
	_bridge = (get_node("/root/GameApp") as GameAppNode).peek_bridge()
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_view = _main.get_node_or_null("DepositView") as DepositView
	assert_not_null(_view, "A cena monta a DepositView.")


func after_each() -> void:
	remove_child(_main)
	_main.free()
	_main = null


func _point() -> BridgeReplies.PointReply:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == ORE_POI:
			return point
	assert_true(false, "O ponto %s existe nos dados reais." % ORE_POI)
	return null


func _meshes(model: Node3D) -> Array[Node]:
	return model.find_children("*", "MeshInstance3D", true, false)


func test_the_model_stands_on_the_point_at_terrain_height() -> void:
	var point: BridgeReplies.PointReply = _point()
	var model: Node3D = _view.node_of(ORE_POI)
	assert_not_null(model, "A jazida de bronze tem modelo.")
	var terrain_m: float = _bridge.peek_height(point.x, point.z).height_m
	var plane_error: float = Vector2(model.global_position.x - point.x, model.global_position.z - point.z).length()
	assert_lte(plane_error, MAX_PLANE_ERROR_M, "O modelo fica sobre o ponto no plano horizontal.")
	assert_between(model.global_position.y, terrain_m - MAX_HEIGHT_ERROR_M, terrain_m + MAX_HEIGHT_ERROR_M, "O modelo fica na altura do terreno.")
	var parts: Array[Node] = _meshes(model)
	assert_gt(parts.size(), 0, "O modelo tem malha.")
	var box: AABB = AABB()
	for index: int in parts.size():
		var instance: MeshInstance3D = parts[index] as MeshInstance3D
		var part: AABB = instance.global_transform * instance.get_aabb()
		box = part if index == 0 else box.merge(part)
	var center: Vector3 = box.get_center()
	assert_lte(Vector2(center.x - point.x, center.z - point.z).length(), MAX_CENTER_ERROR_M, "A geometria é centrada no ponto.")
	assert_between(box.position.y, terrain_m - MAX_HEIGHT_ERROR_M, terrain_m + MAX_HEIGHT_ERROR_M, "A base da geometria está no chão.")


func test_the_material_uses_the_vertex_colors() -> void:
	var meshes: Array[Node] = _meshes(_view.node_of(ORE_POI))
	assert_gt(meshes.size(), 0, "O modelo tem malha.")
	for node: Node in meshes:
		var instance: MeshInstance3D = node as MeshInstance3D
		assert_gt(instance.mesh.get_surface_count(), 0, "A malha tem superfície: " + str(instance.name))
		for surface: int in instance.mesh.get_surface_count():
			var material: BaseMaterial3D = instance.get_active_material(surface) as BaseMaterial3D
			assert_not_null(material, "A superfície tem material próprio: " + str(instance.name))
			if material != null:
				assert_true(material.vertex_color_use_as_albedo, "A cor de vértice liga como cor do material: " + str(instance.name))
				assert_true(material.vertex_color_is_srgb, "A cor de vértice é lida como sRGB (a convenção do jogo): " + str(instance.name))


func test_the_model_appears_and_disappears_with_the_terrain_of_its_chunk() -> void:
	var point: BridgeReplies.PointReply = _point()
	var layout: BridgeReplies.TerrainLayoutReply = _bridge.peek_terrain_layout()
	var chunk_size_m: float = float(layout.chunk_cells) * layout.cell_size_m
	var chunk: Vector2i = Vector2i(floori(point.x / chunk_size_m), floori(point.z / chunk_size_m))
	var terrain: TerrainView = _main.get_node("TerrainView") as TerrainView
	var model: Node3D = _view.node_of(ORE_POI)
	terrain.chunk_unloaded.emit(chunk)
	assert_false(model.visible, "Sem o terreno do chunk o modelo fica escondido.")
	terrain.chunk_loaded.emit(chunk)
	assert_true(model.visible, "Com o terreno do chunk o modelo aparece.")
	terrain.chunk_unloaded.emit(chunk + Vector2i.RIGHT)
	assert_true(model.visible, "Outro chunk descartado não o esconde.")
	terrain.chunk_unloaded.emit(chunk)
	assert_false(model.visible, "Descartado o terreno do chunk, o modelo some.")


func test_a_new_view_starts_hidden_and_only_a_chunk_event_shows_the_model() -> void:
	var table: DepositTable.LoadResult = DepositTable.from_file()
	var view: DepositView = DepositView.new()
	add_child_autofree(view)
	assert_true(view.setup(_bridge, table), "A view monta com a ponte e a tabela reais.")
	assert_eq(view.deposit_count(), table.deposits.size(), "Um modelo por linha da tabela.")
	var model: Node3D = view.node_of(ORE_POI)
	assert_false(model.visible, "O modelo nasce escondido.")
	var point: BridgeReplies.PointReply = _point()
	var layout: BridgeReplies.TerrainLayoutReply = _bridge.peek_terrain_layout()
	var chunk_size_m: float = float(layout.chunk_cells) * layout.cell_size_m
	view.set_chunk_visible(Vector2i(floori(point.x / chunk_size_m), floori(point.z / chunk_size_m)), true)
	assert_true(model.visible, "O sinal do chunk dele o mostra.")
