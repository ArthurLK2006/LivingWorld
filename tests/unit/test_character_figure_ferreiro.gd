extends GutTest
## ART-13a: o ferreiro, a figura de malha inteira de obra própria, montado pelo catálogo REAL do repositório, e o pós-importador das figuras da LWAE. Sem janela.

const PostImport: GDScript = preload("res://tools/visual/lwae/lw_post_import.gd")
const ID: String = "ferreiro"
const BONES: int = 65
## Os triângulos do modelo aprovado, medidos na malha importada.
const TRIANGLES: int = 8354
## A altura do ferreiro aprovado, em m, com a folga da conferência.
const HEIGHT_M: float = 1.828
const HEIGHT_TOLERANCE_M: float = 0.02
const CLIPS: Array[String] = ["idle", "walk", "jog"]
const SAMPLES: int = 40
## A sola (o vértice mais baixo da malha dos pés) contra o chão: quanto pode afundar e quanto pode flutuar, em m. O afundamento admitido separa os 22 pontos de sola (cerca de 0,3 cm no walk) do conjunto antigo, que afundava 0,8 cm.
const SINK_M: float = 0.005
const FLOAT_M: float = 0.02
const LINEAR_GRAY: float = 0.2
## Um passo da cor de 8 bits em que a superfície guarda a cor, com folga.
const COLOR_TOLERANCE: float = 0.01
## Prova de que a figura se mexe: quanto a mão desce do T do repouso no idle, e o curso do pé para a frente e para trás no walk e no jog (m).
const ARM_DROP_M: float = 0.3
const STRIDE_M: float = 0.2


func _build() -> Node3D:
	var figure: CharacterFigure = CharacterFigure.new()
	var root: Node3D = figure.build(CharacterCatalog.from_file().catalog, ID)
	assert_not_null(root, figure.failure)
	if root != null:
		add_child_autofree(root)
	return root


func test_the_real_catalog_builds_the_ferreiro_with_a_direct_skeleton_and_a_skinned_mesh() -> void:
	var root: Node3D = _build()
	var skeleton: Skeleton3D = root.get_node_or_null("Skeleton3D") as Skeleton3D
	assert_not_null(skeleton, "o Skeleton3D é filho direto da raiz")
	assert_eq(skeleton.get_bone_count(), BONES)
	assert_null(root.find_child("Armature", true, false), "o nó que embrulhava o esqueleto saiu")
	var meshes: Array[MeshInstance3D] = CharacterSceneLoader.meshes_of(root)
	assert_eq(meshes.size(), 1, "uma malha (o martelo é parte dela)")
	assert_not_null(meshes[0].skin, "malha com skin")
	assert_almost_eq(meshes[0].mesh.get_aabb().end.y * root.scale.y, HEIGHT_M, HEIGHT_TOLERANCE_M, "a figura monta na altura aprovada")
	assert_eq(meshes[0].mesh.get_surface_count(), 1)
	assert_eq((meshes[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), TRIANGLES * 3, "os triângulos do modelo aprovado")
	var material: BaseMaterial3D = meshes[0].get_active_material(0) as BaseMaterial3D
	assert_true(material.vertex_color_use_as_albedo, "a cor vem dos vértices")
	assert_true(material.vertex_color_is_srgb, "a cor dos vértices está em sRGB")
	assert_gt(ImporterMesh.from_mesh(meshes[0].mesh as ArrayMesh).get_surface_lod_count(0), 0, "o modelo importado mantém nível de detalhe")
	var player: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for key: String in CLIPS:
		assert_true(player.has_animation(key), key)
	var speeds: Dictionary[String, float] = CharacterFigure.locomotion_of(root)
	assert_gt(speeds.get("walk", 0.0), 0.0, "velocidade do walk")
	assert_gt(speeds.get("jog", 0.0), speeds.get("walk", 0.0), "o jog é mais rápido que o walk")


func test_the_soles_of_the_ferreiro_stay_on_the_ground() -> void:
	var root: Node3D = _build()
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(root)
	var player: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var mesh: MeshInstance3D = CharacterSceneLoader.meshes_of(root)[0]
	var arrays: Array = mesh.mesh.surface_get_arrays(0)
	var feet: PackedInt32Array = _foot_vertices(mesh.skin, arrays)
	assert_gt(feet.size(), 0, "vértices dos pés")
	for key: String in CLIPS:
		var lowest: float = INF
		var highest: float = -INF
		for sample: int in SAMPLES:
			_pose(skeleton, player, key, player.get_animation(key).length * sample / SAMPLES)
			var sole: float = _lowest(skeleton, mesh.skin, arrays, feet)
			lowest = minf(lowest, sole)
			highest = maxf(highest, sole)
		assert_gt(lowest, -SINK_M, key + ": a sola não afunda")
		if key != "jog":  # o jog tem fase aérea
			assert_lt(highest, FLOAT_M, key + ": a sola não flutua")


func test_the_ferreiro_moves_the_arms_in_the_idle_and_the_feet_in_the_walk_and_the_jog() -> void:
	var root: Node3D = _build()
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(root)
	var player: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var hand: int = skeleton.find_bone("hand_r")
	var foot: int = skeleton.find_bone("foot_l")
	_pose(skeleton, player, "idle", 0.0)
	assert_lt(skeleton.get_bone_global_pose(hand).origin.y, skeleton.get_bone_global_rest(hand).origin.y - ARM_DROP_M, "no idle os braços descem do T do repouso")
	for key: String in ["walk", "jog"]:
		var back: float = INF
		var front: float = -INF
		for sample: int in SAMPLES:
			_pose(skeleton, player, key, player.get_animation(key).length * sample / SAMPLES)
			var z: float = skeleton.get_bone_global_pose(foot).origin.z
			back = minf(back, z)
			front = maxf(front, z)
		assert_gt(front - back, STRIDE_M, key + ": o pé avança e recua")


## O caminho do mundo: a área liga um npc_id à figura, a fonte a prepara e empacota, e a cópia entregue sai inteira.
func test_the_world_figure_source_prepares_and_copies_the_ferreiro() -> void:
	var text: String = JSON.stringify({"version": 1, "entries": [{"npc_id": 1, "figure": ID}]})
	var area: CharacterArea = CharacterArea.from_files(["res://area_de_teste.json"], func(_path: String) -> String: return text)
	var source: CharacterFigureSource = CharacterFigureSource.prepare(area, CharacterCatalog.from_file().catalog)
	assert_true(source.failures.is_empty(), str(source.failures))
	var copy: Node3D = source.make(ID)
	assert_not_null(copy, "a cópia da figura")
	if copy != null:
		add_child_autofree(copy)
		assert_eq((copy.get_node("Skeleton3D") as Skeleton3D).get_bone_count(), BONES)
		assert_gt(CharacterFigure.locomotion_of(copy).get("walk", 0.0), 0.0, "a cópia leva as velocidades")
		assert_not_null(CharacterSceneLoader.meshes_of(copy)[0].skin, "a cópia leva a malha com skin")
		var players: Array[Node] = copy.find_children("*", "AnimationPlayer", true, false)
		assert_true(players.size() == 1 and (players[0] as AnimationPlayer).has_animation("idle"), "a cópia leva o AnimationPlayer")


func test_the_post_import_lifts_the_skeleton_and_turns_on_the_srgb_vertex_color() -> void:
	var root: Node3D = Node3D.new()
	var armature: Node3D = Node3D.new()
	var skeleton: Skeleton3D = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	var instance: MeshInstance3D = MeshInstance3D.new()
	var gray: Color = Color(LINEAR_GRAY, LINEAR_GRAY, LINEAR_GRAY)
	var mesh: ArrayMesh = _colored_quad(gray)
	mesh.surface_set_material(0, StandardMaterial3D.new())
	instance.mesh = mesh
	root.add_child(armature)
	armature.add_child(skeleton)
	skeleton.add_child(instance)
	for node: Node in [armature, skeleton, instance]:
		node.owner = root
	# A classe base só existe no editor (não há instância no teste): as duas funções estáticas que o `_post_import` chama.
	PostImport.call("_lift_skeleton", root)
	PostImport.call("_use_vertex_colors", root)
	assert_eq(skeleton.get_parent(), root, "o esqueleto sobe para a raiz")
	assert_eq(root.get_child_count(), 1, "o embrulho vazio sai")
	assert_eq(skeleton.owner, root)
	assert_eq(instance.owner, root, "sem owner o nó não é gravado na cena importada")
	var converted: ArrayMesh = instance.mesh as ArrayMesh
	var color: Color = (converted.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray)[0]
	assert_almost_eq(color.r, gray.linear_to_srgb().r, COLOR_TOLERANCE, "a cor foi convertida para sRGB")
	var material: BaseMaterial3D = instance.get_active_material(0) as BaseMaterial3D
	assert_true(material.vertex_color_use_as_albedo and material.vertex_color_is_srgb)
	assert_eq(ImporterMesh.from_mesh(converted).get_surface_lod_count(0), 1, "o LOD do importador é mantido")
	root.free()


## Superfície com cor de vértice e sem `BaseMaterial3D`: o pós-importador avisa, não fica calado.
func test_the_post_import_warns_when_a_colored_surface_has_no_material() -> void:
	var root: Node3D = Node3D.new()
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = _colored_quad(Color(LINEAR_GRAY, LINEAR_GRAY, LINEAR_GRAY))
	root.add_child(instance)
	PostImport.call("_use_vertex_colors", root)
	assert_push_warning("tem cor de vértice e não usa BaseMaterial3D")
	root.free()


## A malha com pele FORA do esqueleto perderia o caminho até ele: o pós-importador não mexe no arranjo.
func test_the_post_import_leaves_alone_a_skinned_mesh_outside_the_skeleton() -> void:
	var root: Node3D = Node3D.new()
	var armature: Node3D = Node3D.new()
	var skeleton: Skeleton3D = Skeleton3D.new()
	var outside: MeshInstance3D = MeshInstance3D.new()
	outside.skin = Skin.new()
	root.add_child(armature)
	armature.add_child(skeleton)
	root.add_child(outside)
	PostImport.call("_lift_skeleton", root)
	assert_eq(skeleton.get_parent(), armature, "o esqueleto fica onde estava")
	root.free()


## Um quadrado de quatro vértices coloridos, com um nível de detalhe.
func _colored_quad(color: Color) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([color, color, color, color])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {1.0: PackedInt32Array([0, 1, 2])})
	return mesh


## A pose de `key` no instante `time`, tocada pelo AnimationPlayer da própria figura: as trilhas resolvem pelo NodePath, como no jogo.
func _pose(skeleton: Skeleton3D, player: AnimationPlayer, key: String, time: float) -> void:
	skeleton.reset_bone_poses()
	player.play(key)
	player.seek(time, true)
	skeleton.force_update_all_bone_transforms()


## Os vértices cujo maior peso é de um osso do pé.
func _foot_vertices(skin: Skin, arrays: Array) -> PackedInt32Array:
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var step: int = floori(bones.size() / float(count))
	var feet: PackedInt32Array = PackedInt32Array()
	for vertex: int in count:
		var heaviest: int = vertex * step
		for slot: int in range(vertex * step, (vertex + 1) * step):
			if weights[slot] > weights[heaviest]:
				heaviest = slot
		var bone_name: String = skin.get_bind_name(bones[heaviest])
		if bone_name.begins_with("foot_") or bone_name.begins_with("ball_"):
			feet.append(vertex)
	return feet


## A altura do mais baixo dos vértices `feet` na pose atual (pele calculada na CPU).
func _lowest(skeleton: Skeleton3D, skin: Skin, arrays: Array, feet: PackedInt32Array) -> float:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var step: int = floori(bones.size() / float(vertices.size()))
	var matrices: Array[Transform3D] = []
	for bind: int in skin.get_bind_count():
		matrices.append(skeleton.get_bone_global_pose(skeleton.find_bone(skin.get_bind_name(bind))) * skin.get_bind_pose(bind))
	var low: float = INF
	for vertex: int in feet:
		var height: float = 0.0
		for slot: int in range(vertex * step, (vertex + 1) * step):
			height += weights[slot] * (matrices[bones[slot]] * vertices[vertex]).y
		low = minf(low, height)
	return low
